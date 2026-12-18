CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE TABLE users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  email VARCHAR(255) NOT NULL UNIQUE,
  password_hash TEXT,
  google_subject VARCHAR(255) UNIQUE,
  email_verified_at TIMESTAMPTZ,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE TABLE profiles (
  user_id UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  display_name VARCHAR(120),
  birth_date DATE,
  guardian_consent_at TIMESTAMPTZ,
  privacy_consent_at TIMESTAMPTZ,
  privacy_policy_version VARCHAR(30),
  target_exam_date DATE,
  daily_study_minutes INTEGER NOT NULL DEFAULT 120 CHECK (daily_study_minutes BETWEEN 15 AND 1440),
  study_days SMALLINT[] NOT NULL DEFAULT ARRAY[1,2,3,4,5,6],
  preferred_theme VARCHAR(10) NOT NULL DEFAULT 'light' CHECK (preferred_theme IN ('light','dark','system')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE TABLE courses (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name VARCHAR(160) NOT NULL UNIQUE,
  profile VARCHAR(80),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE TABLE institutions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name VARCHAR(200) NOT NULL,
  campus VARCHAR(200),
  state CHAR(2),
  UNIQUE(name,campus,state)
);
CREATE TABLE course_weights (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  course_id UUID NOT NULL REFERENCES courses(id) ON DELETE CASCADE,
  institution_id UUID REFERENCES institutions(id) ON DELETE CASCADE,
  language_weight NUMERIC(6,3) NOT NULL DEFAULT 1 CHECK(language_weight >= 0),
  humanities_weight NUMERIC(6,3) NOT NULL DEFAULT 1 CHECK(humanities_weight >= 0),
  nature_weight NUMERIC(6,3) NOT NULL DEFAULT 1 CHECK(nature_weight >= 0),
  math_weight NUMERIC(6,3) NOT NULL DEFAULT 1 CHECK(math_weight >= 0),
  essay_weight NUMERIC(6,3) NOT NULL DEFAULT 1 CHECK(essay_weight >= 0),
  source VARCHAR(40) NOT NULL DEFAULT 'estimativa_padrao',
  is_verified BOOLEAN NOT NULL DEFAULT FALSE,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE(course_id,institution_id)
);
CREATE TABLE exams (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  year SMALLINT NOT NULL CHECK(year >= 2009),
  exam_day SMALLINT NOT NULL CHECK(exam_day IN (1,2)),
  booklet_color VARCHAR(30) NOT NULL,
  booklet_code VARCHAR(30),
  application_type VARCHAR(30) NOT NULL DEFAULT 'regular',
  source_url TEXT NOT NULL,
  source_label TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE(year,exam_day,booklet_color,booklet_code)
);
CREATE TABLE topics (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  area VARCHAR(40) NOT NULL,
  subject VARCHAR(100) NOT NULL,
  name VARCHAR(180) NOT NULL,
  description TEXT,
  UNIQUE(area,subject,name)
);
CREATE TABLE skills (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  area VARCHAR(40) NOT NULL,
  code VARCHAR(20),
  description TEXT NOT NULL,
  source_url TEXT,
  UNIQUE(area,code)
);
CREATE TABLE questions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  exam_id UUID REFERENCES exams(id) ON DELETE SET NULL,
  question_number SMALLINT NOT NULL CHECK(question_number BETWEEN 1 AND 180),
  area VARCHAR(40) NOT NULL,
  topic_id UUID REFERENCES topics(id) ON DELETE SET NULL,
  skill_id UUID REFERENCES skills(id) ON DELETE SET NULL,
  statement TEXT NOT NULL,
  statement_image_url TEXT,
  explanation TEXT,
  explanation_status VARCHAR(20) NOT NULL DEFAULT 'not_created'
    CHECK(explanation_status IN ('not_created','ai_review_required','human_reviewed')),
  difficulty VARCHAR(20) CHECK(difficulty IN ('easy','medium','hard','unknown')),
  source_url TEXT NOT NULL,
  extraction_status VARCHAR(20) NOT NULL DEFAULT 'pending_review'
    CHECK(extraction_status IN ('pending_review','approved','rejected')),
  extraction_flags JSONB NOT NULL DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_questions_filters ON questions(area,topic_id,skill_id);
CREATE TABLE alternatives (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  question_id UUID NOT NULL REFERENCES questions(id) ON DELETE CASCADE,
  label CHAR(1) NOT NULL CHECK(label IN ('A','B','C','D','E')),
  content TEXT NOT NULL,
  image_url TEXT,
  is_correct BOOLEAN,
  UNIQUE(question_id,label)
);
CREATE TABLE attempts (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  mode VARCHAR(20) NOT NULL CHECK(mode IN ('diagnostic','practice','lesson','review','mock')),
  started_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  completed_at TIMESTAMPTZ,
  score NUMERIC(7,2)
);
CREATE TABLE answers (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  attempt_id UUID NOT NULL REFERENCES attempts(id) ON DELETE CASCADE,
  question_id UUID NOT NULL REFERENCES questions(id),
  selected_label CHAR(1),
  is_correct BOOLEAN,
  answered_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  response_ms INTEGER,
  UNIQUE(attempt_id,question_id)
);
CREATE TABLE study_plans (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  course_id UUID REFERENCES courses(id),
  institution_id UUID REFERENCES institutions(id),
  target_score NUMERIC(7,2),
  starts_on DATE NOT NULL,
  exam_date DATE,
  hours_per_day NUMERIC(5,2) NOT NULL,
  active BOOLEAN NOT NULL DEFAULT TRUE,
  algorithm_version VARCHAR(30) NOT NULL DEFAULT 'priority-v1',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE TABLE plan_items (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  plan_id UUID NOT NULL REFERENCES study_plans(id) ON DELETE CASCADE,
  topic_id UUID REFERENCES topics(id),
  scheduled_for DATE NOT NULL,
  duration_minutes INTEGER NOT NULL CHECK(duration_minutes > 0),
  priority NUMERIC(12,6) NOT NULL DEFAULT 0,
  status VARCHAR(20) NOT NULL DEFAULT 'pending'
    CHECK(status IN ('pending','in_progress','completed','skipped')),
  UNIQUE(plan_id,topic_id,scheduled_for)
);
CREATE TABLE lessons (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  topic_id UUID REFERENCES topics(id),
  title VARCHAR(180) NOT NULL,
  description TEXT,
  question_count SMALLINT NOT NULL DEFAULT 5 CHECK(question_count BETWEEN 5 AND 10),
  order_index INTEGER NOT NULL DEFAULT 0,
  is_published BOOLEAN NOT NULL DEFAULT FALSE
);
CREATE TABLE xp_events (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  event_type VARCHAR(40) NOT NULL,
  xp INTEGER NOT NULL CHECK(xp > 0),
  reference_id UUID,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE TABLE streaks (
  user_id UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  current_days INTEGER NOT NULL DEFAULT 0,
  best_days INTEGER NOT NULL DEFAULT 0,
  last_activity_date DATE
);
CREATE TABLE achievements (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  code VARCHAR(60) NOT NULL UNIQUE,
  title VARCHAR(120) NOT NULL,
  description TEXT,
  xp_reward INTEGER NOT NULL DEFAULT 0
);
CREATE TABLE user_achievements (
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  achievement_id UUID NOT NULL REFERENCES achievements(id) ON DELETE CASCADE,
  unlocked_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY(user_id,achievement_id)
);
CREATE TABLE essays (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  theme_id UUID,
  body TEXT NOT NULL,
  word_count INTEGER NOT NULL DEFAULT 0,
  line_count INTEGER NOT NULL DEFAULT 0,
  status VARCHAR(20) NOT NULL DEFAULT 'draft'
    CHECK(status IN ('draft','submitted','corrected','needs_human_review')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE TABLE essay_themes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  title VARCHAR(240) NOT NULL,
  prompt TEXT NOT NULL,
  source_url TEXT,
  is_official_previous_theme BOOLEAN NOT NULL DEFAULT FALSE,
  year SMALLINT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
ALTER TABLE essays ADD CONSTRAINT fk_essays_theme FOREIGN KEY(theme_id) REFERENCES essay_themes(id);
CREATE TABLE essay_scores (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  essay_id UUID NOT NULL REFERENCES essays(id) ON DELETE CASCADE,
  evaluator VARCHAR(20) NOT NULL CHECK(evaluator IN ('ai_1','ai_2','teacher')),
  competence SMALLINT NOT NULL CHECK(competence BETWEEN 1 AND 5),
  score SMALLINT NOT NULL CHECK(score BETWEEN 0 AND 200 AND score % 40 = 0),
  justification TEXT NOT NULL,
  highlighted_feedback JSONB NOT NULL DEFAULT '[]'::jsonb,
  prompt_version VARCHAR(40),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE(essay_id,evaluator,competence)
);
CREATE TABLE mock_exams (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  title VARCHAR(180) NOT NULL,
  scheduled_date DATE NOT NULL,
  exam_year SMALLINT,
  exam_days SMALLINT[] NOT NULL DEFAULT ARRAY[1,2],
  is_active BOOLEAN NOT NULL DEFAULT TRUE
);
CREATE TABLE mock_attempts (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  mock_exam_id UUID NOT NULL REFERENCES mock_exams(id),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  started_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  submitted_at TIMESTAMPTZ,
  report JSONB,
  UNIQUE(mock_exam_id,user_id)
);
CREATE TABLE notifications (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  channel VARCHAR(20) NOT NULL CHECK(channel IN ('email','push','in_app')),
  title VARCHAR(180) NOT NULL,
  body TEXT NOT NULL,
  scheduled_at TIMESTAMPTZ,
  sent_at TIMESTAMPTZ,
  status VARCHAR(20) NOT NULL DEFAULT 'pending'
);
CREATE TABLE spaced_repetitions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  question_id UUID NOT NULL REFERENCES questions(id) ON DELETE CASCADE,
  interval_days INTEGER NOT NULL DEFAULT 1,
  ease_factor NUMERIC(4,2) NOT NULL DEFAULT 2.50,
  due_at DATE NOT NULL DEFAULT CURRENT_DATE,
  consecutive_correct INTEGER NOT NULL DEFAULT 0,
  UNIQUE(user_id,question_id)
);
CREATE TABLE human_review_queue (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  question_id UUID REFERENCES questions(id) ON DELETE CASCADE,
  essay_id UUID REFERENCES essays(id) ON DELETE CASCADE,
  reason TEXT NOT NULL,
  status VARCHAR(20) NOT NULL DEFAULT 'pending',
  reviewer_id UUID REFERENCES users(id),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CHECK ((question_id IS NOT NULL)::int + (essay_id IS NOT NULL)::int = 1)
);
