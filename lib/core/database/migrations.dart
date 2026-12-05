/// Ordered, immutable list of SQLite schema migrations.
/// Never edit a released migration; append new versions at the end.
const List<List<String>> migrations = [
  // Version 1: Initial normalized schema for ODF AI.
  [
    '''
CREATE TABLE patient (
  id          TEXT PRIMARY KEY CHECK (length(id) = 36),
  full_name   TEXT NOT NULL CHECK (length(trim(full_name)) BETWEEN 1 AND 150),
  gender      TEXT NOT NULL CHECK (gender IN ('M','F')),
  birth_date  TEXT CHECK (birth_date IS NULL
                OR birth_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'),
  created_at  TEXT NOT NULL,
  updated_at  TEXT NOT NULL
)''',
    'CREATE INDEX idx_patient_name ON patient(full_name COLLATE NOCASE)',
    '''
CREATE TABLE session (
  id                    TEXT PRIMARY KEY CHECK (length(id) = 36),
  patient_id            TEXT NOT NULL REFERENCES patient(id) ON DELETE CASCADE,
  session_date          TEXT NOT NULL
                        CHECK (session_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'),
  status                TEXT NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','final')),
  summary               TEXT,
  original_image_path   TEXT NOT NULL,
  cropped_image_path    TEXT,
  annotated_image_path  TEXT,
  width_px              INTEGER NOT NULL CHECK (width_px > 0),
  height_px             INTEGER NOT NULL CHECK (height_px > 0),
  mm_per_pixel          REAL CHECK (mm_per_pixel IS NULL OR mm_per_pixel > 0),
  ai_model_version      TEXT,
  landmarks_source      TEXT NOT NULL DEFAULT 'none'
                        CHECK (landmarks_source IN ('none','ai','manual','ai_corrected')),
  landmarks             TEXT NOT NULL DEFAULT '{}'
                        CHECK (json_valid(landmarks) AND json_type(landmarks) = 'object'),
  created_at            TEXT NOT NULL,
  updated_at            TEXT NOT NULL,
  finalized_at          TEXT,
  CHECK ((status = 'final') = (finalized_at IS NOT NULL))
)''',
    'CREATE INDEX idx_session_patient ON session(patient_id, session_date DESC)',
    'CREATE INDEX idx_session_status  ON session(status, updated_at DESC)',
    '''
CREATE TABLE measurement (
  id          INTEGER PRIMARY KEY AUTOINCREMENT,
  session_id  TEXT NOT NULL REFERENCES session(id) ON DELETE CASCADE,
  code        TEXT NOT NULL CHECK (length(code) BETWEEN 1 AND 32),
  label       TEXT NOT NULL,
  value       REAL NOT NULL,
  unit        TEXT NOT NULL CHECK (unit IN ('deg','mm','px','ratio','percent')),
  UNIQUE (session_id, code)
)''',
    'CREATE INDEX idx_measurement_code ON measurement(code, session_id)',
    '''
CREATE TABLE finding (
  id          INTEGER PRIMARY KEY AUTOINCREMENT,
  session_id  TEXT NOT NULL REFERENCES session(id) ON DELETE CASCADE,
  position    INTEGER NOT NULL CHECK (position >= 0),
  text        TEXT NOT NULL CHECK (length(trim(text)) > 0),
  UNIQUE (session_id, position)
)''',
    '''
CREATE TABLE report (
  id          TEXT PRIMARY KEY CHECK (length(id) = 36),
  session_id  TEXT NOT NULL UNIQUE REFERENCES session(id) ON DELETE CASCADE,
  title       TEXT NOT NULL,
  status      TEXT NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','final')),
  pdf_path    TEXT,
  created_at  TEXT NOT NULL,
  updated_at  TEXT NOT NULL
)''',
    'CREATE INDEX idx_report_created ON report(created_at DESC)',
    '''
CREATE TABLE app_setting (
  key         TEXT PRIMARY KEY,
  value       TEXT NOT NULL,
  updated_at  TEXT NOT NULL
)''',
    '''
CREATE VIEW v_patient_summary AS
SELECT
  p.id, p.full_name, p.gender, p.birth_date, p.created_at, p.updated_at,
  COUNT(s.id) AS session_count,
  MAX(CASE WHEN s.status = 'final' THEN s.session_date END) AS last_session_date
FROM patient p
LEFT JOIN session s ON s.patient_id = p.id
GROUP BY p.id''',
  ],
  // Version 2: Extended patient identity and contact details.
  [
    "ALTER TABLE patient ADD COLUMN family_name TEXT NOT NULL DEFAULT '' CHECK (length(family_name) <= 150)",
    "ALTER TABLE patient ADD COLUMN address TEXT NOT NULL DEFAULT '' CHECK (length(address) <= 500)",
    'DROP VIEW v_patient_summary',
    '''
CREATE VIEW v_patient_summary AS
SELECT
  p.id, p.full_name, p.family_name, p.address, p.gender, p.birth_date,
  p.created_at, p.updated_at,
  COUNT(s.id) AS session_count,
  MAX(CASE WHEN s.status = 'final' THEN s.session_date END) AS last_session_date
FROM patient p
LEFT JOIN session s ON s.patient_id = p.id
GROUP BY p.id''',
  ],
];
