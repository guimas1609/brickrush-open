import { DurableObject } from 'cloudflare:workers';
import { RoomState, MAX_PLAYERS } from './room_state.mjs';
import { validatePose, validateCollision, validateRaceInput, validateRaceState } from './race_protocol.mjs';
import { handleGoogleAuth, AuthSession } from './google_auth.mjs';
import { persistOfficialResult, readLeaderboard, readTrackRecord } from '../web/cloudflare/ranking_store.mjs';

function decodeJwtPart(value) {
  const normalized = value.replace(/-/g, '+').replace(/_/g, '/');
  return JSON.parse(atob(normalized.padEnd(Math.ceil(normalized.length / 4) * 4, '=')));
}
async function verifiedAccount(token, secret) {
  if (typeof token !== 'string' || !secret) return null;
  const parts = token.split('.');
  if (parts.length !== 3) return null;
  try {
    const header = decodeJwtPart(parts[0]);
    const claims = decodeJwtPart(parts[1]);
    if (header.alg !== 'HS256' || claims.iss !== 'brick-rush' || claims.aud !== 'brick-rush-game' || typeof claims.sub !== 'string' || !claims.sub || !Number.isFinite(claims.exp) || claims.exp <= Date.now() / 1000) return null;
    const key = await crypto.subtle.importKey('raw', new TextEncoder().encode(secret), { name: 'HMAC', hash: 'SHA-256' }, false, ['verify']);
    const signature = Uint8Array.from(atob(parts[2].replace(/-/g, '+').replace(/_/g, '/').padEnd(Math.ceil(parts[2].length / 4) * 4, '=')), c => c.charCodeAt(0));
    if (!await crypto.subtle.verify('HMAC', key, signature, new TextEncoder().encode(`${parts[0]}.${parts[1]}`))) return null;
    const digest = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(claims.sub));
    return { identity: [...new Uint8Array(digest)].map(byte => byte.toString(16).padStart(2, '0')).join(''), sub: claims.sub, name: String(claims.name || '') };
  } catch { return null; }
}

