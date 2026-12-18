// Room rules are independent of the network adapter so they can be tested
// without deploying an account or starting paid infrastructure.
export const MAX_PLAYERS = 15;
export const MAX_RACERS = 15;
import { Tournament } from './tournament.mjs';

export class RoomState {
  constructor() {
    this.players = new Map();
    this.owner = null;
    this.phase = 'lobby';
    this.results = [];
    this.map = 'rio';
    this.weather = 'sun';
    this.bots = 0;
    this.explosion = true;
    this.ghost = true;
    this.unfair = false;
    this.synchronizedContacts = false;
    this.hostPhysics = false;
    this.tournament = null;
    this.identities = new Map();
    this.raceEntrants = new Set();
    this.ranked = false;
  }

  join(id, rawName, protocol = 1, token = '') {
    const name = typeof rawName === 'string' ? rawName.trim().replace(/\s+/g, ' ') : '';
    if (!name || [...name].length > 20 || /[\x00-\x1f\x7f]/.test(name)) return { error: 'APELIDO_INVALIDO' };
    if (this.ranked && (typeof token !== 'string' || !/^[a-f0-9]{64}$/.test(token))) return { error: 'LOGIN_OBRIGATORIO' };
    if (this.ranked && this.players.size >= 2) return { error: 'SALA_CHEIA' };
    if (this.phase !== 'lobby') return { error: 'CORRIDA_EM_ANDAMENTO' };
    if (this.players.has(id)) return { error: 'JA_ENTROU' };
    if (protocol < 10 && (this.map.replace(/_reverse$/, '') === 'interlagos' || this.tournament?.tracks.some(track => track.map.replace(/_reverse$/, '') === 'interlagos'))) return { error: 'ATUALIZE_TODOS_OS_JOGADORES' };
    if (this.players.size >= MAX_PLAYERS || this.players.size + this.bots >= MAX_RACERS) return { error: 'SALA_CHEIA' };
    if (protocol >= 4 && (typeof token !== 'string' || !/^[a-f0-9]{64}$/.test(token))) return { error: 'IDENTIDADE_INVALIDA' };
    if (token && [...this.players.values()].some(player => player.token === token)) return { error: 'JOGADOR_CONECTADO' };
    if (this.tournament && this.tournament.round > 0 && this.tournament.round < this.tournament.tracks.length && !this.identities.has(token)) return { error: 'TORNEIO_EM_ANDAMENTO' };
    if (!this.owner) this.owner = id;
    let participant = token && this.identities.get(token);
    if (!participant) {
      participant = `driver-${id}`;
      if (token) this.identities.set(token, participant);
    }
    const occupied = new Set([...this.players.values()].map(player => player.slot));
    let slot = 0; while (occupied.has(slot)) slot++;
    this.players.set(id, { id, name, slot, ready: false, loaded: false, authenticated: this.ranked && Boolean(token), protocol: [2, 3, 4, 5, 6, 7, 8, 9, 10].includes(protocol) ? protocol : 1, token, participant });
    return { ok: true };
  }

  setTournament(id, tracks) {
    if (id !== this.owner || this.phase !== 'lobby' || (this.tournament && this.tournament.round > 0 && this.tournament.round < this.tournament.tracks.length)) return { error: 'ACAO_INVALIDA' };
    if (this.ranked) return { error: 'CONFIGURACAO_FIXA' };
    if (tracks === null) { this.tournament = null; return { ok: true }; }
    if (tracks.some(track => (typeof track === 'string' ? track : track?.map)?.replace(/_reverse$/, '') === 'interlagos') && [...this.players.values()].some(player => player.protocol < 10)) return { error: 'ATUALIZE_TODOS_OS_JOGADORES' };
    try { this.tournament = new Tournament(tracks); }
    catch { return { error: 'TORNEIO_INVALIDO' }; }
    this.map = this.tournament.tracks[0].map; this.weather = this.tournament.tracks[0].weather;
    for (const player of this.players.values()) player.ready = false;
    return { ok: true };
  }

  setReady(id, ready) {
    if (this.phase !== 'lobby' || !this.players.has(id) || typeof ready !== 'boolean') return { error: 'ACAO_INVALIDA' };
    this.players.get(id).ready = ready;
    return { ok: true };
  }

  setLoaded(id, loaded) {
    if (!this.players.has(id) || typeof loaded !== 'boolean') return { error: 'ACAO_INVALIDA' };
    this.players.get(id).loaded = loaded;
    return { ok: true };
  }

