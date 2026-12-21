# Desain Paket Data Demo Toko Elektronik: Sinar Daya Elektronik

Tanggal: 2026-12-16
Status: Menunggu persetujuan pengguna

## 1. Tujuan dan Konteks

Membangun satu paket data dummy toko elektronik yang sepenuhnya statis (hanya baca, tanpa fitur tambah, ubah, atau hapus) untuk kebutuhan demonstrasi ke klien dan bahan riset mendalam. Seluruh data dihasilkan dari satu sumber deterministik agar versi database, versi Excel, dan versi website statis memiliki jumlah baris, relasi, dan total nilai yang 100% identik.

### Target Utama (Goals)
- Menyediakan tiga format data yang selaras penuh:
  1. Database relasional SQLite siap pakai (`database/toko_elektronik.db`) beserta skrip SQL standar (`database/schema_and_seed.sql`).
  2. Workbook Excel asli (`excel/toko_elektronik.xlsx`) dengan sheet terpisah per tabel serta sheet `Ringkasan` yang memakai rumus Excel aktif.
  3. Website statis ringan (`index.html`, `assets/styles.css`, `assets/app.js`, `data/store-data.js`) yang langsung terbuka lewat klik ganda `index.html` di browser tanpa server maupun proses build.
- Menyajikan pola data operasional 6 bulan penuh (Juni 2026 sampai November 2026) yang cukup kaya untuk riset bisnis: variasi margin antar kategori, kondisi stok aman/menipis/habis, transaksi multi-barang, variasi metode bayar dan kanal penjualan, serta status pesanan (`Selesai`, `Diproses`, `Dibatalkan`, `Retur`).
- Menjaga antarmuka tetap ringan, rapi, responsif di ponsel hingga desktop, dapat dioperasikan penuh dengan keyboard, dan lolos standar kontras WCAG AA di mode terang maupun mode gelap.

### Di Luar Cakupan (Non-Goals)
- Fitur CRUD (tambah, edit, hapus data), form pemesanan, keranjang belanja, atau autentikasi pengguna.
- Backend API, server database aktif, framework frontend berat, atau mesin SQL WebAssembly (`sql.js`) di browser.
- Bagian halaman marketing (testimoni, FAQ umum, kartu paket harga, logo klien fiktif).

### Hal yang Harus Dihindari (Anti-Goals)
- Perbedaan angka atau jumlah baris antara file Excel, database SQLite, skrip SQL, dan tampilan website.
- Website gagal memuat data saat dibuka langsung lewat protokol `file://` (misalnya gagal karena CORS pada `fetch()`).
- Angka ringkasan di-hardcode di HTML alih-alih dihitung langsung dari dataset.
- Tampilan generik template AI (gradien biru-ungu, kartu seragam berlebihan, tombol mati tanpa fungsi, kontras warna tidak terverifikasi, atau ketiadaan status kosong/muat/galat).

## 2. Batasan Teknis

- **Generator tanpa dependensi eksternal:** Skrip `scripts/generate_demo_data.py` ditulis memakai pustaka standar Python 3 (`sqlite3`, `json`, `random`, `zipfile`, `xml.sax.saxutils`, `datetime`) sehingga dapat dijalankan ulang di mesin macOS/Linux/Windows tanpa perlu instalasi `pip` atau `npm`.
- **Pembukaan statis `file://`:** Website memuat data melalui `<script src="data/store-data.js"></script>` yang mengekspor objek `window.STORE_DATA`, sehingga langsung jalan baik melalui klik ganda `index.html` maupun melalui server HTTP statis. File `data/store-data.json` juga dihasilkan secara terpisah untuk kebutuhan riset dengan Python/JQ/tools lain.
- **Tahan offline:** Font `Plus Jakarta Sans` dan `IBM Plex Mono` dimuat secara opsional, dengan fallback font sistem yang tetap menjaga perataan angka tabular (`font-variant-numeric: tabular-nums`) apabila demo dilakukan tanpa koneksi internet.
- **Transparansi data demo:** Seluruh tampilan dan dokumen memakai label `Data Demo` secara jelas agar klien langsung memahami bahwa angka yang tampil adalah data simulasi.

## 3. Pendekatan yang Dipertimbangkan

