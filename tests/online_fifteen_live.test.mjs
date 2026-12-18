import assert from 'node:assert/strict';
import { randomBytes } from 'node:crypto';

const origin = process.env.BRICK_ROOM_URL;
if (!origin) throw new Error('BRICK_ROOM_URL required');
const response = await fetch(`${origin}/rooms`, { method: 'POST' });
assert.equal(response.status, 201);
const { code } = await response.json();
assert.match(code, /^[0-9]{4}$/);
const clients = [];
const waitFor = async (condition, label) => {
  const limit = Date.now() + 20000;
  while (!condition()) {
    if (Date.now() > limit) throw new Error(`Timeout: ${label}`);
    await new Promise(resolve => setTimeout(resolve, 30));
  }
};
try {
  for (let i = 0; i < 15; i++) {
    const client = { ws: new WebSocket(`${origin.replace('https:', 'wss:')}/rooms/${code}`), state: null, start: null, error: null };
    clients.push(client);
    client.ws.addEventListener('message', event => {
      const msg = JSON.parse(event.data);
      if (msg.type === 'connected') client.ws.send(JSON.stringify({type:'join', name:`Teste ${i+1}`, protocol:5, token:randomBytes(32).toString('hex')}));
      if (msg.type === 'room') client.state = msg;
      if (msg.type === 'race_start') client.start = msg;
      if (msg.type === 'error') client.error = msg.code;
    });
    await waitFor(() => client.state || client.error, `join ${i+1}`);
    assert.equal(client.error, null);
  }
  const host = clients[0];
  await waitFor(() => host.state?.players.length === 15, 'all joined');
  host.ws.send(JSON.stringify({type:'tournament',tracks:['rio','egypt_reverse','rio','saturn','interlagos']}));
  host.ws.send(JSON.stringify({type:'explosion',enabled:false}));
  await waitFor(() => host.state?.tournament && host.state.explosion === false, 'settings');
  for (const client of clients) client.ws.send(JSON.stringify({type:'ready',ready:true}));
  await waitFor(() => host.state.players.every(p => p.ready), 'ready');
  host.ws.send(JSON.stringify({type:'start',map:'rio'}));
  await waitFor(() => clients.every(client => client.start), 'race start');
  assert.ok(clients.every(client => client.start.explosion === false && client.start.players.length === 15));
  for (const client of clients) client.ws.send(JSON.stringify({type:'finish',race_id:client.start.race_id}));
  await waitFor(() => host.state?.can_advance && host.state.results.length === 15, 'results');
  host.ws.send(JSON.stringify({type:'return'}));
  await waitFor(() => host.state?.tournament?.completed === 1, 'standings');
  assert.equal(host.state.tournament.standings.length, 15);
  assert.equal(host.state.tournament.standings.filter(p => p.points === 0).length, 5);
  console.log('ONLINE 15 PLAYERS AND SHARED SETTINGS PASSED');
} finally {
  for (const client of clients) client.ws.close();
}