// Normal rooms retain the experimental client relay. Ranked rooms require the
// separately authenticated headless Godot authority connected to the Durable Object.
export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (url.pathname.startsWith('/auth/google/')) return handleGoogleAuth(request, env);
    if (request.method === 'GET' && url.pathname === '/ranking') {
      if (!env.RANKINGS) return new Response('Ranking storage is not configured', { status: 503 });
      const week = url.searchParams.get('week') ?? 'current';
      if (!['current', 'previous'].includes(week)) return new Response('Invalid week', { status: 400 });
      return Response.json(await readLeaderboard(env, week), { headers: { 'Cache-Control': 'public, max-age=60' } });
    }
    if (request.method === 'GET' && url.pathname === '/record') {
      if (!env.RANKINGS) return new Response('Ranking storage is not configured', { status: 503 });
      const track = url.searchParams.get('track') ?? 'rio';
      if (track !== 'rio') return new Response('Unsupported track', { status: 400 });
      return Response.json(await readTrackRecord(env, track), { headers: { 'Cache-Control': 'no-store' } });
    }
    if (request.method === 'GET' && url.pathname === '/') {
      return new Response(`<!doctype html><html lang="pt-BR"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Brick Rush | sala online</title><style>body{margin:0;min-height:100vh;display:grid;place-items:center;background:radial-gradient(circle at top,#244d6c,#091422 70%);color:#f5f8fb;font:17px system-ui,sans-serif}main{max-width:600px;margin:24px;padding:32px;border-radius:20px;background:#0b1724;border-top:5px solid #ffc642;box-shadow:0 16px 60px #0007}h1{color:#ff5346;font-size:2.5rem;margin:0 0 12px}strong{color:#ffd05a}p{line-height:1.55}.status{color:#82e8b2}</style></head><body><main><h1>BRICK RUSH</h1><p class="status">● Serviço de salas experimental funcionando</p><p>Este endereço conecta as salas privadas do Brick Rush. Para criar ou entrar em uma sala, abra o jogo no computador e escolha <strong>Jogar Online</strong>.</p><p>As salas aceitam até 15 jogadores. A corrida online está em teste experimental.</p></main></body></html>`, {
        status: 200,
        headers: { 'Content-Type': 'text/html; charset=utf-8', 'Cache-Control': 'no-store', 'X-Content-Type-Options': 'nosniff' }
      });
    }
    if (request.method === 'POST' && url.pathname === '/rooms') {
      const ranked = url.searchParams.get('ranked') === '1';
      if (ranked && env.ENABLE_RANKED !== 'true') return new Response('Ranked races are disabled', { status: 503 });
      const map = url.searchParams.get('map') ?? 'rio';
      const weather = url.searchParams.get('weather') ?? 'sun';
      const bots = Number(url.searchParams.get('bots') ?? 0);
      const ghost = url.searchParams.get('ghost') ?? 'true';
      const unfair = url.searchParams.get('unfair') ?? 'false';
      const explosion = url.searchParams.get('explosion') ?? 'true';
      const climates = { rio: ['sun', 'rain', 'night'], egypt: ['sun', 'night'], saturn: ['sun'], interlagos: ['sun'] };
      const baseMap = map.replace(/_reverse$/, '');
      if (!ranked && (!['rio','egypt','saturn','interlagos','rio_reverse','egypt_reverse','saturn_reverse','interlagos_reverse'].includes(map) || !climates[baseMap]?.includes(weather) || !Number.isInteger(bots) || bots < 0 || bots > 6 || !['true','false'].includes(ghost) || !['true','false'].includes(unfair) || !['true','false'].includes(explosion))) return new Response('Invalid room configuration', { status: 400 });
      for (let attempt = 0; attempt < 32; attempt++) {
        let value;
        do { value = crypto.getRandomValues(new Uint32Array(1))[0]; } while (value >= 4294960000);
        const code = String(value % 10000).padStart(4, '0');
        const id = env.ROOMS.idFromName(code);
        const grid = !ranked && url.searchParams.get('grid') === '1';
        const config = new URLSearchParams({ ranked: ranked ? '1' : '0', grid: grid ? '1' : '0', map, weather, bots: String(bots), ghost, unfair, explosion });
        const result = await env.ROOMS.get(id).fetch(`https://room.local/create?${config}`, { method: 'POST' });
        if (result.ok) return Response.json({ code, ranked }, { status: 201, headers: { 'Cache-Control': 'no-store' } });
        if (result.status !== 409) break;
      }
      return new Response('Unable to create room', { status: 503 });
    }
    const match = /^\/rooms\/([0-9]{4})(?:\/authority)?$/.exec(url.pathname);
    if (match && request.headers.get('Upgrade')?.toLowerCase() === 'websocket') {
      return env.ROOMS.get(env.ROOMS.idFromName(match[1])).fetch(request);
    }
    return new Response('Not found', { status: 404 });
  }
};

export class Room extends DurableObject {
  constructor(ctx, env) {
    super(ctx, env);
    this.room = new RoomState();
    this.gridRoom = false;
    this.clients = new Map();
    this.sequences = new Map();
    this.lastPoseTime = new Map();
    this.raceId = null;
    this.loaded = new Set();
    this.startScheduled = false;
    this.powerTimes = new Map();
    this.revTimes = new Map();
    this.collisionSequence = 0;
    this.inputSequences = new Map();
    this.stateSequence = 0;
    this.raceStartsAt = Infinity;
    this.authorityId = null;
    this.authorityReady = false;
    this.authorityLoaded = false;
    this.accountSubs = new Map();
    this.rankedRoster = new Map();
    this.abandoned = new Set();
  }

