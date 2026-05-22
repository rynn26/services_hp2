-- ============================================================
-- Barokah Cell — Supabase SQL Schema
-- Jalankan seluruh file ini di: Supabase → SQL Editor → New Query
-- ============================================================

-- ─── 1. CUSTOMERS ────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS customers (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name        TEXT NOT NULL,
  phone       TEXT NOT NULL,
  email       TEXT,
  address     TEXT,
  created_at  TIMESTAMPTZ DEFAULT NOW()
);

-- ─── 2. TECHNICIANS ──────────────────────────────────────────
CREATE TABLE IF NOT EXISTS technicians (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name        TEXT NOT NULL,
  phone       TEXT NOT NULL DEFAULT '',
  specialization TEXT DEFAULT 'Umum',
  is_active   BOOLEAN DEFAULT TRUE,
  created_at  TIMESTAMPTZ DEFAULT NOW()
);

-- ─── 3. SERVICES ─────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS services (
  id                 UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  invoice_number     TEXT UNIQUE NOT NULL,
  customer_id        UUID REFERENCES customers(id),
  customer_name      TEXT NOT NULL,
  customer_phone     TEXT NOT NULL,
  technician_id      UUID REFERENCES technicians(id),
  technician_name    TEXT,
  device_brand       TEXT NOT NULL,
  device_type        TEXT NOT NULL,
  complaint          TEXT NOT NULL,
  physical_condition TEXT NOT NULL DEFAULT 'Normal',
  photo_before       TEXT,
  photo_after        TEXT,
  estimated_cost     NUMERIC(12,2) DEFAULT 0,
  down_payment       NUMERIC(12,2) DEFAULT 0,
  final_cost         NUMERIC(12,2),
  status             TEXT NOT NULL DEFAULT 'menunggu_pengecekan'
                       CHECK (status IN (
                         'menunggu_pengecekan',
                         'sedang_diperbaiki',
                         'menunggu_sparepart',
                         'selesai',
                         'sudah_diambil',
                         'dibatalkan'
                       )),
  warranty_days      INT DEFAULT 30,
  notes              TEXT,
  created_at         TIMESTAMPTZ DEFAULT NOW(),
  updated_at         TIMESTAMPTZ,
  completed_at       TIMESTAMPTZ,
  picked_up_at       TIMESTAMPTZ
);

-- ─── 4. SERVICE LOGS ─────────────────────────────────────────
CREATE TABLE IF NOT EXISTS service_logs (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  service_id  UUID REFERENCES services(id) ON DELETE CASCADE,
  actor       TEXT NOT NULL DEFAULT 'sistem',
  action      TEXT NOT NULL,
  photo_path  TEXT,
  created_at  TIMESTAMPTZ DEFAULT NOW()
);

-- ─── 5. SPARE PARTS ──────────────────────────────────────────
CREATE TABLE IF NOT EXISTS spare_parts (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name        TEXT NOT NULL,
  category    TEXT NOT NULL DEFAULT 'Umum',
  stock       INT NOT NULL DEFAULT 0,
  buy_price   NUMERIC(12,2) DEFAULT 0,
  sell_price  NUMERIC(12,2) DEFAULT 0,
  min_stock   INT DEFAULT 5,
  created_at  TIMESTAMPTZ DEFAULT NOW()
);

-- ─── 6. SERVICE SPARE PARTS ──────────────────────────────────
-- Mencatat sparepart yang dipakai per pekerjaan servis.
-- type = 'dalam' → dari stok internal (stok berkurang)
-- type = 'luar'  → beli/cari di luar, input manual
CREATE TABLE IF NOT EXISTS service_spare_parts (
  id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  service_id     UUID NOT NULL REFERENCES services(id) ON DELETE CASCADE,
  type           TEXT NOT NULL DEFAULT 'luar'
                   CHECK (type IN ('dalam', 'luar')),
  spare_part_id  UUID REFERENCES spare_parts(id) ON DELETE SET NULL,
  part_name      TEXT NOT NULL,
  qty            INT NOT NULL DEFAULT 1 CHECK (qty > 0),
  unit_price     NUMERIC(12,2) NOT NULL DEFAULT 0,
  created_at     TIMESTAMPTZ DEFAULT NOW()
);

