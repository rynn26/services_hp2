-- ============================================================
-- Barokah Cell — SQL Migration Script
-- Jalankan ini HANYA jika database Supabase sudah dibuat dari
-- schema lama (servis.sql sebelum perbaikan).
-- ============================================================

-- MIGRASI: Rename kolom 'speciality' → 'specialization' di tabel technicians
-- (typo di schema lama: 'speciality' padahal model Dart menggunakan 'specialization')
ALTER TABLE technicians
  RENAME COLUMN speciality TO specialization;

-- ============================================================
-- Selesai. Jalankan di: Supabase → SQL Editor → Run
-- Jika schema baru (setelah perbaikan servis.sql), tidak perlu
-- jalankan migration ini karena kolom sudah bernama 'specialization'.
-- ============================================================
