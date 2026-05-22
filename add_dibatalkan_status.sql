-- Migration: Update check constraint status pada tabel services untuk mendukung status 'dibatalkan'
-- Jalankan query ini di: Supabase → SQL Editor → New Query

-- 1. Hapus check constraint yang lama (default nama constraint dari pg biasanya 'services_status_check')
ALTER TABLE services DROP CONSTRAINT IF EXISTS services_status_check;

-- 2. Tambahkan kembali check constraint baru yang menyertakan 'dibatalkan'
ALTER TABLE services ADD CONSTRAINT services_status_check CHECK (
  status IN (
    'menunggu_pengecekan',
    'sedang_diperbaiki',
    'menunggu_sparepart',
    'selesai',
    'sudah_diambil',
    'dibatalkan'
  )
);
