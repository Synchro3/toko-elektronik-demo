# Kunci Jawaban Anomali & Benchmark Harga POC SYNCHRO

Dokumen ini adalah acuan verifikasi untuk mengecek hasil **SYNCHRO Data Cleansing**, **SYNCHRO Data Quality**, **SYNCHRO Crawler**, dan **SYNCHRO Insight AI (harga atas & bawah)** pada paket data dummy 4 sumber.

## 1. Ringkasan Baris Mentah vs Bersih per Sumber

| Sumber Data | Format | Baris Mentah | Baris Bersih (Semua Status) | Baris Bersih (Selesai) | Omzet Bersih Selesai (IDR) |
|---|---|---:|---:|---:|---:|
| Toko 1 (MySQL) | `toko1_mysql.sql` | 184 header (316 detail) | 176 | 153 | Rp 1.103.330.000 |
| Toko 2 (Excel) | 6 file bulanan `.xlsx` | 194 | 186 | 171 | Rp 562.670.000 |
| Toko 3 (PostgreSQL) | `toko3_postgresql.sql` | 154 order (248 item) | 146 | 132 | Rp 366.155.000 |
| Marketplace Web | `marketplace-web/` | 24 produk (120 penawaran) | 24 produk | N/A (katalog harga) | N/A |

### Aturan Disposisi Pembersihan (Ground Truth)
- **Buang / Karantina:** baris duplikat (pertahankan kemunculan pertama), baris kosong Excel, serta baris numerik cacat (`qty <= 0` atau harga `0`).
- **Perbaikan Otomatis (baris dipertahankan):** hitung ulang selisih total dari penjumlahan item, normalisasi format tanggal ke `YYYY-MM-DD`, parsing teks rupiah ke integer, trim spasi & kapitalisasi, standardisasi kota/status/pembayaran/telepon, lookup `Kode_Pabrikan` Toko 2 lewat `Daftar_Harga_Toko2`, dan resolusi 3 unit tanpa `mpn_code` di Toko 3 lewat nama + merek.

## 2. Daftar Anomali Data Kotor per Sumber

### Toko 1 (MySQL): `toko-1-mysql/toko1_mysql.sql`
- **Duplikat `no_nota` (4 pasang):** T1/2026/06/0013, T1/2026/07/0025, T1/2026/09/0019, T1/2026/11/0010 (header beserta baris detail ikut tergandakan).
- **Selisih hitung `total_netto` (3 faktur):** T1/2026/06/0023 (tercatat Rp 1.750.000, seharusnya Rp 1.725.000), T1/2026/08/0029 (tercatat Rp 24.170.000, seharusnya Rp 24.220.000), T1/2026/10/0022 (tercatat Rp 8.520.000, seharusnya Rp 8.420.000).
- **Kuantitas negatif `qty = -1` (2 faktur tunggal):** T1/2026/07/0006, T1/2026/10/0008.
- **Harga satuan nol `harga_sat = 0` (2 faktur tunggal):** T1/2026/08/0008, T1/2026/11/0016.
- **Ketidakseragaman teks & kontak:** 5 pelanggan kota tidak baku/NULL, 10 format HP campur/kosong, 19 variasi status (`SELESAI`, `Done`, `Cancel`), 10 variasi metode bayar (`TRF Bank`, `transfer bank`, `qris`), 23 variasi penulisan `nama_barang_snap`, dan 2 inkonsistensi merek di `mst_barang`.

### Toko 2 (Excel): `toko-2-excel/sales_toko2_2026_06.xlsx` s.d. `2026_11.xlsx`
- **Format tanggal campur:** 24 baris `DD/MM/YYYY` dan 12 baris `DD-Mon-YYYY`.
- **Angka rupiah tersimpan sebagai teks:** 15 baris (contoh `1,545,000`).
- **Baris duplikat persis (6 baris, 1 per file bulanan):** T2-202606-0001, T2-202607-0001, T2-202608-0001, T2-202609-0001, T2-202610-0001, T2-202611-0001.
- **Baris pemisah kosong (2 baris):** terdapat di `sales_toko2_2026_07.xlsx` dan `sales_toko2_2026_10.xlsx`.
- **Kolom kosong / placeholder:** 10 baris `Kode_Pabrikan` kosong/`-` (dapat dipulihkan lewat `Daftar_Harga_Toko2`), 8 baris `Kota` kosong/`-`/`N/A`, dan 4 baris `Cara_Bayar` kosong.
- **Selisih hitung `Total_Bayar` (4 baris):** T2-202606-0011 (tercatat Rp 2.910.000, seharusnya Rp 2.860.000), T2-202607-0019 (tercatat Rp 17.385.000, seharusnya Rp 17.415.000), T2-202609-0020 (tercatat Rp 2.035.000, seharusnya Rp 1.960.000), T2-202611-0009 (tercatat Rp 2.315.000, seharusnya Rp 2.340.000).

