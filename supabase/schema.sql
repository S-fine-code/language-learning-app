-- Database schema for Supabase (PostgreSQL). Stage 2 of docs/MVP-plan.md.
-- Applied to the Supabase project "english-app" as migrations initial_schema,
-- helpers_to_private_schema, fk_indexes, logins_onboarding_stats, invite_codes, voice_rooms and security_hardening; this file is
-- their combined result.
--
-- Every center is a tenant. Row Level Security (RLS) makes each user see only
-- their own center's data; a student sees only their own progress.
-- Students and admins are created by the platform (service role), so there are
-- no insert policies on profiles.

create type user_role as enum ('student', 'center_admin');

-- ---------- Tables ----------

create table centers (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  logo_url text,
  created_at timestamptz not null default now()
);

create table courses (
  id uuid primary key default gen_random_uuid(),
  center_id uuid not null references centers on delete cascade,
  level text not null,          -- Beginner, Elementary, ...
  title text not null,          -- the book, e.g. "English for everyday life"
  sort_order int not null default 0
);
create index on courses (center_id);

create table profiles (
  id uuid primary key references auth.users on delete cascade,
  center_id uuid not null references centers on delete cascade,
  role user_role not null default 'student',
  full_name text not null,
  course_id uuid references courses on delete set null,  -- the student's level
  daily_goal int not null default 15 check (daily_goal between 1 and 100),
  created_at timestamptz not null default now()
);
create index on profiles (center_id);
create index on profiles (course_id);

create table units (
  id uuid primary key default gen_random_uuid(),
  course_id uuid not null references courses on delete cascade,
  number int not null,
  title text not null,
  unique (course_id, number)
);

create table words (
  id uuid primary key default gen_random_uuid(),
  unit_id uuid not null references units on delete cascade,
  term text not null,
  translation text not null,
  transcription text,
  part_of_speech text,
  example text,
  example_translation text,
  audio_url text,               -- generated pronunciation in Supabase Storage
  sort_order int not null default 0
);
create index on words (unit_id);

create table word_progress (
  user_id uuid not null references profiles on delete cascade,
  word_id uuid not null references words on delete cascade,
  box smallint not null default 0,          -- Leitner box, 0..5
  times_unknown int not null default 0,
  next_review timestamptz not null,
  updated_at timestamptz not null default now(),
  primary key (user_id, word_id)
);
create index on word_progress (word_id);

create table study_sessions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references profiles on delete cascade,
  title text not null,
  words_total int not null,
  words_known int not null,
  finished_at timestamptz not null default now()
);
create index on study_sessions (user_id, finished_at desc);

-- ---------- Helpers (security definer: they read profiles bypassing RLS) ----------
-- In a schema the API does not expose, so they cannot be called over REST.

create schema private;
grant usage on schema private to authenticated;

create function private.my_center_id() returns uuid
language sql stable security definer set search_path = public, private as $$
  select center_id from profiles where id = (select auth.uid())
$$;

create function private.is_center_admin() returns boolean
language sql stable security definer set search_path = public, private as $$
  select coalesce((select role = 'center_admin' from profiles where id = (select auth.uid())), false)
$$;

create function private.course_in_my_center(c_id uuid) returns boolean
language sql stable security definer set search_path = public, private as $$
  select exists (select 1 from courses where id = c_id and center_id = private.my_center_id())
$$;

create function private.unit_in_my_center(u_id uuid) returns boolean
language sql stable security definer set search_path = public, private as $$
  select exists (select 1 from units where id = u_id and private.course_in_my_center(course_id))
$$;

create function private.user_in_my_center(u_id uuid) returns boolean
language sql stable security definer set search_path = public, private as $$
  select exists (select 1 from profiles where id = u_id and center_id = private.my_center_id())
$$;

-- Only signed-in users need these (inside RLS policies); hide them from anon.
revoke execute on function private.my_center_id(), private.is_center_admin(),
  private.course_in_my_center(uuid), private.unit_in_my_center(uuid),
  private.user_in_my_center(uuid)
  from public, anon;
grant execute on function private.my_center_id(), private.is_center_admin(),
  private.course_in_my_center(uuid), private.unit_in_my_center(uuid),
  private.user_in_my_center(uuid)
  to authenticated;

-- ---------- Row Level Security ----------

alter table centers enable row level security;
alter table courses enable row level security;
alter table profiles enable row level security;
alter table units enable row level security;
alter table words enable row level security;
alter table word_progress enable row level security;
alter table study_sessions enable row level security;

-- Centers: members see their own center.
create policy "read own center" on centers
  for select to authenticated using (id = private.my_center_id());

-- Content: everyone in the center reads it, center admins edit it.
create policy "read center courses" on courses
  for select to authenticated using (center_id = private.my_center_id());
