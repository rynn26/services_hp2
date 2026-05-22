-- ============================================================
-- Barokah Cell — Auto-sync profiles → technicians
-- Jalankan di: Supabase → SQL Editor → New Query
-- ============================================================

-- Trigger: saat profiles di-INSERT atau UPDATE dengan role='teknisi',
-- otomatis buat/update record di tabel technicians.
-- ID teknisi = ID profiles (= ID auth.users) untuk konsistensi.

CREATE OR REPLACE FUNCTION sync_technician_from_profile()
RETURNS TRIGGER AS $$
BEGIN
  IF NEW.role = 'teknisi' THEN
    -- Buat atau update record di technicians
    INSERT INTO technicians (id, name, phone, specialization, is_active)
    VALUES (
      NEW.id,           -- pakai UUID yang sama dengan profiles.id
      NEW.name,
      '',               -- phone kosong dulu, bisa diupdate di tabel technicians
      'Umum',           -- specialization default
      TRUE
    )
    ON CONFLICT (id) DO UPDATE
      SET name      = EXCLUDED.name,
          is_active = TRUE;

    -- Set technician_id di profiles = id sendiri
    NEW.technician_id = NEW.id;

  ELSIF OLD.role = 'teknisi' AND NEW.role != 'teknisi' THEN
    -- Jika role diubah dari teknisi ke admin → nonaktifkan di technicians
    UPDATE technicians SET is_active = FALSE WHERE id = OLD.id;
    NEW.technician_id = NULL;
  END IF;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Pasang trigger di tabel profiles
DROP TRIGGER IF EXISTS on_profile_role_change ON profiles;
CREATE TRIGGER on_profile_role_change
  BEFORE INSERT OR UPDATE OF role, name ON profiles
  FOR EACH ROW EXECUTE FUNCTION sync_technician_from_profile();

-- ── Sinkronisasi data yang SUDAH ADA ──────────────────────────────────────
-- Jalankan ini 1x untuk sinkronisasi user teknisi yang sudah ada di profiles
INSERT INTO technicians (id, name, phone, specialization, is_active)
SELECT id, name, '', 'Umum', TRUE
FROM profiles
WHERE role = 'teknisi'
ON CONFLICT (id) DO UPDATE
  SET name = EXCLUDED.name, is_active = TRUE;

-- Update technician_id di profiles yang belum diisi
UPDATE profiles
SET technician_id = id
WHERE role = 'teknisi' AND (technician_id IS NULL OR technician_id != id);

-- ============================================================
-- Selesai!
-- Sekarang: set role='teknisi' di tabel profiles → otomatis
-- muncul di tabel technicians. Tidak perlu input manual lagi.
-- ============================================================
