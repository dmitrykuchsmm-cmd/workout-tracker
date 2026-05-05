-- ================================================================
-- WORKOUT TRACKER — Supabase Schema
-- Запусти этот SQL в Supabase: SQL Editor → New query → Run
-- ================================================================

-- 1. Profiles (linked to auth.users)
CREATE TABLE profiles (
  id               UUID REFERENCES auth.users ON DELETE CASCADE PRIMARY KEY,
  name             TEXT DEFAULT '',
  sex              TEXT DEFAULT 'male',
  age              INTEGER DEFAULT 0,
  start_weight     NUMERIC DEFAULT 0,
  goal_min         NUMERIC DEFAULT 0,
  goal_max         NUMERIC DEFAULT 0,
  kcal_target      INTEGER DEFAULT 0,
  protein_target   INTEGER DEFAULT 0,
  cardio_per_week  INTEGER DEFAULT 6,
  strength_per_week INTEGER DEFAULT 3,
  created_at       TIMESTAMPTZ DEFAULT NOW()
);

-- 2. Weights
CREATE TABLE weights (
  id         TEXT PRIMARY KEY,
  user_id    UUID REFERENCES auth.users ON DELETE CASCADE NOT NULL,
  date       TEXT NOT NULL,
  weight     NUMERIC NOT NULL,
  notes      TEXT DEFAULT '',
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 3. Workouts (exercises stored as JSONB)
CREATE TABLE workouts (
  id         TEXT PRIMARY KEY,
  user_id    UUID REFERENCES auth.users ON DELETE CASCADE NOT NULL,
  date       TEXT NOT NULL,
  day        TEXT NOT NULL,
  exercises  JSONB DEFAULT '[]',
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 4. Nutrition
CREATE TABLE nutrition (
  id         TEXT PRIMARY KEY,
  user_id    UUID REFERENCES auth.users ON DELETE CASCADE NOT NULL,
  date       TEXT NOT NULL,
  calories   INTEGER DEFAULT 0,
  protein    INTEGER DEFAULT 0,
  carbs      INTEGER DEFAULT 0,
  fat        INTEGER DEFAULT 0,
  notes      TEXT DEFAULT '',
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 5. Cardio
CREATE TABLE cardio (
  id         TEXT PRIMARY KEY,
  user_id    UUID REFERENCES auth.users ON DELETE CASCADE NOT NULL,
  date       TEXT NOT NULL,
  duration   INTEGER DEFAULT 0,
  speed      NUMERIC DEFAULT 0,
  distance   NUMERIC DEFAULT 0,
  notes      TEXT DEFAULT '',
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 6. Weekly Reviews
CREATE TABLE reviews (
  id         TEXT PRIMARY KEY,
  user_id    UUID REFERENCES auth.users ON DELETE CASCADE NOT NULL,
  week_start TEXT NOT NULL,
  notes      TEXT DEFAULT '',
  body_feel  INTEGER DEFAULT 3,
  energy     INTEGER DEFAULT 3,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- ================================================================
-- Row Level Security (RLS) — each user sees only their own data
-- ================================================================

ALTER TABLE profiles  ENABLE ROW LEVEL SECURITY;
ALTER TABLE weights   ENABLE ROW LEVEL SECURITY;
ALTER TABLE workouts  ENABLE ROW LEVEL SECURITY;
ALTER TABLE nutrition ENABLE ROW LEVEL SECURITY;
ALTER TABLE cardio    ENABLE ROW LEVEL SECURITY;
ALTER TABLE reviews   ENABLE ROW LEVEL SECURITY;

-- Profiles policies
CREATE POLICY "profiles: own data"
  ON profiles FOR ALL
  USING (auth.uid() = id)
  WITH CHECK (auth.uid() = id);

-- Weights policies
CREATE POLICY "weights: own data"
  ON weights FOR ALL
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- Workouts policies
CREATE POLICY "workouts: own data"
  ON workouts FOR ALL
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- Nutrition policies
CREATE POLICY "nutrition: own data"
  ON nutrition FOR ALL
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- Cardio policies
CREATE POLICY "cardio: own data"
  ON cardio FOR ALL
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- Reviews policies
CREATE POLICY "reviews: own data"
  ON reviews FOR ALL
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);