1. **Paket Relasional Utuh (Dipilih):** 5 tabel relasional yang sinkron di SQLite `.db`, skrip `.sql`, Excel `.xlsx` dengan rumus aktif, dan website statis HTML/CSS/JS murni tanpa server. Dipilih karena paling seimbang antara kedalaman data untuk riset dan kemudahan membuka demo di perangkat mana pun tanpa instalasi.
2. **Paket Ringkas Minimalis (Ditolak):** Hanya 3 tabel datar dengan puluhan baris tanpa rumus Excel. Terlalu dangkal untuk riset relasi multi-barang per transaksi atau analisis tren bulanan.
3. **Paket Relasional + SQL di Browser via `sql.js` (Ditolak):** Menambah beban WebAssembly >1 MB dan mewajibkan server HTTP lokal karena aturan CORS browser pada protokol `file://`, bertentangan dengan kebutuhan statis yang sesederhana mungkin.

## 4. Arsitektur File Proyek

```text
toko-elektronik/
├── DESIGN.md
├── README.md
├── index.html
├── assets/
│   ├── styles.css
│   └── app.js
├── data/
│   ├── store-data.js
│   └── store-data.json
├── database/
│   ├── toko_elektronik.db
│   └── schema_and_seed.sql
├── excel/
│   └── toko_elektronik.xlsx
└── scripts/
    └── generate_demo_data.py
```

## 5. Skema Data Relasional (Sumber Kebenaran Tunggal)

Periode data: **6 bulan kalender penuh, 1 Juni 2026 sampai 30 November 2026** (`2026-06` hingga `2026-11`), dibangkitkan secara deterministik dengan seed tetap agar hasil selalu konsisten setiap kali skrip dijalankan.

### Tabel 1: `kategori` (6 baris)
- `id_kategori` TEXT PRIMARY KEY (`KAT-01` s.d. `KAT-06`)
- `nama_kategori` TEXT NOT NULL (Televisi & Audio, Pendingin Ruangan, Peralatan Dapur, Mesin Cuci & Kulkas, Laptop & Komputasi, Aksesori & Kelistrikan)
- `deskripsi` TEXT NOT NULL
- `garansi_standar_bulan` INTEGER NOT NULL

### Tabel 2: `produk` (36 baris, 6 produk per kategori)
- `id_produk` TEXT PRIMARY KEY (`PRD-001` s.d. `PRD-036`)
- `sku` TEXT NOT NULL UNIQUE (pola `SDE-<KODE>-<NNN>`)
- `id_kategori` TEXT NOT NULL REFERENCES `kategori(id_kategori)`
- `nama_produk` TEXT NOT NULL (nama produk elektronik realistis sesuai kategori)
- `merek` TEXT NOT NULL (merek demo fiktif yang konsisten untuk katalog simulasi, seperti LayarPrima, ArusPro, KaryaHome, Voltara, NusaTech, DinginJaya)
- `harga_modal` INTEGER NOT NULL (Rupiah, > 0)
- `harga_jual` INTEGER NOT NULL (Rupiah, > `harga_modal`, margin bervariasi 12% s.d. 38% sesuai jenis barang)
- `stok` INTEGER NOT NULL (>= 0)
- `stok_minimum` INTEGER NOT NULL (> 0)
- `status_produk` TEXT NOT NULL CHECK (`status_produk` IN ('Aktif', 'Nonaktif'))
- Distribusi stok yang disengaja untuk bahan riset (keputusan teknis): pada produk berstatus `Aktif` (34 produk), terdapat tepat 2 produk `Habis` (`stok = 0`), 6 produk `Menipis` (`0 < stok <= stok_minimum`), dan 26 produk `Aman` (`stok > stok_minimum`). Dua produk berstatus `Nonaktif` tidak pernah dihitung ke dalam metrik atau daftar peringatan restok (karena barang tidak lagi dijual ulang).

### Tabel 3: `pelanggan` (60 baris)
- `id_pelanggan` TEXT PRIMARY KEY (`PLG-001` s.d. `PLG-060`)
- `nama_pelanggan` TEXT NOT NULL (nama simulasi ritel dan usaha lokal Indonesia)
- `segmen` TEXT NOT NULL CHECK (`segmen` IN ('Ritel', 'Korporat', 'Reseller'))
- `kota` TEXT NOT NULL (Surabaya, Sidoarjo, Gresik, Malang, Jakarta, Bandung, Semarang)
- `tanggal_daftar` TEXT NOT NULL (ISO `YYYY-MM-DD`, sebelum atau sama dengan transaksi pertamanya)

