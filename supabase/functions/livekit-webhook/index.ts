// LiveKit calls this when someone joins or leaves a voice room and when a room
// ends; it mirrors that into room_members and rooms, so the room list in the
// app shows who is inside. Called by LiveKit, not by the app: deploy with
// verify_jwt off; each request is checked by its LiveKit signature instead.
// In LiveKit (Settings → Webhooks) set the URL to
//   https://<project>.supabase.co/functions/v1/livekit-webhook
// Uses the same LIVEKIT_URL / LIVEKIT_API_KEY / LIVEKIT_API_SECRET secrets as room-token.
import { createClient } from 'npm:@supabase/supabase-js@2'
import { RoomServiceClient, WebhookReceiver } from 'npm:livekit-server-sdk@2'

function secretKey(): string {
  const keys = Deno.env.get('SUPABASE_SECRET_KEYS')
  if (keys) return JSON.parse(keys)['default']
  return Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!
}

const admin = createClient(Deno.env.get('SUPABASE_URL')!, secretKey(), {
  auth: { persistSession: false, autoRefreshToken: false },
})

const LIVEKIT_KEY = Deno.env.get('LIVEKIT_API_KEY') ?? ''
const LIVEKIT_SECRET = Deno.env.get('LIVEKIT_API_SECRET') ?? ''
const receiver = new WebhookReceiver(LIVEKIT_KEY, LIVEKIT_SECRET)
const livekit = new RoomServiceClient(
  (Deno.env.get('LIVEKIT_URL') ?? '').replace(/^ws/, 'http'), LIVEKIT_KEY, LIVEKIT_SECRET,
)

// Someone got in with a token issued before the room was closed or before they
// were removed from it: send them out again.
async function mayStay(roomId: string, userId: string) {
  const [{ data: room }, { data: ban }] = await Promise.all([
    admin.from('rooms').select('closed_at').eq('id', roomId).maybeSingle(),
    admin.from('room_bans').select('user_id').eq('room_id', roomId).eq('user_id', userId).maybeSingle(),
  ])
  if (room && !room.closed_at && !ban) return true
  try {
    if (!room || room.closed_at) await livekit.deleteRoom(roomId)
    else await livekit.removeParticipant(roomId, userId)
  } catch {
    // Already gone.
  }
  return false
}

Deno.serve(async (req) => {
  if (req.method !== 'POST') return new Response('POST only', { status: 405 })

  let event
  try {
    event = await receiver.receive(await req.text(), req.headers.get('Authorization') ?? undefined)
  } catch {
    return new Response('Bad signature', { status: 401 })
  }

  // Room name = rooms.id, participant identity = profiles.id (see room-token).
  const roomId = event.room?.name
  const person = event.participant
  if (!roomId) return new Response('ok')

  switch (event.event) {
    case 'participant_joined':
      if (person && (await mayStay(roomId, person.identity))) {
        await admin.from('room_members').upsert({
          room_id: roomId,
          user_id: person.identity,
          full_name: person.name || 'Student',
        })
      }
      break

    case 'participant_left':
      if (person) {
        await admin.from('room_members').delete().eq('room_id', roomId).eq('user_id', person.identity)
      }
      break

    case 'room_finished':
      await admin.from('rooms').update({ closed_at: new Date().toISOString() }).eq('id', roomId).is('closed_at', null)
      await admin.from('room_members').delete().eq('room_id', roomId)
      break
  }

  // Always 200 for a signed event, so LiveKit does not retry rooms we do not know.
  return new Response('ok')
})
