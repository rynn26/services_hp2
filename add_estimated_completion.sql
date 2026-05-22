-- Migration: Tambah kolom estimated_completion_at ke tabel services
-- Jalankan di Supabase SQL Editor

ALTER TABLE services
ADD COLUMN IF NOT EXISTS estimated_completion_at TIMESTAMPTZ;

-- Tambahkan komentar
COMMENT ON COLUMN services.estimated_completion_at IS 'Estimasi waktu selesai servis (diisi saat membuat servis baru)';
