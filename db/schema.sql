PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS app_users (
  telegram_user_id TEXT PRIMARY KEY,
  first_name TEXT NOT NULL,
  username TEXT,
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  last_seen_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS game_groups (
  id TEXT PRIMARY KEY,
  title TEXT NOT NULL,
  owner_telegram_user_id TEXT NOT NULL,
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (owner_telegram_user_id) REFERENCES app_users(telegram_user_id)
);

CREATE TABLE IF NOT EXISTS players (
  id TEXT PRIMARY KEY,
  group_id TEXT NOT NULL,
  display_name TEXT NOT NULL,
  avatar_key TEXT,
  slot INTEGER NOT NULL CHECK (slot BETWEEN 1 AND 3),
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE(group_id, slot),
  UNIQUE(id, group_id),
  FOREIGN KEY (group_id) REFERENCES game_groups(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS memberships (
  group_id TEXT NOT NULL,
  player_id TEXT NOT NULL,
  telegram_user_id TEXT NOT NULL,
  role TEXT NOT NULL DEFAULT 'player' CHECK (role IN ('owner','player')),
  joined_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (group_id, player_id),
  UNIQUE(group_id, telegram_user_id),
  FOREIGN KEY (group_id) REFERENCES game_groups(id) ON DELETE CASCADE,
  FOREIGN KEY (player_id, group_id) REFERENCES players(id, group_id) ON DELETE CASCADE,
  FOREIGN KEY (telegram_user_id) REFERENCES app_users(telegram_user_id)
);

CREATE TABLE IF NOT EXISTS invite_codes (
  code_hash TEXT PRIMARY KEY,
  group_id TEXT NOT NULL,
  player_id TEXT NOT NULL,
  expires_at TEXT NOT NULL,
  claimed_at TEXT,
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (group_id) REFERENCES game_groups(id) ON DELETE CASCADE,
  FOREIGN KEY (player_id, group_id) REFERENCES players(id, group_id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS game_sessions (
  id TEXT PRIMARY KEY,
  group_id TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'prelaunch' CHECK (status IN ('prelaunch','active','completed','archived')),
  current_turn_slot INTEGER NOT NULL DEFAULT 1 CHECK (current_turn_slot BETWEEN 1 AND 3),
  mode TEXT NOT NULL DEFAULT 'travel' CHECK (mode IN ('travel','phuket')),
  version INTEGER NOT NULL DEFAULT 0,
  unlock_at TEXT,
  started_at TEXT,
  ended_at TEXT,
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (group_id) REFERENCES game_groups(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS game_events (
  event_id TEXT PRIMARY KEY,
  session_id TEXT NOT NULL,
  group_id TEXT NOT NULL,
  player_id TEXT NOT NULL,
  event_type TEXT NOT NULL,
  payload_json TEXT NOT NULL,
  client_id TEXT NOT NULL,
  client_created_at TEXT NOT NULL,
  server_created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  server_sequence INTEGER NOT NULL,
  applied INTEGER NOT NULL DEFAULT 1 CHECK (applied IN (0,1)),
  FOREIGN KEY (session_id) REFERENCES game_sessions(id) ON DELETE CASCADE,
  FOREIGN KEY (group_id) REFERENCES game_groups(id) ON DELETE CASCADE,
  FOREIGN KEY (player_id, group_id) REFERENCES players(id, group_id) ON DELETE CASCADE,
  UNIQUE(session_id, server_sequence)
);

CREATE INDEX IF NOT EXISTS idx_events_session_sequence
  ON game_events(session_id, server_sequence);

CREATE TABLE IF NOT EXISTS deferred_questions (
  id TEXT PRIMARY KEY,
  session_id TEXT NOT NULL,
  player_id TEXT NOT NULL,
  source_event_id TEXT NOT NULL,
  question_id TEXT NOT NULL,
  question_text TEXT NOT NULL,
  reminder_label TEXT NOT NULL CHECK (reminder_label IN ('Когда буду бухой','Когда буду под алкоголем','Когда буду под допингом','Просто позже')),
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','answered','declined')),
  resolved_event_id TEXT,
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  resolved_at TEXT,
  FOREIGN KEY (session_id) REFERENCES game_sessions(id) ON DELETE CASCADE,
  FOREIGN KEY (player_id) REFERENCES players(id) ON DELETE CASCADE,
  FOREIGN KEY (source_event_id) REFERENCES game_events(event_id),
  FOREIGN KEY (resolved_event_id) REFERENCES game_events(event_id)
);

CREATE TABLE IF NOT EXISTS media_assets (
  id TEXT PRIMARY KEY,
  session_id TEXT NOT NULL,
  group_id TEXT NOT NULL,
  player_id TEXT NOT NULL,
  r2_object_key TEXT NOT NULL UNIQUE,
  media_type TEXT NOT NULL CHECK (media_type IN ('image','video')),
  mime_type TEXT NOT NULL,
  byte_size INTEGER NOT NULL CHECK (byte_size > 0),
  caption TEXT,
  linked_event_id TEXT,
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (session_id) REFERENCES game_sessions(id) ON DELETE CASCADE,
  FOREIGN KEY (group_id) REFERENCES game_groups(id) ON DELETE CASCADE,
  FOREIGN KEY (player_id, group_id) REFERENCES players(id, group_id) ON DELETE CASCADE,
  FOREIGN KEY (linked_event_id) REFERENCES game_events(event_id)
);

CREATE INDEX IF NOT EXISTS idx_media_session_created
  ON media_assets(session_id, created_at);

CREATE TABLE IF NOT EXISTS notification_preferences (
  telegram_user_id TEXT PRIMARY KEY,
  enabled INTEGER NOT NULL DEFAULT 1 CHECK (enabled IN (0,1)),
  timezone TEXT NOT NULL DEFAULT 'Asia/Almaty',
  local_time TEXT NOT NULL DEFAULT '08:30',
  FOREIGN KEY (telegram_user_id) REFERENCES app_users(telegram_user_id) ON DELETE CASCADE
);