  async fetch(request) {
    const path = new URL(request.url).pathname;
    if (path === '/create' && request.method === 'POST') {
      this.room.ranked = new URL(request.url).searchParams.get('ranked') === '1';
      this.gridRoom = !this.room.ranked && new URL(request.url).searchParams.get('grid') === '1';
      await this.ctx.storage.put('gridRoom', this.gridRoom);
      if (this.room.ranked) { this.room.map = 'rio'; this.room.weather = 'sun'; this.room.bots = 0; this.room.ghost = false; this.room.unfair = false; }
      else {
        const config = new URL(request.url).searchParams;
        this.room.map = config.get('map') ?? 'rio'; this.room.weather = config.get('weather') ?? 'sun'; this.room.bots = Number(config.get('bots') ?? 0);
        this.room.ghost = config.get('ghost') !== 'false'; this.room.unfair = config.get('unfair') === 'true'; this.room.explosion = config.get('explosion') !== 'false';
      }
      const expires = Date.now() + 2 * 60 * 60 * 1000;
      const created = await this.ctx.storage.transaction(async txn => {
        if (await txn.get('created')) return false;
        await txn.put('created', true); await txn.put('expires', expires);
        return true;
      });
      if (!created) return new Response('Exists', { status: 409 });
      await this.ctx.storage.setAlarm(expires);
      return new Response(null, { status: 204 });
    }
    if (!(await this.ctx.storage.get('created')) || (await this.ctx.storage.get('expires')) <= Date.now()) return new Response('Room not found', { status: 404 });
    this.gridRoom = Boolean(await this.ctx.storage.get('gridRoom'));
    if (request.headers.get('Upgrade')?.toLowerCase() !== 'websocket') return new Response('WebSocket required', { status: 426 });
    const isAuthority = path.endsWith('/authority');
    if (isAuthority && (!this.room.ranked || !this.env.OFFICIAL_SERVICE_TOKEN || request.headers.get('Authorization') !== `Bearer ${this.env.OFFICIAL_SERVICE_TOKEN}`)) return new Response('Unauthorized', { status: 401 });
    if (isAuthority && this.authorityId && this.clients.has(this.authorityId)) return new Response('Authority already connected', { status: 409 });
    if (!isAuthority && this.clients.size >= MAX_PLAYERS) return new Response('Room full', { status: 409 });
    const pair = new WebSocketPair();
    const socket = pair[1];
    socket.accept();
    const id = crypto.randomUUID();
    this.clients.set(id, socket);
    if (isAuthority) this.authorityId = id;
    socket.addEventListener('message', event => this.message(id, event.data));
    socket.addEventListener('close', () => this.disconnect(id));
    socket.addEventListener('error', () => this.disconnect(id));
    socket.send(JSON.stringify(isAuthority ? { type: 'authority_connected', room: this.room.snapshot(), race_id: this.raceId } : { type: 'connected', id, server_time: Date.now(), contact_clock: true, race_available: this.env.ENABLE_RACE === 'true' }));
    if (isAuthority) this.broadcast();
    return new Response(null, { status: 101, webSocket: pair[0] });
  }