  setAppearance(id, appearance) {
    if (this.phase !== 'lobby' || !this.players.has(id) || !appearance || typeof appearance !== 'object') return { error: 'ACAO_INVALIDA' };
    const fields = ['primary', 'accent', 'suit', 'helmet', 'tire', 'gradient_end'];
    if (fields.some(key => typeof appearance[key] !== 'string' || !/^[0-9a-fA-F]{6}$/.test(appearance[key]))) return { error: 'APARENCIA_INVALIDA' };
    const icon = appearance.icon ?? '';
    if (typeof icon !== 'string' || icon.length > 90000 || (icon && !/^[A-Za-z0-9+/]*={0,2}$/.test(icon))) return { error: 'APARENCIA_INVALIDA' };
    if (icon) {
      try {
        const bytes = atob(icon);
        const read32 = offset => ((bytes.charCodeAt(offset) * 16777216) + (bytes.charCodeAt(offset+1) << 16) + (bytes.charCodeAt(offset+2) << 8) + bytes.charCodeAt(offset+3));
        if (bytes.slice(0, 8) !== '\x89PNG\r\n\x1a\n' || bytes.slice(12, 16) !== 'IHDR' || read32(16) < 1 || read32(16) > 128 || read32(20) < 1 || read32(20) > 128) return { error: 'APARENCIA_INVALIDA' };
      } catch { return { error: 'APARENCIA_INVALIDA' }; }
    }
    const roof = Number.isInteger(appearance.roof) && appearance.roof >= 0 && appearance.roof <= 3 ? appearance.roof : 0;
    const car = Number.isInteger(appearance.car) && appearance.car >= 0 && appearance.car < 6 ? appearance.car : 3;
    this.players.get(id).appearance = { ...Object.fromEntries(fields.map(key => [key, appearance[key]])), icon, roof, car, fire: appearance.fire === true };
    return { ok: true };
  }

  setMap(id, map) {
    if (id !== this.owner || this.phase !== 'lobby') return { error: 'ACAO_INVALIDA' };
    if (this.ranked) return { error: 'CONFIGURACAO_FIXA' };
    if (this.tournament) return { error: 'PISTA_DO_TORNEIO' };
    if (!['rio', 'egypt', 'saturn', 'interlagos', 'rio_reverse', 'egypt_reverse', 'saturn_reverse', 'interlagos_reverse'].includes(map)) return { error: 'PISTA_INVALIDA' };
    if (map.replace(/_reverse$/, '') === 'interlagos' && [...this.players.values()].some(player => player.protocol < 10)) return { error: 'ATUALIZE_TODOS_OS_JOGADORES' };
    this.map = map;
    this.weather = 'sun';
    return { ok: true };
  }

  setOptions(id, weather, bots) {
    if (id !== this.owner || this.phase !== 'lobby') return { error: 'ACAO_INVALIDA' };
    if (this.ranked) return { error: 'CONFIGURACAO_FIXA' };
    const climates = { rio: ['sun', 'rain', 'night'], egypt: ['sun', 'night'], saturn: ['sun'], interlagos: ['sun'] };
    const baseMap = this.map.replace(/_reverse$/, '');
    if (!climates[baseMap].includes(weather) || !Number.isInteger(bots) || bots < 0 || bots > 6 || bots + this.players.size > MAX_RACERS) return { error: 'OPCOES_INVALIDAS' };
    this.weather = weather; this.bots = bots;
    return { ok: true };
  }

  setGhost(id, enabled) {
    if (id !== this.owner || this.phase !== 'lobby' || typeof enabled !== 'boolean') return { error: 'ACAO_INVALIDA' };
    if (this.ranked && enabled) return { error: 'CONFIGURACAO_FIXA' };
    this.ghost = enabled;
    for (const player of this.players.values()) player.ready = false;
    return { ok: true };
  }

  setUnfair(id, enabled) {
    if (id !== this.owner || this.phase !== 'lobby' || typeof enabled !== 'boolean') return { error: 'ACAO_INVALIDA' };
    if (this.ranked && enabled) return { error: 'CONFIGURACAO_FIXA' };
    if (enabled && [...this.players.values()].some(player => player.protocol < 7)) return { error: 'ATUALIZE_TODOS_OS_JOGADORES' };
    this.unfair = enabled;
    for (const player of this.players.values()) player.ready = false;
    return { ok: true };
  }

  setExplosion(id, enabled) {
    if (id !== this.owner || this.phase !== 'lobby' || typeof enabled !== 'boolean') return { error: 'ACAO_INVALIDA' };
    if (this.ranked) return { error: 'CONFIGURACAO_FIXA' };
    this.explosion = enabled;
    for (const player of this.players.values()) player.ready = false;
    return { ok: true };
  }

