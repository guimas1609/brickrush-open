// Temporary relay for a private test: each participant controls its own car.
// This validates messages, not the physics or fairness of a competitive race.
export function validatePose(message, lastSequence = -1) {
  if (!message || !Number.isSafeInteger(message.seq) || message.seq <= lastSequence || !Number.isSafeInteger(message.reset_epoch) || message.reset_epoch < 0) return false;
  const bounded = (values, length, max) => Array.isArray(values) && values.length === length && values.every(v => typeof v === 'number' && Number.isFinite(v) && Math.abs(v) <= max);
  if (!bounded(message.position, 3, 10000) || !bounded(message.rotation, 4, 1.001) || !bounded(message.velocity, 3, 250)) return false;
  const norm = Math.hypot(...message.rotation);
  return norm >= .99 && norm <= 1.01;
}

export function validateCollision(message, lastSequence, entrants) {
  if (!Number.isSafeInteger(message.seq) || message.seq <= lastSequence ||
      !Array.isArray(message.cars) || message.cars.length !== 2 ||
      !Number.isFinite(message.strength) || message.strength < 0 || message.strength > 1) return false;
  return message.cars.every(car => car && entrants.has(car.id) &&
    Number.isSafeInteger(car.reset_epoch) && car.reset_epoch >= 0 &&
    Number.isFinite(car.contact_z) && Math.abs(car.contact_z) <= 4 &&
    Array.isArray(car.delta) && car.delta.length === 3 &&
    car.delta.every(Number.isFinite) && Math.hypot(...car.delta) <= (car.boundary === undefined ? 25.05 : 180.05) &&
    (car.boundary === undefined || (Array.isArray(car.boundary) && car.boundary.length === 3 &&
      car.boundary.every(value => Number.isFinite(value) && Math.abs(value) <= 10000)))) &&
    message.cars[0].id !== message.cars[1].id;
}

export function validateRaceInput(msg, lastSequence) {
  return Number.isSafeInteger(msg.seq) && msg.seq > lastSequence &&
    Array.isArray(msg.controls) && msg.controls.length === 4 &&
    msg.controls.every((value, index) => Number.isFinite(value) && value >= (index === 0 ? -1 : 0) && value <= 1) &&
    typeof msg.reset === 'boolean';
}

export function validateRaceState(msg, lastSequence, entrants) {
  if (!Number.isSafeInteger(msg.seq) || msg.seq <= lastSequence ||
      !Array.isArray(msg.cars) || msg.cars.length > entrants.size) return false;
  const seen = new Set();
  return msg.cars.every(car => {
    if (!car || !entrants.has(car.id) || seen.has(car.id)) return false;
    seen.add(car.id);
    return validatePose({ ...car, seq: msg.seq }) &&
      Array.isArray(car.angular) && car.angular.length === 3 &&
      car.angular.every(value => Number.isFinite(value) && Math.abs(value) <= 100) &&
      Number.isSafeInteger(car.ack) && car.ack >= 0 &&
      Number.isInteger(car.lap) && car.lap >= 0 && car.lap <= 3 &&
      Number.isInteger(car.health) && car.health >= 0 && car.health <= 4 &&
      Number.isSafeInteger(car.impact_seq) && car.impact_seq >= 0 &&
      Number.isFinite(car.impact) && car.impact >= 0 && car.impact <= 1;
  });
}