  async message(id, data) {
    if (typeof data !== 'string' || data.length > 100000) return this.error(id, 'MENSAGEM_INVALIDA');
    let msg;
    try { msg = JSON.parse(data); } catch { return this.error(id, 'MENSAGEM_INVALIDA'); }
    if (!msg || typeof msg !== 'object' || Array.isArray(msg)) return this.error(id, 'MENSAGEM_INVALIDA');
    if (id === this.authorityId) return this.authorityMessage(id, msg);
    let result;
    switch (msg.type) {
      case 'clock':
        if (typeof msg.sent_at === 'number' && Number.isFinite(msg.sent_at)) this.clients.get(id)?.send(JSON.stringify({ type: 'clock', sent_at: msg.sent_at, server_time: Date.now() }));
        return;
      case 'join': {
        const account = await verifiedAccount(msg.account_token, this.env.JWT_SECRET);
        if (Boolean(msg.ranked) !== Boolean(this.room.ranked)) return this.error(id, 'TIPO_DE_SALA_INVALIDO');
        if (this.room.ranked && !account) return this.error(id, 'LOGIN_OBRIGATORIO');
        const accountName = account && account.name.trim() && [...account.name].length <= 20 ? account.name : msg.name;
        result = this.room.join(id, accountName, msg.protocol, account?.identity || msg.token);
        if (result.ok && account) this.accountSubs.set(id, account.sub);
        break;
      }
      case 'ready': result = this.room.setReady(id, msg.ready); break;
      case 'grid_loaded':
        if (!this.gridRoom || this.room.phase !== 'lobby') return this.error(id, 'ACAO_INVALIDA');
        result = this.room.setLoaded(id, true);
        if (result.ok) result = this.room.setReady(id, true);
        break;
      case 'rev': {
        if (!this.gridRoom || this.room.phase !== 'lobby' || !this.room.players.has(id) || !Number.isFinite(msg.value) || msg.value < 0 || msg.value > 1) return this.error(id, 'ACAO_INVALIDA');
        const now = Date.now();
        if (now - (this.revTimes.get(id) ?? 0) < 150) return;
        this.revTimes.set(id, now);
        this.broadcastEvent({ type: 'rev', id, value: msg.value }, id);
        return;
      }
      case 'appearance': result = this.room.setAppearance(id, msg.appearance); break;
      case 'map': if (this.gridRoom) return this.error(id, 'CONFIGURACAO_FIXA'); result = this.room.setMap(id, msg.map); break;
      case 'options': if (this.gridRoom) return this.error(id, 'CONFIGURACAO_FIXA'); result = this.room.setOptions(id, msg.weather, msg.bots); break;
      case 'explosion': if (this.gridRoom) return this.error(id, 'CONFIGURACAO_FIXA'); result = this.room.setExplosion(id, msg.enabled); break;
      case 'ghost': if (this.gridRoom) return this.error(id, 'CONFIGURACAO_FIXA'); result = this.room.setGhost(id, msg.enabled); break;
      case 'unfair': if (this.gridRoom) return this.error(id, 'CONFIGURACAO_FIXA'); result = this.room.setUnfair(id, msg.enabled); break;
      case 'tournament': if (this.gridRoom) return this.error(id, 'TORNEIO_EM_SALA_RAPIDA'); result = this.room.setTournament(id, msg.tracks); break;
      case 'start':
        if (this.env.ENABLE_RACE !== 'true') return this.error(id, 'CORRIDA_INDISPONIVEL');
        if (this.gridRoom && [...this.room.players.values()].some(player => !player.loaded)) return this.error(id, 'AGUARDE_CARREGAMENTO');
        if (this.room.ranked && (!this.authorityId || !this.clients.has(this.authorityId) || !this.authorityReady)) return this.error(id, 'SERVIDOR_RANQUEADO_INDISPONIVEL');
        result = this.room.start(id, msg.map ?? 'rio');
        if (result.ok) {
          this.raceId = crypto.randomUUID(); this.loaded.clear(); this.startScheduled = false; this.sequences.clear(); this.lastPoseTime.clear();
          this.powerTimes.clear();
          this.collisionSequence = 0;
          this.inputSequences.clear();
          this.stateSequence = 0;
          this.raceStartsAt = Infinity;
          this.authorityReady = !this.room.ranked;
          this.authorityLoaded = false;
          const players = this.room.snapshot().players;
          this.rankedRoster = new Map([...this.room.players.entries()].map(([playerId, player]) => [playerId, { sub: this.accountSubs.get(playerId), name: player.name }]));
          this.abandoned.clear();
          const compatible = players.every(player => player.protocol >= 6);
          this.startScheduled = false;
          const raceStart = { type: 'race_start', race_id: this.raceId, ranked: this.room.ranked, start_at: 0, map: this.room.map, weather: this.room.weather, bots: this.room.bots, explosion: this.room.explosion, ghost: this.room.ghost, synchronized_contacts: this.room.synchronizedContacts, host_physics: this.room.hostPhysics, unfair: this.room.unfair, owner: this.room.owner, laps: 3, players };
          this.broadcastEvent(raceStart);
          if (this.room.ranked) this.sendAuthority({ ...raceStart, players: players.map(player => ({ ...player, sub: this.accountSubs.get(player.id) })) });
        }
        break;
      case 'collision':
        if (id !== this.room.owner || !this.room.synchronizedContacts || this.room.hostPhysics ||
            this.room.phase !== 'racing' || msg.race_id !== this.raceId || Date.now() < this.raceStartsAt ||
            !validateCollision(msg, this.collisionSequence, this.room.raceEntrants)) return this.error(id, 'COLISAO_INVALIDA');
        this.collisionSequence = msg.seq;
        this.broadcastEvent({ type: 'collision', race_id: this.raceId, seq: msg.seq, cars: msg.cars, strength: msg.strength });
        return;
      case 'race_input':
        if (!this.hostRaceMessage(id, msg) || !validateRaceInput(msg, this.inputSequences.get(id) ?? 0)) return this.error(id, 'COMANDO_INVALIDO');
        this.inputSequences.set(id, msg.seq);
        const inputMessage = { type: msg.type, race_id: this.raceId, id, seq: msg.seq, controls: msg.controls, reset: msg.reset };
        if (this.room.ranked) this.sendAuthority(inputMessage); else this.clients.get(this.room.owner)?.send(JSON.stringify(inputMessage));
        return;
      case 'race_state':
        if (this.room.ranked || id !== this.room.owner || !this.hostRaceMessage(id, msg) || !validateRaceState(msg, this.stateSequence, this.room.raceEntrants)) return this.error(id, 'ESTADO_INVALIDO');
        this.stateSequence = msg.seq;
        this.broadcastEvent({ type: msg.type, race_id: this.raceId, seq: msg.seq, cars: msg.cars }, id);
        return;
      case 'host_finish':
        if (this.room.ranked) return this.error(id, 'APURACAO_OFICIAL_OBRIGATORIA');
        if (id !== this.room.owner || !this.hostRaceMessage(id, msg)) return this.error(id, 'ACAO_INVALIDA');
        result = this.room.finish(msg.id);
        break;
      case 'power_input':
      case 'power_state': {
        if (!this.room.unfair || this.room.phase !== 'racing' || !this.room.players.has(id) || msg.race_id !== this.raceId) return this.error(id, 'ACAO_INVALIDA');
        const isState = msg.type === 'power_state';
        if (isState ? (id !== this.room.owner || data.length > 32000 || !Array.isArray(msg.cars) || !Array.isArray(msg.boxes) || !Array.isArray(msg.props)) : !['use', 'discard'].includes(msg.action)) return this.error(id, 'ACAO_INVALIDA');
        const now = Date.now();
        if (now - (this.powerTimes.get(id) ?? 0) < 45) return;
        this.powerTimes.set(id, now);
        if (isState) this.broadcastEvent({ type: msg.type, race_id: this.raceId, cars: msg.cars, boxes: msg.boxes, props: msg.props }, id);
        else this.clients.get(this.room.owner)?.send(JSON.stringify({ type: msg.type, race_id: this.raceId, id, action: msg.action }));
        return;
      }
      case 'loaded':
        if (this.room.phase !== 'racing' || msg.race_id !== this.raceId || !this.room.players.has(id)) return this.error(id, 'ACAO_INVALIDA');
        this.loaded.add(id);
        this.room.players.get(id).loaded = true;
        this.broadcast();
        if (this.room.ranked) this.sendAuthority({ type: 'pilot_loaded', id });
        this.scheduleStartWhenLoaded();
        return;
      case 'pose':
        if (this.room.hostPhysics) return;
        if (this.env.ENABLE_RACE !== 'true' || this.room.phase !== 'racing' || !this.room.players.has(id) || msg.race_id !== this.raceId) return this.error(id, 'ACAO_INVALIDA');
        if (!validatePose(msg, this.sequences.get(id) ?? -1)) return this.error(id, 'POSICAO_INVALIDA');
        if (Date.now() - (this.lastPoseTime.get(id) ?? 0) < 30) return;
        this.lastPoseTime.set(id, Date.now()); this.sequences.set(id, msg.seq);
        const receivedAt = Date.now();
        const sampledAt = Number.isFinite(msg.sample_time) && msg.sample_time >= receivedAt - 500 && msg.sample_time <= receivedAt + 30 ? msg.sample_time : receivedAt;
        this.broadcastEvent({ type: 'pose', race_id: this.raceId, id, seq: msg.seq, position: msg.position, rotation: msg.rotation, velocity: msg.velocity, reset_epoch: msg.reset_epoch, length_scale: Number.isFinite(msg.length_scale) ? Math.min(1.8, Math.max(0.6, msg.length_scale)) : 1, server_time: receivedAt, sample_time: sampledAt, epoch: this.raceId }, id);
        return;
      case 'finish':
        if (this.room.hostPhysics) return this.error(id, 'ACAO_INVALIDA');
        if (this.env.ENABLE_RACE !== 'true' || msg.race_id !== this.raceId) return this.error(id, 'ACAO_INVALIDA');
        result = this.room.finish(id);
        break;
      case 'bot_pose': {
        if (this.room.hostPhysics) return;
        if (this.room.phase !== 'racing' || id !== this.room.owner || msg.race_id !== this.raceId || !Number.isInteger(msg.bot) || msg.bot < 0 || msg.bot >= this.room.bots) return this.error(id, 'ACAO_INVALIDA');
        const key = `bot-${msg.bot}`;
        if (!validatePose(msg, this.sequences.get(key) ?? -1)) return this.error(id, 'POSICAO_INVALIDA');
        if (Date.now() - (this.lastPoseTime.get(key) ?? 0) < 30) return;
        this.lastPoseTime.set(key, Date.now()); this.sequences.set(key, msg.seq);
        this.broadcastEvent({ type: 'pose', race_id: this.raceId, id: key, seq: msg.seq, position: msg.position, rotation: msg.rotation, velocity: msg.velocity, reset_epoch: msg.reset_epoch, server_time: Date.now(), epoch: this.raceId }, id);
        return;
      }
      case 'bot_finish':
        if (msg.race_id !== this.raceId) return this.error(id, 'ACAO_INVALIDA');
        result = this.room.finishBot(id, msg.bot);
        break;
      case 'return':
        result = this.room.returnToLobby(id);
        if (result.ok) { this.raceId = null; this.sequences.clear(); this.lastPoseTime.clear(); }
        break;
      default: return this.error(id, 'ACAO_INVALIDA');
    }
    if (result.error) return this.error(id, result.error);
    this.broadcast();
  }

