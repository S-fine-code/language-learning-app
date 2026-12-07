// Lets a center admin create students, set their passwords and delete them.
// Creating sign-in accounts needs the secret key, so this runs on the server;
// the caller must be signed in as a center_admin, and can only touch
// students of their own center.
import { createClient } from 'npm:@supabase/supabase-js@2'

const LOGIN_DOMAIN = 'login.english-app.local'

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

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors })
  if (req.method !== 'POST') return reply({ error: 'POST only' }, 405)

  // Who is calling?
  const token = (req.headers.get('Authorization') ?? '').replace(/^Bearer /, '')
  const { data: userData, error: userError } = await admin.auth.getUser(token)
  if (userError || !userData.user) return reply({ error: 'Not signed in' }, 401)

  const { data: caller } = await admin
    .from('profiles').select('center_id, role').eq('id', userData.user.id).maybeSingle()
  if (!caller || caller.role !== 'center_admin') {
    return reply({ error: 'Only a center admin can manage students' }, 403)
  }

  let body: Record<string, string>
  try {
    body = await req.json()
  } catch {
    return reply({ error: 'Invalid JSON' }, 400)
  }

  const checkPassword = (p: string | undefined) =>
    typeof p === 'string' && p.length >= 6 ? null : 'Пароль должен быть не короче 6 символов'

  // A student of the caller's own center, or null.
  async function ownStudent(id: string | undefined) {
    if (!id) return null
    const { data } = await admin.from('profiles').select('id')
      .eq('id', id).eq('center_id', caller!.center_id).eq('role', 'student').maybeSingle()
    return data
  }

  switch (body.action) {
    case 'create': {
      const login = (body.login ?? '').trim().toLowerCase()
      const fullName = (body.full_name ?? '').trim()
      if (!/^[a-z0-9._-]{3,32}$/.test(login)) {
        return reply({ error: 'Логин: 3–32 латинские буквы, цифры, точка, дефис или _' }, 400)
      }
      if (!fullName) return reply({ error: 'Укажите имя студента' }, 400)
      const pwError = checkPassword(body.password)
      if (pwError) return reply({ error: pwError }, 400)

      if (body.course_id) {
        const { data: course } = await admin.from('courses').select('id')
          .eq('id', body.course_id).eq('center_id', caller.center_id).maybeSingle()
        if (!course) return reply({ error: 'Курс не найден' }, 400)
      }

      const { data: created, error } = await admin.auth.admin.createUser({
        email: `${login}@${LOGIN_DOMAIN}`,
        password: body.password,
        email_confirm: true,
      })
      if (error || !created.user) {
        const taken = error?.message?.toLowerCase().includes('already')
        return reply({ error: taken ? 'Такой логин уже занят' : `Не удалось создать: ${error?.message}` }, 400)
      }

      // Upsert: a profile prepared by the platform (private.pending_profiles,
      // e.g. the demo student) is created by a trigger the moment the user is.
      const { error: profileError } = await admin.from('profiles').upsert({
        id: created.user.id,
        center_id: caller.center_id,
        role: 'student',
        full_name: fullName,
        course_id: body.course_id || null,
        login,
      })
      if (profileError) {
        await admin.auth.admin.deleteUser(created.user.id)
        return reply({ error: `Не удалось создать профиль: ${profileError.message}` }, 400)
      }
      return reply({ id: created.user.id })
    }

    case 'set_password': {
      const pwError = checkPassword(body.password)
      if (pwError) return reply({ error: pwError }, 400)
      if (!(await ownStudent(body.user_id))) return reply({ error: 'Студент не найден' }, 404)
      const { error } = await admin.auth.admin.updateUserById(body.user_id, { password: body.password })
      if (error) return reply({ error: error.message }, 400)
      return reply({ ok: true })
    }

    case 'delete': {
      if (!(await ownStudent(body.user_id))) return reply({ error: 'Студент не найден' }, 404)
      const { error } = await admin.auth.admin.deleteUser(body.user_id)
      if (error) return reply({ error: error.message }, 400)
      return reply({ ok: true })
    }

    default:
      return reply({ error: 'Unknown action' }, 400)
  }
})
