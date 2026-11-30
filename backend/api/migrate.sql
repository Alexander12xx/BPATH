-- BrightPath migration for an EXISTING InfinityFree database.
-- Step 1: export a backup in phpMyAdmin.
-- Step 2: run THIS file once in phpMyAdmin > SQL.
-- Step 3: run schema.sql once (it creates the new tables, badges, settings,
--         and starter lessons; existing tables are left untouched).
--
-- MariaDB 10.3+ (InfinityFree) supports "ADD COLUMN IF NOT EXISTS".
-- Re-running this file is safe.

SET NAMES utf8mb4;
SET time_zone = '+00:00';

-- ---------------------------------------------------------------------------
-- users
-- ---------------------------------------------------------------------------
ALTER TABLE users
  ADD COLUMN IF NOT EXISTS avatar VARCHAR(32) NOT NULL DEFAULT 'star' AFTER grade,
  ADD COLUMN IF NOT EXISTS family_code CHAR(8) DEFAULT NULL AFTER avatar,
  ADD COLUMN IF NOT EXISTS guardian_email VARCHAR(190) DEFAULT NULL AFTER family_code,
  ADD COLUMN IF NOT EXISTS guardian_consent_at DATETIME DEFAULT NULL AFTER guardian_email,
  ADD COLUMN IF NOT EXISTS must_change_password TINYINT(1) NOT NULL DEFAULT 0 AFTER guardian_consent_at,
  ADD COLUMN IF NOT EXISTS last_login_at DATETIME DEFAULT NULL AFTER active,
  ADD COLUMN IF NOT EXISTS updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP AFTER created_at;

ALTER TABLE users
  MODIFY COLUMN role ENUM('student','parent','tutor','school_admin','admin') NOT NULL DEFAULT 'student';

-- ---------------------------------------------------------------------------
-- schools
-- ---------------------------------------------------------------------------
ALTER TABLE schools
  ADD COLUMN IF NOT EXISTS invite_code CHAR(8) DEFAULT NULL AFTER email,
  ADD COLUMN IF NOT EXISTS updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP AFTER created_at;

-- ---------------------------------------------------------------------------
-- assignments (older BrightPath databases are missing these columns)
-- ---------------------------------------------------------------------------
ALTER TABLE assignments
  ADD COLUMN IF NOT EXISTS correct_choice TINYINT UNSIGNED DEFAULT NULL AFTER choices_json,
  ADD COLUMN IF NOT EXISTS resource_stored_filename VARCHAR(80) DEFAULT NULL AFTER correct_choice,
  ADD COLUMN IF NOT EXISTS resource_original_filename VARCHAR(180) DEFAULT NULL AFTER resource_stored_filename,
  ADD COLUMN IF NOT EXISTS resource_mime_type VARCHAR(100) DEFAULT NULL AFTER resource_original_filename,
  ADD COLUMN IF NOT EXISTS resource_file_size INT UNSIGNED DEFAULT NULL AFTER resource_mime_type,
  ADD COLUMN IF NOT EXISTS points SMALLINT UNSIGNED NOT NULL DEFAULT 10 AFTER resource_file_size,
  ADD COLUMN IF NOT EXISTS due_at DATE DEFAULT NULL AFTER points,
  ADD COLUMN IF NOT EXISTS status ENUM('draft','published','closed') NOT NULL DEFAULT 'published' AFTER due_at,
  ADD COLUMN IF NOT EXISTS school_id BIGINT UNSIGNED DEFAULT NULL AFTER status,
  ADD COLUMN IF NOT EXISTS class_id BIGINT UNSIGNED DEFAULT NULL AFTER school_id,
  ADD COLUMN IF NOT EXISTS lesson_id BIGINT UNSIGNED DEFAULT NULL AFTER class_id,
  ADD COLUMN IF NOT EXISTS created_by BIGINT UNSIGNED DEFAULT NULL AFTER lesson_id,
  ADD COLUMN IF NOT EXISTS created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP AFTER created_by,
  ADD COLUMN IF NOT EXISTS updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP AFTER created_at;