### Tabel 4: `transaksi` (240 baris)
- `id_transaksi` TEXT PRIMARY KEY (`TRX-202606-0001` dst.)
- `nomor_faktur` TEXT NOT NULL UNIQUE (`INV/SDE/2026/06/0001` dst.)
- `tanggal_transaksi` TEXT NOT NULL (ISO `YYYY-MM-DD`, rentang `2026-06-01` s.d. `2026-11-30`)
- `bulan` TEXT NOT NULL (`YYYY-MM`, diturunkan dari `tanggal_transaksi` untuk memudahkan pengelompokan SQL dan rumus `SUMIFS` Excel)
- `id_pelanggan` TEXT NOT NULL REFERENCES `pelanggan(id_pelanggan)`
- `metode_pembayaran` TEXT NOT NULL CHECK (`metode_pembayaran` IN ('Transfer Bank', 'QRIS', 'Kartu Kredit', 'Tunai', 'Tempo 30 Hari'))
- `kanal_penjualan` TEXT NOT NULL CHECK (`kanal_penjualan` IN ('Toko Fisik', 'WhatsApp Bisnis', 'Marketplace'))
- `status_transaksi` TEXT NOT NULL CHECK (`status_transaksi` IN ('Selesai', 'Diproses', 'Dibatalkan', 'Retur'))
- `subtotal_barang` INTEGER NOT NULL (jumlah seluruh `jumlah * harga_satuan` pada `detail_transaksi` untuk transaksi tersebut)
- `diskon_total` INTEGER NOT NULL (>= 0, sama dengan jumlah `detail_transaksi.diskon_item` pada transaksi tersebut)
- `total_bayar` INTEGER NOT NULL (`subtotal_barang - diskon_total`, sama dengan jumlah `detail_transaksi.subtotal_bersih`)

### Tabel 5: `detail_transaksi` (sekitar 480 sampai 580 baris, 1 sampai 4 item per transaksi)
- `id_detail` INTEGER PRIMARY KEY
- `id_transaksi` TEXT NOT NULL REFERENCES `transaksi(id_transaksi)`
- `id_produk` TEXT NOT NULL REFERENCES `produk(id_produk)`
- `jumlah` INTEGER NOT NULL (> 0)
- `harga_satuan` INTEGER NOT NULL (sama dengan `produk.harga_jual`)
- `harga_modal_satuan` INTEGER NOT NULL (sama dengan `produk.harga_modal`)
- `diskon_item` INTEGER NOT NULL (>= 0, keputusan teknis: diskon dicatat langsung di tingkat item agar omzet dan laba kotor per produk/kategori selalu cocok 100% dengan total transaksi tanpa selisih pembulatan)
- `subtotal_bersih` INTEGER NOT NULL (`(jumlah * harga_satuan) - diskon_item`)

### Definisi Akuntansi Lintas Format (Keputusan Teknis)
Agar angka di SQLite, Excel, dan Website selalu cocok sampai ke satuan Rupiah:
- **Omzet Selesai:** `SUM(transaksi.total_bayar)` untuk `status_transaksi = 'Selesai'`, yang identik dengan `SUM(detail_transaksi.subtotal_bersih)` pada transaksi selesai.
- **Laba Kotor Selesai (bersih setelah diskon):** `SUM(detail_transaksi.subtotal_bersih - (detail_transaksi.harga_modal_satuan * detail_transaksi.jumlah))` untuk transaksi berstatus `Selesai`.
- **Produk Perlu Restok:** jumlah produk dengan `status_produk = 'Aktif'` dan (`stok = 0` atau `stok <= stok_minimum`).

### SQL Views Tambahan di Database
Untuk memudahkan riset langsung di SQLite/DBeaver, `schema_and_seed.sql` dan `toko_elektronik.db` menyertakan 3 view read-only:
- `v_ringkasan_bulanan`: jumlah transaksi selesai, omzet selesai, diskon selesai, dan laba kotor selesai per bulan.
- `v_performa_produk`: total unit terjual, omzet bersih selesai, laba kotor bersih selesai, margin persen, status produk, dan status stok per produk.
- `v_ringkasan_kategori`: jumlah produk aktif, total stok, unit terjual, omzet bersih selesai, dan laba kotor bersih selesai per kategori.

