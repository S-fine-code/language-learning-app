// Voice rooms: students of a center talk in rooms of up to 6 people. Audio goes
// through LiveKit; this function decides who may do what and hands out LiveKit
// tokens. The caller must be signed in, and only sees rooms of their center.
// Actions:
//   create {title, level}     → opens a room and returns a token to join it
//   join   {room_id}          → a token for an open room
//   close  {room_id}          → center admin: ends the room for everyone
//   kick   {room_id, user_id} → center admin: removes a person, who cannot rejoin
// Replies with a token: {room_id, url, token}; the app connects to LiveKit with them.
// Who is inside is kept up to date by the livekit-webhook function.
//
// Secrets (Edge Functions → Secrets): LIVEKIT_URL (wss://...), LIVEKIT_API_KEY,
// LIVEKIT_API_SECRET.
import { createClient } from 'npm:@supabase/supabase-js@2'
import { AccessToken, RoomServiceClient, TrackSource } from 'npm:livekit-server-sdk@2'

const MAX_PEOPLE = 6
const LEVELS = ['Beginner', 'Elementary', 'Pre-Intermediate', 'Intermediate', 'Upper-Intermediate', 'Advanced']

const cors = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
}

const reply = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { ...cors, 'Content-Type': 'application/json' } })

function secretKey(): string {
  const keys = Deno.env.get('SUPABASE_SECRET_KEYS')
  if (keys) return JSON.parse(keys)['default']
  return Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!
}

const admin = createClient(Deno.env.get('SUPABASE_URL')!, secretKey(), {
  auth: { persistSession: false, autoRefreshToken: false },
})

const LIVEKIT_URL = Deno.env.get('LIVEKIT_URL') ?? ''
const LIVEKIT_KEY = Deno.env.get('LIVEKIT_API_KEY') ?? ''
const LIVEKIT_SECRET = Deno.env.get('LIVEKIT_API_SECRET') ?? ''
const livekit = new RoomServiceClient(LIVEKIT_URL.replace(/^ws/, 'http'), LIVEKIT_KEY, LIVEKIT_SECRET)

// Creates the LiveKit room with our limits, or returns it if it already exists.
const ensureLiveRoom = (id: string) =>
  livekit.createRoom({
    name: id,
    maxParticipants: MAX_PEOPLE,
    emptyTimeout: 120,     // nobody came within 2 minutes → the room ends
    departureTimeout: 20,  // the last person left → the room ends 20 s later
  })

async function tokenFor(roomId: string, userId: string, name: string) {
  // Short-lived and voice only: the token is needed just to connect (LiveKit
  // refreshes it for people already inside), so an old token is useless soon
  // after a kick, and nobody can push video or screen shares into a room.
  const at = new AccessToken(LIVEKIT_KEY, LIVEKIT_SECRET, { identity: userId, name, ttl: '10m' })
  at.addGrant({
    room: roomId,
    roomJoin: true,
    canSubscribe: true,
    canPublish: true,
    canPublishSources: [TrackSource.MICROPHONE],
    canPublishData: false,
  })
  return { room_id: roomId, url: LIVEKIT_URL, token: await at.toJwt() }
}