  error(id, code) { this.clients.get(id)?.send(JSON.stringify({ type: 'error', code })); }
  hostRaceMessage(id, msg) {
    return this.room.hostPhysics && this.room.phase === 'racing' && this.room.players.has(id) &&
      msg.race_id === this.raceId && Date.now() >= this.raceStartsAt;
  }
  sendAuthority(message) { if (this.authorityId) this.clients.get(this.authorityId)?.send(JSON.stringify(message)); }
  async authorityMessage(id, msg) {
    if (!this.clients.has(id) || id !== this.authorityId) return;
    if (msg.type === 'authority_ready') { this.authorityReady = true; this.broadcast(); return; }
    if (msg.type === 'authority_loaded') {
      if (this.room.phase !== 'racing' || msg.race_id !== this.raceId) return this.error(id, 'ACAO_INVALIDA');
      this.authorityLoaded = true;
      this.scheduleStartWhenLoaded();
      return;
    }
    if (msg.type === 'race_state') {
      if (!this.room.ranked || this.room.phase !== 'racing' || msg.race_id !== this.raceId || !validateRaceState(msg, this.stateSequence, this.room.raceEntrants)) return this.error(id, 'ESTADO_INVALIDO');
      this.stateSequence = msg.seq;
      this.broadcastEvent({ type: 'race_state', race_id: this.raceId, seq: msg.seq, cars: msg.cars });
      return;
    }
    if (msg.type === 'official_result') {
      if (!this.room.ranked || this.room.phase !== 'racing' || msg.race_id !== this.raceId || this.room.results.length) return this.error(id, 'ACAO_INVALIDA');
      const finishers = msg.finishers;
      const players = [...this.room.players.entries()];
      const expected = new Set([...this.rankedRoster.entries()].filter(([playerId]) => !this.abandoned.has(playerId)).map(([, entry]) => entry.sub));
      if (!expected.size || !Array.isArray(finishers) || finishers.length !== expected.size || finishers.some((driver) => !driver || !expected.has(driver.sub) || !Number.isSafeInteger(driver.position) || driver.position < 1 || driver.position > expected.size || !Number.isSafeInteger(driver.best_lap_ms) || driver.best_lap_ms < 1000 || driver.best_lap_ms > 3600000) || new Set(finishers.map(x => x.sub)).size !== expected.size || new Set(finishers.map(x => x.position)).size !== expected.size) return this.error(id, 'RESULTADO_INVALIDO');
      const nameMap = Object.fromEntries([...this.rankedRoster.values()].map(entry => [entry.sub, entry.name]));
      const payload = { started_at: this.raceStartsAt, finishers: finishers.map(({ sub, position, best_lap_ms }) => ({ sub, position, best_lap_ms })) };
      const failedRaceId = this.raceId;
      try {
        const stored = await persistOfficialResult(this.env, failedRaceId, payload, nameMap);
        if (!stored.accepted || stored.duplicate) throw new Error('Duplicate official result');
      }
      catch {
        this.room.phase = 'lobby'; this.room.results = []; this.raceId = null;
        this.loaded.clear(); this.authorityLoaded = false; this.startScheduled = false;
        this.broadcast(); this.broadcastEvent({ type: 'apuration_failed', race_id: failedRaceId });
        this.sendAuthority({ type: 'race_abort' });
        return;
      }
      this.room.results = finishers.slice().sort((a, b) => a.position - b.position).map(driver => {
        const [playerId, player] = [...this.rankedRoster.entries()].find(([, entry]) => entry.sub === driver.sub);
        return { id: playerId, participant: this.room.players.get(playerId)?.participant, name: player.name, position: driver.position, best_lap_ms: driver.best_lap_ms };
      });
      this.broadcast();
      return;
    }
    this.error(id, 'ACAO_INVALIDA');
  }
  scheduleStartWhenLoaded() {
    if (!this.startScheduled && this.room.phase === 'racing' && this.room.players.size + this.room.bots >= 2 && [...this.room.players.keys()].every(player => this.loaded.has(player)) && (!this.room.ranked || this.authorityLoaded)) {
      this.startScheduled = true;
      this.raceStartsAt = Date.now() + 5000;
      this.broadcastEvent({ type: 'race_go', race_id: this.raceId, start_at: this.raceStartsAt });
      if (this.room.ranked) this.sendAuthority({ type: 'race_go', race_id: this.raceId, start_at: this.raceStartsAt });
    }
  }
  broadcast() {
    const data = JSON.stringify({ type: 'room', ...this.room.snapshot(), grid_room: this.gridRoom, authority_online: Boolean(this.authorityReady && this.authorityId && this.clients.has(this.authorityId)) });
    for (const [id, socket] of this.clients) if (this.room.players.has(id)) socket.send(data);
    if (this.room.ranked) this.sendAuthority({ type: 'room', ...this.room.snapshot() });
  }
  broadcastEvent(value, except = null) {
    const data = JSON.stringify(value);
    for (const [id, socket] of this.clients) if (id !== except && this.room.players.has(id)) socket.send(data);
  }
  disconnect(id) {
    if (!this.clients.has(id)) return;
    this.clients.delete(id);
    if (id === this.authorityId) {
      this.authorityId = null; this.authorityReady = false; this.authorityLoaded = false;
      if (this.room.ranked && this.room.phase === 'racing') { this.room.phase = 'lobby'; this.room.results = []; this.raceId = null; }
      this.broadcast();
      return;
    }
    this.accountSubs.delete(id);
    const wasRankedRace = this.room.ranked && this.room.phase === 'racing';
    this.room.leave(id);
    if (wasRankedRace) {
      this.abandoned.add(id);
      this.sendAuthority({ type: 'pilot_abandoned', id });
      if (this.room.players.size === 0) {
        this.room.phase = 'lobby'; this.room.results = []; this.raceId = null;
        this.loaded.clear(); this.authorityLoaded = false; this.startScheduled = false;
        this.sendAuthority({ type: 'race_abort' });
      }
    }
    if (this.room.phase === 'lobby') this.raceId = null;
    this.broadcast();
    this.scheduleStartWhenLoaded();
  }

  async alarm() {
    for (const socket of this.clients.values()) socket.close(1000, 'Sala expirada');
    this.clients.clear();
    await this.ctx.storage.deleteAll();
  }
}

export { AuthSession };