## 6. Spesifikasi Workbook Excel (`excel/toko_elektronik.xlsx`)

Satu file `.xlsx` valid (format OOXML) berisi 6 sheet berurutan (keputusan teknis: seluruh rumus memakai fungsi standar portabel `SUMIF`, `SUMIFS`, `COUNTIF`, `COUNTIFS`, `COUNTA`, `IF` tanpa array formula CSE agar berjalan identik di Excel, LibreOffice, Google Sheets, dan Apple Numbers):
1. `Ringkasan`:
   - Judul dokumen dan keterangan periode data demo.
   - Tabel ringkasan utama memakai rumus Excel aktif:
     - Total Produk Aktif (`=COUNTIF(produk!J2:J37,"Aktif")`)
     - Total Pelanggan (`=COUNTA(pelanggan!A2:A61)`)
     - Total Transaksi Selesai (`=COUNTIF(transaksi!H2:H241,"Selesai")`)
     - Total Omzet Selesai (`=SUMIF(transaksi!H2:H241,"Selesai",transaksi!K2:K241)`)
     - Total Laba Kotor Selesai (`=SUMIF(transaksi!H2:H241,"Selesai",transaksi!L2:L241)`)
     - Total Nilai Diskon Selesai (`=SUMIF(transaksi!H2:H241,"Selesai",transaksi!J2:J241)`)
     - Produk Aktif Perlu Restok (`=COUNTIFS(produk!J2:J37,"Aktif",produk!M2:M37,"Menipis")+COUNTIFS(produk!J2:J37,"Aktif",produk!M2:M37,"Habis")`)
   - Tabel Tren Penjualan per Bulan (`2026-06` s.d. `2026-11`) memakai `COUNTIFS` dan `SUMIFS` ke sheet `transaksi` (jumlah transaksi selesai, omzet selesai, dan laba kotor selesai).
   - Tabel Ringkasan Stok per Kategori (`KAT-01` s.d. `KAT-06`) memakai `COUNTIFS` dan `SUMIFS` ke sheet `produk`.
   - Tabel Sebaran Status Transaksi dan Metode Pembayaran memakai `COUNTIF` dan `SUMIF`.
   - Seluruh sel rumus menyertakan nilai terhitung (cached result `<v>`) agar angka langsung tampil di preview macOS Quick Look maupun pembaca spreadsheet tanpa menunggu kalkulasi ulang.
2. `kategori`: seluruh baris tabel `kategori` (kolom A-D).
3. `produk`: seluruh kolom tabel `produk` (kolom A-J) ditambah 3 kolom rumus Excel:
   - Kolom K `margin_rupiah`: `=G2-F2`
   - Kolom L `margin_persen`: `=(G2-F2)/G2`
   - Kolom M `status_stok`: `=IF(H2=0,"Habis",IF(H2<=I2,"Menipis","Aman"))`
4. `pelanggan`: seluruh baris tabel `pelanggan` (kolom A-E).
5. `transaksi`: seluruh kolom tabel `transaksi` (kolom A-K, termasuk kolom `bulan`) ditambah 1 kolom rumus bantu:
   - Kolom L `laba_kotor`: `=SUMIF(detail_transaksi!$B$2:$B$<BARIS_AKHIR>,A2,detail_transaksi!$I$2:$I$<BARIS_AKHIR>)`
6. `detail_transaksi`: seluruh kolom tabel `detail_transaksi` (kolom A-H, termasuk `diskon_item` dan `subtotal_bersih`) ditambah 1 kolom rumus:
   - Kolom I `laba_kotor`: `=H2-(D2*F2)`

Pemformatan Excel: baris header beku (`freezePanes` di baris 2 pada sheet data), auto-filter pada semua sheet data, format angka Rupiah (`"Rp" #,##0`) dan persen (`0.0%`), serta lebar kolom disesuaikan isi agar tidak muncul `###`.

## 7. Spesifikasi Website Statis dan Arahan Visual

