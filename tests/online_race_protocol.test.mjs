import assert from 'node:assert/strict';
import { validatePose, validateCollision, validateRaceInput, validateRaceState } from '../tools/online/race_protocol.mjs';
import { RoomState } from '../tools/online/room_state.mjs';

const pose = { seq: 1, position: [1, 2, 3], rotation: [0, 0, 0, 1], velocity: [5, 0, -20], reset_epoch: 0 };
assert.equal(validatePose(pose), true);
assert.equal(validatePose(pose, 1), false);
assert.equal(validatePose({ ...pose, position: [Infinity, 0, 0] }), false);
assert.equal(validatePose({ ...pose, position: [10001, 0, 0] }), false);
assert.equal(validatePose({ ...pose, rotation: [0, 0, 0, 0] }), false);
assert.equal(validatePose({ ...pose, velocity: [0, 0, 251] }), false);
assert.equal(validatePose({ ...pose, seq: 1.5 }), false);
const entrants = new Set(['host', 'bot-0']);
const cars = [{ id: 'host', reset_epoch: 1, delta: [5, 0, 0], contact_z: 0 }, { id: 'bot-0', reset_epoch: 0, delta: [-5, 0, 0], contact_z: 0 }];
const contact = { seq: 1, strength: 0.5, cars };
assert.equal(validateCollision(contact, 0, entrants), true);
assert.equal(validateCollision(contact, 1, entrants), false);
assert.equal(validateCollision({ ...contact, cars: [cars[0], cars[0]] }, 0, entrants), false);
assert.equal(validateCollision({ ...contact, cars: [cars[0], { ...cars[1], id: 'outsider' }] }, 0, entrants), false);
assert.equal(validateCollision({ ...contact, cars: [cars[0], { ...cars[1], delta: [26, 0, 0] }] }, 0, entrants), false);
assert.equal(validateCollision({ ...contact, cars: [cars[0], { ...cars[1], delta: [120, 0, 0], boundary: [30, 0, 5] }] }, 0, entrants), true);
assert.equal(validateCollision({ ...contact, cars: [cars[0], { ...cars[1], boundary: [Infinity, 0, 5] }] }, 0, entrants), false);
const command = { seq: 1, controls: [-1, 1, 0, 0.5], reset: false };
assert.equal(validateRaceInput(command, 0), true);
assert.equal(validateRaceInput(command, 1), false);
assert.equal(validateRaceInput({ ...command, controls: [0, -1, 0, 0] }, 0), false);
const row = { ...pose, id: 'host', angular: [0, 1, 0], ack: 1, lap: 1, health: 4, impact_seq: 0, impact: 0 };
assert.equal(validateRaceState({ seq: 1, cars: [row] }, 0, entrants), true);
assert.equal(validateRaceState({ seq: 1, cars: [row, row] }, 0, entrants), false);
assert.equal(validateRaceState({ seq: 1, cars: [{ ...row, angular: [0, Infinity, 0] }] }, 0, entrants), false);
for (const [guestProtocol, ghost, expected] of [[9, false, true], [8, false, false], [9, true, false]]) {
  const room = new RoomState();
  assert.ok(room.join('host', 'Host', 9, 'a'.repeat(64)).ok);
  assert.ok(room.join('guest', 'Guest', guestProtocol, 'b'.repeat(64)).ok);
  assert.ok(room.setGhost('host', ghost).ok);
  room.setReady('host', true);
  room.setReady('guest', true);
  assert.ok(room.start('host').ok);
  assert.equal(room.hostPhysics, expected);
  if (expected) {
    room.leave('host');
    assert.equal(room.phase, 'lobby');
  }
}
console.log('ONLINE_RACE_PROTOCOL_OK');
