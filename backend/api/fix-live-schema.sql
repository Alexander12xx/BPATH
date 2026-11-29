-- BrightPath live database repair for older InfinityFree databases.
-- Run once in phpMyAdmin > SQL. It is safe to run again.

SET NAMES utf8mb4;

-- The API records when a session token was last used. Older databases
-- created before this column was added cause every signed-in route to fail.
ALTER TABLE api_tokens
  ADD COLUMN IF NOT EXISTS last_used_at DATETIME DEFAULT NULL AFTER expires_at;

-- Notification helpers need these columns. The app can create accounts
-- without them, but signed-in pages cannot load notification counts.
ALTER TABLE notifications
  ADD COLUMN IF NOT EXISTS page VARCHAR(40) NOT NULL DEFAULT 'home' AFTER kind;

ALTER TABLE notifications
  ADD COLUMN IF NOT EXISTS read_at DATETIME DEFAULT NULL AFTER page;

ALTER TABLE notifications
  ADD COLUMN IF NOT EXISTS created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP AFTER read_at;