### Toko 3 (PostgreSQL): `toko-3-postgresql/toko3_postgresql.sql`
- **Duplikat `work_order_no` (4 pasang):** WO-T3-202606-0012, WO-T3-202607-0023, WO-T3-202609-0021, WO-T3-202611-0010 (order beserta baris item ikut tergandakan).
- **Selisih hitung `grand_total_idr` (3 order):** WO-T3-202606-0020 (tercatat Rp 1.730.000, seharusnya Rp 1.695.000), WO-T3-202608-0024 (tercatat Rp 880.000, seharusnya Rp 925.000), WO-T3-202610-0022 (tercatat Rp 4.595.000, seharusnya Rp 4.520.000).
- **Kuantitas tidak valid `qty <= 0` (2 order tunggal):** WO-T3-202607-0007 (qty=0), WO-T3-202610-0010 (qty=-1).
- **Harga satuan nol `unit_price_idr = 0` (2 order tunggal):** WO-T3-202608-0009, WO-T3-202611-0015.
- **Unit kanonik dengan `mpn_code = NULL` (3 SKU, terpisah dari outlier harga):** SVC-UNIT-001 (Smart TV LED 32 Inci HD -> seharusnya `LP-TV32HD`), SVC-UNIT-005 (Rice Cooker Digital 1.8 Liter -> seharusnya `KH-RC18DIG`), SVC-UNIT-009 (Monitor IPS 24 Inci 100Hz Full HD -> seharusnya `LP-MON24FHD`).
- **Ketidakseragaman teks & kontak:** 12 format telepon campur/terlalu pendek/NULL, 5 variasi kota (`Kota Surabaya`, `sby`, NULL), dan 42 variasi status (`Completed`, `SELESAI`, `Cancelled`, `In Progress`).

## 3. Kunci Jawaban SYNCHRO Insight AI (Harga Atas & Harga Bawah)

### Target Temuan OVERPRICED (3 SKU di atas Harga Atas Pasar)
| MPN | Produk | Harga Atas Marketplace | Harga Toko 1 | Harga Toko 2 | Harga Toko 3 |
|---|---|---:|---:|---:|---:|
| `LP-TV43UHD` | Smart TV LED 43 Inci 4K UHD | Rp 4.650.000 | Rp 5.510.000 | Rp 5.465.000 | Tidak dijual |
| `DJ-AC10INV` | AC Split Inverter 1 PK Hemat Daya | Rp 4.940.000 | Rp 5.855.000 | Rp 5.805.000 | Rp 5.880.000 |
| `NT-LP14I5` | Laptop Kerja 14 Inci Core i5 16GB/512GB | Rp 9.240.000 | Rp 10.950.000 | Rp 10.855.000 | Tidak dijual |

### Target Temuan UNDERPRICED (3 SKU di bawah Harga Bawah Pasar)
| MPN | Produk | Harga Modal | Harga Bawah Marketplace | Harga Toko 1 | Harga Toko 2 | Harga Toko 3 |
|---|---|---:|---:|---:|---:|---:|
| `KH-DP1800` | Kompor Induksi Satu Tungku 1800W | Rp 565.000 | Rp 685.000 | Rp 605.000 | Rp 595.000 | Tidak dijual |
| `DJ-MK320I` | Kulkas Inverter 2 Pintu 320L | Rp 4.050.000 | Rp 4.815.000 | Rp 4.235.000 | Rp 4.190.000 | Rp 4.260.000 |
| `VL-UPS650` | UPS 650VA Backup Listrik Kantor | Rp 665.000 | Rp 725.000 | Rp 630.000 | Rp 635.000 | Tidak dijual |

