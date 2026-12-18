ALTER TABLE ranked_races ADD COLUMN submission_nonce TEXT;

CREATE TABLE IF NOT EXISTS ranked_finishers (
  race_id TEXT NOT NULL,
  week_start TEXT NOT NULL,
  pilot_id TEXT NOT NULL CHECK(length(pilot_id) = 64),
  pilot_name TEXT NOT NULL,
  position INTEGER NOT NULL CHECK(position BETWEEN 1 AND 2),
  best_lap_ms INTEGER NOT NULL CHECK(best_lap_ms BETWEEN 1000 AND 3600000),
  submitted_at TEXT NOT NULL,
  PRIMARY KEY (race_id, pilot_id),
  UNIQUE (race_id, position),
  FOREIGN KEY (race_id) REFERENCES ranked_races(race_id)
);

CREATE INDEX IF NOT EXISTS ranked_finishers_week ON ranked_finishers(week_start, pilot_id, submitted_at DESC);