create policy "admin edits courses" on courses
  for all to authenticated using (private.is_center_admin() and center_id = private.my_center_id())
  with check (private.is_center_admin() and center_id = private.my_center_id());

create policy "read center units" on units
  for select to authenticated using (private.course_in_my_center(course_id));
create policy "admin edits units" on units
  for all to authenticated using (private.is_center_admin() and private.course_in_my_center(course_id))
  with check (private.is_center_admin() and private.course_in_my_center(course_id));

create policy "read center words" on words
  for select to authenticated using (private.unit_in_my_center(unit_id));
create policy "admin edits words" on words
  for all to authenticated using (private.is_center_admin() and private.unit_in_my_center(unit_id))
  with check (private.is_center_admin() and private.unit_in_my_center(unit_id));

-- Profiles: a user reads self; an admin reads and updates the center's people.
create policy "read own profile" on profiles
  for select to authenticated using (id = (select auth.uid()));
create policy "admin reads center profiles" on profiles
  for select to authenticated using (private.is_center_admin() and center_id = private.my_center_id());
create policy "update own profile" on profiles
  for update to authenticated using (id = (select auth.uid())) with check (id = (select auth.uid()));
create policy "admin updates center profiles" on profiles
  for update to authenticated using (private.is_center_admin() and center_id = private.my_center_id())
  with check (private.is_center_admin() and center_id = private.my_center_id());

-- Nobody changes role or center from the app (only the service role can).
-- Admins may also change name and level; the trigger stops students doing so,
-- leaving them only their daily goal.
revoke update on profiles from authenticated;
grant update (daily_goal, full_name, course_id) on profiles to authenticated;

create function private.guard_profile_update() returns trigger
language plpgsql security definer set search_path = public, private as $$
begin
  -- No signed-in user: the platform itself (SQL editor, service role).
  if auth.uid() is null then
    return new;
  end if;
  if not private.is_center_admin() and (new.course_id is distinct from old.course_id
                                or new.full_name is distinct from old.full_name) then
    raise exception 'only a center admin can change name or level';
  end if;
  return new;
end $$;

create trigger profiles_guard before update on profiles
  for each row execute function private.guard_profile_update();
revoke execute on function private.guard_profile_update() from public, anon, authenticated;

-- Progress: a student owns theirs; an admin reads the center's.
create policy "own progress" on word_progress
  for all to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy "admin reads center progress" on word_progress
  for select to authenticated using (private.is_center_admin() and private.user_in_my_center(user_id));

create policy "own sessions" on study_sessions
  for all to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy "admin reads center sessions" on study_sessions
  for select to authenticated using (private.is_center_admin() and private.user_in_my_center(user_id));

-- Nothing is readable without signing in.
revoke all on centers, courses, profiles, units, words, word_progress, study_sessions
  from anon;

-- ---------- Logins, onboarding, admin statistics (migration logins_onboarding_stats) ----------

-- The login a center gave the student ("madina"), shown in the admin panel.
alter table profiles add column login text unique;

-- Accounts the platform owner prepared: when a user with this email is
-- created (dashboard "Add user" or the manage-students function), their
-- profile is created automatically.
create table private.pending_profiles (
  email text primary key,
  center_id uuid not null references public.centers on delete cascade,
  role public.user_role not null default 'student',
  full_name text not null,
  course_id uuid references public.courses on delete set null,
  demo_progress boolean not null default false
);

-- A week of believable progress for a demo student: units 1–2 learned,
-- 12 words due for review, a session on each of the last 7 days.
create function private.seed_demo_progress(p_user uuid, p_course uuid) returns void
language plpgsql security definer set search_path = public, private as $$
declare
  v_today timestamptz := date_trunc('day', now());
begin
  insert into word_progress (user_id, word_id, box, next_review)
  select p_user, id,
         case when n <= 12 then 1 else 2 end,
         case when n <= 12 then v_today - interval '1 day' else v_today + interval '3 days' end
  from (
    select w.id, row_number() over (order by u.number, w.sort_order) as n
    from words w join units u on u.id = w.unit_id
    where u.course_id = p_course and u.number <= 2
  ) learned;

  insert into study_sessions (user_id, title, words_total, words_known, finished_at)
  select p_user, t.title, 8, t.known, v_today - make_interval(days => t.d) + interval '18 hours'
  from (values (1, 'UNIT 2 · MY FAMILY', 7), (2, 'UNIT 1 · HELLO!', 8), (3, 'UNIT 2 · MY FAMILY', 6),
               (4, 'UNIT 1 · HELLO!', 7), (5, 'UNIT 1 · HELLO!', 5), (6, 'UNIT 1 · HELLO!', 4),
               (7, 'UNIT 1 · HELLO!', 3)) as t(d, title, known);