  start(id, map = 'rio') {
    if (this.owner !== id || this.phase !== 'lobby') return { error: 'ACAO_INVALIDA' };
    if (this.ranked && (this.players.size !== 2 || this.bots !== 0 || this.map !== 'rio' || map !== 'rio' || this.weather !== 'sun' || this.ghost || this.unfair || this.tournament)) return { error: 'CORRIDA_RANQUEADA_INVALIDA' };
    if ([...this.players.values()].some(player => player.protocol < 6)) return { error: 'ATUALIZE_TODOS_OS_JOGADORES' };
    if (this.unfair && [...this.players.values()].some(player => player.protocol < 7)) return { error: 'ATUALIZE_TODOS_OS_JOGADORES' };
    if (this.tournament) {
      if (this.tournament.round >= this.tournament.tracks.length) return { error: 'TORNEIO_ENCERRADO' };
      if ([...this.players.values()].some(player => player.protocol < 4)) return { error: 'ATUALIZE_TODOS_OS_JOGADORES' };
      const stage = this.tournament.tracks[this.tournament.round];
      map = stage.map;
      this.weather = stage.weather;
    }
    if (!['rio', 'egypt', 'saturn', 'interlagos', 'rio_reverse', 'egypt_reverse', 'saturn_reverse', 'interlagos_reverse'].includes(map)) return { error: 'PISTA_INVALIDA' };
    if (map.replace(/_reverse$/, '') === 'interlagos' && [...this.players.values()].some(player => player.protocol < 10)) return { error: 'ATUALIZE_TODOS_OS_JOGADORES' };
    if (map.endsWith('_reverse') && [...this.players.values()].some(player => player.protocol < 4)) return { error: 'ATUALIZE_TODOS_OS_JOGADORES' };
    if (map !== 'rio' && [...this.players.values()].some(player => player.protocol < 2)) return { error: 'ATUALIZE_TODOS_OS_JOGADORES' };
    if ((this.bots > 0 || this.weather !== 'sun') && [...this.players.values()].some(player => player.protocol < 3)) return { error: 'ATUALIZE_TODOS_OS_JOGADORES' };
    if (this.players.size + this.bots < 2 || this.players.size + this.bots > MAX_RACERS || [...this.players.values()].some(player => !player.ready)) return { error: 'AGUARDE_JOGADORES' };
    if (this.ranked && [...this.players.values()].some(player => !player.token)) return { error: 'LOGIN_OBRIGATORIO' };
    this.phase = 'racing';
    for (const player of this.players.values()) player.loaded = false;
    this.synchronizedContacts = !this.ghost && [...this.players.values()].every(player => player.protocol >= 8);
    this.hostPhysics = this.synchronizedContacts && [...this.players.values()].every(player => player.protocol >= 9);
    this.map = map;
    this.results = [];
    this.raceEntrants = new Set([...this.players.keys(), ...Array.from({ length: this.bots }, (_, i) => `bot-${i}`)]);
    return { ok: true };
  }

  finish(id) {
    if (this.phase !== 'racing' || !this.players.has(id)) return { error: 'ACAO_INVALIDA' };
    if (this.results.some(result => result.id === id)) return { error: 'JA_FINALIZOU' };
    const player = this.players.get(id);
    this.results.push({ id, participant: player.participant, name: player.name, position: this.results.length + 1 });
    return { ok: true };
  }

  finishBot(id, bot) {
    if (this.phase !== 'racing' || id !== this.owner || !Number.isInteger(bot) || bot < 0 || bot >= this.bots) return { error: 'ACAO_INVALIDA' };
    const botId = `bot-${bot}`;
    if (this.results.some(result => result.id === botId)) return { error: 'JA_FINALIZOU' };
    this.results.push({ id: botId, name: `BOT ${bot + 1}`, position: this.results.length + 1 });
    return { ok: true };
  }

  returnToLobby(id) {
    if (this.owner !== id || this.phase !== 'racing') return { error: 'ACAO_INVALIDA' };
    if (this.tournament) {
      if (!this.canAdvance()) return { error: 'AGUARDE_CORRIDA' };
      this.tournament.recordRace(this.results.map(result => ({ id: result.participant ?? result.id, name: result.name, position: result.position })));
      if (this.tournament.round < this.tournament.tracks.length) {
        const stage = this.tournament.tracks[this.tournament.round];
        this.map = stage.map; this.weather = stage.weather;
      }
    }
    this.phase = 'lobby';
    this.results = [];
    for (const player of this.players.values()) player.ready = false;
    return { ok: true };
  }

  leave(id) {
    const lostRaceHost = !this.ranked && this.owner === id && this.phase === 'racing' && (this.bots > 0 || this.unfair || this.synchronizedContacts);
    this.players.delete(id);
    this.raceEntrants.delete(id);
    if (this.owner === id) this.owner = this.players.keys().next().value ?? null;
    if (lostRaceHost) {
      this.phase = 'lobby'; this.results = [];
      for (const player of this.players.values()) player.ready = false;
    }
    if (!this.players.size) this.phase = 'lobby';
  }

  snapshot() {
    return { phase: this.phase, owner: this.owner, map: this.map, weather: this.weather, bots: this.bots, explosion: this.explosion, ghost: this.ghost, unfair: this.unfair, ranked: this.ranked, capacity: MAX_PLAYERS, players: [...this.players.values()].map(({ token, participant, ...p }) => ({ ...p })), results: this.results.map(({ participant, ...r }) => ({ ...r })), tournament: this.tournament?.snapshot() ?? null, can_advance: this.canAdvance() };
  }


  canAdvance() { return [...this.raceEntrants].every(id => this.results.some(result => result.id === id)); }
}
