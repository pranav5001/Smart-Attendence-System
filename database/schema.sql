-- ============================================
-- Face Sync — Database Schema (PostgreSQL)
-- ============================================

CREATE TABLE IF NOT EXISTS students (
    student_id      SERIAL PRIMARY KEY,
    roll_number     VARCHAR(20) UNIQUE NOT NULL,
    full_name       VARCHAR(100) NOT NULL,
    class_section   VARCHAR(20),
    registered_at   TIMESTAMP DEFAULT NOW(),
    photo_path      TEXT  -- path/URL to the stored baseline face image
);

-- Face embeddings: face_recognition/dlib produces a 128-dimension vector
-- per face. We store it as a JSON array (or use pgvector for real
-- similarity search at scale — see note at bottom).
CREATE TABLE IF NOT EXISTS face_embeddings (
    embedding_id    SERIAL PRIMARY KEY,
    student_id      INTEGER NOT NULL REFERENCES students(student_id) ON DELETE CASCADE,
    embedding       JSONB NOT NULL,      -- 128 floats, e.g. [0.0123, -0.045, ...]
    created_at      TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS users (
    user_id         SERIAL PRIMARY KEY,
    role            VARCHAR(20) NOT NULL CHECK (role IN ('teacher', 'manager')),
    name            VARCHAR(100) NOT NULL,
    pin_hash        VARCHAR(255) NOT NULL   -- store a hash even for hardcoded demo PINs
);

CREATE TABLE IF NOT EXISTS attendance_sessions (
    session_id      SERIAL PRIMARY KEY,
    class_section   VARCHAR(20),
    taken_by        INTEGER REFERENCES users(user_id),
    session_date    DATE DEFAULT CURRENT_DATE,
    created_at      TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS attendance_logs (
    log_id          SERIAL PRIMARY KEY,
    session_id      INTEGER NOT NULL REFERENCES attendance_sessions(session_id) ON DELETE CASCADE,
    student_id      INTEGER NOT NULL REFERENCES students(student_id),
    status          VARCHAR(10) NOT NULL CHECK (status IN ('present', 'absent')),
    match_confidence NUMERIC(5,4),   -- similarity score from face match, e.g. 0.9421
    marked_at       TIMESTAMP DEFAULT NOW()
);

-- Helpful indexes
CREATE INDEX IF NOT EXISTS idx_embeddings_student ON face_embeddings(student_id);
CREATE INDEX IF NOT EXISTS idx_logs_session ON attendance_logs(session_id);
CREATE INDEX IF NOT EXISTS idx_logs_student ON attendance_logs(student_id);
CREATE INDEX IF NOT EXISTS idx_students_roll ON students(roll_number);