-- ─── INDEXES (performa query) ─────────────────────────────────
CREATE INDEX IF NOT EXISTS idx_services_status       ON services(status);
CREATE INDEX IF NOT EXISTS idx_services_invoice      ON services(invoice_number);
CREATE INDEX IF NOT EXISTS idx_services_created_at   ON services(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_services_technician   ON services(technician_id);
CREATE INDEX IF NOT EXISTS idx_services_picked_up    ON services(picked_up_at);
CREATE INDEX IF NOT EXISTS idx_service_logs_service  ON service_logs(service_id);
CREATE INDEX IF NOT EXISTS idx_spare_parts_stock     ON spare_parts(stock);
CREATE INDEX IF NOT EXISTS idx_svc_parts_service     ON service_spare_parts(service_id);
CREATE INDEX IF NOT EXISTS idx_svc_parts_type        ON service_spare_parts(type);

-- ─── ROW LEVEL SECURITY (RLS) ────────────────────────────────
-- Login sekarang pakai Supabase Auth (email + password).
-- Policy: hanya user yang sudah login (authenticated) yang bisa akses data.

ALTER TABLE customers             ENABLE ROW LEVEL SECURITY;
ALTER TABLE technicians           ENABLE ROW LEVEL SECURITY;
ALTER TABLE services              ENABLE ROW LEVEL SECURITY;
ALTER TABLE service_logs          ENABLE ROW LEVEL SECURITY;
ALTER TABLE spare_parts           ENABLE ROW LEVEL SECURITY;
ALTER TABLE service_spare_parts   ENABLE ROW LEVEL SECURITY;

-- Hapus policy lama jika ada (jalankan jika upgrade dari schema sebelumnya)
DROP POLICY IF EXISTS "allow_all_customers"   ON customers;
DROP POLICY IF EXISTS "allow_all_technicians" ON technicians;
DROP POLICY IF EXISTS "allow_all_services"    ON services;
DROP POLICY IF EXISTS "allow_all_logs"        ON service_logs;
DROP POLICY IF EXISTS "allow_all_parts"       ON spare_parts;
DROP POLICY IF EXISTS "allow_all_svc_parts"   ON service_spare_parts;

-- Policy baru: hanya user authenticated (sudah login via Supabase Auth) yang bisa akses
CREATE POLICY "auth_customers"    ON customers           FOR ALL TO authenticated USING (true) WITH CHECK (true);
CREATE POLICY "auth_technicians"  ON technicians         FOR ALL TO authenticated USING (true) WITH CHECK (true);
CREATE POLICY "auth_services"     ON services            FOR ALL TO authenticated USING (true) WITH CHECK (true);
CREATE POLICY "auth_logs"         ON service_logs        FOR ALL TO authenticated USING (true) WITH CHECK (true);
CREATE POLICY "auth_parts"        ON spare_parts         FOR ALL TO authenticated USING (true) WITH CHECK (true);
CREATE POLICY "auth_svc_parts"    ON service_spare_parts FOR ALL TO authenticated USING (true) WITH CHECK (true);

-- ─── DATA DEMO (opsional — hapus untuk produksi) ──────────────

-- Teknisi contoh
-- PENTING: Catat UUID ini untuk dipakai sebagai "technician_id" di user_metadata Supabase Auth
INSERT INTO technicians (id, name, phone, specialization, is_active) VALUES
  ('11111111-1111-1111-1111-111111111111', 'Andi Wijaya',   '081234567890', 'iPhone & Samsung',   TRUE),
  ('22222222-2222-2222-2222-222222222222', 'Budi Santoso',  '082345678901', 'Xiaomi & Oppo',      TRUE),
  ('33333333-3333-3333-3333-333333333333', 'Citra Dewi',    '083456789012', 'PCB & Motherboard',  TRUE)
ON CONFLICT (id) DO NOTHING;

-- Contoh user_metadata untuk akun teknisi di Supabase Auth → Authentication → Users:
-- Andi  : {"role": "teknisi", "name": "Andi Wijaya",  "technician_id": "11111111-1111-1111-1111-111111111111"}
-- Budi  : {"role": "teknisi", "name": "Budi Santoso", "technician_id": "22222222-2222-2222-2222-222222222222"}
-- Citra : {"role": "teknisi", "name": "Citra Dewi",   "technician_id": "33333333-3333-3333-3333-333333333333"}

-- Contoh user_metadata untuk akun admin:
-- {"role": "admin", "name": "Admin"}

-- Sparepart contoh
INSERT INTO spare_parts (name, category, stock, buy_price, sell_price, min_stock) VALUES
  ('LCD iPhone 11',       'LCD',       5,  450000, 650000, 3),
  ('LCD Samsung A51',     'LCD',       8,  280000, 400000, 3),
  ('Baterai iPhone 12',   'Baterai',  10,  180000, 280000, 5),
  ('Baterai Samsung A32', 'Baterai',  12,   95000, 150000, 5),
  ('Konektor Charger',    'Aksesoris', 20,  25000,  50000, 5),
  ('IC Power Samsung',    'IC',        3,  120000, 200000, 2),
  ('Kamera Belakang A12', 'Kamera',    4,  150000, 250000, 2),
  ('Speaker iPhone XR',   'Speaker',   6,   85000, 140000, 3)
ON CONFLICT DO NOTHING;

-- ─── SELESAI ─────────────────────────────────────────────────
-- Schema berhasil dibuat!
-- Langkah selanjutnya:
--   1. Buat akun di Authentication → Users dengan user_metadata sesuai contoh di atas
--   2. Nonaktifkan "Email Confirmations" di Authentication → Settings (opsional)
--   3. Buka app Barokah Cell dan login dengan email + password
