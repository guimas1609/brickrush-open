import { previousWeekKey, rankRows, weekStartKey } from "./ranking.mjs";

const HASH = /^[a-f0-9]{64}$/;
const encoder = new TextEncoder();

async function privatePilotKey(googleSub) {
  if (typeof googleSub !== "string" || !googleSub || googleSub.length > 255) throw new TypeError("invalid pilot identity");
  const digest = await crypto.subtle.digest("SHA-256", encoder.encode(googleSub));
  return [...new Uint8Array(digest)].map((byte) => byte.toString(16).padStart(2, "0")).join("");
}

function displayNameFor(nameMap, sub) {
  const value = typeof nameMap?.get === "function" ? nameMap.get(sub) : nameMap?.[sub];
  const name = String(value ?? "").replace(/[\u0000-\u001f\u007f]/g, " ").trim().slice(0, 32);
  if (!name) throw new TypeError("verified display name is required for every pilot");
  return name;
}

// The caller verifies the official service token, race ticket, roster, finish order,
// and timing bounds. This function stores only a one-way pilot key, never Google's sub.
export async function persistOfficialResult(env, race_id, payload, nameMap = {}) {
  const db = env.RANKINGS;
  if (!db) throw new Error("RANKINGS D1 binding is required");
  if (typeof race_id !== "string" || !race_id || race_id.length > 128 || !payload || !Array.isArray(payload.finishers) || payload.finishers.length < 1 || payload.finishers.length > 2) throw new TypeError("invalid official result");
  const startedAt = Number(payload.started_at ?? payload.race_started_at);
  if (!Number.isSafeInteger(startedAt) || startedAt < 1) throw new TypeError("invalid race start time");
  const week = weekStartKey(startedAt);
  const timestamp = new Date().toISOString();
  const submissionNonce = crypto.randomUUID();
  const finishers = [];
  const pilotKeys = new Set();
  const positions = new Set();
  for (const driver of payload.finishers) {
    const sub = String(driver?.sub ?? "");
    const position = Number(driver?.position);
    const bestLap = Number(driver?.best_lap_ms);
    const pilotId = await privatePilotKey(sub);
    if (!HASH.test(pilotId) || pilotKeys.has(pilotId) || !Number.isSafeInteger(position) || position < 1 || position > payload.finishers.length || positions.has(position) || !Number.isSafeInteger(bestLap) || bestLap < 1000 || bestLap > 3600000) throw new TypeError("invalid finisher");
    pilotKeys.add(pilotId); positions.add(position);
    finishers.push({ pilotId, name: displayNameFor(nameMap, sub), position, bestLap });
  }
  if (positions.size !== finishers.length || !positions.has(1) || !positions.has(finishers.length)) throw new TypeError("invalid finish order");

  // D1 batch is one SQLite transaction. Finishers are guarded by the unique nonce
  // written with the receipt, so a replay cannot append rows to a previous race.
  const statements = [db.prepare(`
    INSERT INTO ranked_races(race_id, week_start, submitted_at, submission_nonce)
    VALUES (?, ?, ?, ?)
    ON CONFLICT(race_id) DO NOTHING
  `).bind(race_id, week, timestamp, submissionNonce)];
  for (const driver of finishers) {
    statements.push(db.prepare(`
      INSERT INTO ranked_finishers(race_id, week_start, pilot_id, pilot_name, position, best_lap_ms, submitted_at)
      SELECT ?, ?, ?, ?, ?, ?, ?
      WHERE EXISTS (SELECT 1 FROM ranked_races WHERE race_id = ? AND submission_nonce = ?)
      ON CONFLICT DO NOTHING
    `).bind(race_id, week, driver.pilotId, driver.name, driver.position, driver.bestLap, timestamp, race_id, submissionNonce));
  }
  statements.push(db.prepare("UPDATE ranked_races SET submission_nonce = NULL WHERE race_id = ? AND submission_nonce = ?").bind(race_id, submissionNonce));
  const results = await db.batch(statements);
  if (Number(results[0]?.meta?.changes ?? 0) === 0) return { accepted: false, duplicate: true, week_start: week };
  const persistedFinishers = results.slice(1, -1).reduce((sum, result) => sum + Number(result.meta?.changes ?? 0), 0);
  if (persistedFinishers !== finishers.length) throw new Error("atomic result batch did not store every finisher");
  return { accepted: true, duplicate: false, week_start: week };
}

function publicRows(rows, field) {
  return rankRows(rows, field).map((row) => {
    const { pilot_id: _privateId, pilot_name, ...publicRow } = row;
    return { ...publicRow, name: pilot_name };
  });
}

export async function readLeaderboard(env, period = "current") {
  const db = env.RANKINGS;
  if (!db) throw new Error("RANKINGS D1 binding is required");
  const current = weekStartKey(Date.now());
  const week = period === "previous" ? previousWeekKey(current) : current;
  const { results = [] } = await db.prepare(`
    SELECT f.pilot_id,
      (SELECT latest.pilot_name FROM ranked_finishers AS latest
       WHERE latest.week_start = f.week_start AND latest.pilot_id = f.pilot_id
       ORDER BY latest.submitted_at DESC, latest.race_id DESC LIMIT 1) AS pilot_name,
      SUM(CASE WHEN position = 1 THEN 1 ELSE 0 END) AS wins,
      MIN(best_lap_ms) AS best_lap_ms
    FROM ranked_finishers AS f
    WHERE f.week_start = ?
    GROUP BY f.week_start, f.pilot_id
  `).bind(week).all();
  return {
    week_start: week,
    categories: {
      wins: publicRows(results, "wins").filter((row) => Number(row.wins) > 0),
      best_lap: publicRows(results.filter((row) => row.best_lap_ms !== null), "best_lap_ms"),
    },
  };
}

// Official ranked rooms currently accept Rio only. The all-time circuit record
// is the fastest validated lap across every ranked week; ties keep first entry.
export async function readTrackRecord(env, track = "rio") {
  if (track !== "rio") throw new TypeError("unsupported track");
  const db = env.RANKINGS;
  if (!db) throw new Error("RANKINGS D1 binding is required");
  const row = await db.prepare(`
    SELECT pilot_name AS name, best_lap_ms AS millis
    FROM ranked_finishers
    ORDER BY best_lap_ms ASC, rowid ASC
    LIMIT 1
  `).first();
  return row ? { track: "rio", name: row.name, millis: Number(row.millis) } : null;
}
