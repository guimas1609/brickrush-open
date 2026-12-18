const json = (body, status = 200) => Response.json(body, {
  status,
  headers: { 'Cache-Control': 'no-store', 'X-Content-Type-Options': 'nosniff', 'Access-Control-Allow-Origin': '*' }
});

const encoder = new TextEncoder();
const b64url = bytes => btoa(String.fromCharCode(...new Uint8Array(bytes))).replace(/=/g, '').replace(/\+/g, '-').replace(/\//g, '_');
const utf8b64url = value => b64url(encoder.encode(value));

async function signJwt(payload, secret) {
  if (!secret) throw new Error('JWT_SECRET is not configured');
  const header = utf8b64url(JSON.stringify({ alg: 'HS256', typ: 'JWT' }));
  const body = utf8b64url(JSON.stringify(payload));
  const input = `${header}.${body}`;
  const key = await crypto.subtle.importKey('raw', encoder.encode(secret), { name: 'HMAC', hash: 'SHA-256' }, false, ['sign']);
  return `${input}.${b64url(await crypto.subtle.sign('HMAC', key, encoder.encode(input)))}`;
}

export async function handleGoogleAuth(request, env) {
  const url = new URL(request.url);
  if (request.method === 'OPTIONS') return new Response(null, { headers: { 'Access-Control-Allow-Origin': '*', 'Access-Control-Allow-Methods': 'GET,POST,OPTIONS', 'Access-Control-Allow-Headers': 'Content-Type' } });
  if (request.method === 'POST' && url.pathname === '/auth/google/start') {
    if (!env.GOOGLE_CLIENT_ID || !env.GOOGLE_REDIRECT_URI) return json({ error: 'GOOGLE_OAUTH_NOT_CONFIGURED' }, 503);
    const sessionId = crypto.randomUUID();
    const pollSecret = b64url(crypto.getRandomValues(new Uint8Array(32)));
    const created = await env.AUTH_SESSIONS.get(env.AUTH_SESSIONS.idFromName(sessionId)).fetch('https://auth.local/create', {
      method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ pollSecret })
    });
    if (!created.ok) return json({ error: 'SESSION_UNAVAILABLE' }, 503);
    const auth = new URL('https://accounts.google.com/o/oauth2/v2/auth');
    auth.search = new URLSearchParams({ client_id: env.GOOGLE_CLIENT_ID, redirect_uri: env.GOOGLE_REDIRECT_URI, response_type: 'code', scope: 'openid email profile', state: sessionId, prompt: 'select_account' }).toString();
    return json({ session_id: sessionId, poll_secret: pollSecret, authorization_url: auth.toString() });
  }
  if (request.method === 'GET' && url.pathname === '/auth/google/callback') {
    const sessionId = url.searchParams.get('state') || '';
    const code = url.searchParams.get('code') || '';
    if (!/^[0-9a-f-]{36}$/i.test(sessionId) || !code || url.searchParams.has('error')) return new Response('Google sign-in was cancelled. Return to Brick Rush and try again.', { status: 400, headers: { 'Content-Type': 'text/plain; charset=utf-8', 'Cache-Control': 'no-store' } });
    if (!env.GOOGLE_CLIENT_SECRET || !env.JWT_SECRET) return new Response('Sign-in service is not configured.', { status: 503 });
    const tokenResponse = await fetch('https://oauth2.googleapis.com/token', { method: 'POST', headers: { 'Content-Type': 'application/x-www-form-urlencoded' }, body: new URLSearchParams({ code, client_id: env.GOOGLE_CLIENT_ID, client_secret: env.GOOGLE_CLIENT_SECRET, redirect_uri: env.GOOGLE_REDIRECT_URI, grant_type: 'authorization_code' }) });
    const tokens = await tokenResponse.json();
    if (!tokenResponse.ok || !tokens.access_token) return new Response('Google sign-in could not be completed. Return to Brick Rush and try again.', { status: 401 });
    const profileResponse = await fetch('https://openidconnect.googleapis.com/v1/userinfo', { headers: { Authorization: `Bearer ${tokens.access_token}` } });
    const profile = await profileResponse.json();
    if (!profileResponse.ok || !profile.sub || profile.email_verified !== true) return new Response('A verified Google account is required.', { status: 401 });
    const now = Math.floor(Date.now() / 1000);
    const accountToken = await signJwt({ iss: 'brick-rush', aud: 'brick-rush-game', sub: String(profile.sub), email: profile.email || '', name: profile.name || '', iat: now, exp: now + 60 * 60 * 24 * 30 }, env.JWT_SECRET);
    const result = await env.AUTH_SESSIONS.get(env.AUTH_SESSIONS.idFromName(sessionId)).fetch('https://auth.local/complete', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ accountToken, name: profile.name || 'PILOTO' }) });
    if (!result.ok) return new Response('This sign-in request expired. Return to Brick Rush and try again.', { status: 410 });
    return new Response('<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width"><title>Brick Rush sign-in</title><body style="font:18px system-ui;background:#0b1724;color:#f5f8fb;display:grid;place-items:center;min-height:90vh"><main><h1>Signed in</h1><p>You can return to Brick Rush now.</p></main></body></html>', { headers: { 'Content-Type': 'text/html; charset=utf-8', 'Cache-Control': 'no-store', 'X-Content-Type-Options': 'nosniff' } });
  }
  if (request.method === 'POST' && url.pathname === '/auth/google/poll') {
    let data;
    try { data = await request.json(); } catch { return json({ error: 'INVALID_REQUEST' }, 400); }
    if (typeof data.session_id !== 'string' || typeof data.poll_secret !== 'string') return json({ error: 'INVALID_REQUEST' }, 400);
    return env.AUTH_SESSIONS.get(env.AUTH_SESSIONS.idFromName(data.session_id)).fetch('https://auth.local/poll', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ pollSecret: data.poll_secret }) });
  }
  return null;
}