const closeRoom = (id: string) =>
  Promise.all([
    admin.from('rooms').update({ closed_at: new Date().toISOString() }).eq('id', id).is('closed_at', null),
    admin.from('room_members').delete().eq('room_id', id),
  ])

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors })
  if (req.method !== 'POST') return reply({ error: 'POST only' }, 405)
  if (!LIVEKIT_URL || !LIVEKIT_KEY || !LIVEKIT_SECRET) {
    return reply({ error: 'Голосовые комнаты ещё не настроены' }, 503)
  }

  // Who is calling?
  const token = (req.headers.get('Authorization') ?? '').replace(/^Bearer /, '')
  const { data: userData, error: userError } = await admin.auth.getUser(token)
  if (userError || !userData.user) return reply({ error: 'Not signed in' }, 401)
  const uid = userData.user.id

  const { data: caller } = await admin
    .from('profiles').select('center_id, role, full_name').eq('id', uid).maybeSingle()
  if (!caller) return reply({ error: 'No profile' }, 403)

  let body: Record<string, string>
  try {
    body = await req.json()
  } catch {
    return reply({ error: 'Invalid JSON' }, 400)
  }

  // An open room of the caller's center, for join / close / kick.
  const findRoom = async () => {
    const { data } = await admin
      .from('rooms').select('id')
      .eq('id', body.room_id ?? '').eq('center_id', caller.center_id).is('closed_at', null)
      .maybeSingle()
    return data
  }

  switch (body.action) {
    case 'create': {
      const title = (body.title ?? '').trim()
      if (title.length < 1 || title.length > 60) return reply({ error: 'Тема: от 1 до 60 символов' }, 400)
      if (!LEVELS.includes(body.level)) return reply({ error: 'Неизвестный уровень' }, 400)

      // The caller's previous room may still be marked open if a webhook was
      // missed; close it if LiveKit no longer has it.
      const { data: mine } = await admin
        .from('rooms').select('id').eq('created_by', uid).is('closed_at', null)
      if (mine && mine.length > 0) {
        const live = await livekit.listRooms(mine.map((r) => r.id))
        const liveIds = new Set(live.map((r) => r.name))
        for (const r of mine) {
          if (liveIds.has(r.id)) {
            return reply({ error: 'У вас уже есть открытая комната', room_id: r.id }, 409)
          }
          await closeRoom(r.id)
        }
      }

      const { data: room, error } = await admin
        .from('rooms')
        .insert({ center_id: caller.center_id, created_by: uid, title, level: body.level })
        .select('id').single()
      if (error || !room) {
        const taken = error?.code === '23505'
        return reply({ error: taken ? 'У вас уже есть открытая комната' : `Не удалось создать: ${error?.message}` }, taken ? 409 : 400)
      }

      try {
        await ensureLiveRoom(room.id)
      } catch (e) {
        await closeRoom(room.id)
        return reply({ error: `Голосовой сервер недоступен: ${(e as Error).message}` }, 502)
      }
      return reply(await tokenFor(room.id, uid, caller.full_name))
    }

    case 'join': {
      const room = await findRoom()
      if (!room) return reply({ error: 'Комната уже закрыта' }, 404)

      const { data: ban } = await admin
        .from('room_bans').select('user_id').eq('room_id', room.id).eq('user_id', uid).maybeSingle()
      if (ban) return reply({ error: 'Администратор центра удалил вас из этой комнаты' }, 403)

      // A soft check for a clear message; LiveKit enforces the limit itself.
      const { count } = await admin
        .from('room_members').select('user_id', { count: 'exact', head: true })
        .eq('room_id', room.id).neq('user_id', uid)
      if ((count ?? 0) >= MAX_PEOPLE) return reply({ error: 'Комната заполнена' }, 409)

      try {
        await ensureLiveRoom(room.id)
      } catch (e) {
        return reply({ error: `Голосовой сервер недоступен: ${(e as Error).message}` }, 502)
      }
      return reply(await tokenFor(room.id, uid, caller.full_name))
    }

    case 'close': {
      if (caller.role !== 'center_admin') return reply({ error: 'Только администратор центра' }, 403)
      const room = await findRoom()
      if (!room) return reply({ ok: true })
      try {
        await livekit.deleteRoom(room.id)
      } catch {
        // Already gone in LiveKit; still close it here.
      }
      await closeRoom(room.id)
      return reply({ ok: true })
    }

    case 'kick': {
      if (caller.role !== 'center_admin') return reply({ error: 'Только администратор центра' }, 403)
      const room = await findRoom()
      if (!room) return reply({ error: 'Комната уже закрыта' }, 404)
      if (!body.user_id) return reply({ error: 'user_id required' }, 400)

      await admin.from('room_bans').upsert({ room_id: room.id, user_id: body.user_id })
      try {
        await livekit.removeParticipant(room.id, body.user_id)
      } catch {
        // Not connected right now; the ban still keeps them out.
      }
      await admin.from('room_members').delete().eq('room_id', room.id).eq('user_id', body.user_id)
      return reply({ ok: true })
    }

    default:
      return reply({ error: 'Unknown action' }, 400)
  }
})
