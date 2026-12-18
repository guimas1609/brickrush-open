CREATE TABLE IF NOT EXISTS weekly_results (
  week_start TEXT NOT NULL,
  pilot_id TEXT NOT NULL,
  pilot_name TEXT NOT NULL,
  wins INTEGER NOT NULL DEFAULT 0,
  best_lap_ms INTEGER,
  updated_at TEXT NOT NULL,
  PRIMARY KEY (week_start, pilot_id)
);
CREATE INDEX IF NOT EXISTS weekly_results_wins ON weekly_results(week_start, wins DESC, pilot_name COLLATE NOCASE);
CREATE INDEX IF NOT EXISTS weekly_results_lap ON weekly_results(week_start, best_lap_ms ASC, pilot_name COLLATE NOCASE);
CREATE TABLE IF NOT EXISTS ranked_races (
  race_id TEXT PRIMARY KEY,
  week_start TEXT NOT NULL,
  submitted_at TEXT NOT NULL
);
