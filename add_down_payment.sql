-- Migration: Tambah kolom down_payment (DP) ke tabel services
-- Jalankan query ini di: Supabase → SQL Editor → New Query

ALTER TABLE services
ADD COLUMN IF NOT EXISTS down_payment NUMERIC(12,2) DEFAULT 0;

-- Tambahkan komentar
COMMENT ON COLUMN services.down_payment IS 'Uang muka / Down Payment yang dibayarkan oleh customer di awal';
