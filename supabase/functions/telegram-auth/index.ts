import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
}

Deno.serve(async (req) => {
  // Handle CORS preflight
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  try {
    const { telegramUser } = await req.json()
    const botToken = Deno.env.get('TELEGRAM_BOT_TOKEN')!

    // ── Verify Telegram hash ────────────────────────────────────
    const { hash, ...userData } = telegramUser

    const checkString = Object.keys(userData)
      .sort()
      .map(k => `${k}=${userData[k]}`)
      .join('\n')

    const encoder = new TextEncoder()

    // Secret key = SHA256(botToken)
    const secretKeyBuffer = await crypto.subtle.digest(
      'SHA-256',
      encoder.encode(botToken)
    )

    const hmacKey = await crypto.subtle.importKey(
      'raw',
      secretKeyBuffer,
      { name: 'HMAC', hash: 'SHA-256' },
      false,
      ['sign']
    )

    const signature = await crypto.subtle.sign(
      'HMAC',
      hmacKey,
      encoder.encode(checkString)
    )

    const computedHash = Array.from(new Uint8Array(signature))
      .map(b => b.toString(16).padStart(2, '0'))
      .join('')

    if (computedHash !== hash) {
      return new Response(
        JSON.stringify({ error: 'Неверная подпись Telegram' }),
        { status: 401, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    // Check auth_date not older than 1 day
    if (Date.now() / 1000 - parseInt(userData.auth_date) > 86400) {
      return new Response(
        JSON.stringify({ error: 'Данные авторизации устарели' }),
        { status: 401, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    // ── Create / sign in Supabase user ─────────────────────────
    const supabase = createClient(
      Deno.env.get('SUPABASE_URL')!,
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!
    )

    const email = `telegram_${userData.id}@tg.local`

    // Deterministic password from bot token + telegram id
    const pwKey = await crypto.subtle.importKey(
      'raw', encoder.encode(botToken),
      { name: 'HMAC', hash: 'SHA-256' }, false, ['sign']
    )
    const pwSig = await crypto.subtle.sign('HMAC', pwKey, encoder.encode(String(userData.id)))
    const password = Array.from(new Uint8Array(pwSig))
      .map(b => b.toString(16).padStart(2, '0')).join('').slice(0, 32)

    // Try to sign in existing user
    const { data: signIn, error: signInErr } = await supabase.auth.signInWithPassword({ email, password })

    if (!signInErr && signIn.session) {
      return new Response(
        JSON.stringify({ session: signIn.session }),
        { headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    // Create new user
    const { error: createErr } = await supabase.auth.admin.createUser({
      email,
      password,
      email_confirm: true,
      user_metadata: {
        telegram_id:  userData.id,
        first_name:   userData.first_name || '',
        last_name:    userData.last_name  || '',
        username:     userData.username   || '',
        photo_url:    userData.photo_url  || '',
        provider:     'telegram',
      }
    })

    if (createErr) {
      return new Response(
        JSON.stringify({ error: createErr.message }),
        { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    // Sign in newly created user
    const { data: finalSignIn, error: finalErr } = await supabase.auth.signInWithPassword({ email, password })

    if (finalErr) {
      return new Response(
        JSON.stringify({ error: finalErr.message }),
        { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    return new Response(
      JSON.stringify({ session: finalSignIn.session }),
      { headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    )

  } catch (err) {
    return new Response(
      JSON.stringify({ error: err.message }),
      { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    )
  }
})