### Benchmark Lengkap 24 Produk Kanonik
| MPN | Produk | Harga Bawah | Harga Rata-rata | Harga Atas | Toko 1 | Toko 2 | Toko 3 | Flag Insight AI |
|---|---|---:|---:|---:|---:|---:|---:|---|
| `LP-TV32HD` | Smart TV LED 32 Inci HD | Rp 2.035.000 | Rp 2.238.000 | Rp 2.455.000 | Rp 2.280.000 | Rp 2.270.000 | Rp 2.285.000 | `NORMAL` |
| `LP-TV43UHD` | Smart TV LED 43 Inci 4K UHD | Rp 3.860.000 | Rp 4.242.000 | Rp 4.650.000 | Rp 5.510.000 | Rp 5.465.000 | - | `OVERPRICED` |
| `NT-TV55HDR` | Smart TV LED 55 Inci 4K HDR | Rp 6.165.000 | Rp 6.780.000 | Rp 7.435.000 | Rp 6.900.000 | Rp 6.890.000 | Rp 6.905.000 | `NORMAL` |
| `AP-SB210W` | Soundbar Bluetooth 2.1 Subwoofer | Rp 1.370.000 | Rp 1.505.000 | Rp 1.650.000 | Rp 1.535.000 | Rp 1.545.000 | - | `NORMAL` |
| `DJ-AC05STD` | AC Split Standar 0.5 PK | Rp 2.745.000 | Rp 3.015.000 | Rp 3.305.000 | Rp 3.070.000 | Rp 3.060.000 | Rp 3.075.000 | `NORMAL` |
| `DJ-AC10INV` | AC Split Inverter 1 PK Hemat Daya | Rp 4.095.000 | Rp 4.504.000 | Rp 4.940.000 | Rp 5.855.000 | Rp 5.805.000 | Rp 5.880.000 | `OVERPRICED` |
| `KH-COOL10L` | Air Cooler Portable Tangki 10L | Rp 1.155.000 | Rp 1.271.000 | Rp 1.395.000 | Rp 1.295.000 | Rp 1.285.000 | - | `NORMAL` |
| `KH-FAN16R` | Kipas Angin Berdiri 16 Inci Remote | Rp 430.000 | Rp 471.000 | Rp 515.000 | Rp 480.000 | Rp 490.000 | - | `NORMAL` |
| `KH-RC18DIG` | Rice Cooker Digital 1.8 Liter | Rp 600.000 | Rp 657.000 | Rp 720.000 | Rp 670.000 | Rp 660.000 | Rp 675.000 | `NORMAL` |
| `KH-DP1800` | Kompor Induksi Satu Tungku 1800W | Rp 685.000 | Rp 753.000 | Rp 825.000 | Rp 605.000 | Rp 595.000 | - | `UNDERPRICED` |
| `KH-MW20DIG` | Microwave Oven 20 Liter Digital | Rp 1.285.000 | Rp 1.411.000 | Rp 1.545.000 | Rp 1.440.000 | Rp 1.430.000 | Rp 1.445.000 | `NORMAL` |
| `NT-AF45NS` | Air Fryer 4.5 Liter Non-Stick | Rp 865.000 | Rp 951.000 | Rp 1.045.000 | Rp 970.000 | Rp 980.000 | - | `NORMAL` |
| `DJ-MK210NF` | Kulkas 2 Pintu No-Frost 210L | Rp 3.220.000 | Rp 3.539.000 | Rp 3.880.000 | Rp 3.605.000 | Rp 3.595.000 | Rp 3.610.000 | `NORMAL` |
| `DJ-MK320I` | Kulkas Inverter 2 Pintu 320L | Rp 4.815.000 | Rp 5.293.000 | Rp 5.800.000 | Rp 4.235.000 | Rp 4.190.000 | Rp 4.260.000 | `UNDERPRICED` |
| `KH-WM8TOP` | Mesin Cuci Top Loading 8 Kg | Rp 2.465.000 | Rp 2.711.000 | Rp 2.975.000 | Rp 2.760.000 | Rp 2.750.000 | - | `NORMAL` |
| `NT-WM9FRT` | Mesin Cuci Front Loading Inverter 9 Kg | Rp 4.950.000 | Rp 5.441.000 | Rp 5.965.000 | Rp 5.540.000 | Rp 5.550.000 | - | `NORMAL` |
| `NT-LP14I5` | Laptop Kerja 14 Inci Core i5 16GB/512GB | Rp 7.670.000 | Rp 8.431.000 | Rp 9.240.000 | Rp 10.950.000 | Rp 10.855.000 | - | `OVERPRICED` |
| `LP-MON24FHD` | Monitor IPS 24 Inci 100Hz Full HD | Rp 1.510.000 | Rp 1.660.000 | Rp 1.820.000 | Rp 1.690.000 | Rp 1.700.000 | Rp 1.695.000 | `NORMAL` |
| `NT-PRN310W` | Printer Ink Tank All-in-One Wi-Fi | Rp 2.385.000 | Rp 2.624.000 | Rp 2.875.000 | Rp 2.670.000 | Rp 2.660.000 | Rp 2.675.000 | `NORMAL` |
| `AP-AX1800` | Router Wi-Fi 6 Dual Band AX1800 | Rp 690.000 | Rp 757.000 | Rp 830.000 | Rp 770.000 | Rp 780.000 | - | `NORMAL` |
| `VL-UPS650` | UPS 650VA Backup Listrik Kantor | Rp 725.000 | Rp 799.000 | Rp 875.000 | Rp 630.000 | Rp 635.000 | - | `UNDERPRICED` |
| `VL-STV1000` | Stabilizer Tegangan 1000VA Digital | Rp 545.000 | Rp 600.000 | Rp 660.000 | Rp 610.000 | Rp 620.000 | Rp 615.000 | `NORMAL` |
| `VL-SRG6L` | Stop Kontak 6 Lubang Surge Protector | Rp 165.000 | Rp 179.000 | Rp 195.000 | Rp 185.000 | Rp 175.000 | Rp 190.000 | `NORMAL` |
| `AP-HDMI21` | Kabel HDMI 2.1 Braided 2 Meter | Rp 85.000 | Rp 95.000 | Rp 105.000 | Rp 100.000 | Rp 100.000 | - | `NORMAL` |