### Identitas dan Sistem Visual (akan ditulis lengkap ke `DESIGN.md`)
- **Identitas:** `Sinar Daya Elektronik`, wordmark tipografi tanpa ikon grafis rekaan, disertai penanda fungsional `Data Demo` pada header untuk menegaskan bahwa dataset bersifat simulasi.
- **Dials:** `ENERGY 2 / RHYTHM 2 / MOTION 1`.
- **Palet Terverifikasi WCAG AA (diuji dengan contrast-check.py):**
  - Mode Terang (bawaan): Latar `#F7F5F0`, Permukaan `#FFFFFF`, Teks utama `#181A1B` (17.46:1), Teks sekunder `#525659` (7.41:1), Aksen tembaga `#C2410C` (5.18:1 di permukaan putih, 4.75:1 di latar krem), Aksen hover `#9A3412`, Garis tipis `#D8D3C8`, Batas kontrol `#73767A` (4.56:1), Status Aman `#14532D` di `#E6F4EA` (8.02:1), Menipis `#7C2D12` di `#FEF0E6` (8.40:1), Habis/Batal `#991B1B` di `#FEECEB` (7.29:1).
  - Mode Gelap (toggle di header, tersimpan di `localStorage`): Latar `#131517`, Permukaan `#1C1F22`, Teks utama `#F1EFEA` (14.41:1), Teks sekunder `#B0B5BA` (8.01:1), Aksen tembaga terang `#F27D42` (6.14:1 di permukaan gelap; tombol solid memakai teks `#131517` dengan rasio 6.79:1), Garis tipis `#2D3238`, Batas kontrol `#7A8189` (4.20:1 untuk non-teks), Status Aman `#86EFAC` di `#14291E` (10.95:1), Menipis `#FDBA74` di `#2F1D10` (9.55:1), Habis/Batal `#FCA5A5` di `#321618` (8.76:1).
- **Tipografi:** `Plus Jakarta Sans` untuk antarmuka dan judul (skala cair `clamp()`), `IBM Plex Mono` dan `tabular-nums` untuk nilai Rupiah, SKU, nomor faktur, dan nama tabel/kolom.
- **Motif Identitas:** Garis pembatas katalog tipis 1px, penanda indeks SKU monospasi yang ringkas, perataan kolom angka tabular layaknya buku besar stok, dan aksen tembaga hanya pada fokus aktif, tombol utama, serta batang data yang disorot.

### Struktur 4 Tampilan Utama
Navigasi atas ringkas dan benar-benar hanya memuat 4 tab yang eksis (berubah menjadi bar navigasi mudah dijangkau di layar sempit dengan ukuran sentuh minimum 44x44px, tanpa menu tersembunyi tanpa label):

1. **Ringkasan & Unduhan:**
   - Kepala halaman ringkas: judul `Sinar Daya Elektronik`, ringkasan cakupan dataset (dihitung langsung dari `STORE_DATA`), dan panel akses cepat untuk mengunduh/membuka `toko_elektronik.xlsx`, `toko_elektronik.db`, `schema_and_seed.sql`, serta `store-data.json` lengkap dengan ukuran file sebenarnya.
   - Baris angka utama yang seluruhnya dihitung dari data (Omzet Transaksi Selesai, Estimasi Laba Kotor Selesai, Transaksi Selesai dari Total, serta Produk Perlu Restok).
   - Grafik batang interaktif dengan pertanyaan eksplisit sebagai judul: **"Bagaimana tren omzet transaksi selesai per bulan (Juni - November 2026)?"**. Mengklik batang bulan tertentu langsung membuka tab `Riwayat Transaksi` yang sudah terfilter pada bulan tersebut.
   - Tata letak asimetris dua kolom di bawah grafik: tabel kontribusi omzet per kategori (kiri, lebih lebar) berdampingan dengan daftar produk yang stoknya habis atau menipis (kanan, klik langsung membuka detail produk).

