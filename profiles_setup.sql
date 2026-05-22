-- ============================================================
-- Barokah Cell — Tabel Profiles (manajemen role yang mudah)
-- Jalankan di: Supabase → SQL Editor → New Query
-- ============================================================

-- Buat tabel profiles
CREATE TABLE IF NOT EXISTS profiles (
  id             UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  role           TEXT NOT NULL DEFAULT 'teknisi'
                   CHECK (role IN ('admin', 'teknisi')),
  name           TEXT NOT NULL DEFAULT '',
  technician_id  UUID REFERENCES technicians(id) ON DELETE SET NULL,
  created_at     TIMESTAMPTZ DEFAULT NOW()
);

-- RLS: hanya user yang sudah login bisa akses
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "auth_profiles" ON profiles;
CREATE POLICY "auth_profiles" ON profiles
  FOR ALL TO authenticated USING (true) WITH CHECK (true);

-- Trigger: otomatis buat row di profiles saat user baru dibuat di Auth
CREATE OR REPLACE FUNCTION handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO profiles (id, role, name)
  VALUES (
    NEW.id,
    COALESCE(NEW.raw_user_meta_data->>'role', 'teknisi'),
    COALESCE(NEW.raw_user_meta_data->>'name', NEW.email)
  )
  ON CONFLICT (id) DO NOTHING;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION handle_new_user();

-- Insert profiles untuk user yang SUDAH ADA (jalankan 1x)
INSERT INTO profiles (id, role, name)
SELECT
  id,
  COALESCE(raw_user_meta_data->>'role', 'teknisi'),
  COALESCE(raw_user_meta_data->>'name', email)
FROM auth.users
ON CONFLICT (id) DO NOTHING;
