# Paket Data Dummy 4 Sumber untuk Testing POC SYNCHRO

Paket data dummy statis ini dirancang langsung mengikuti alur sumber data pada diagram testing POC SYNCHRO:

1. **Toko Elektronik (Toko 1):** `toko-1-mysql/toko1_mysql.sql` (database **MySQL 8.0+**)
2. **Elektronik (Toko 2):** `toko-2-excel/sales_toko2_2026_06.xlsx` s.d. `sales_toko2_2026_11.xlsx` (kumpulan file **Excel**)
3. **Service Elektronik (Toko 3):** `toko-3-postgresql/toko3_postgresql.sql` (database **PostgreSQL 14+**)
4. **Marketplace Produk Elektronik (Website):** `marketplace-web/` (**PasarVolt**, 31 halaman HTML statis ramah crawler + JSON-LD + `sitemap.xml`)

Ketiga sumber toko sengaja menyertakan **anomali data kotor terkendali** untuk menguji **SYNCHRO Data Cleansing** dan **SYNCHRO Data Quality**, sementara katalog Marketplace menyertakan 5 penjual per produk dengan sebaran **harga bawah** dan **harga atas** untuk menguji **SYNCHRO Crawler** dan **SYNCHRO Insight AI**.

Seluruh kunci jawaban anomali, jumlah baris mentah vs bersih, dan 6 SKU target benchmark harga (`3 OVERPRICED`, `3 UNDERPRICED`) terdokumentasi di `ANOMALI_POC.md` dan `manifest/poc_ground_truth.json`.

## Cara Menggunakan

### 1. Impor Database Toko 1 (MySQL 8)
```bash
mysql -u root -p < toko-1-mysql/toko1_mysql.sql
```
Database `toko_elektronik_1` otomatis dibuat berisi 5 tabel (`mst_kategori`, `mst_barang`, `mst_customer`, `trx_penjualan`, `trx_penjualan_detail`) dan view siap tarik `v_sales_report_toko1`.

### 2. Gunakan File Excel Toko 2
Arahkan **SYNCHRO Connect** ke folder `toko-2-excel/` (non-rekursif) agar membaca tepat 6 file bulanan (`sales_toko2_2026_06.xlsx` sampai `sales_toko2_2026_11.xlsx`). Bila hanya ingin menguji satu file sekaligus, gunakan file rekap terpisah di `toko-2-excel/rekap_opsional/sales_toko2_gabungan_2026.xlsx` (jangan ditarik bersamaan dengan 6 file bulanan agar tidak ganda).

### 3. Impor Database Service Elektronik Toko 3 (PostgreSQL 14+)
```bash
createdb service_elektronik_toko3
psql -v ON_ERROR_STOP=1 -d service_elektronik_toko3 -f toko-3-postgresql/toko3_postgresql.sql
```
Berisi 6 tabel (`ref_service_categories`, `inv_items`, `crm_clients`, `svc_technicians`, `svc_sales_orders`, `svc_order_items`) dan view siap tarik `v_sales_report_toko3`.

### 4. Jalankan / Crawl Website Marketplace (`marketplace-web/`)
- **Buka langsung di browser:** klik ganda `marketplace-web/index.html`.
- **Sajikan via HTTP lokal untuk SYNCHRO Crawler:**
  ```bash
  python3 -m http.server 8080 --directory marketplace-web
  ```
  URL awal crawler: `http://localhost:8080/index.html` atau `http://localhost:8080/sitemap.xml` (31 URL HTML statis yang seluruh atribut produk dan harga penjualnya terbaca tanpa JavaScript).
- **Ubah base URL `sitemap.xml` dan JSON-LD (opsional):**
  ```bash
  python3 scripts/generate_poc_sources.py --base-url http://host-anda:8080
  ```

## Verifikasi Otomatis

```bash
python3 scripts/generate_poc_sources.py
python3 -m unittest discover -s tests -v
node tests/verify_marketplace_browser.mjs
```
