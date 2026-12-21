-- Toko Elektronik 1 (Data Demo POC SYNCHRO - MySQL 8.0+)
-- Menyertakan anomali data kotor terkendali untuk uji SYNCHRO Data Cleansing & Data Quality.
SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

CREATE DATABASE IF NOT EXISTS toko_elektronik_1
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;
USE toko_elektronik_1;

DROP VIEW IF EXISTS v_sales_report_toko1;
DROP TABLE IF EXISTS trx_penjualan_detail;
DROP TABLE IF EXISTS trx_penjualan;
DROP TABLE IF EXISTS mst_customer;
DROP TABLE IF EXISTS mst_barang;
DROP TABLE IF EXISTS mst_kategori;

CREATE TABLE mst_kategori (
  kd_kategori VARCHAR(16) PRIMARY KEY,
  nama_kategori VARCHAR(100) NOT NULL,
  garansi_bln INT NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE mst_barang (
  kd_barang VARCHAR(24) PRIMARY KEY,
  kode_model VARCHAR(32) NOT NULL,
  nama_barang VARCHAR(160) NOT NULL,
  merk VARCHAR(64) NOT NULL,
  kd_kategori VARCHAR(16) NOT NULL,
  harga_beli BIGINT NOT NULL,
  harga_jual BIGINT NOT NULL,
  stok_akhir INT NOT NULL,
  status_aktif TINYINT(1) NOT NULL DEFAULT 1,
  CONSTRAINT fk_t1_barang_kat FOREIGN KEY (kd_kategori) REFERENCES mst_kategori(kd_kategori)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE mst_customer (
  kd_cust VARCHAR(16) PRIMARY KEY,
  nama_cust VARCHAR(120) NOT NULL,
  tipe_cust VARCHAR(32) NOT NULL,
  kota VARCHAR(64) NULL,
  no_hp VARCHAR(32) NULL,
  tgl_gabung DATE NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE trx_penjualan (
  id_trx INT AUTO_INCREMENT PRIMARY KEY,
  no_nota VARCHAR(32) NOT NULL,
  tgl_jual DATE NOT NULL,
  kd_cust VARCHAR(16) NOT NULL,
  metode_bayar VARCHAR(40) NOT NULL,
  status_nota VARCHAR(32) NOT NULL,
  total_kotor BIGINT NOT NULL,
  potongan BIGINT NOT NULL,
  total_netto BIGINT NOT NULL,
  kasir VARCHAR(64) NOT NULL,
  CONSTRAINT fk_t1_trx_cust FOREIGN KEY (kd_cust) REFERENCES mst_customer(kd_cust)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE INDEX idx_t1_no_nota ON trx_penjualan(no_nota);
CREATE INDEX idx_t1_tgl_jual ON trx_penjualan(tgl_jual);

CREATE TABLE trx_penjualan_detail (
  id_det INT AUTO_INCREMENT PRIMARY KEY,
  id_trx INT NOT NULL,
  kd_barang VARCHAR(24) NOT NULL,
  nama_barang_snap VARCHAR(180) NOT NULL,
  qty INT NOT NULL,
  harga_sat BIGINT NOT NULL,
  diskon_rp BIGINT NOT NULL,
  subtotal BIGINT NOT NULL,
  CONSTRAINT fk_t1_det_trx FOREIGN KEY (id_trx) REFERENCES trx_penjualan(id_trx),
  CONSTRAINT fk_t1_det_brg FOREIGN KEY (kd_barang) REFERENCES mst_barang(kd_barang)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE OR REPLACE VIEW v_sales_report_toko1 AS
SELECT
  t.id_trx,
  t.no_nota,
  t.tgl_jual,
  t.kd_cust,
  c.nama_cust,
  c.tipe_cust,
  c.kota,
  c.no_hp,
  t.metode_bayar,
  t.status_nota,
  t.total_kotor,
  t.potongan,
  t.total_netto,
  t.kasir,
  d.id_det,
  d.kd_barang,
  b.kode_model,
  b.nama_barang AS nama_barang_master,
  d.nama_barang_snap,
  b.merk,
  k.nama_kategori,
  b.harga_beli,
  b.harga_jual AS harga_katalog,
  d.qty,
  d.harga_sat,
  d.diskon_rp,
  d.subtotal
FROM trx_penjualan t
JOIN trx_penjualan_detail d ON d.id_trx = t.id_trx
JOIN mst_barang b ON b.kd_barang = d.kd_barang
JOIN mst_kategori k ON k.kd_kategori = b.kd_kategori
JOIN mst_customer c ON c.kd_cust = t.kd_cust;

SET FOREIGN_KEY_CHECKS = 1;
START TRANSACTION;

INSERT INTO mst_kategori (kd_kategori, nama_kategori, garansi_bln) VALUES ('KAT-TV', 'Televisi & Audio', 24);
INSERT INTO mst_kategori (kd_kategori, nama_kategori, garansi_bln) VALUES ('KAT-AC', 'Pendingin Ruangan', 36);
INSERT INTO mst_kategori (kd_kategori, nama_kategori, garansi_bln) VALUES ('KAT-DP', 'Peralatan Dapur', 12);
INSERT INTO mst_kategori (kd_kategori, nama_kategori, garansi_bln) VALUES ('KAT-MK', 'Mesin Cuci & Kulkas', 36);
INSERT INTO mst_kategori (kd_kategori, nama_kategori, garansi_bln) VALUES ('KAT-LP', 'Laptop & Komputasi', 24);
INSERT INTO mst_kategori (kd_kategori, nama_kategori, garansi_bln) VALUES ('KAT-AK', 'Aksesori & Kelistrikan', 6);

INSERT INTO mst_barang (kd_barang, kode_model, nama_barang, merk, kd_kategori, harga_beli, harga_jual, stok_akhir, status_aktif) VALUES ('T1-TV-001', 'LP-TV32HD', 'Smart TV LED 32 Inci HD', 'LayarPrima', 'KAT-TV', 1740000, 2280000, 6, 1);
INSERT INTO mst_barang (kd_barang, kode_model, nama_barang, merk, kd_kategori, harga_beli, harga_jual, stok_akhir, status_aktif) VALUES ('T1-TV-002', 'LP-TV43UHD', 'Smart TV LED 43 Inci 4K UHD', 'LayarPrima', 'KAT-TV', 3320000, 5510000, 17, 1);
INSERT INTO mst_barang (kd_barang, kode_model, nama_barang, merk, kd_kategori, harga_beli, harga_jual, stok_akhir, status_aktif) VALUES ('T1-TV-003', 'NT-TV55HDR', 'Smart TV LED 55 Inci 4K HDR', 'nusatech', 'KAT-TV', 5420000, 6900000, 12, 1);
INSERT INTO mst_barang (kd_barang, kode_model, nama_barang, merk, kd_kategori, harga_beli, harga_jual, stok_akhir, status_aktif) VALUES ('T1-TV-004', 'AP-SB210W', 'Soundbar Bluetooth 2.1 Subwoofer', 'ArusPro', 'KAT-TV', 1100000, 1535000, 21, 1);
INSERT INTO mst_barang (kd_barang, kode_model, nama_barang, merk, kd_kategori, harga_beli, harga_jual, stok_akhir, status_aktif) VALUES ('T1-AC-005', 'DJ-AC05STD', 'AC Split Standar 0.5 PK', 'DinginJaya', 'KAT-AC', 2360000, 3070000, 27, 1);
INSERT INTO mst_barang (kd_barang, kode_model, nama_barang, merk, kd_kategori, harga_beli, harga_jual, stok_akhir, status_aktif) VALUES ('T1-AC-006', 'DJ-AC10INV', 'AC Split Inverter 1 PK Hemat Daya', 'DinginJaya', 'KAT-AC', 3580000, 5855000, 24, 1);
INSERT INTO mst_barang (kd_barang, kode_model, nama_barang, merk, kd_kategori, harga_beli, harga_jual, stok_akhir, status_aktif) VALUES ('T1-AC-007', 'KH-COOL10L', 'Air Cooler Portable Tangki 10L', 'KaryaHome', 'KAT-AC', 910000, 1295000, 6, 1);
INSERT INTO mst_barang (kd_barang, kode_model, nama_barang, merk, kd_kategori, harga_beli, harga_jual, stok_akhir, status_aktif) VALUES ('T1-AC-008', 'KH-FAN16R', 'Kipas Angin Berdiri 16 Inci Remote', 'KaryaHome', 'KAT-AC', 330000, 480000, 21, 1);
INSERT INTO mst_barang (kd_barang, kode_model, nama_barang, merk, kd_kategori, harga_beli, harga_jual, stok_akhir, status_aktif) VALUES ('T1-DP-009', 'KH-RC18DIG', 'Rice Cooker Digital 1.8 Liter', 'KaryaHome', 'KAT-DP', 470000, 670000, 18, 1);
INSERT INTO mst_barang (kd_barang, kode_model, nama_barang, merk, kd_kategori, harga_beli, harga_jual, stok_akhir, status_aktif) VALUES ('T1-DP-010', 'KH-DP1800', 'Kompor Induksi Satu Tungku 1800W', 'KaryaHome', 'KAT-DP', 565000, 605000, 12, 1);
INSERT INTO mst_barang (kd_barang, kode_model, nama_barang, merk, kd_kategori, harga_beli, harga_jual, stok_akhir, status_aktif) VALUES ('T1-DP-011', 'KH-MW20DIG', 'Microwave Oven 20 Liter Digital', 'KaryaHome', 'KAT-DP', 1050000, 1440000, 15, 1);
INSERT INTO mst_barang (kd_barang, kode_model, nama_barang, merk, kd_kategori, harga_beli, harga_jual, stok_akhir, status_aktif) VALUES ('T1-DP-012', 'NT-AF45NS', 'Air Fryer 4.5 Liter Non-Stick', 'NusaTech', 'KAT-DP', 680000, 970000, 25, 1);
INSERT INTO mst_barang (kd_barang, kode_model, nama_barang, merk, kd_kategori, harga_beli, harga_jual, stok_akhir, status_aktif) VALUES ('T1-MK-013', 'DJ-MK210NF', 'Kulkas 2 Pintu No-Frost 210L', 'DinginJaya', 'KAT-MK', 2790000, 3605000, 25, 1);
INSERT INTO mst_barang (kd_barang, kode_model, nama_barang, merk, kd_kategori, harga_beli, harga_jual, stok_akhir, status_aktif) VALUES ('T1-MK-014', 'DJ-MK320I', 'Kulkas Inverter 2 Pintu 320L', 'DinginJaya', 'KAT-MK', 4050000, 4235000, 28, 1);
INSERT INTO mst_barang (kd_barang, kode_model, nama_barang, merk, kd_kategori, harga_beli, harga_jual, stok_akhir, status_aktif) VALUES ('T1-MK-015', 'KH-WM8TOP', 'Mesin Cuci Top Loading 8 Kg', 'Karya Home', 'KAT-MK', 2120000, 2760000, 23, 1);
INSERT INTO mst_barang (kd_barang, kode_model, nama_barang, merk, kd_kategori, harga_beli, harga_jual, stok_akhir, status_aktif) VALUES ('T1-MK-016', 'NT-WM9FRT', 'Mesin Cuci Front Loading Inverter 9 Kg', 'NusaTech', 'KAT-MK', 4320000, 5540000, 8, 1);
INSERT INTO mst_barang (kd_barang, kode_model, nama_barang, merk, kd_kategori, harga_beli, harga_jual, stok_akhir, status_aktif) VALUES ('T1-LP-017', 'NT-LP14I5', 'Laptop Kerja 14 Inci Core i5 16GB/512GB', 'NusaTech', 'KAT-LP', 6950000, 10950000, 5, 1);
INSERT INTO mst_barang (kd_barang, kode_model, nama_barang, merk, kd_kategori, harga_beli, harga_jual, stok_akhir, status_aktif) VALUES ('T1-LP-018', 'LP-MON24FHD', 'Monitor IPS 24 Inci 100Hz Full HD', 'LayarPrima', 'KAT-LP', 1280000, 1690000, 14, 1);
INSERT INTO mst_barang (kd_barang, kode_model, nama_barang, merk, kd_kategori, harga_beli, harga_jual, stok_akhir, status_aktif) VALUES ('T1-LP-019', 'NT-PRN310W', 'Printer Ink Tank All-in-One Wi-Fi', 'NusaTech', 'KAT-LP', 2080000, 2670000, 16, 1);
INSERT INTO mst_barang (kd_barang, kode_model, nama_barang, merk, kd_kategori, harga_beli, harga_jual, stok_akhir, status_aktif) VALUES ('T1-LP-020', 'AP-AX1800', 'Router Wi-Fi 6 Dual Band AX1800', 'ArusPro', 'KAT-LP', 540000, 770000, 27, 1);
INSERT INTO mst_barang (kd_barang, kode_model, nama_barang, merk, kd_kategori, harga_beli, harga_jual, stok_akhir, status_aktif) VALUES ('T1-AK-021', 'VL-UPS650', 'UPS 650VA Backup Listrik Kantor', 'Voltara', 'KAT-AK', 665000, 630000, 6, 1);
INSERT INTO mst_barang (kd_barang, kode_model, nama_barang, merk, kd_kategori, harga_beli, harga_jual, stok_akhir, status_aktif) VALUES ('T1-AK-022', 'VL-STV1000', 'Stabilizer Tegangan 1000VA Digital', 'Voltara', 'KAT-AK', 420000, 610000, 17, 1);
INSERT INTO mst_barang (kd_barang, kode_model, nama_barang, merk, kd_kategori, harga_beli, harga_jual, stok_akhir, status_aktif) VALUES ('T1-AK-023', 'VL-SRG6L', 'Stop Kontak 6 Lubang Surge Protector', 'Voltara', 'KAT-AK', 115000, 185000, 16, 1);
INSERT INTO mst_barang (kd_barang, kode_model, nama_barang, merk, kd_kategori, harga_beli, harga_jual, stok_akhir, status_aktif) VALUES ('T1-AK-024', 'AP-HDMI21', 'Kabel HDMI 2.1 Braided 2 Meter', 'ArusPro', 'KAT-AK', 56000, 100000, 17, 1);

INSERT INTO mst_customer (kd_cust, nama_cust, tipe_cust, kota, no_hp, tgl_gabung) VALUES ('C1-001', 'Budi Santoso', 'Ritel', 'Surabaya', '081210031731', '2025-02-10');
INSERT INTO mst_customer (kd_cust, nama_cust, tipe_cust, kota, no_hp, tgl_gabung) VALUES ('C1-002', 'Rina Kartika', 'Ritel', 'Sidoarjo', '081210063462', '2025-02-19');
INSERT INTO mst_customer (kd_cust, nama_cust, tipe_cust, kota, no_hp, tgl_gabung) VALUES ('C1-003', 'Hendra Wijaya', 'Ritel', 'Gresik', '081210095193', '2025-02-28');
INSERT INTO mst_customer (kd_cust, nama_cust, tipe_cust, kota, no_hp, tgl_gabung) VALUES ('C1-004', 'Siti Rahmawati', 'Ritel', '  malang ', '081210126924', '2025-03-09');
INSERT INTO mst_customer (kd_cust, nama_cust, tipe_cust, kota, no_hp, tgl_gabung) VALUES ('C1-005', 'Agus Prasetyo', 'Ritel', 'Jakarta', '081210158655', '2025-03-18');
INSERT INTO mst_customer (kd_cust, nama_cust, tipe_cust, kota, no_hp, tgl_gabung) VALUES ('C1-006', 'Dewi Lestari', 'Ritel', 'Bandung', '081210190386', '2025-03-27');
INSERT INTO mst_customer (kd_cust, nama_cust, tipe_cust, kota, no_hp, tgl_gabung) VALUES ('C1-007', 'Fajar Nugroho', 'Ritel', 'Semarang', '+62 812-1022-2117', '2025-04-05');
INSERT INTO mst_customer (kd_cust, nama_cust, tipe_cust, kota, no_hp, tgl_gabung) VALUES ('C1-008', 'Indah Permata', 'Ritel', 'Surabaya', '081210253848', '2025-04-14');
INSERT INTO mst_customer (kd_cust, nama_cust, tipe_cust, kota, no_hp, tgl_gabung) VALUES ('C1-009', 'Taufik Hidayat', 'Ritel', 'Sidoarjo', '', '2025-04-23');
INSERT INTO mst_customer (kd_cust, nama_cust, tipe_cust, kota, no_hp, tgl_gabung) VALUES ('C1-010', 'Nadia Kusuma', 'Ritel', 'Jakarta', '081210317310', '2025-05-02');
INSERT INTO mst_customer (kd_cust, nama_cust, tipe_cust, kota, no_hp, tgl_gabung) VALUES ('C1-011', 'Dedi Kurniawan', 'Ritel', NULL, '081210349041', '2025-05-11');
INSERT INTO mst_customer (kd_cust, nama_cust, tipe_cust, kota, no_hp, tgl_gabung) VALUES ('C1-012', 'Lina Marlina', 'Ritel', 'Bandung', '081210380772', '2025-05-20');
INSERT INTO mst_customer (kd_cust, nama_cust, tipe_cust, kota, no_hp, tgl_gabung) VALUES ('C1-013', 'Arif Budiman', 'Ritel', 'Malang', '081210412503', '2025-05-29');
INSERT INTO mst_customer (kd_cust, nama_cust, tipe_cust, kota, no_hp, tgl_gabung) VALUES ('C1-014', 'Yuni Astuti', 'Ritel', 'Gresik', '+62 812-1044-4234', '2025-06-07');
INSERT INTO mst_customer (kd_cust, nama_cust, tipe_cust, kota, no_hp, tgl_gabung) VALUES ('C1-015', 'Eko Saputra', 'Ritel', '  semarang ', '081210475965', '2025-06-16');
INSERT INTO mst_customer (kd_cust, nama_cust, tipe_cust, kota, no_hp, tgl_gabung) VALUES ('C1-016', 'Maya Sari', 'Ritel', 'Surabaya', '081210507696', '2025-06-25');
INSERT INTO mst_customer (kd_cust, nama_cust, tipe_cust, kota, no_hp, tgl_gabung) VALUES ('C1-017', 'Rizky Pratama', 'Ritel', 'Jakarta', '081210539427', '2025-07-04');
INSERT INTO mst_customer (kd_cust, nama_cust, tipe_cust, kota, no_hp, tgl_gabung) VALUES ('C1-018', 'Wulan Anggraini', 'Ritel', 'Sidoarjo', NULL, '2025-07-13');
INSERT INTO mst_customer (kd_cust, nama_cust, tipe_cust, kota, no_hp, tgl_gabung) VALUES ('C1-019', 'Bagus Setiawan', 'Ritel', 'Surabaya', '081210602889', '2025-07-22');
INSERT INTO mst_customer (kd_cust, nama_cust, tipe_cust, kota, no_hp, tgl_gabung) VALUES ('C1-020', 'Ratna Dewi', 'Ritel', 'Malang', '081210634620', '2025-07-31');
INSERT INTO mst_customer (kd_cust, nama_cust, tipe_cust, kota, no_hp, tgl_gabung) VALUES ('C1-021', 'Ilham Maulana', 'Ritel', 'Bandung', '+62 812-1066-6351', '2025-08-09');
INSERT INTO mst_customer (kd_cust, nama_cust, tipe_cust, kota, no_hp, tgl_gabung) VALUES ('C1-022', 'Putri Ramadhani', 'Ritel', 'Surabaya', '081210698082', '2025-08-18');
INSERT INTO mst_customer (kd_cust, nama_cust, tipe_cust, kota, no_hp, tgl_gabung) VALUES ('C1-023', 'Surya Dharma', 'Ritel', 'Jakarta', '081210729813', '2025-08-27');
INSERT INTO mst_customer (kd_cust, nama_cust, tipe_cust, kota, no_hp, tgl_gabung) VALUES ('C1-024', 'Anisa Fitri', 'Ritel', 'Semarang', '081210761544', '2025-09-05');
INSERT INTO mst_customer (kd_cust, nama_cust, tipe_cust, kota, no_hp, tgl_gabung) VALUES ('C1-025', 'Bayu Wicaksono', 'Ritel', 'Gresik', '', '2025-09-14');
INSERT INTO mst_customer (kd_cust, nama_cust, tipe_cust, kota, no_hp, tgl_gabung) VALUES ('C1-026', 'Novi Handayani', 'Ritel', 'Sidoarjo', '081210825006', '2025-09-23');
INSERT INTO mst_customer (kd_cust, nama_cust, tipe_cust, kota, no_hp, tgl_gabung) VALUES ('C1-027', 'Guntur Prakoso', 'Ritel', 'Surabaya', '081210856737', '2025-10-02');
INSERT INTO mst_customer (kd_cust, nama_cust, tipe_cust, kota, no_hp, tgl_gabung) VALUES ('C1-028', 'Citra Kirana', 'Ritel', 'Jakarta', '+62 812-1088-8468', '2025-10-11');
INSERT INTO mst_customer (kd_cust, nama_cust, tipe_cust, kota, no_hp, tgl_gabung) VALUES ('C1-029', 'Dimas Aditya', 'Ritel', '  bandung ', '081210920199', '2025-10-20');
INSERT INTO mst_customer (kd_cust, nama_cust, tipe_cust, kota, no_hp, tgl_gabung) VALUES ('C1-030', 'Hesti Wulandari', 'Ritel', 'Malang', '081210951930', '2025-10-29');
INSERT INTO mst_customer (kd_cust, nama_cust, tipe_cust, kota, no_hp, tgl_gabung) VALUES ('C1-031', 'PT Graha Karya Mandiri', 'Korporat', 'Surabaya', '081210983661', '2025-11-07');
INSERT INTO mst_customer (kd_cust, nama_cust, tipe_cust, kota, no_hp, tgl_gabung) VALUES ('C1-032', 'CV Sentosa Abadi Teknik', 'Korporat', 'Sidoarjo', '081211015392', '2025-11-16');
INSERT INTO mst_customer (kd_cust, nama_cust, tipe_cust, kota, no_hp, tgl_gabung) VALUES ('C1-033', 'Klinik Medika Sejahtera', 'Korporat', 'Jakarta', '081211047123', '2025-11-25');
INSERT INTO mst_customer (kd_cust, nama_cust, tipe_cust, kota, no_hp, tgl_gabung) VALUES ('C1-034', 'Hotel Pelita Nusantara', 'Korporat', NULL, '081211078854', '2025-12-04');
INSERT INTO mst_customer (kd_cust, nama_cust, tipe_cust, kota, no_hp, tgl_gabung) VALUES ('C1-035', 'PT Maju Bersama Logistik', 'Korporat', 'Semarang', '+62 812-1111-0585', '2025-12-13');
INSERT INTO mst_customer (kd_cust, nama_cust, tipe_cust, kota, no_hp, tgl_gabung) VALUES ('C1-036', 'Koperasi Karyawan Harapan', 'Korporat', 'Surabaya', '081211142316', '2025-12-22');
INSERT INTO mst_customer (kd_cust, nama_cust, tipe_cust, kota, no_hp, tgl_gabung) VALUES ('C1-037', 'Sekolah Dasar Bina Bangsa', 'Korporat', 'Malang', NULL, '2025-12-31');
INSERT INTO mst_customer (kd_cust, nama_cust, tipe_cust, kota, no_hp, tgl_gabung) VALUES ('C1-038', 'CV Cahaya Prima Konstruksi', 'Korporat', 'Gresik', '081211205778', '2026-01-09');
INSERT INTO mst_customer (kd_cust, nama_cust, tipe_cust, kota, no_hp, tgl_gabung) VALUES ('C1-039', 'Toko Listrik Makmur Jaya', 'Reseller', 'Surabaya', '081211237509', '2026-01-18');
INSERT INTO mst_customer (kd_cust, nama_cust, tipe_cust, kota, no_hp, tgl_gabung) VALUES ('C1-040', 'UD Sumber Rejeki Elektronik', 'Reseller', 'Sidoarjo', '081211269240', '2026-01-27');
INSERT INTO mst_customer (kd_cust, nama_cust, tipe_cust, kota, no_hp, tgl_gabung) VALUES ('C1-041', 'Toko Sinar Terang', 'Reseller', 'Malang', '081211300971', '2026-02-05');
INSERT INTO mst_customer (kd_cust, nama_cust, tipe_cust, kota, no_hp, tgl_gabung) VALUES ('C1-042', 'CV Jaya Utama Niaga', 'Reseller', 'Jakarta', '+62 812-1133-2702', '2026-02-14');
INSERT INTO mst_customer (kd_cust, nama_cust, tipe_cust, kota, no_hp, tgl_gabung) VALUES ('C1-043', 'Toko Berkah Karya', 'Reseller', 'Bandung', '081211364433', '2026-02-23');
INSERT INTO mst_customer (kd_cust, nama_cust, tipe_cust, kota, no_hp, tgl_gabung) VALUES ('C1-044', 'UD Mandiri Sejati', 'Reseller', 'Semarang', '081211396164', '2026-03-04');
INSERT INTO mst_customer (kd_cust, nama_cust, tipe_cust, kota, no_hp, tgl_gabung) VALUES ('C1-045', 'Toko Pelangi Elektronik', 'Reseller', 'Gresik', '081211427895', '2026-03-13');

INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (1, 'T1/2026/06/0001', '2026-06-01', 'C1-015', 'qris', 'Cancel', 6840000, 0, 6840000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (2, 'T1/2026/06/0002', '2026-06-02', 'C1-038', 'Transfer Bank', 'Selesai', 5510000, 0, 5510000, 'Riko');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (3, 'T1/2026/06/0003', '2026-06-02', 'C1-015', 'Kartu Kredit', 'Selesai', 6900000, 0, 6900000, 'Wati');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (4, 'T1/2026/06/0004', '2026-06-04', 'C1-026', 'QRIS', 'Selesai', 2505000, 0, 2505000, 'Bima');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (5, 'T1/2026/06/0005', '2026-06-05', 'C1-012', 'Tunai', 'Selesai', 6140000, 0, 6140000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (6, 'T1/2026/06/0006', '2026-06-06', 'C1-001', 'Tunai', 'Selesai', 6825000, 0, 6825000, 'Riko');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (7, 'T1/2026/06/0007', '2026-06-06', 'C1-015', 'Kartu Kredit', 'Selesai', 2590000, 0, 2590000, 'Wati');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (8, 'T1/2026/06/0008', '2026-06-07', 'C1-018', 'Kartu Kredit', 'Selesai', 960000, 0, 960000, 'Bima');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (9, 'T1/2026/06/0009', '2026-06-08', 'C1-044', 'Transfer Bank', 'Selesai', 1970000, 25000, 1945000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (10, 'T1/2026/06/0010', '2026-06-10', 'C1-019', 'Kartu Kredit', 'Selesai', 1210000, 0, 1210000, 'Riko');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (11, 'T1/2026/06/0011', '2026-06-10', 'C1-039', 'QRIS', 'Selesai', 1440000, 0, 1440000, 'Wati');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (12, 'T1/2026/06/0012', '2026-06-11', 'C1-025', 'Transfer Bank', 'Selesai', 970000, 0, 970000, 'Bima');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (13, 'T1/2026/06/0013', '2026-06-11', 'C1-043', 'Tunai', 'Selesai', 3605000, 0, 3605000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (14, 'T1/2026/06/0013', '2026-06-11', 'C1-043', 'Tunai', 'Selesai', 3605000, 0, 3605000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (15, 'T1/2026/06/0014', '2026-06-11', 'C1-017', 'Tunai', 'Done', 4235000, 0, 4235000, 'Riko');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (16, 'T1/2026/06/0015', '2026-06-13', 'C1-002', 'QRIS', 'Selesai', 5520000, 0, 5520000, 'Wati');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (17, 'T1/2026/06/0016', '2026-06-14', 'C1-036', 'Tunai', 'Selesai', 6800000, 25000, 6775000, 'Bima');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (18, 'T1/2026/06/0017', '2026-06-14', 'C1-045', 'QRIS', 'Selesai', 11910000, 20000, 11890000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (19, 'T1/2026/06/0018', '2026-06-15', 'C1-027', 'QRIS', 'Batal', 1690000, 0, 1690000, 'Riko');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (20, 'T1/2026/06/0019', '2026-06-17', 'C1-033', 'QRIS', 'Selesai', 5340000, 105000, 5235000, 'Wati');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (21, 'T1/2026/06/0020', '2026-06-17', 'C1-034', 'Tunai', 'Selesai', 8165000, 45000, 8120000, 'Bima');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (22, 'T1/2026/06/0021', '2026-06-17', 'C1-037', 'QRIS', 'Selesai', 8115000, 150000, 7965000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (23, 'T1/2026/06/0022', '2026-06-18', 'C1-010', 'Transfer Bank', 'Selesai', 610000, 0, 610000, 'Riko');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (24, 'T1/2026/06/0023', '2026-06-19', 'C1-026', 'Transfer Bank', 'Selesai', 1725000, 0, 1750000, 'Wati');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (25, 'T1/2026/06/0024', '2026-06-20', 'C1-008', 'Transfer Bank', 'Retur', 100000, 0, 100000, 'Bima');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (26, 'T1/2026/06/0025', '2026-06-20', 'C1-037', 'Tunai', 'Selesai', 14590000, 0, 14590000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (27, 'T1/2026/06/0026', '2026-06-23', 'C1-002', 'Tunai', 'Selesai', 1725000, 0, 1725000, 'Riko');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (28, 'T1/2026/06/0027', '2026-06-23', 'C1-002', 'Transfer Bank', 'SELESAI', 19655000, 0, 19655000, 'Wati');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (29, 'T1/2026/06/0028', '2026-06-25', 'C1-029', 'QRIS', 'Selesai', 3740000, 0, 3740000, 'Bima');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (30, 'T1/2026/06/0029', '2026-06-26', 'C1-035', 'Kartu Kredit', 'Selesai', 4235000, 0, 4235000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (31, 'T1/2026/06/0030', '2026-06-27', 'C1-033', 'Transfer Bank', 'Selesai', 1440000, 0, 1440000, 'Riko');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (32, 'T1/2026/07/0001', '2026-07-03', 'C1-002', 'Kartu Kredit', 'Selesai', 11020000, 0, 11020000, 'Wati');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (33, 'T1/2026/07/0002', '2026-07-04', 'C1-027', 'QRIS', 'Selesai', 1540000, 0, 1540000, 'Bima');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (34, 'T1/2026/07/0003', '2026-07-07', 'C1-042', 'Transfer Bank', 'Selesai', 5455000, 25000, 5430000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (35, 'T1/2026/07/0004', '2026-07-08', 'C1-012', 'Kartu Kredit', 'Selesai', 8610000, 0, 8610000, 'Riko');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (36, 'T1/2026/07/0005', '2026-07-08', 'C1-015', 'Transfer Bank', 'Cancel', 9210000, 0, 9210000, 'Wati');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (37, 'T1/2026/07/0006', '2026-07-09', 'C1-039', 'Transfer Bank', 'Selesai', -2760000, 0, -2760000, 'Bima');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (38, 'T1/2026/07/0007', '2026-07-09', 'C1-016', 'QRIS', 'Selesai', 1220000, 0, 1220000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (39, 'T1/2026/07/0008', '2026-07-12', 'C1-001', 'QRIS', 'Selesai', 7390000, 0, 7390000, 'Riko');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (40, 'T1/2026/07/0009', '2026-07-12', 'C1-012', 'Kartu Kredit', 'Selesai', 1690000, 0, 1690000, 'Wati');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (41, 'T1/2026/07/0010', '2026-07-13', 'C1-013', 'Kartu Kredit', 'Done', 5855000, 0, 5855000, 'Bima');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (42, 'T1/2026/07/0011', '2026-07-13', 'C1-023', 'QRIS', 'Selesai', 1790000, 0, 1790000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (43, 'T1/2026/07/0012', '2026-07-14', 'C1-039', 'QRIS', 'Selesai', 6770000, 25000, 6745000, 'Riko');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (44, 'T1/2026/07/0013', '2026-07-15', 'C1-015', 'Kartu Kredit', 'Selesai', 5350000, 0, 5350000, 'Wati');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (45, 'T1/2026/07/0014', '2026-07-16', 'C1-031', 'Transfer Bank', 'Selesai', 8140000, 160000, 7980000, 'Bima');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (46, 'T1/2026/07/0015', '2026-07-16', 'C1-030', 'Transfer Bank', 'Selesai', 1295000, 0, 1295000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (47, 'T1/2026/07/0016', '2026-07-17', 'C1-007', 'Tunai', 'Selesai', 13150000, 0, 13150000, 'Riko');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (48, 'T1/2026/07/0017', '2026-07-17', 'C1-020', 'Kartu Kredit', 'Retur', 200000, 0, 200000, 'Wati');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (49, 'T1/2026/07/0018', '2026-07-17', 'C1-012', 'Kartu Kredit', 'Selesai', 4235000, 0, 4235000, 'Bima');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (50, 'T1/2026/07/0019', '2026-07-19', 'C1-007', 'QRIS', 'Selesai', 770000, 0, 770000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (51, 'T1/2026/07/0020', '2026-07-20', 'C1-001', 'Kartu Kredit', 'Selesai', 10850000, 0, 10850000, 'Riko');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (52, 'T1/2026/07/0021', '2026-07-21', 'C1-008', 'QRIS', 'Selesai', 2010000, 0, 2010000, 'Wati');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (53, 'T1/2026/07/0022', '2026-07-22', 'C1-016', 'Tunai', 'Batal', 605000, 0, 605000, 'Bima');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (54, 'T1/2026/07/0023', '2026-07-23', 'C1-033', 'Kartu Kredit', 'SELESAI', 200000, 5000, 195000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (55, 'T1/2026/07/0024', '2026-07-23', 'C1-004', 'Kartu Kredit', 'Selesai', 185000, 0, 185000, 'Riko');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (56, 'T1/2026/07/0025', '2026-07-24', 'C1-034', 'QRIS', 'Selesai', 12375000, 220000, 12155000, 'Wati');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (57, 'T1/2026/07/0025', '2026-07-24', 'C1-034', 'QRIS', 'Selesai', 12375000, 220000, 12155000, 'Wati');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (58, 'T1/2026/07/0026', '2026-07-25', 'C1-044', 'Kartu Kredit', 'Selesai', 5520000, 110000, 5410000, 'Bima');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (59, 'T1/2026/07/0027', '2026-07-28', 'C1-036', 'Transfer Bank', 'Selesai', 850000, 5000, 845000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (60, 'T1/2026/07/0028', '2026-07-28', 'C1-040', 'Tunai', 'Selesai', 16805000, 0, 16805000, 'Riko');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (61, 'T1/2026/07/0029', '2026-07-29', 'C1-015', 'QRIS', 'Selesai', 4375000, 0, 4375000, 'Wati');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (62, 'T1/2026/07/0030', '2026-07-31', 'C1-026', 'Transfer Bank', 'Selesai', 4605000, 0, 4605000, 'Bima');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (63, 'T1/2026/08/0001', '2026-08-01', 'C1-025', 'Tunai', 'Selesai', 27240000, 0, 27240000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (64, 'T1/2026/08/0002', '2026-08-02', 'C1-020', 'Kartu Kredit', 'Selesai', 480000, 0, 480000, 'Riko');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (65, 'T1/2026/08/0003', '2026-08-03', 'C1-003', 'QRIS', 'Selesai', 13830000, 0, 13830000, 'Wati');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (66, 'T1/2026/08/0004', '2026-08-04', 'C1-043', 'transfer bank', 'Selesai', 34455000, 660000, 33795000, 'Bima');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (67, 'T1/2026/08/0005', '2026-08-05', 'C1-034', 'Tunai', 'Selesai', 955000, 0, 955000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (68, 'T1/2026/08/0006', '2026-08-06', 'C1-041', 'QRIS', 'Done', 4815000, 25000, 4790000, 'Riko');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (69, 'T1/2026/08/0007', '2026-08-07', 'C1-043', 'Tunai', 'Selesai', 3790000, 0, 3790000, 'Wati');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (70, 'T1/2026/08/0008', '2026-08-09', 'C1-035', 'Transfer Bank', 'Selesai', 0, 0, 0, 'Bima');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (71, 'T1/2026/08/0009', '2026-08-09', 'C1-022', 'QRIS', 'Cancel', 370000, 0, 370000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (72, 'T1/2026/08/0010', '2026-08-14', 'C1-017', 'Kartu Kredit', 'Retur', 18940000, 0, 18940000, 'Riko');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (73, 'T1/2026/08/0011', '2026-08-14', 'C1-031', 'Tunai', 'Selesai', 11560000, 0, 11560000, 'Wati');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (74, 'T1/2026/08/0012', '2026-08-15', 'C1-036', 'Transfer Bank', 'Selesai', 4210000, 0, 4210000, 'Bima');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (75, 'T1/2026/08/0013', '2026-08-16', 'C1-027', 'Tunai', 'Selesai', 4950000, 0, 4950000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (76, 'T1/2026/08/0014', '2026-08-16', 'C1-002', 'Kartu Kredit', 'Selesai', 12790000, 0, 12790000, 'Riko');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (77, 'T1/2026/08/0015', '2026-08-16', 'C1-010', 'Transfer Bank', 'Selesai', 3070000, 0, 3070000, 'Wati');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (78, 'T1/2026/08/0016', '2026-08-18', 'C1-023', 'QRIS', 'Selesai', 2205000, 0, 2205000, 'Bima');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (79, 'T1/2026/08/0017', '2026-08-19', 'C1-023', 'Transfer Bank', 'Selesai', 610000, 0, 610000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (80, 'T1/2026/08/0018', '2026-08-20', 'C1-025', 'qris', 'Selesai', 6145000, 0, 6145000, 'Riko');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (81, 'T1/2026/08/0019', '2026-08-20', 'C1-044', 'Tunai', 'SELESAI', 14685000, 220000, 14465000, 'Wati');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (82, 'T1/2026/08/0020', '2026-08-20', 'C1-002', 'QRIS', 'Selesai', 955000, 0, 955000, 'Bima');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (83, 'T1/2026/08/0021', '2026-08-21', 'C1-043', 'Kartu Kredit', 'Selesai', 1295000, 0, 1295000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (84, 'T1/2026/08/0022', '2026-08-22', 'C1-012', 'transfer bank', 'Selesai', 12650000, 0, 12650000, 'Riko');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (85, 'T1/2026/08/0023', '2026-08-23', 'C1-005', 'Kartu Kredit', 'Selesai', 5510000, 0, 5510000, 'Wati');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (86, 'T1/2026/08/0024', '2026-08-24', 'C1-042', 'Kartu Kredit', 'Selesai', 960000, 20000, 940000, 'Bima');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (87, 'T1/2026/08/0025', '2026-08-25', 'C1-031', 'Kartu Kredit', 'Selesai', 1640000, 5000, 1635000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (88, 'T1/2026/08/0026', '2026-08-28', 'C1-011', 'Tunai', 'Batal', 770000, 0, 770000, 'Riko');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (89, 'T1/2026/08/0027', '2026-08-30', 'C1-042', 'Kartu Kredit', 'Selesai', 7330000, 25000, 7305000, 'Wati');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (90, 'T1/2026/08/0028', '2026-08-30', 'C1-014', 'Kartu Kredit', 'Selesai', 1535000, 0, 1535000, 'Bima');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (91, 'T1/2026/08/0029', '2026-08-31', 'C1-045', 'Kartu Kredit', 'Selesai', 24660000, 440000, 24170000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (92, 'T1/2026/08/0030', '2026-08-31', 'C1-044', 'Transfer Bank', 'Selesai', 13835000, 245000, 13590000, 'Riko');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (93, 'T1/2026/09/0001', '2026-09-01', 'C1-004', 'TRF Bank', 'Selesai', 185000, 0, 185000, 'Wati');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (94, 'T1/2026/09/0002', '2026-09-01', 'C1-019', 'Tunai', 'Done', 4040000, 0, 4040000, 'Bima');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (95, 'T1/2026/09/0003', '2026-09-02', 'C1-006', 'Kartu Kredit', 'Retur', 1865000, 0, 1865000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (96, 'T1/2026/09/0004', '2026-09-02', 'C1-034', 'Tunai', 'Selesai', 18265000, 0, 18265000, 'Riko');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (97, 'T1/2026/09/0005', '2026-09-03', 'C1-044', 'Tunai', 'Selesai', 3750000, 45000, 3705000, 'Wati');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (98, 'T1/2026/09/0006', '2026-09-03', 'C1-034', 'QRIS', 'Selesai', 11505000, 90000, 11415000, 'Bima');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (99, 'T1/2026/09/0007', '2026-09-05', 'C1-005', 'Tunai', 'Selesai', 7670000, 0, 7670000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (100, 'T1/2026/09/0008', '2026-09-05', 'C1-039', 'QRIS', 'Selesai', 34865000, 655000, 34210000, 'Riko');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (101, 'T1/2026/09/0009', '2026-09-06', 'C1-008', 'Transfer Bank', 'Selesai', 630000, 0, 630000, 'Wati');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (102, 'T1/2026/09/0010', '2026-09-07', 'C1-007', 'transfer bank', 'Selesai', 23750000, 0, 23750000, 'Bima');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (103, 'T1/2026/09/0011', '2026-09-07', 'C1-041', 'Kartu Kredit', 'Selesai', 7820000, 145000, 7675000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (104, 'T1/2026/09/0012', '2026-09-07', 'C1-013', 'Kartu Kredit', 'Selesai', 2280000, 0, 2280000, 'Riko');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (105, 'T1/2026/09/0013', '2026-09-08', 'C1-028', 'QRIS', 'Cancel', 12420000, 0, 12420000, 'Wati');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (106, 'T1/2026/09/0014', '2026-09-09', 'C1-018', 'Tunai', 'Selesai', 14325000, 0, 14325000, 'Bima');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (107, 'T1/2026/09/0015', '2026-09-10', 'C1-024', 'Transfer Bank', 'SELESAI', 8470000, 0, 8470000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (108, 'T1/2026/09/0016', '2026-09-10', 'C1-032', 'QRIS', 'Selesai', 8485000, 0, 8485000, 'Riko');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (109, 'T1/2026/09/0017', '2026-09-12', 'C1-031', 'Transfer Bank', 'Selesai', 6750000, 25000, 6725000, 'Wati');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (110, 'T1/2026/09/0018', '2026-09-13', 'C1-029', 'Transfer Bank', 'Selesai', 22635000, 0, 22635000, 'Bima');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (111, 'T1/2026/09/0019', '2026-09-14', 'C1-039', 'Tunai', 'Selesai', 605000, 0, 605000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (112, 'T1/2026/09/0019', '2026-09-14', 'C1-039', 'Tunai', 'Selesai', 605000, 0, 605000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (113, 'T1/2026/09/0020', '2026-09-15', 'C1-032', 'Transfer Bank', 'Selesai', 1340000, 25000, 1315000, 'Riko');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (114, 'T1/2026/09/0021', '2026-09-16', 'C1-002', 'Transfer Bank', 'Selesai', 24755000, 0, 24755000, 'Wati');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (115, 'T1/2026/09/0022', '2026-09-19', 'C1-024', 'Kartu Kredit', 'Selesai', 16560000, 0, 16560000, 'Bima');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (116, 'T1/2026/09/0023', '2026-09-22', 'C1-011', 'Kartu Kredit', 'Selesai', 9180000, 0, 9180000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (117, 'T1/2026/09/0024', '2026-09-23', 'C1-026', 'Transfer Bank', 'Selesai', 10950000, 0, 10950000, 'Riko');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (118, 'T1/2026/09/0025', '2026-09-26', 'C1-030', 'Kartu Kredit', 'Selesai', 630000, 0, 630000, 'Wati');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (119, 'T1/2026/09/0026', '2026-09-26', 'C1-030', 'Kartu Kredit', 'Retur', 1395000, 0, 1395000, 'Bima');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (120, 'T1/2026/09/0027', '2026-09-27', 'C1-018', 'Transfer Bank', 'Selesai', 15240000, 0, 15240000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (121, 'T1/2026/09/0028', '2026-09-27', 'C1-006', 'transfer bank', 'Done', 7210000, 0, 7210000, 'Riko');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (122, 'T1/2026/09/0029', '2026-09-27', 'C1-026', 'Transfer Bank', 'Selesai', 5710000, 0, 5710000, 'Wati');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (123, 'T1/2026/09/0030', '2026-09-30', 'C1-010', 'Transfer Bank', 'Batal', 5205000, 0, 5205000, 'Bima');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (124, 'T1/2026/10/0001', '2026-10-03', 'C1-034', 'Transfer Bank', 'Selesai', 8820000, 110000, 8710000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (125, 'T1/2026/10/0002', '2026-10-04', 'C1-045', 'Tunai', 'Selesai', 605000, 0, 605000, 'Riko');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (126, 'T1/2026/10/0003', '2026-10-04', 'C1-019', 'Kartu Kredit', 'Selesai', 1600000, 0, 1600000, 'Wati');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (127, 'T1/2026/10/0004', '2026-10-04', 'C1-043', 'QRIS', 'Selesai', 1540000, 30000, 1510000, 'Bima');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (128, 'T1/2026/10/0005', '2026-10-09', 'C1-039', 'Tunai', 'Selesai', 34605000, 695000, 33910000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (129, 'T1/2026/10/0006', '2026-10-10', 'C1-033', 'Transfer Bank', 'Selesai', 12720000, 145000, 12575000, 'Riko');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (130, 'T1/2026/10/0007', '2026-10-11', 'C1-032', 'Kartu Kredit', 'Selesai', 1890000, 40000, 1850000, 'Wati');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (131, 'T1/2026/10/0008', '2026-10-13', 'C1-012', 'Transfer Bank', 'Selesai', -5540000, 0, -5540000, 'Bima');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (132, 'T1/2026/10/0009', '2026-10-13', 'C1-027', 'QRIS', 'Selesai', 4110000, 0, 4110000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (133, 'T1/2026/10/0010', '2026-10-14', 'C1-025', 'QRIS', 'Selesai', 7230000, 0, 7230000, 'Riko');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (134, 'T1/2026/10/0011', '2026-10-16', 'C1-005', 'Kartu Kredit', 'SELESAI', 5510000, 0, 5510000, 'Wati');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (135, 'T1/2026/10/0012', '2026-10-16', 'C1-024', 'Tunai', 'Selesai', 3640000, 0, 3640000, 'Bima');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (136, 'T1/2026/10/0013', '2026-10-17', 'C1-042', 'Transfer Bank', 'Selesai', 12110000, 215000, 11895000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (137, 'T1/2026/10/0014', '2026-10-19', 'C1-030', 'Kartu Kredit', 'Selesai', 2910000, 0, 2910000, 'Riko');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (138, 'T1/2026/10/0015', '2026-10-20', 'C1-045', 'Tunai', 'Selesai', 610000, 0, 610000, 'Wati');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (139, 'T1/2026/10/0016', '2026-10-22', 'C1-010', 'Tunai', 'Selesai', 23250000, 0, 23250000, 'Bima');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (140, 'T1/2026/10/0017', '2026-10-22', 'C1-034', 'Kartu Kredit', 'Cancel', 9240000, 170000, 9070000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (141, 'T1/2026/10/0018', '2026-10-22', 'C1-038', 'Kartu Kredit', 'Selesai', 3380000, 70000, 3310000, 'Riko');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (142, 'T1/2026/10/0019', '2026-10-23', 'C1-029', 'QRIS', 'Retur', 4900000, 0, 4900000, 'Wati');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (143, 'T1/2026/10/0020', '2026-10-23', 'C1-035', 'Kartu Kredit', 'Selesai', 4710000, 95000, 4615000, 'Bima');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (144, 'T1/2026/10/0021', '2026-10-24', 'C1-010', 'QRIS', 'Selesai', 3240000, 0, 3240000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (145, 'T1/2026/10/0022', '2026-10-24', 'C1-036', 'Tunai', 'Selesai', 8580000, 160000, 8520000, 'Riko');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (146, 'T1/2026/10/0023', '2026-10-25', 'C1-032', 'Kartu Kredit', 'Selesai', 1295000, 0, 1295000, 'Wati');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (147, 'T1/2026/10/0024', '2026-10-25', 'C1-025', 'Kartu Kredit', 'Done', 1535000, 0, 1535000, 'Bima');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (148, 'T1/2026/10/0025', '2026-10-26', 'C1-027', 'TRF Bank', 'Selesai', 19310000, 0, 19310000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (149, 'T1/2026/10/0026', '2026-10-26', 'C1-016', 'Tunai', 'Selesai', 11050000, 0, 11050000, 'Riko');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (150, 'T1/2026/10/0027', '2026-10-27', 'C1-030', 'QRIS', 'Selesai', 6770000, 0, 6770000, 'Wati');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (151, 'T1/2026/10/0028', '2026-10-27', 'C1-029', 'QRIS', 'Selesai', 7035000, 0, 7035000, 'Bima');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (152, 'T1/2026/10/0029', '2026-10-30', 'C1-001', 'Tunai', 'Selesai', 3280000, 0, 3280000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (153, 'T1/2026/10/0030', '2026-10-30', 'C1-044', 'Tunai', 'Selesai', 185000, 0, 185000, 'Riko');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (154, 'T1/2026/11/0001', '2026-11-02', 'C1-010', 'Kartu Kredit', 'Selesai', 6495000, 0, 6495000, 'Wati');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (155, 'T1/2026/11/0002', '2026-11-02', 'C1-002', 'QRIS', 'Selesai', 770000, 0, 770000, 'Bima');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (156, 'T1/2026/11/0003', '2026-11-02', 'C1-025', 'Transfer Bank', 'Selesai', 8590000, 0, 8590000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (157, 'T1/2026/11/0004', '2026-11-04', 'C1-036', 'Tunai', 'Batal', 4235000, 0, 4235000, 'Riko');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (158, 'T1/2026/11/0005', '2026-11-05', 'C1-021', 'Kartu Kredit', 'Selesai', 4365000, 0, 4365000, 'Wati');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (159, 'T1/2026/11/0006', '2026-11-06', 'C1-039', 'Kartu Kredit', 'Selesai', 21900000, 440000, 21460000, 'Bima');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (160, 'T1/2026/11/0007', '2026-11-07', 'C1-039', 'QRIS', 'SELESAI', 3330000, 0, 3330000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (161, 'T1/2026/11/0008', '2026-11-08', 'C1-020', 'Tunai', 'Selesai', 1940000, 0, 1940000, 'Riko');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (162, 'T1/2026/11/0009', '2026-11-09', 'C1-025', 'Kartu Kredit', 'Selesai', 9210000, 0, 9210000, 'Wati');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (163, 'T1/2026/11/0010', '2026-11-10', 'C1-032', 'QRIS', 'Selesai', 5990000, 0, 5990000, 'Bima');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (164, 'T1/2026/11/0010', '2026-11-10', 'C1-032', 'QRIS', 'Selesai', 5990000, 0, 5990000, 'Bima');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (165, 'T1/2026/11/0011', '2026-11-11', 'C1-020', 'QRIS', 'Selesai', 2760000, 0, 2760000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (166, 'T1/2026/11/0012', '2026-11-12', 'C1-043', 'Transfer Bank', 'Retur', 8580000, 0, 8580000, 'Riko');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (167, 'T1/2026/11/0013', '2026-11-13', 'C1-020', 'TRF Bank', 'Selesai', 8950000, 0, 8950000, 'Wati');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (168, 'T1/2026/11/0014', '2026-11-15', 'C1-018', 'QRIS', 'Selesai', 14405000, 0, 14405000, 'Bima');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (169, 'T1/2026/11/0015', '2026-11-16', 'C1-036', 'Transfer Bank', 'Selesai', 610000, 0, 610000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (170, 'T1/2026/11/0016', '2026-11-17', 'C1-013', 'Kartu Kredit', 'Selesai', 0, 0, 0, 'Riko');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (171, 'T1/2026/11/0017', '2026-11-19', 'C1-040', 'Transfer Bank', 'Selesai', 6750000, 70000, 6680000, 'Wati');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (172, 'T1/2026/11/0018', '2026-11-20', 'C1-033', 'Kartu Kredit', 'Selesai', 3280000, 0, 3280000, 'Bima');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (173, 'T1/2026/11/0019', '2026-11-21', 'C1-022', 'QRIS', 'Selesai', 14720000, 0, 14720000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (174, 'T1/2026/11/0020', '2026-11-21', 'C1-011', 'Tunai', 'Done', 12480000, 0, 12480000, 'Riko');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (175, 'T1/2026/11/0021', '2026-11-22', 'C1-005', 'Tunai', 'Cancel', 185000, 0, 185000, 'Wati');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (176, 'T1/2026/11/0022', '2026-11-23', 'C1-028', 'QRIS', 'Selesai', 5540000, 0, 5540000, 'Bima');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (177, 'T1/2026/11/0023', '2026-11-23', 'C1-004', 'QRIS', 'Selesai', 3065000, 0, 3065000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (178, 'T1/2026/11/0024', '2026-11-25', 'C1-027', 'QRIS', 'Selesai', 1220000, 0, 1220000, 'Riko');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (179, 'T1/2026/11/0025', '2026-11-26', 'C1-019', 'Kartu Kredit', 'Selesai', 16805000, 0, 16805000, 'Wati');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (180, 'T1/2026/11/0026', '2026-11-27', 'C1-023', 'Tunai', 'Diproses', 14350000, 0, 14350000, 'Bima');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (181, 'T1/2026/11/0027', '2026-11-28', 'C1-028', 'qris', 'Diproses', 10950000, 0, 10950000, 'Dina');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (182, 'T1/2026/11/0028', '2026-11-28', 'C1-008', 'Transfer Bank', 'Diproses', 13675000, 0, 13675000, 'Riko');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (183, 'T1/2026/11/0029', '2026-11-28', 'C1-002', 'Transfer Bank', 'Diproses', 5435000, 0, 5435000, 'Wati');
INSERT INTO trx_penjualan (id_trx, no_nota, tgl_jual, kd_cust, metode_bayar, status_nota, total_kotor, potongan, total_netto, kasir) VALUES (184, 'T1/2026/11/0030', '2026-11-29', 'C1-043', 'QRIS', 'Diproses', 15430000, 235000, 15195000, 'Bima');

INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (1, 1, 'T1-TV-001', '  Smart TV LED 32 Inci HD  ', 3, 2280000, 0, 6840000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (2, 2, 'T1-TV-002', 'Smart TV LED 43 Inci 4K UHD', 1, 5510000, 0, 5510000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (3, 3, 'T1-TV-003', 'Smart TV LED 55 Inci 4K HDR', 1, 6900000, 0, 6900000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (4, 4, 'T1-TV-004', 'Soundbar Bluetooth 2.1 Subwoofer', 1, 1535000, 0, 1535000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (5, 4, 'T1-DP-012', 'Air Fryer 4.5 Liter Non-Stick', 1, 970000, 0, 970000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (6, 5, 'T1-AC-005', 'AC Split Standar 0.5 PK', 2, 3070000, 0, 6140000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (7, 6, 'T1-AC-006', 'AC Split Inverter 1 PK Hemat Daya', 1, 5855000, 0, 5855000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (8, 6, 'T1-DP-012', 'Air Fryer 4.5 Liter Non-Stick', 1, 970000, 0, 970000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (9, 7, 'T1-AC-007', 'Air Cooler Portable Tangki 10L', 2, 1295000, 0, 2590000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (10, 8, 'T1-AC-008', 'Kipas Angin Berdiri 16 Inci Remote', 2, 480000, 0, 960000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (11, 9, 'T1-DP-009', 'Rice Cooker Digital 1.8 Liter', 2, 670000, 25000, 1315000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (12, 9, 'T1-AK-021', 'UPS 650VA Backup Listrik Kantor', 1, 630000, 0, 630000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (13, 10, 'T1-DP-010', 'Kompor Induksi Satu Tungku 1800W', 2, 605000, 0, 1210000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (14, 11, 'T1-DP-011', 'Microwave Oven 20 Liter Digital', 1, 1440000, 0, 1440000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (15, 12, 'T1-DP-012', 'Air Fryer 4.5 Liter Non-Stick', 1, 970000, 0, 970000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (16, 13, 'T1-MK-013', 'Kulkas 2 Pintu No-Frost 210L', 1, 3605000, 0, 3605000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (17, 14, 'T1-MK-013', 'Kulkas 2 Pintu No-Frost 210L', 1, 3605000, 0, 3605000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (18, 15, 'T1-MK-014', 'Kulkas Inverter 2 Pintu 320L', 1, 4235000, 0, 4235000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (19, 16, 'T1-MK-015', 'KaryaHome  Mesin Cuci Top Loading 8 Kg', 2, 2760000, 0, 5520000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (20, 17, 'T1-MK-016', 'Mesin Cuci Front Loading Inverter 9 Kg', 1, 5540000, 0, 5540000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (21, 17, 'T1-AK-021', 'UPS 650VA Backup Listrik Kantor', 2, 630000, 25000, 1235000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (22, 18, 'T1-LP-017', 'Laptop Kerja 14 Inci Core i5 16GB/512GB', 1, 10950000, 0, 10950000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (23, 18, 'T1-AC-008', 'Kipas Angin Berdiri 16 Inci Remote', 2, 480000, 20000, 940000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (24, 19, 'T1-LP-018', 'Monitor IPS 24 Inci 100Hz Full HD', 1, 1690000, 0, 1690000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (25, 20, 'T1-LP-019', 'Printer Ink Tank All-in-One Wi-Fi', 2, 2670000, 105000, 5235000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (26, 21, 'T1-LP-020', 'Router Wi-Fi 6 Dual Band AX1800', 3, 770000, 45000, 2265000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (27, 21, 'T1-AC-006', 'AC Split Inverter 1 PK Hemat Daya', 1, 5855000, 0, 5855000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (28, 22, 'T1-AK-021', 'UPS 650VA Backup Listrik Kantor', 1, 630000, 0, 630000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (29, 22, 'T1-TV-004', 'Soundbar Bluetooth 2.1 Subwoofer', 3, 1535000, 90000, 4515000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (30, 22, 'T1-DP-011', 'Microwave Oven 20 Liter Digital', 2, 1440000, 60000, 2820000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (31, 23, 'T1-AK-022', 'Stabilizer Tegangan 1000VA Digital', 1, 610000, 0, 610000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (32, 24, 'T1-AK-023', 'Stop Kontak 6 Lubang Surge Protector', 1, 185000, 0, 185000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (33, 24, 'T1-LP-020', 'Router Wi-Fi 6 Dual Band AX1800', 2, 770000, 0, 1540000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (34, 25, 'T1-AK-024', 'Kabel HDMI 2.1 Braided 2 Meter', 1, 100000, 0, 100000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (35, 26, 'T1-DP-012', 'Air Fryer 4.5 Liter Non-Stick', 1, 970000, 0, 970000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (36, 26, 'T1-LP-019', 'Printer Ink Tank All-in-One Wi-Fi', 1, 2670000, 0, 2670000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (37, 26, 'T1-LP-017', 'Laptop Kerja 14 Inci Core i5 16GB/512GB', 1, 10950000, 0, 10950000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (38, 27, 'T1-DP-011', 'Microwave Oven 20 Liter Digital', 1, 1440000, 0, 1440000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (39, 27, 'T1-AK-024', 'Kabel HDMI 2.1 Braided 2 Meter', 1, 100000, 0, 100000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (40, 27, 'T1-AK-023', 'Stop Kontak 6 Lubang Surge Protector', 1, 185000, 0, 185000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (41, 28, 'T1-TV-003', 'Smart TV LED 55 Inci 4K HDR', 2, 6900000, 0, 13800000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (42, 28, 'T1-AC-006', 'AC Split Inverter 1 PK Hemat Daya', 1, 5855000, 0, 5855000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (43, 29, 'T1-DP-009', 'Rice Cooker Digital 1.8 Liter', 1, 670000, 0, 670000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (44, 29, 'T1-AC-005', 'AC SPLIT STANDAR 0.5 PK', 1, 3070000, 0, 3070000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (45, 30, 'T1-MK-014', 'KULKAS INVERTER 2 PINTU 320L', 1, 4235000, 0, 4235000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (46, 31, 'T1-DP-011', 'Microwave Oven 20 Liter Digital', 1, 1440000, 0, 1440000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (47, 32, 'T1-TV-002', 'Smart TV LED 43 Inci 4K UHD', 2, 5510000, 0, 11020000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (48, 33, 'T1-LP-020', 'Router Wi-Fi 6 Dual Band AX1800', 2, 770000, 0, 1540000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (49, 34, 'T1-AK-022', 'Stabilizer Tegangan 1000VA Digital', 2, 610000, 25000, 1195000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (50, 34, 'T1-MK-014', 'Kulkas Inverter 2 Pintu 320L', 1, 4235000, 0, 4235000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (51, 35, 'T1-AC-005', 'AC Split Standar 0.5 PK', 1, 3070000, 0, 3070000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (52, 35, 'T1-MK-016', 'Mesin Cuci Front Loading Inverter 9 Kg', 1, 5540000, 0, 5540000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (53, 36, 'T1-AC-005', 'AC Split Standar 0.5 PK', 3, 3070000, 0, 9210000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (54, 37, 'T1-MK-015', 'Mesin Cuci Top Loading 8 Kg', -1, 2760000, 0, -2760000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (55, 38, 'T1-AK-022', 'Stabilizer Tegangan 1000VA Digital', 2, 610000, 0, 1220000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (56, 39, 'T1-AC-006', 'AC Split Inverter 1 PK Hemat Daya', 1, 5855000, 0, 5855000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (57, 39, 'T1-TV-004', 'Soundbar Bluetooth 2.1 Subwoofer', 1, 1535000, 0, 1535000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (58, 40, 'T1-LP-018', 'Monitor IPS 24 Inci 100Hz Full HD', 1, 1690000, 0, 1690000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (59, 41, 'T1-AC-006', 'AC Split Inverter 1 PK Hemat Daya', 1, 5855000, 0, 5855000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (60, 42, 'T1-LP-018', 'Monitor IPS 24 Inci 100Hz Full HD', 1, 1690000, 0, 1690000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (61, 42, 'T1-AK-024', 'Kabel HDMI 2.1 Braided 2 Meter', 1, 100000, 0, 100000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (62, 43, 'T1-TV-002', 'Smart TV LED 43 Inci 4K UHD', 1, 5510000, 0, 5510000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (63, 43, 'T1-AK-021', '  UPS 650VA Backup Listrik Kantor  ', 2, 630000, 25000, 1235000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (64, 44, 'T1-MK-015', '  Mesin Cuci Top Loading 8 Kg  ', 1, 2760000, 0, 2760000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (65, 44, 'T1-AC-007', 'Air Cooler Portable Tangki 10L', 2, 1295000, 0, 2590000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (66, 45, 'T1-TV-004', 'Soundbar Bluetooth 2.1 Subwoofer', 2, 1535000, 60000, 3010000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (67, 45, 'T1-LP-018', 'Monitor IPS 24 Inci 100Hz Full HD', 3, 1690000, 100000, 4970000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (68, 46, 'T1-AC-007', 'Air Cooler Portable Tangki 10L', 1, 1295000, 0, 1295000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (69, 47, 'T1-AC-006', 'AC Split Inverter 1 PK Hemat Daya', 2, 5855000, 0, 11710000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (70, 47, 'T1-DP-011', 'Microwave Oven 20 Liter Digital', 1, 1440000, 0, 1440000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (71, 48, 'T1-AK-024', 'Kabel HDMI 2.1 Braided 2 Meter', 2, 100000, 0, 200000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (72, 49, 'T1-MK-014', 'Kulkas Inverter 2 Pintu 320L', 1, 4235000, 0, 4235000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (73, 50, 'T1-LP-020', 'Router Wi-Fi 6 Dual Band AX1800', 1, 770000, 0, 770000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (74, 51, 'T1-TV-002', 'Smart TV LED 43 Inci 4K UHD', 1, 5510000, 0, 5510000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (75, 51, 'T1-LP-019', 'Printer Ink Tank All-in-One Wi-Fi', 2, 2670000, 0, 5340000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (76, 52, 'T1-DP-009', 'Rice Cooker Digital 1.8 Liter', 3, 670000, 0, 2010000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (77, 53, 'T1-DP-010', 'Kompor Induksi Satu Tungku 1800W', 1, 605000, 0, 605000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (78, 54, 'T1-AK-024', 'Kabel HDMI 2.1 Braided 2 Meter', 2, 100000, 5000, 195000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (79, 55, 'T1-AK-023', 'Stop Kontak 6 Lubang Surge Protector', 1, 185000, 0, 185000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (80, 56, 'T1-MK-016', 'Mesin Cuci Front Loading Inverter 9 Kg', 2, 5540000, 220000, 10860000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (81, 56, 'T1-AC-007', 'Air Cooler Portable Tangki 10L', 1, 1295000, 0, 1295000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (82, 57, 'T1-MK-016', 'Mesin Cuci Front Loading Inverter 9 Kg', 2, 5540000, 220000, 10860000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (83, 57, 'T1-AC-007', 'Air Cooler Portable Tangki 10L', 1, 1295000, 0, 1295000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (84, 58, 'T1-MK-015', 'Mesin Cuci Top Loading 8 Kg', 2, 2760000, 110000, 5410000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (85, 59, 'T1-AC-008', 'KaryaHome  Kipas Angin Berdiri 16 Inci Remote', 1, 480000, 0, 480000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (86, 59, 'T1-AK-023', 'Stop Kontak 6 Lubang Surge Protector', 2, 185000, 5000, 365000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (87, 60, 'T1-AC-006', 'AC Split Inverter 1 PK Hemat Daya', 1, 5855000, 0, 5855000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (88, 60, 'T1-LP-017', 'Laptop Kerja 14 Inci Core i5 16GB/512GB', 1, 10950000, 0, 10950000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (89, 61, 'T1-LP-020', 'Router Wi-Fi 6 Dual Band AX1800', 1, 770000, 0, 770000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (90, 61, 'T1-MK-013', 'Kulkas 2 Pintu No-Frost 210L', 1, 3605000, 0, 3605000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (91, 62, 'T1-TV-004', 'Soundbar Bluetooth 2.1 Subwoofer', 3, 1535000, 0, 4605000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (92, 63, 'T1-LP-019', 'Printer Ink Tank All-in-One Wi-Fi', 2, 2670000, 0, 5340000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (93, 63, 'T1-LP-017', 'Laptop Kerja 14 Inci Core i5 16GB/512GB', 2, 10950000, 0, 21900000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (94, 64, 'T1-AC-008', 'Kipas Angin Berdiri 16 Inci Remote', 1, 480000, 0, 480000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (95, 65, 'T1-DP-011', 'Microwave Oven 20 Liter Digital', 2, 1440000, 0, 2880000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (96, 65, 'T1-LP-017', 'Laptop Kerja 14 Inci Core i5 16GB/512GB', 1, 10950000, 0, 10950000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (97, 66, 'T1-TV-002', 'Smart TV LED 43 Inci 4K UHD', 2, 5510000, 220000, 10800000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (98, 66, 'T1-LP-017', 'Laptop Kerja 14 Inci Core i5 16GB/512GB', 2, 10950000, 440000, 21460000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (99, 66, 'T1-TV-004', 'Soundbar Bluetooth 2.1 Subwoofer', 1, 1535000, 0, 1535000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (100, 67, 'T1-DP-009', 'Rice Cooker Digital 1.8 Liter', 1, 670000, 0, 670000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (101, 67, 'T1-AK-023', 'Stop Kontak 6 Lubang Surge Protector', 1, 185000, 0, 185000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (102, 67, 'T1-AK-024', 'Kabel HDMI 2.1 Braided 2 Meter', 1, 100000, 0, 100000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (103, 68, 'T1-MK-013', 'Kulkas 2 Pintu No-Frost 210L', 1, 3605000, 0, 3605000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (104, 68, 'T1-DP-010', 'Kompor Induksi Satu Tungku 1800W', 2, 605000, 25000, 1185000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (105, 69, 'T1-MK-013', 'Kulkas 2 Pintu No-Frost 210L', 1, 3605000, 0, 3605000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (106, 69, 'T1-AK-023', 'Stop Kontak 6 Lubang Surge Protector', 1, 185000, 0, 185000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (107, 70, 'T1-TV-003', 'Smart TV LED 55 Inci 4K HDR', 1, 0, 0, 0);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (108, 71, 'T1-AK-023', 'Stop Kontak 6 Lubang Surge Protector', 2, 185000, 0, 370000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (109, 72, 'T1-AC-006', 'AC Split Inverter 1 PK Hemat Daya', 2, 5855000, 0, 11710000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (110, 72, 'T1-MK-016', 'MESIN CUCI FRONT LOADING INVERTER 9 KG', 1, 5540000, 0, 5540000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (111, 72, 'T1-LP-018', 'Monitor IPS 24 Inci 100Hz Full HD', 1, 1690000, 0, 1690000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (112, 73, 'T1-AK-022', 'STABILIZER TEGANGAN 1000VA DIGITAL', 1, 610000, 0, 610000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (113, 73, 'T1-LP-017', 'Laptop Kerja 14 Inci Core i5 16GB/512GB', 1, 10950000, 0, 10950000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (114, 74, 'T1-DP-010', 'Kompor Induksi Satu Tungku 1800W', 1, 605000, 0, 605000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (115, 74, 'T1-MK-013', 'Kulkas 2 Pintu No-Frost 210L', 1, 3605000, 0, 3605000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (116, 75, 'T1-LP-019', 'Printer Ink Tank All-in-One Wi-Fi', 1, 2670000, 0, 2670000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (117, 75, 'T1-TV-001', 'Smart TV LED 32 Inci HD', 1, 2280000, 0, 2280000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (118, 76, 'T1-TV-003', 'Smart TV LED 55 Inci 4K HDR', 1, 6900000, 0, 6900000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (119, 76, 'T1-AK-023', 'Stop Kontak 6 Lubang Surge Protector', 2, 185000, 0, 370000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (120, 76, 'T1-MK-015', 'Mesin Cuci Top Loading 8 Kg', 2, 2760000, 0, 5520000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (121, 77, 'T1-AC-005', 'AC Split Standar 0.5 PK', 1, 3070000, 0, 3070000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (122, 78, 'T1-DP-009', 'Rice Cooker Digital 1.8 Liter', 1, 670000, 0, 670000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (123, 78, 'T1-TV-004', 'Soundbar Bluetooth 2.1 Subwoofer', 1, 1535000, 0, 1535000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (124, 79, 'T1-AK-022', 'Stabilizer Tegangan 1000VA Digital', 1, 610000, 0, 610000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (125, 80, 'T1-DP-010', 'Kompor Induksi Satu Tungku 1800W', 1, 605000, 0, 605000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (126, 80, 'T1-MK-016', 'Mesin Cuci Front Loading Inverter 9 Kg', 1, 5540000, 0, 5540000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (127, 81, 'T1-MK-016', 'Mesin Cuci Front Loading Inverter 9 Kg', 2, 5540000, 220000, 10860000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (128, 81, 'T1-MK-013', 'Kulkas 2 Pintu No-Frost 210L', 1, 3605000, 0, 3605000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (129, 82, 'T1-AK-023', 'Stop Kontak 6 Lubang Surge Protector', 1, 185000, 0, 185000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (130, 82, 'T1-LP-020', 'Router Wi-Fi 6 Dual Band AX1800', 1, 770000, 0, 770000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (131, 83, 'T1-AC-007', 'Air Cooler Portable Tangki 10L', 1, 1295000, 0, 1295000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (132, 84, 'T1-AC-005', 'AC Split Standar 0.5 PK', 2, 3070000, 0, 6140000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (133, 84, 'T1-DP-012', 'Air Fryer 4.5 Liter Non-Stick', 1, 970000, 0, 970000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (134, 84, 'T1-MK-016', 'Mesin Cuci Front Loading Inverter 9 Kg', 1, 5540000, 0, 5540000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (135, 85, 'T1-TV-002', 'Smart TV LED 43 Inci 4K UHD', 1, 5510000, 0, 5510000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (136, 86, 'T1-AC-008', 'Kipas Angin Berdiri 16 Inci Remote', 2, 480000, 20000, 940000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (137, 87, 'T1-AK-024', '  Kabel HDMI 2.1 Braided 2 Meter  ', 2, 100000, 5000, 195000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (138, 87, 'T1-DP-011', 'Microwave Oven 20 Liter Digital', 1, 1440000, 0, 1440000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (139, 88, 'T1-LP-020', 'Router Wi-Fi 6 Dual Band AX1800', 1, 770000, 0, 770000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (140, 89, 'T1-TV-002', 'Smart TV LED 43 Inci 4K UHD', 1, 5510000, 0, 5510000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (141, 89, 'T1-AC-008', 'Kipas Angin Berdiri 16 Inci Remote', 1, 480000, 0, 480000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (142, 89, 'T1-DP-009', 'Rice Cooker Digital 1.8 Liter', 2, 670000, 25000, 1315000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (143, 90, 'T1-TV-004', 'Soundbar Bluetooth 2.1 Subwoofer', 1, 1535000, 0, 1535000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (144, 91, 'T1-MK-015', 'Mesin Cuci Top Loading 8 Kg', 1, 2760000, 0, 2760000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (145, 91, 'T1-LP-017', 'Laptop Kerja 14 Inci Core i5 16GB/512GB', 2, 10950000, 440000, 21460000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (146, 92, 'T1-AK-022', 'Stabilizer Tegangan 1000VA Digital', 2, 610000, 25000, 1195000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (147, 92, 'T1-TV-004', 'Soundbar Bluetooth 2.1 Subwoofer', 1, 1535000, 0, 1535000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (148, 92, 'T1-MK-016', 'Mesin Cuci Front Loading Inverter 9 Kg', 2, 5540000, 220000, 10860000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (149, 93, 'T1-AK-023', 'Stop Kontak 6 Lubang Surge Protector', 1, 185000, 0, 185000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (150, 94, 'T1-MK-015', 'Mesin Cuci Top Loading 8 Kg', 1, 2760000, 0, 2760000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (151, 94, 'T1-AK-022', 'Stabilizer Tegangan 1000VA Digital', 1, 610000, 0, 610000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (152, 94, 'T1-DP-009', 'Rice Cooker Digital 1.8 Liter', 1, 670000, 0, 670000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (153, 95, 'T1-AK-021', 'UPS 650VA Backup Listrik Kantor', 2, 630000, 0, 1260000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (154, 95, 'T1-DP-010', 'Kompor Induksi Satu Tungku 1800W', 1, 605000, 0, 605000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (155, 96, 'T1-TV-003', 'Smart TV LED 55 Inci 4K HDR', 1, 6900000, 0, 6900000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (156, 96, 'T1-TV-002', 'Smart TV LED 43 Inci 4K UHD', 1, 5510000, 0, 5510000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (157, 96, 'T1-AC-006', 'AC Split Inverter 1 PK Hemat Daya', 1, 5855000, 0, 5855000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (158, 97, 'T1-LP-020', 'Router Wi-Fi 6 Dual Band AX1800', 3, 770000, 45000, 2265000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (159, 97, 'T1-DP-011', 'Microwave Oven 20 Liter Digital', 1, 1440000, 0, 1440000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (160, 98, 'T1-TV-003', 'Smart TV LED 55 Inci 4K HDR', 1, 6900000, 0, 6900000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (161, 98, 'T1-TV-004', 'Soundbar Bluetooth 2.1 Subwoofer', 3, 1535000, 90000, 4515000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (162, 99, 'T1-LP-020', 'Router Wi-Fi 6 Dual Band AX1800', 1, 770000, 0, 770000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (163, 99, 'T1-TV-003', 'Smart TV LED 55 Inci 4K HDR', 1, 6900000, 0, 6900000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (164, 100, 'T1-TV-004', 'Soundbar Bluetooth 2.1 Subwoofer', 1, 1535000, 0, 1535000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (165, 100, 'T1-AC-008', 'KaryaHome  Kipas Angin Berdiri 16 Inci Remote', 1, 480000, 0, 480000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (166, 100, 'T1-LP-017', 'Laptop Kerja 14 Inci Core i5 16GB/512GB', 3, 10950000, 655000, 32195000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (167, 101, 'T1-AK-021', 'Voltara  UPS 650VA Backup Listrik Kantor', 1, 630000, 0, 630000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (168, 102, 'T1-TV-001', 'Smart TV LED 32 Inci HD', 1, 2280000, 0, 2280000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (169, 102, 'T1-LP-020', 'Router Wi-Fi 6 Dual Band AX1800', 1, 770000, 0, 770000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (170, 102, 'T1-TV-003', 'Smart TV LED 55 Inci 4K HDR', 3, 6900000, 0, 20700000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (171, 103, 'T1-MK-013', 'Kulkas 2 Pintu No-Frost 210L', 2, 3605000, 145000, 7065000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (172, 103, 'T1-AK-022', 'Stabilizer Tegangan 1000VA Digital', 1, 610000, 0, 610000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (173, 104, 'T1-TV-001', 'Smart TV LED 32 Inci HD', 1, 2280000, 0, 2280000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (174, 105, 'T1-TV-003', 'Smart TV LED 55 Inci 4K HDR', 1, 6900000, 0, 6900000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (175, 105, 'T1-MK-015', 'Mesin Cuci Top Loading 8 Kg', 2, 2760000, 0, 5520000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (176, 106, 'T1-MK-014', 'Kulkas Inverter 2 Pintu 320L', 2, 4235000, 0, 8470000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (177, 106, 'T1-AC-006', 'AC Split Inverter 1 PK Hemat Daya', 1, 5855000, 0, 5855000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (178, 107, 'T1-MK-014', 'Kulkas Inverter 2 Pintu 320L', 2, 4235000, 0, 8470000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (179, 108, 'T1-TV-004', 'Soundbar Bluetooth 2.1 Subwoofer', 1, 1535000, 0, 1535000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (180, 108, 'T1-DP-011', 'Microwave Oven 20 Liter Digital', 1, 1440000, 0, 1440000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (181, 108, 'T1-TV-002', 'Smart TV LED 43 Inci 4K UHD', 1, 5510000, 0, 5510000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (182, 109, 'T1-DP-010', 'Kompor Induksi Satu Tungku 1800W', 2, 605000, 25000, 1185000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (183, 109, 'T1-MK-016', 'Mesin Cuci Front Loading Inverter 9 Kg', 1, 5540000, 0, 5540000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (184, 110, 'T1-LP-017', 'Laptop Kerja 14 Inci Core i5 16GB/512GB', 1, 10950000, 0, 10950000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (185, 110, 'T1-MK-016', 'Mesin Cuci Front Loading Inverter 9 Kg', 2, 5540000, 0, 11080000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (186, 110, 'T1-DP-010', 'Kompor Induksi Satu Tungku 1800W', 1, 605000, 0, 605000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (187, 111, 'T1-DP-010', 'Kompor Induksi Satu Tungku 1800W', 1, 605000, 0, 605000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (188, 112, 'T1-DP-010', 'Kompor Induksi Satu Tungku 1800W', 1, 605000, 0, 605000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (189, 113, 'T1-DP-009', 'Rice Cooker Digital 1.8 Liter', 2, 670000, 25000, 1315000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (190, 114, 'T1-MK-014', 'Kulkas Inverter 2 Pintu 320L', 3, 4235000, 0, 12705000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (191, 114, 'T1-MK-016', 'Mesin Cuci Front Loading Inverter 9 Kg', 2, 5540000, 0, 11080000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (192, 114, 'T1-DP-012', 'AIR FRYER 4.5 L NON-STICK', 1, 970000, 0, 970000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (193, 115, 'T1-TV-002', 'Smart TV LED 43 Inci 4K UHD', 2, 5510000, 0, 11020000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (194, 115, 'T1-MK-016', 'MESIN CUCI FRONT LOADING INVERTER 9 KG', 1, 5540000, 0, 5540000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (195, 116, 'T1-TV-003', 'SMART TV LED 55 IN 4K HDR', 1, 6900000, 0, 6900000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (196, 116, 'T1-TV-001', 'Smart TV LED 32 Inci HD', 1, 2280000, 0, 2280000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (197, 117, 'T1-LP-017', 'Laptop Kerja 14 Inci Core i5 16GB/512GB', 1, 10950000, 0, 10950000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (198, 118, 'T1-AK-021', 'UPS 650VA Backup Listrik Kantor', 1, 630000, 0, 630000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (199, 119, 'T1-AC-007', 'Air Cooler Portable Tangki 10L', 1, 1295000, 0, 1295000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (200, 119, 'T1-AK-024', 'Kabel HDMI 2.1 Braided 2 Meter', 1, 100000, 0, 100000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (201, 120, 'T1-MK-014', 'Kulkas Inverter 2 Pintu 320L', 2, 4235000, 0, 8470000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (202, 120, 'T1-AC-005', 'AC Split Standar 0.5 PK', 2, 3070000, 0, 6140000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (203, 120, 'T1-AK-021', 'UPS 650VA Backup Listrik Kantor', 1, 630000, 0, 630000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (204, 121, 'T1-MK-013', 'Kulkas 2 Pintu No-Frost 210L', 2, 3605000, 0, 7210000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (205, 122, 'T1-AK-023', 'Stop Kontak 6 Lubang Surge Protector', 2, 185000, 0, 370000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (206, 122, 'T1-LP-019', 'Printer Ink Tank All-in-One Wi-Fi', 2, 2670000, 0, 5340000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (207, 123, 'T1-DP-012', 'Air Fryer 4.5 Liter Non-Stick', 1, 970000, 0, 970000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (208, 123, 'T1-MK-014', 'Kulkas Inverter 2 Pintu 320L', 1, 4235000, 0, 4235000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (209, 124, 'T1-AK-021', 'UPS 650VA Backup Listrik Kantor', 1, 630000, 0, 630000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (210, 124, 'T1-MK-015', 'Mesin Cuci Top Loading 8 Kg', 2, 2760000, 110000, 5410000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (211, 124, 'T1-LP-019', 'Printer Ink Tank All-in-One Wi-Fi', 1, 2670000, 0, 2670000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (212, 125, 'T1-DP-010', 'Kompor Induksi Satu Tungku 1800W', 1, 605000, 0, 605000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (213, 126, 'T1-AK-021', 'UPS 650VA Backup Listrik Kantor', 1, 630000, 0, 630000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (214, 126, 'T1-DP-012', 'Air Fryer 4.5 Liter Non-Stick', 1, 970000, 0, 970000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (215, 127, 'T1-LP-020', 'Router Wi-Fi 6 Dual Band AX1800', 2, 770000, 30000, 1510000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (216, 128, 'T1-MK-014', 'Kulkas Inverter 2 Pintu 320L', 3, 4235000, 255000, 12450000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (217, 128, 'T1-LP-017', 'Laptop Kerja 14 Inci Core i5 16GB/512GB', 2, 10950000, 440000, 21460000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (218, 129, 'T1-MK-013', 'Kulkas 2 Pintu No-Frost 210L', 2, 3605000, 145000, 7065000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (219, 129, 'T1-TV-002', '  Smart TV LED 43 Inci 4K UHD  ', 1, 5510000, 0, 5510000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (220, 130, 'T1-AK-021', '  UPS 650VA Backup Listrik Kantor  ', 3, 630000, 40000, 1850000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (221, 131, 'T1-MK-016', 'Mesin Cuci Front Loading Inverter 9 Kg', -1, 5540000, 0, -5540000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (222, 132, 'T1-TV-001', 'Smart TV LED 32 Inci HD', 1, 2280000, 0, 2280000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (223, 132, 'T1-AK-022', 'Stabilizer Tegangan 1000VA Digital', 3, 610000, 0, 1830000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (224, 133, 'T1-MK-016', 'Mesin Cuci Front Loading Inverter 9 Kg', 1, 5540000, 0, 5540000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (225, 133, 'T1-LP-018', 'Monitor IPS 24 Inci 100Hz Full HD', 1, 1690000, 0, 1690000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (226, 134, 'T1-TV-002', 'Smart TV LED 43 Inci 4K UHD', 1, 5510000, 0, 5510000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (227, 135, 'T1-LP-019', 'Printer Ink Tank All-in-One Wi-Fi', 1, 2670000, 0, 2670000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (228, 135, 'T1-DP-012', 'Air Fryer 4.5 Liter Non-Stick', 1, 970000, 0, 970000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (229, 136, 'T1-MK-013', 'Kulkas 2 Pintu No-Frost 210L', 3, 3605000, 215000, 10600000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (230, 136, 'T1-AC-007', 'Air Cooler Portable Tangki 10L', 1, 1295000, 0, 1295000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (231, 137, 'T1-DP-012', 'Air Fryer 4.5 Liter Non-Stick', 3, 970000, 0, 2910000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (232, 138, 'T1-AK-022', 'Stabilizer Tegangan 1000VA Digital', 1, 610000, 0, 610000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (233, 139, 'T1-AC-005', 'AC Split Standar 0.5 PK', 1, 3070000, 0, 3070000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (234, 139, 'T1-AC-006', 'AC Split Inverter 1 PK Hemat Daya', 2, 5855000, 0, 11710000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (235, 139, 'T1-MK-014', 'Kulkas Inverter 2 Pintu 320L', 2, 4235000, 0, 8470000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (236, 140, 'T1-MK-014', 'Kulkas Inverter 2 Pintu 320L', 2, 4235000, 170000, 8300000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (237, 140, 'T1-LP-020', 'Router Wi-Fi 6 Dual Band AX1800', 1, 770000, 0, 770000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (238, 141, 'T1-LP-018', 'Monitor IPS 24 Inci 100Hz Full HD', 2, 1690000, 70000, 3310000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (239, 142, 'T1-MK-013', 'Kulkas 2 Pintu No-Frost 210L', 1, 3605000, 0, 3605000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (240, 142, 'T1-AC-007', 'Air Cooler Portable Tangki 10L', 1, 1295000, 0, 1295000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (241, 143, 'T1-AK-022', 'Stabilizer Tegangan 1000VA Digital', 3, 610000, 35000, 1795000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (242, 143, 'T1-DP-011', 'KaryaHome  Microwave Oven 20 Liter Digital', 2, 1440000, 60000, 2820000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (243, 144, 'T1-MK-015', 'KaryaHome  Mesin Cuci Top Loading 8 Kg', 1, 2760000, 0, 2760000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (244, 144, 'T1-AC-008', 'Kipas Angin Berdiri 16 Inci Remote', 1, 480000, 0, 480000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (245, 145, 'T1-TV-001', 'Smart TV LED 32 Inci HD', 3, 2280000, 135000, 6705000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (246, 145, 'T1-AK-021', 'UPS 650VA Backup Listrik Kantor', 2, 630000, 25000, 1235000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (247, 145, 'T1-AC-008', 'Kipas Angin Berdiri 16 Inci Remote', 1, 480000, 0, 480000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (248, 146, 'T1-AC-007', 'Air Cooler Portable Tangki 10L', 1, 1295000, 0, 1295000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (249, 147, 'T1-TV-004', 'Soundbar Bluetooth 2.1 Subwoofer', 1, 1535000, 0, 1535000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (250, 148, 'T1-TV-002', 'Smart TV LED 43 Inci 4K UHD', 1, 5510000, 0, 5510000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (251, 148, 'T1-TV-003', 'Smart TV LED 55 Inci 4K HDR', 2, 6900000, 0, 13800000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (252, 149, 'T1-TV-002', 'Smart TV LED 43 Inci 4K UHD', 1, 5510000, 0, 5510000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (253, 149, 'T1-MK-016', 'Mesin Cuci Front Loading Inverter 9 Kg', 1, 5540000, 0, 5540000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (254, 150, 'T1-AK-021', 'UPS 650VA Backup Listrik Kantor', 1, 630000, 0, 630000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (255, 150, 'T1-AC-005', 'AC Split Standar 0.5 PK', 2, 3070000, 0, 6140000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (256, 151, 'T1-TV-002', 'Smart TV LED 43 Inci 4K UHD', 1, 5510000, 0, 5510000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (257, 151, 'T1-DP-012', 'Air Fryer 4.5 Liter Non-Stick', 1, 970000, 0, 970000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (258, 151, 'T1-AK-023', 'Stop Kontak 6 Lubang Surge Protector', 3, 185000, 0, 555000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (259, 152, 'T1-LP-020', 'Router Wi-Fi 6 Dual Band AX1800', 3, 770000, 0, 2310000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (260, 152, 'T1-DP-012', 'Air Fryer 4.5 Liter Non-Stick', 1, 970000, 0, 970000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (261, 153, 'T1-AK-023', 'Stop Kontak 6 Lubang Surge Protector', 1, 185000, 0, 185000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (262, 154, 'T1-TV-004', 'Soundbar Bluetooth 2.1 Subwoofer', 3, 1535000, 0, 4605000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (263, 154, 'T1-AK-021', 'UPS 650VA Backup Listrik Kantor', 3, 630000, 0, 1890000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (264, 155, 'T1-LP-020', 'Router Wi-Fi 6 Dual Band AX1800', 1, 770000, 0, 770000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (265, 156, 'T1-TV-003', 'Smart TV LED 55 Inci 4K HDR', 1, 6900000, 0, 6900000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (266, 156, 'T1-LP-018', 'Monitor IPS 24 Inci 100Hz Full HD', 1, 1690000, 0, 1690000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (267, 157, 'T1-MK-014', 'Kulkas Inverter 2 Pintu 320L', 1, 4235000, 0, 4235000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (268, 158, 'T1-AC-007', 'AIR COOLER PORTABLE TANGKI 10L', 1, 1295000, 0, 1295000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (269, 158, 'T1-AC-005', 'AC Split Standar 0.5 PK', 1, 3070000, 0, 3070000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (270, 159, 'T1-LP-017', 'Laptop Kerja 14 Inci Core i5 16GB/512GB', 2, 10950000, 440000, 21460000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (271, 160, 'T1-LP-018', 'Monitor IPS 24 Inci 100Hz Full HD', 1, 1690000, 0, 1690000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (272, 160, 'T1-DP-012', 'Air Fryer 4.5 Liter Non-Stick', 1, 970000, 0, 970000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (273, 160, 'T1-DP-009', 'Rice Cooker Digital 1.8 Liter', 1, 670000, 0, 670000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (274, 161, 'T1-DP-012', 'Air Fryer 4.5 Liter Non-Stick', 2, 970000, 0, 1940000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (275, 162, 'T1-AC-005', 'AC Split Standar 0.5 PK', 3, 3070000, 0, 9210000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (276, 163, 'T1-AC-008', 'Kipas Angin Berdiri 16 Inci Remote', 1, 480000, 0, 480000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (277, 163, 'T1-TV-002', 'Smart TV LED 43 Inci 4K UHD', 1, 5510000, 0, 5510000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (278, 164, 'T1-AC-008', 'Kipas Angin Berdiri 16 Inci Remote', 1, 480000, 0, 480000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (279, 164, 'T1-TV-002', 'Smart TV LED 43 Inci 4K UHD', 1, 5510000, 0, 5510000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (280, 165, 'T1-MK-015', 'Mesin Cuci Top Loading 8 Kg', 1, 2760000, 0, 2760000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (281, 166, 'T1-TV-002', 'Smart TV LED 43 Inci 4K UHD', 1, 5510000, 0, 5510000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (282, 166, 'T1-AC-005', 'AC Split Standar 0.5 PK', 1, 3070000, 0, 3070000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (283, 167, 'T1-AC-008', 'Kipas Angin Berdiri 16 Inci Remote', 1, 480000, 0, 480000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (284, 167, 'T1-MK-014', 'Kulkas Inverter 2 Pintu 320L', 2, 4235000, 0, 8470000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (285, 168, 'T1-DP-010', 'Kompor Induksi Satu Tungku 1800W', 1, 605000, 0, 605000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (286, 168, 'T1-TV-003', 'Smart TV LED 55 Inci 4K HDR', 2, 6900000, 0, 13800000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (287, 169, 'T1-AK-022', 'Stabilizer Tegangan 1000VA Digital', 1, 610000, 0, 610000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (288, 170, 'T1-DP-011', 'Microwave Oven 20 Liter Digital', 1, 0, 0, 0);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (289, 171, 'T1-MK-015', 'Mesin Cuci Top Loading 8 Kg', 1, 2760000, 0, 2760000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (290, 171, 'T1-AK-022', 'Stabilizer Tegangan 1000VA Digital', 1, 610000, 0, 610000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (291, 171, 'T1-LP-018', '  Monitor IPS 24 Inci 100Hz Full HD  ', 2, 1690000, 70000, 3310000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (292, 172, 'T1-AK-022', 'Stabilizer Tegangan 1000VA Digital', 1, 610000, 0, 610000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (293, 172, 'T1-LP-019', '  Printer Ink Tank All-in-One Wi-Fi  ', 1, 2670000, 0, 2670000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (294, 173, 'T1-TV-003', '  Smart TV LED 55 Inci 4K HDR  ', 1, 6900000, 0, 6900000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (295, 173, 'T1-MK-016', 'Mesin Cuci Front Loading Inverter 9 Kg', 1, 5540000, 0, 5540000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (296, 173, 'T1-TV-001', 'Smart TV LED 32 Inci HD', 1, 2280000, 0, 2280000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (297, 174, 'T1-AC-006', 'AC Split Inverter 1 PK Hemat Daya', 2, 5855000, 0, 11710000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (298, 174, 'T1-LP-020', 'Router Wi-Fi 6 Dual Band AX1800', 1, 770000, 0, 770000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (299, 175, 'T1-AK-023', 'Stop Kontak 6 Lubang Surge Protector', 1, 185000, 0, 185000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (300, 176, 'T1-MK-016', 'Mesin Cuci Front Loading Inverter 9 Kg', 1, 5540000, 0, 5540000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (301, 177, 'T1-DP-011', 'Microwave Oven 20 Liter Digital', 2, 1440000, 0, 2880000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (302, 177, 'T1-AK-023', 'Stop Kontak 6 Lubang Surge Protector', 1, 185000, 0, 185000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (303, 178, 'T1-AK-022', 'Stabilizer Tegangan 1000VA Digital', 2, 610000, 0, 1220000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (304, 179, 'T1-AK-023', 'Stop Kontak 6 Lubang Surge Protector', 1, 185000, 0, 185000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (305, 179, 'T1-MK-016', 'Mesin Cuci Front Loading Inverter 9 Kg', 3, 5540000, 0, 16620000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (306, 180, 'T1-TV-002', 'Smart TV LED 43 Inci 4K UHD', 1, 5510000, 0, 5510000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (307, 180, 'T1-DP-012', 'Air Fryer 4.5 Liter Non-Stick', 2, 970000, 0, 1940000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (308, 180, 'T1-TV-003', 'Smart TV LED 55 Inci 4K HDR', 1, 6900000, 0, 6900000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (309, 181, 'T1-LP-017', 'Laptop Kerja 14 Inci Core i5 16GB/512GB', 1, 10950000, 0, 10950000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (310, 182, 'T1-DP-012', 'Air Fryer 4.5 Liter Non-Stick', 1, 970000, 0, 970000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (311, 182, 'T1-MK-014', 'Kulkas Inverter 2 Pintu 320L', 3, 4235000, 0, 12705000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (312, 183, 'T1-MK-013', 'Kulkas 2 Pintu No-Frost 210L', 1, 3605000, 0, 3605000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (313, 183, 'T1-AK-022', 'Stabilizer Tegangan 1000VA Digital', 3, 610000, 0, 1830000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (314, 184, 'T1-AC-006', 'AC Split Inverter 1 PK Hemat Daya', 2, 5855000, 235000, 11475000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (315, 184, 'T1-TV-001', 'Smart TV LED 32 Inci HD', 1, 2280000, 0, 2280000);
INSERT INTO trx_penjualan_detail (id_det, id_trx, kd_barang, nama_barang_snap, qty, harga_sat, diskon_rp, subtotal) VALUES (316, 184, 'T1-DP-011', 'Microwave Oven 20 Liter Digital', 1, 1440000, 0, 1440000);

COMMIT;