-- ---------------------------------------------------------------------------
-- submissions
-- ---------------------------------------------------------------------------
ALTER TABLE submissions
  ADD COLUMN IF NOT EXISTS status ENUM('submitted','reviewed') NOT NULL DEFAULT 'submitted' AFTER notes,
  ADD COLUMN IF NOT EXISTS feedback VARCHAR(2000) NOT NULL DEFAULT '' AFTER status,
  ADD COLUMN IF NOT EXISTS grade TINYINT UNSIGNED DEFAULT NULL AFTER feedback,
  ADD COLUMN IF NOT EXISTS reviewed_by BIGINT UNSIGNED DEFAULT NULL AFTER grade,
  ADD COLUMN IF NOT EXISTS reviewed_at DATETIME DEFAULT NULL AFTER reviewed_by;

-- ---------------------------------------------------------------------------
-- assignment_answers
-- ---------------------------------------------------------------------------
ALTER TABLE assignment_answers
  ADD COLUMN IF NOT EXISTS points TINYINT UNSIGNED DEFAULT NULL AFTER is_correct,
  ADD COLUMN IF NOT EXISTS feedback VARCHAR(2000) NOT NULL DEFAULT '' AFTER points,
  ADD COLUMN IF NOT EXISTS reviewed_by BIGINT UNSIGNED DEFAULT NULL AFTER feedback,
  ADD COLUMN IF NOT EXISTS reviewed_at DATETIME DEFAULT NULL AFTER reviewed_by;

-- ---------------------------------------------------------------------------
-- tutors (older database already has this table; keep it consistent)
-- ---------------------------------------------------------------------------
ALTER TABLE tutors
  ADD COLUMN IF NOT EXISTS verified TINYINT(1) NOT NULL DEFAULT 0 AFTER hourly_rate;

-- ---------------------------------------------------------------------------
-- sessions and notifications (older databases are missing these columns)
-- ---------------------------------------------------------------------------
ALTER TABLE api_tokens
  ADD COLUMN IF NOT EXISTS last_used_at DATETIME DEFAULT NULL AFTER expires_at;

ALTER TABLE notifications
  ADD COLUMN IF NOT EXISTS page VARCHAR(40) NOT NULL DEFAULT 'home' AFTER kind;

ALTER TABLE notifications
  ADD COLUMN IF NOT EXISTS read_at DATETIME DEFAULT NULL AFTER page;

ALTER TABLE notifications
  ADD COLUMN IF NOT EXISTS created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP AFTER read_at;

-- ---------------------------------------------------------------------------
-- Useful indexes. These use IF NOT EXISTS so re-running is harmless.
-- ---------------------------------------------------------------------------
CREATE INDEX IF NOT EXISTS ix_users_role_active ON users (role, active);
CREATE INDEX IF NOT EXISTS ix_users_family_code ON users (family_code);
CREATE INDEX IF NOT EXISTS ix_assignments_school ON assignments (school_id);
CREATE INDEX IF NOT EXISTS ix_assignments_creator ON assignments (created_by);
CREATE INDEX IF NOT EXISTS ix_submissions_status ON submissions (status, submitted_at);
CREATE UNIQUE INDEX IF NOT EXISTS uq_schools_invite ON schools (invite_code);

-- Done. Now run schema.sql to create new feature tables and starter content.


-- ---------------------------------------------------------------------------
-- Learning Games & Fun Zone (safe to re-run)
-- ---------------------------------------------------------------------------
-- BrightPath Learning Games & Fun Zone
-- Run once in phpMyAdmin > SQL. Safe to run again.
-- Works on MariaDB 10.3+ (InfinityFree) and keeps all existing data.

SET NAMES utf8mb4;
SET time_zone = '+00:00';

-- ---------------------------------------------------------------------------
-- Game results: add learning detail to the existing game_scores table.
-- ---------------------------------------------------------------------------
ALTER TABLE game_scores
  ADD COLUMN IF NOT EXISTS subject VARCHAR(40) NOT NULL DEFAULT 'General' AFTER game,
  ADD COLUMN IF NOT EXISTS level TINYINT UNSIGNED NOT NULL DEFAULT 1 AFTER score,
  ADD COLUMN IF NOT EXISTS correct_answers TINYINT UNSIGNED NOT NULL DEFAULT 0 AFTER level,
  ADD COLUMN IF NOT EXISTS total_questions TINYINT UNSIGNED NOT NULL DEFAULT 0 AFTER correct_answers,
  ADD COLUMN IF NOT EXISTS stars_awarded SMALLINT UNSIGNED NOT NULL DEFAULT 0 AFTER total_questions;