2. **Katalog Produk & Stok:**
   - Panel filter satu baris yang reflow rapi di ponsel: pencarian (nama, SKU, merek), filter kategori, filter status stok (`Semua`, `Aman`, `Menipis`, `Habis`), pengurutan (Nama, Harga tertinggi/terendah, Margin tertinggi, Stok terendah), dan tombol `Reset filter`.
   - Tabel katalog pada desktop dan kartu terstruktur pada layar sempit (tanpa scroll horizontal halaman).
   - Klik baris produk membuka dialog rincian produk (modal aksesibel dengan `Escape` untuk tutup dan pemulihan fokus): harga modal, harga jual, margin rupiah & persen, stok vs stok minimum, total unit terjual pada transaksi selesai, dan daftar faktur terbaru yang memuat produk ini.

3. **Riwayat Transaksi:**
   - Panel filter: pencarian nomor faktur atau nama pelanggan, filter bulan (`2026-06` s.d. `2026-11`), filter metode bayar, filter status transaksi, dan tombol `Reset filter`.
   - Bar ringkasan hasil filter (jumlah transaksi cocok + total nilai rupiah dari baris terfilter) beserta paginasi 20 baris per halaman.
   - Klik baris transaksi membuka dialog rincian faktur (informasi pelanggan, segmen, kota, kanal, metode bayar, tabel item barang + subtotal, diskon, dan total bayar; dapat ditutup lewat tombol, klik latar, atau `Escape`).

4. **Skema Database & Excel:**
   - Peta 5 tabel relasional lengkap dengan jumlah baris aktual, daftar kolom, penanda Primary Key (`PK`) dan Foreign Key (`FK`), serta pratinjau 5 baris contoh nyata untuk tabel yang dipilih.
   - Daftar 3 contoh query SQL siap salin (dengan tombol `Salin SQL` yang memberi umpan balik teks nyata dan pengumuman `aria-live`) untuk membantu demo riset di SQLite.
   - Panduan struktur 6 sheet Excel dan daftar rumus aktif yang dipakai di `toko_elektronik.xlsx`, disertai tombol unduh file.

### Ketahanan UI dan Aksesibilitas
- **Status Muat (Loading):** Tampilan status muat yang jelas dengan teks penjelasan sebelum dataset selesai diinisialisasi.
- **Status Kosong (Empty):** Tampilan kosong kontekstual pada Katalog Produk dan Riwayat Transaksi saat pencarian/filter tidak menemukan hasil, lengkap dengan alasan dan tombol aksi `Reset semua filter`.
- **Status Galat (Error):** Penanganan galat nyata apabila `window.STORE_DATA` gagal dimuat atau rusak, menjelaskan berkas yang hilang (`data/store-data.js`) beserta tombol muat ulang.
- **Keyboard & Fokus:** Tautan `Lewati ke konten utama`, urutan `Tab` mengikuti urutan visual, indikator `:focus-visible` kontras tinggi di mode terang dan gelap, aktivasi dengan `Enter`/`Space`, serta tombol `Escape` untuk menutup dialog.
- **Responsivitas 3 Tahap:** Didesain khusus untuk layar sempit (< 640px), tablet/laptop kecil (640px - 1024px), dan desktop (> 1024px), teruji tanpa overflow horizontal dan aman hingga pembesaran teks 200%.

## 8. Verifikasi Konsistensi Otomatis

Skrip generator menyertakan pemeriksaan integritas di akhir eksekusi yang memverifikasi:
1. Semua constraint foreign key di SQLite valid (`PRAGMA foreign_key_check` kosong).
2. Jumlah baris setiap tabel di SQLite, file JSON/JS web, dan sheet XML di dalam `.xlsx` sama persis.
3. Total omzet transaksi selesai dan total laba kotor selesai sama persis antara query SQLite, agregasi Python/JS, dan nilai cached pada sheet `Ringkasan` Excel.
4. Pengujian langsung di browser (mode terang/gelap, desktop/tablet/ponsel, klik setiap tab/filter/modal/tautan unduh, nol error konsol, nol horizontal overflow) sebelum penyerahan.

## 9. Yang Diserahkan ke Implementor

- Daftar lengkap 36 nama produk elektronik, kode SKU, dan 60 nama pelanggan/perusahaan simulasi beserta seed deterministik (`random.Random(20261216)`) di `scripts/generate_demo_data.py`, selama memenuhi seluruh distribusi kategori, margin, status stok, dan aturan integritas pada Bagian 5.
- Penyesuaian detail breakpoint CSS dan jarak antar-komponen di dalam batas palet, tipografi, dan dial yang telah ditentukan pada Bagian 7.
