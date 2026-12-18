// Local-only test adapter for the same room rules used by the Cloudflare worker.
// It supports only the short text messages used by this test; not for deployment.
import http from 'node:http';
import crypto from 'node:crypto';
import { RoomState } from '../../tools/online/room_state.mjs';

const code = '0427';
const room = new RoomState();
const clients = new Map();
let created = false;
let nextId = 0;
let raceId = null;
let gridRoom = false;
const raceLoaded = new Set();
const frame = text => {
  const body = Buffer.from(text);
  if (body.length < 126) return Buffer.concat([Buffer.from([0x81, body.length]), body]);
  const header = Buffer.alloc(4); header[0] = 0x81; header[1] = 126; header.writeUInt16BE(body.length, 2);
  return Buffer.concat([header, body]);
};
const send = (socket, value) => socket.write(frame(JSON.stringify(value)));
const broadcast = () => {
  const state = { type: 'room', ...room.snapshot(), grid_room: gridRoom };
  for (const [id, socket] of clients) if (room.players.has(id)) send(socket, state);
};
const server = http.createServer((req, res) => {
  if (req.method === 'POST' && new URL(req.url, 'http://localhost').pathname === '/rooms') {
    const url = new URL(req.url, 'http://localhost'); gridRoom = url.searchParams.get('grid') === '1';
    room.map = url.searchParams.get('map') ?? 'rio'; room.weather = url.searchParams.get('weather') ?? 'sun'; room.bots = Number(url.searchParams.get('bots') ?? 0);
    room.ghost = (url.searchParams.get('ghost') ?? 'true') !== 'false'; room.unfair = url.searchParams.get('unfair') === 'true'; room.explosion = (url.searchParams.get('explosion') ?? 'true') !== 'false';
    created = true; res.writeHead(201, { 'content-type': 'application/json' }); res.end(JSON.stringify({ code }));
  } else { res.writeHead(404); res.end(); }
});
server.on('upgrade', (req, socket) => {
      if (!created || req.url !== `/rooms/${code}` || clients.size >= 15) { socket.end('HTTP/1.1 404 Not Found\r\n\r\n'); return; }
  const accept = crypto.createHash('sha1').update(req.headers['sec-websocket-key'] + '258EAFA5-E914-47DA-95CA-C5AB0DC85B11').digest('base64');
  socket.write(`HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: ${accept}\r\n\r\n`);
  const id = `p${++nextId}`; clients.set(id, socket); send(socket, { type: 'connected', id, race_available: true, server_time: Date.now() });
  let buffer = Buffer.alloc(0);
  socket.on('data', chunk => {
    buffer = Buffer.concat([buffer, chunk]);
    while (buffer.length >= 6) {
      const opcode = buffer[0] & 15;
      let length = buffer[1] & 127; let pos = 2;
      if (length === 126) { if (buffer.length < 8) return; length = buffer.readUInt16BE(2); pos = 4; }
      if (length === 127 || !(buffer[1] & 128)) { socket.destroy(); return; }
      if (buffer.length < pos + 4 + length) return;
      const mask = buffer.subarray(pos, pos+4); pos += 4;
      const payload = Buffer.from(buffer.subarray(pos, pos+length));
      for (let i=0; i<payload.length; i++) payload[i] ^= mask[i%4];
      buffer = buffer.subarray(pos+length);
      if (opcode === 8) { socket.end(); return; }
      if (opcode !== 1) continue;
      let msg; try { msg=JSON.parse(payload.toString()); } catch { continue; }
      if (msg.type === 'pose' && msg.race_id === raceId && room.phase === 'racing') {
        for (const [other, target] of clients) if (other !== id && room.players.has(other)) send(target,{...msg,id});
        continue;
      }
      let result = msg.type === 'join' ? room.join(id,msg.name,msg.protocol,msg.token) : msg.type === 'appearance' ? room.setAppearance(id,msg.appearance) : msg.type === 'map' ? room.setMap(id,msg.map) : msg.type === 'options' ? room.setOptions(id,msg.weather,msg.bots) : msg.type === 'explosion' ? room.setExplosion(id,msg.enabled) : msg.type === 'tournament' ? room.setTournament(id,msg.tracks) : msg.type === 'ready' ? room.setReady(id,msg.ready) : msg.type === 'grid_loaded' && gridRoom && room.phase === 'lobby' ? (room.setLoaded(id, true).ok ? room.setReady(id, true) : {error:'ACAO_INVALIDA'}) : msg.type === 'start' && gridRoom && [...room.players.values()].some(player => !player.loaded) ? {error:'AGUARDE_CARREGAMENTO'} : msg.type === 'start' ? room.start(id,msg.map ?? 'rio') : msg.type === 'finish' && msg.race_id === raceId ? room.finish(id) : msg.type === 'return' ? room.returnToLobby(id) : {error:'ACAO_INVALIDA'};
      if (result.ok && msg.type === 'start') {
        raceId=crypto.randomUUID(); raceLoaded.clear();
        for (const [other, target] of clients) if (room.players.has(other)) send(target,{type:'race_start',race_id:raceId,start_at:gridRoom ? 0 : Date.now()+12000,map:room.map,weather:room.weather,bots:room.bots,explosion:room.explosion,ghost:room.ghost,laps:3,owner:room.owner,players:room.snapshot().players});
      }
      if (msg.type === 'loaded' && msg.race_id === raceId && room.players.has(id)) {
        raceLoaded.add(id);
        if ([...room.players.keys()].every(player => raceLoaded.has(player))) {
          const startAt = Date.now() + 5000;
          for (const [other, target] of clients) if (room.players.has(other)) send(target,{type:'race_go',race_id:raceId,start_at:startAt});
        }
        continue;
      }
      if (result.ok && msg.type === 'grid_loaded') broadcast();
      if (result.ok && msg.type === 'return') raceId=null;
      if (result.error) send(socket,{type:'error',code:result.error}); else broadcast();
    }
  });
  socket.on('close', () => { clients.delete(id); room.leave(id); broadcast(); });
  socket.on('error', () => socket.destroy());
});
server.listen(Number(process.env.BRICK_ROOM_PORT ?? 18765), '127.0.0.1', () => console.log('LOCAL_ROOM_TEST_READY'));
