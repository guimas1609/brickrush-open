// Tournament state is kept by the room, never by an individual client.
export const POINTS = Object.freeze([25, 18, 15, 12, 10, 8, 6, 4, 2, 1]);
const MAPS = new Set(['rio', 'egypt', 'saturn', 'interlagos', 'rio_reverse', 'egypt_reverse', 'saturn_reverse', 'interlagos_reverse']);

export class Tournament {
  constructor(tracks) {
    if (!Array.isArray(tracks) || ![5, 10].includes(tracks.length) || tracks.some(track => {
      const map = typeof track === 'string' ? track : track?.map;
      const weather = typeof track === 'string' ? 'sun' : track?.weather;
      const baseMap = typeof map === 'string' ? map.replace(/_reverse$/, '') : '';
      const climates = { rio: ['sun', 'rain', 'night'], egypt: ['sun', 'night'], saturn: ['sun'], interlagos: ['sun'] };
      return !MAPS.has(map) || !climates[baseMap]?.includes(weather);
    })) {
      throw new Error('TORNEIO_INVALIDO');
    }
    this.tracks = tracks.map(track => typeof track === 'string' ? { map: track, weather: 'sun' } : { map: track.map, weather: track.weather });
    this.round = 0;
    this.standings = new Map();
  }

  recordRace(results) {
    if (this.round >= this.tracks.length) throw new Error('TORNEIO_ENCERRADO');
    if (!Array.isArray(results) || results.some((r, i) => !r || typeof r.id !== 'string' || !r.id || typeof r.name !== 'string' || r.position !== i + 1) || new Set(results.map(r => r.id)).size !== results.length) {
      throw new Error('RESULTADO_INVALIDO');
    }
    for (const result of results) {
      const entry = this.standings.get(result.id) ?? { id: result.id, name: result.name, points: 0, finishes: [] };
      entry.name = result.name;
      entry.points += POINTS[result.position - 1] ?? 0;
      entry.finishes[result.position - 1] = (entry.finishes[result.position - 1] ?? 0) + 1;
      this.standings.set(result.id, entry);
    }
    this.round++;
  }

  snapshot() {
    const compare = (a, b) => {
      if (a.points !== b.points) return b.points - a.points;
      for (let i = 0; i < Math.max(a.finishes.length, b.finishes.length); i++) {
        const delta = (b.finishes[i] ?? 0) - (a.finishes[i] ?? 0);
        if (delta) return delta;
      }
      return 0;
    };
    const sorted = [...this.standings.values()].sort(compare);
    let rank = 0;
    const standings = sorted.map((entry, i) => {
      if (i === 0 || compare(sorted[i - 1], entry) !== 0) rank = i + 1;
      return { ...entry, finishes: Array.from(entry.finishes, count => count ?? 0), rank };
    });
    return { tracks: this.tracks.map(track => ({ ...track })), completed: this.round, complete: this.round === this.tracks.length, next_map: this.tracks[this.round]?.map ?? null, next_weather: this.tracks[this.round]?.weather ?? null, standings };
  }
}