end $$;

create function private.handle_new_user() returns trigger
language plpgsql security definer set search_path = public, private as $$
declare
  p private.pending_profiles;
begin
  select * into p from private.pending_profiles where email = new.email;
  if found then
    insert into profiles (id, center_id, role, full_name, course_id, login)
      values (new.id, p.center_id, p.role, p.full_name, p.course_id, split_part(new.email, '@', 1));
    if p.demo_progress and p.course_id is not null then
      perform private.seed_demo_progress(new.id, p.course_id);
    end if;
    delete from private.pending_profiles where email = new.email;
  end if;
  return new;
end $$;

create trigger on_auth_user_created after insert on auth.users
  for each row execute function private.handle_new_user();

revoke execute on function private.seed_demo_progress(uuid, uuid), private.handle_new_user()
  from public, anon, authenticated;

-- Per-student summary for the admin panel. security_invoker: RLS decides
-- which rows a caller sees (an admin: their center's students).
create view student_stats with (security_invoker = true) as
select p.id, p.center_id, p.full_name, p.login, p.course_id, p.created_at,
       (select count(*) from word_progress wp where wp.user_id = p.id and wp.box > 0) as learned_words,
       (select max(s.finished_at) from study_sessions s where s.user_id = p.id) as last_session_at
from profiles p
where p.role = 'student';

revoke all on student_stats from anon;
grant select on student_stats to authenticated;
-- ---------- Invite codes (migration invite_codes) ----------
-- Individual codes a center gives its students: the student enters the code
-- in the app, picks a login and password, and gets the center and level
-- the code was made for (see the redeem-invite function).

-- 8 characters without look-alikes (no 0/O, 1/I/L): 32^8 ≈ 10^12 codes.
create function private.new_invite_code() returns text
language plpgsql volatile set search_path = '' as $$
declare
  alphabet constant text := 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
  bytes bytea := extensions.gen_random_bytes(8);
  result text := '';
begin
  for i in 0..7 loop
    result := result || substr(alphabet, 1 + (get_byte(bytes, i) % length(alphabet)), 1);
  end loop;
  return result;
end $$;
revoke execute on function private.new_invite_code() from public, anon;
grant execute on function private.new_invite_code() to authenticated;

create table invite_codes (
  code text primary key default private.new_invite_code(),
  center_id uuid not null default private.my_center_id() references centers on delete cascade,
  course_id uuid references courses on delete set null,
  full_name text not null check (length(trim(full_name)) > 0),
  created_at timestamptz not null default now(),
  used_by uuid references profiles on delete set null,
  used_at timestamptz
);
create index on invite_codes (center_id);
create index on invite_codes (course_id);
create index on invite_codes (used_by);

alter table invite_codes enable row level security;

create policy "admin manages center codes" on invite_codes
  for all to authenticated
  using (private.is_center_admin() and center_id = private.my_center_id())
  with check (
    private.is_center_admin() and center_id = private.my_center_id()
    and (course_id is null or private.course_in_my_center(course_id))
  );

-- Admins only name the student and pick the course; the code, center and
-- use are filled by the database and the redeem-invite function.
revoke all on invite_codes from anon, authenticated;
grant select, delete on invite_codes to authenticated;
grant insert (full_name, course_id) on invite_codes to authenticated;

-- ---------- Voice rooms (migration voice_rooms) ----------
-- Students of a center talk in rooms of up to 6 people (like Tandem). Audio goes
-- through LiveKit; the room-token function opens rooms and hands out LiveKit
-- tokens, the livekit-webhook function mirrors who is inside. The app only
-- reads these tables (and files reports), so it cannot bypass the limits.

create table rooms (
  id uuid primary key default gen_random_uuid(),   -- also the LiveKit room name
  center_id uuid not null references centers on delete cascade,
  created_by uuid not null references profiles on delete cascade,
  title text not null check (length(trim(title)) between 1 and 60),  -- the topic
  level text not null check (level in ('Beginner', 'Elementary', 'Pre-Intermediate',
                                       'Intermediate', 'Upper-Intermediate', 'Advanced')),
  created_at timestamptz not null default now(),
  closed_at timestamptz         -- set when the room ends; closed rooms are history
);

create index on rooms (center_id) where closed_at is null;
-- One open room per person at a time.
create unique index on rooms (created_by) where closed_at is null;

-- Who is in a room right now (written by livekit-webhook). The name is copied
-- here because students cannot read each other's profiles.
create table room_members (
  room_id uuid not null references rooms on delete cascade,
  user_id uuid not null references profiles on delete cascade,
  full_name text not null,
  joined_at timestamptz not null default now(),
  primary key (room_id, user_id)
);

create index on room_members (user_id);

-- People a center admin removed from a room; they cannot rejoin it.
create table room_bans (
  room_id uuid not null references rooms on delete cascade,
  user_id uuid not null references profiles on delete cascade,
  primary key (room_id, user_id)
);

create index on room_bans (user_id);

-- Complaints about a person in a room; the center admin reviews them.
create table room_reports (
  id uuid primary key default gen_random_uuid(),
  center_id uuid not null default private.my_center_id() references centers on delete cascade,
  room_id uuid references rooms on delete set null,
  reporter_id uuid not null default auth.uid() references profiles on delete cascade,
  reported_id uuid not null references profiles on delete cascade,
  reason text not null check (length(trim(reason)) between 1 and 500),
  created_at timestamptz not null default now()
);

create index on room_reports (center_id, created_at desc);
create index on room_reports (room_id);
create index on room_reports (reporter_id);
create index on room_reports (reported_id);

create function private.room_in_my_center(r_id uuid) returns boolean
language sql stable security definer set search_path = public, private as $$
  select exists (select 1 from rooms where id = r_id and center_id = private.my_center_id())
$$;

revoke execute on function private.room_in_my_center(uuid) from public, anon;
grant execute on function private.room_in_my_center(uuid) to authenticated;

alter table rooms enable row level security;
alter table room_members enable row level security;
alter table room_bans enable row level security;
alter table room_reports enable row level security;

create policy "read center rooms" on rooms
  for select to authenticated using (center_id = private.my_center_id());

create policy "read center room members" on room_members
  for select to authenticated using (private.room_in_my_center(room_id));

create policy "admin reads center room bans" on room_bans
  for select to authenticated using (private.is_center_admin() and private.room_in_my_center(room_id));

create policy "report a person of my center" on room_reports
  for insert to authenticated
  with check (
    reporter_id = (select auth.uid()) and center_id = private.my_center_id()
    and private.user_in_my_center(reported_id)
    and (room_id is null or private.room_in_my_center(room_id))
  );

create policy "admin reads center reports" on room_reports
  for select to authenticated using (private.is_center_admin() and center_id = private.my_center_id());

create policy "admin deletes center reports" on room_reports
  for delete to authenticated using (private.is_center_admin() and center_id = private.my_center_id());

-- Rooms, members and bans change only through the functions (service role).
revoke all on rooms, room_members, room_bans, room_reports from anon, authenticated;
grant select on rooms, room_members, room_bans to authenticated;
grant select, delete on room_reports to authenticated;
grant insert (room_id, reported_id, reason) on room_reports to authenticated;

-- The room list updates live in the app.
alter publication supabase_realtime add table rooms, room_members;

-- ---------- Security hardening (migration security_hardening) ----------
-- Self sign-up is switched off in Auth settings; as a second line of defence a
-- prepared profile (private.pending_profiles) is only handed out once the
-- account's email is confirmed — which happens at creation for accounts made
-- by the platform (dashboard "Auto Confirm", admin API) and never for a
-- stranger signing up with a made-up @login.english-app.local address.
create or replace function private.handle_new_user() returns trigger
language plpgsql security definer set search_path = public, private as $$
declare
  p private.pending_profiles;
begin
  if new.email_confirmed_at is null then
    return new;
  end if;
  select * into p from private.pending_profiles where email = new.email;
  if found then
    insert into profiles (id, center_id, role, full_name, course_id, login)
      values (new.id, p.center_id, p.role, p.full_name, p.course_id, split_part(new.email, '@', 1))
      on conflict (id) do nothing;
    if p.demo_progress and p.course_id is not null then
      perform private.seed_demo_progress(new.id, p.course_id);
    end if;
    delete from private.pending_profiles where email = new.email;
  end if;
  return new;
end $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function private.handle_new_user();

-- Accounts confirmed after creation get their prepared profile then.
drop trigger if exists on_auth_user_confirmed on auth.users;
create trigger on_auth_user_confirmed after update of email_confirmed_at on auth.users
  for each row when (old.email_confirmed_at is null and new.email_confirmed_at is not null)
  execute function private.handle_new_user();

-- A center admin may only assign a course of their own center.
create or replace function private.guard_profile_update() returns trigger
language plpgsql security definer set search_path = public, private as $$
begin
  -- No signed-in user: the platform itself (SQL editor, service role).
  if auth.uid() is null then
    return new;
  end if;
  if not private.is_center_admin() and (new.course_id is distinct from old.course_id
                                or new.full_name is distinct from old.full_name) then
    raise exception 'only a center admin can change name or level';
  end if;
  if new.course_id is distinct from old.course_id and new.course_id is not null
     and not private.course_in_my_center(new.course_id) then
    raise exception 'course not found in your center';
  end if;
  return new;
end $$;
