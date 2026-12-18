import assert from 'node:assert/strict';
import { RoomState } from '../tools/online/room_state.mjs';

const room = new RoomState();
const tokenA = 'a'.repeat(64), tokenB = 'b'.repeat(64), tokenC = 'c'.repeat(64);
const settings = new RoomState();
settings.join('host', 'Host', 6, tokenA); settings.join('old', 'Old', 4, tokenB);
assert.equal(settings.setExplosion('old', false).error, 'ACAO_INVALIDA');
assert.ok(settings.setExplosion('host', false).ok);
settings.setReady('host', true); settings.setReady('old', true);
assert.equal(settings.start('host').error, 'ATUALIZE_TODOS_OS_JOGADORES');
settings.leave('old'); settings.join('new', 'Old', 6, tokenB); settings.setReady('new', true);
assert.ok(settings.start('host').ok);
assert.equal(settings.snapshot().explosion, false);
assert.ok(room.join('a1', 'Ana', 6, tokenA).ok);
assert.ok(room.join('b1', 'Bia', 6, tokenB).ok);
const stages = [
  { map: 'rio', weather: 'rain' },
  { map: 'egypt_reverse', weather: 'night' },
  { map: 'rio_reverse', weather: 'night' },
  { map: 'saturn', weather: 'sun' },
  { map: 'interlagos', weather: 'sun' },
];
assert.ok(room.setTournament('a1', stages).ok);
assert.equal(room.setTournament('a1', [{ map: 'egypt', weather: 'rain' }, ...stages.slice(1)]).error, 'TORNEIO_INVALIDO');
assert.equal(room.setMap('a1', 'saturn').error, 'PISTA_DO_TORNEIO');
assert.equal(JSON.stringify(room.snapshot()).includes(tokenA), false);
for (let round = 0; round < 5; round++) {
  const guest = round ? 'b2' : 'b1';
  assert.ok(room.setReady('a1', true).ok);
  assert.ok(room.setReady(guest, true).ok);
  assert.ok(room.start('a1', 'rio').ok);
  assert.equal(room.map, stages[round].map);
  assert.equal(room.weather, stages[round].weather);
  assert.ok(room.finish('a1').ok);
  assert.equal(room.returnToLobby('a1').error, 'AGUARDE_CORRIDA');
  if (round === 0) room.leave('b1');
  else assert.ok(room.finish(guest).ok);
  assert.ok(room.returnToLobby('a1').ok);
  if (round === 0) {
    assert.equal(room.join('c1', 'Intruso', 4, tokenC).error, 'TORNEIO_EM_ANDAMENTO');
    assert.ok(room.join('b2', 'Bia', 6, tokenB).ok);
  }
}
const standings = room.snapshot().tournament;
assert.equal(standings.complete, true);
assert.deepEqual(standings.standings.map(p => [p.name, p.points]), [['Ana', 125], ['Bia', 72]]);
assert.equal(room.start('a1', 'rio').error, 'TORNEIO_ENCERRADO');
assert.ok(room.setTournament('a1', null).ok);
const ten = new RoomState();
ten.join('a', 'Ana', 6, tokenA); ten.join('b', 'Bia', 6, tokenB);
assert.ok(ten.setTournament('a', Array(10).fill('rio')).ok);
for (let i = 0; i < 10; i++) {
  ten.setReady('a', true); ten.setReady('b', true); assert.ok(ten.start('a').ok);
  ten.finish('a'); ten.finish('b'); assert.ok(ten.returnToLobby('a').ok);
}
assert.equal(ten.snapshot().tournament.standings[0].points, 250);
console.log('ONLINE_TOURNAMENT_ROOM_OK');