export class AuthSession {
  constructor(ctx, env) { this.ctx = ctx; this.env = env; }
  async fetch(request) {
    const path = new URL(request.url).pathname;
    if (path === '/create' && request.method === 'POST') {
      const data = await request.json();
      await this.ctx.storage.put({ pollHash: await this.hash(data.pollSecret), createdAt: Date.now(), consumed: false });
      await this.ctx.storage.setAlarm(Date.now() + 10 * 60 * 1000);
      return new Response(null, { status: 204 });
    }
    const state = Object.fromEntries(await this.ctx.storage.get(['pollHash', 'createdAt', 'consumed', 'accountToken', 'name']));
    if (!state.pollHash || Date.now() - state.createdAt > 10 * 60 * 1000) return json({ error: 'SESSION_EXPIRED' }, 410);
    if (path === '/complete' && request.method === 'POST') {
      const data = await request.json();
      if (state.consumed || state.accountToken || typeof data.accountToken !== 'string') return new Response('Expired', { status: 410 });
      await this.ctx.storage.put({ accountToken: data.accountToken, name: String(data.name || 'PILOTO').slice(0, 24) });
      return new Response(null, { status: 204 });
    }
    if (path === '/poll' && request.method === 'POST') {
      const data = await request.json();
      if (!data.pollSecret || await this.hash(data.pollSecret) !== state.pollHash) return json({ error: 'INVALID_SESSION' }, 403);
      if (!state.accountToken) return json({ status: 'pending' });
      await this.ctx.storage.put('consumed', true);
      return json({ status: 'complete', account_token: state.accountToken, name: state.name });
    }
    return new Response('Not found', { status: 404 });
  }
  async hash(value) { const digest = await crypto.subtle.digest('SHA-256', encoder.encode(value)); return Array.from(new Uint8Array(digest), x => x.toString(16).padStart(2, '0')).join(''); }
  async alarm() { await this.ctx.storage.deleteAll(); }
}
