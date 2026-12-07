// Sign-up with an individual code from a language center. Called before the
// student has an account, so it takes no JWT (verify_jwt off); the code itself
// is the permission. Actions:
//   check  {code}                   → who the code is for (center, name, course)
//   redeem {code, login, password}  → creates the account in the code's center
//                                     and level; the app then signs in.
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

const BAD_CODE = 'Код не найден или уже использован. Проверьте его или спросите в учебном центре.'

// "k7m4-p9qx " → "K7M4P9QX"
const normalize = (code: unknown) => String(code ?? '').toUpperCase().replace(/[^A-Z0-9]/g, '')

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors })
  if (req.method !== 'POST') return reply({ error: 'POST only' }, 405)

  let body: Record<string, string>
  try {
    body = await req.json()
  } catch {
    return reply({ error: 'Invalid JSON' }, 400)
  }

  const code = normalize(body.code)
  if (code.length !== 8) return reply({ error: 'Код состоит из 8 букв и цифр' }, 400)

  switch (body.action) {
    case 'check': {
      const { data } = await admin
        .from('invite_codes')
        .select('full_name, centers(name), courses(level, title)')
        .eq('code', code).is('used_at', null).maybeSingle()
      if (!data) return reply({ error: BAD_CODE }, 404)
      // deno-lint-ignore no-explicit-any
      const d = data as any
      return reply({
        full_name: d.full_name,
        center: d.centers?.name ?? '',
        course: d.courses ? `${d.courses.level} · ${d.courses.title}` : null,
      })
    }

    case 'redeem': {
      const login = (body.login ?? '').trim().toLowerCase()
      if (!/^[a-z0-9._-]{3,32}$/.test(login)) {
        return reply({ error: 'Логин: 3–32 латинские буквы, цифры, точка, дефис или _' }, 400)
      }
      if (typeof body.password !== 'string' || body.password.length < 6) {
        return reply({ error: 'Пароль должен быть не короче 6 символов' }, 400)
      }

      // Claim the code first, so two people cannot use it at once.
      const { data: invite } = await admin
        .from('invite_codes')
        .update({ used_at: new Date().toISOString() })
        .eq('code', code).is('used_at', null)
        .select('center_id, course_id, full_name')
        .maybeSingle()
      if (!invite) return reply({ error: BAD_CODE }, 404)
      const release = () => admin.from('invite_codes').update({ used_at: null }).eq('code', code)

      const { data: created, error } = await admin.auth.admin.createUser({
        email: `${login}@${LOGIN_DOMAIN}`,
        password: body.password,
        email_confirm: true,
      })
      if (error || !created.user) {
        await release()
        const taken = error?.message?.toLowerCase().includes('already')
        return reply({ error: taken ? 'Такой логин уже занят, придумайте другой' : `Не удалось создать: ${error?.message}` }, 400)
      }

      const { error: profileError } = await admin.from('profiles').upsert({
        id: created.user.id,
        center_id: invite.center_id,
        role: 'student',
        full_name: invite.full_name,
        course_id: invite.course_id,
        login,
      })
      if (profileError) {
        await admin.auth.admin.deleteUser(created.user.id)
        await release()
        return reply({ error: `Не удалось создать профиль: ${profileError.message}` }, 400)
      }
      await admin.from('invite_codes').update({ used_by: created.user.id }).eq('code', code)
      return reply({ ok: true })
    }

    default:
      return reply({ error: 'Unknown action' }, 400)
  }
})