-- ---------------------------------------------------------------------------
-- Bright Stars wallet, seeds and daily water for the Learning Garden.
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS student_fun (
  student_id BIGINT UNSIGNED NOT NULL,
  stars INT UNSIGNED NOT NULL DEFAULT 0,
  seeds SMALLINT UNSIGNED NOT NULL DEFAULT 5,
  water TINYINT UNSIGNED NOT NULL DEFAULT 3,
  water_reset_on DATE DEFAULT NULL,
  theme VARCHAR(40) NOT NULL DEFAULT 'default',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (student_id),
  CONSTRAINT fk_student_fun_user FOREIGN KEY (student_id) REFERENCES users (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS star_transactions (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  student_id BIGINT UNSIGNED NOT NULL,
  amount SMALLINT NOT NULL,
  reason VARCHAR(40) NOT NULL DEFAULT 'learning',
  detail VARCHAR(180) NOT NULL DEFAULT '',
  reference VARCHAR(80) NOT NULL DEFAULT '',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY ix_star_student_time (student_id, created_at),
  KEY ix_star_reason_time (reason, created_at),
  CONSTRAINT fk_star_student FOREIGN KEY (student_id) REFERENCES users (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- Daily Treasure Hunt and Quiz of the Day results.
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS daily_challenges (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  student_id BIGINT UNSIGNED NOT NULL,
  challenge_date DATE NOT NULL,
  kind VARCHAR(30) NOT NULL,
  score SMALLINT UNSIGNED NOT NULL DEFAULT 0,
  total SMALLINT UNSIGNED NOT NULL DEFAULT 0,
  stars SMALLINT UNSIGNED NOT NULL DEFAULT 0,
  payload_json TEXT DEFAULT NULL,
  completed_at DATETIME DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_daily_student_kind (student_id, challenge_date, kind),
  KEY ix_daily_date (challenge_date),
  CONSTRAINT fk_daily_student FOREIGN KEY (student_id) REFERENCES users (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- My Learning Garden.
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS garden_plots (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  student_id BIGINT UNSIGNED NOT NULL,
  slot TINYINT UNSIGNED NOT NULL,
  plant VARCHAR(30) NOT NULL DEFAULT 'flower',
  growth TINYINT UNSIGNED NOT NULL DEFAULT 0,
  watered_on DATE DEFAULT NULL,
  planted_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_garden_slot (student_id, slot),
  CONSTRAINT fk_garden_user FOREIGN KEY (student_id) REFERENCES users (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- Avatar, theme and garden decorations bought with Bright Stars.
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS inventory_items (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  student_id BIGINT UNSIGNED NOT NULL,
  item_code VARCHAR(40) NOT NULL,
  quantity SMALLINT UNSIGNED NOT NULL DEFAULT 1,
  equipped TINYINT(1) NOT NULL DEFAULT 0,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_inventory_item (student_id, item_code),
  KEY ix_inventory_student (student_id, equipped),
  CONSTRAINT fk_inventory_user FOREIGN KEY (student_id) REFERENCES users (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- New learning badges for the Fun Zone.
-- ---------------------------------------------------------------------------
INSERT IGNORE INTO badges (code, title, description, icon, theme) VALUES
  ('star_collector', 'Star Collector', 'Earned 100 Bright Stars from learning.', 'star', 'yellow'),
  ('quiz_champion', 'Quiz Champion', 'Scored 80% or more on the Quiz of the Day.', 'trophy', 'purple'),
  ('treasure_hunter', 'Treasure Hunter', 'Solved all five daily treasure clues.', 'sparkle', 'orange'),
  ('green_thumb', 'Green Thumb', 'Grew a plant to full bloom in the Learning Garden.', 'leaf', 'mint'),
  ('word_wizard', 'Word Wizard', 'Built words correctly in Word Builder.', 'book', 'orange'),
  ('science_scout', 'Science Scout', 'Finished a Science Explorer round.', 'leaf', 'blue'),
  ('world_wanderer', 'World Wanderer', 'Finished a Geography Explorer round.', 'people', 'blue'),
  ('puzzle_pro', 'Puzzle Pro', 'Finished a Puzzle Master round.', 'sparkle', 'purple');

-- Done.
