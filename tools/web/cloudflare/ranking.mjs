const WEEK_MS = 7 * 24 * 60 * 60 * 1000;
const SAO_PAULO_OFFSET_MS = 3 * 60 * 60 * 1000;

// Week keys are Monday 00:00 in America/Sao_Paulo (UTC-03).
export function weekStartKey(epochMs) {
  if (!Number.isSafeInteger(epochMs) || epochMs < 0) throw new TypeError("invalid race timestamp");
  const local = new Date(epochMs - SAO_PAULO_OFFSET_MS);
  const midnight = Date.UTC(local.getUTCFullYear(), local.getUTCMonth(), local.getUTCDate());
  const daysSinceMonday = (local.getUTCDay() + 6) % 7;
  return new Date(midnight - daysSinceMonday * 86400000 + SAO_PAULO_OFFSET_MS).toISOString();
}

export function previousWeekKey(currentWeekKey) {
  const value = Date.parse(currentWeekKey);
  if (!Number.isFinite(value)) throw new TypeError("invalid week key");
  return new Date(value - WEEK_MS).toISOString();
}

export function validRaceResult(input) {
  if (!input || typeof input !== "object" || Array.isArray(input)) return false;
  if (!Number.isSafeInteger(input.race_started_at) || input.race_started_at < 0) return false;
  if (!Array.isArray(input.finishers) || input.finishers.length < 1) return false;
  const seen = new Set();
  for (const finisher of input.finishers) {
    if (!finisher || typeof finisher.pilot_id !== "string" || !/^[A-Za-z0-9_-]{1,64}$/.test(finisher.pilot_id)) return false;
    if (seen.has(finisher.pilot_id)) return false;
    seen.add(finisher.pilot_id);
    if (typeof finisher.pilot_name !== "string" || finisher.pilot_name.trim().length < 1 || finisher.pilot_name.trim().length > 32) return false;
    if (!Number.isSafeInteger(finisher.best_lap_ms) || finisher.best_lap_ms < 1000 || finisher.best_lap_ms > 3600000) return false;
  }
  return true;
}

export function rankRows(rows, field) {
  const sorted = [...rows].sort((a, b) => field === "wins"
    ? Number(b.wins) - Number(a.wins) || String(a.pilot_name).localeCompare(String(b.pilot_name))
    : Number(a.best_lap_ms) - Number(b.best_lap_ms) || String(a.pilot_name).localeCompare(String(b.pilot_name)));
  let previousValue;
  let place = 0;
  return sorted.map((row, index) => {
    const value = Number(row[field === "wins" ? "wins" : "best_lap_ms"]);
    if (index === 0 || value !== previousValue) place = index + 1;
    previousValue = value;
    return { ...row, place };
  });
}
