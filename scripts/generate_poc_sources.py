#!/usr/bin/env python3
"""Deterministic 4-source dummy data generator for SYNCHRO POC testing.

Generates:
1. toko-1-mysql/toko1_mysql.sql (MySQL 8 sales DB + controlled dirty anomalies)
2. toko-2-excel/sales_toko2_2026_06..11.xlsx + rekap_opsional/sales_toko2_gabungan_2026.xlsx
3. toko-3-postgresql/toko3_postgresql.sql (PostgreSQL 14+ Service Elektronik DB + anomalies)
4. marketplace-web/ (31 static crawler-ready HTML pages, JSON-LD, sitemap.xml, catalog-index.json)
5. ANOMALI_POC.md & manifest/poc_ground_truth.json (objective cleansing & Insight AI answer key)
"""

from __future__ import annotations

import argparse
import calendar
import datetime as dt
import html
import json
import random
import shutil
import zipfile
from pathlib import Path
from xml.sax.saxutils import escape as xml_escape


ROOT = Path(__file__).resolve().parent.parent
SEED_DEFAULT = 20261217

CATEGORIES = [
    ("KAT-TV", "televisi-audio", "Televisi & Audio", "Smart TV LED, 4K UHD, soundbar, dan sistem audio rumah.", 24),
    ("KAT-AC", "pendingin-ruangan", "Pendingin Ruangan", "AC split inverter, AC standar, air cooler, dan kipas angin.", 36),
    ("KAT-DP", "peralatan-dapur", "Peralatan Dapur", "Rice cooker, kompor induksi, microwave, dan air fryer.", 12),
    ("KAT-MK", "mesin-cuci-kulkas", "Mesin Cuci & Kulkas", "Kulkas inverter dua pintu, chest freezer, dan mesin cuci.", 36),
    ("KAT-LP", "laptop-komputasi", "Laptop & Komputasi", "Laptop kerja, monitor IPS/QHD, printer ink tank, dan router.", 24),
    ("KAT-AK", "aksesori-kelistrikan", "Aksesori & Kelistrikan", "UPS backup listrik, stabilizer tegangan, surge protector, dan kabel.", 6),
]

# 24 canonical electronics products (4 per category).
# Tuple: (mpn, slug, kat_id, nama, merek, ref_price, harga_modal, daya_kapasitas, dimensi_berat, insight_role, in_toko3)
CANONICAL_SPECS = [
    # KAT-TV
    ("LP-TV32HD", "smart-tv-led-32-inci-hd-layarprima", "KAT-TV", "Smart TV LED 32 Inci HD", "LayarPrima", 2200000, 1740000, "55 Watt, Resolusi 1366x768", "73 x 43 x 8 cm / 4.2 kg", "NORMAL", True),
    ("LP-TV43UHD", "smart-tv-led-43-inci-4k-uhd-layarprima", "KAT-TV", "Smart TV LED 43 Inci 4K UHD", "LayarPrima", 4150000, 3320000, "85 Watt, Resolusi 3840x2160 HDR10", "96 x 56 x 8 cm / 7.4 kg", "OVERPRICED", False),
    ("NT-TV55HDR", "smart-tv-led-55-inci-4k-hdr-nusatech", "KAT-TV", "Smart TV LED 55 Inci 4K HDR", "NusaTech", 6700000, 5420000, "125 Watt, 4K HDR Dolby Audio", "123 x 71 x 8 cm / 11.8 kg", "NORMAL", True),
    ("AP-SB210W", "soundbar-bluetooth-21-subwoofer-aruspro", "KAT-TV", "Soundbar Bluetooth 2.1 Subwoofer", "ArusPro", 1480000, 1100000, "120 Watt RMS, HDMI ARC + BT 5.3", "90 x 8 x 9 cm / 5.1 kg", "NORMAL", False),
    # KAT-AC
    ("DJ-AC05STD", "ac-split-standar-05-pk-dinginjaya", "KAT-AC", "AC Split Standar 0.5 PK", "DinginJaya", 2950000, 2360000, "390 Watt, 5.000 BTU/h, R32", "72 x 29 x 20 cm / 24 kg", "NORMAL", True),
    ("DJ-AC10INV", "ac-split-inverter-1-pk-hemat-daya-dinginjaya", "KAT-AC", "AC Split Inverter 1 PK Hemat Daya", "DinginJaya", 4450000, 3580000, "660 Watt, 9.000 BTU/h Inverter", "80 x 29 x 20 cm / 27 kg", "OVERPRICED", True),
    ("KH-COOL10L", "air-cooler-portable-tangki-10l-karyahome", "KAT-AC", "Air Cooler Portable Tangki 10L", "KaryaHome", 1250000, 910000, "65 Watt, Tangki 10 Liter, Ionizer", "34 x 31 x 76 cm / 7.5 kg", "NORMAL", False),
    ("KH-FAN16R", "kipas-angin-berdiri-16-inci-remote-karyahome", "KAT-AC", "Kipas Angin Berdiri 16 Inci Remote", "KaryaHome", 460000, 330000, "45 Watt, 3 Kecepatan + Timer", "45 x 40 x 130 cm / 5.8 kg", "NORMAL", False),
    # KAT-DP
    ("KH-RC18DIG", "rice-cooker-digital-18-liter-karyahome", "KAT-DP", "Rice Cooker Digital 1.8 Liter", "KaryaHome", 650000, 470000, "400 Watt Masak / 48 Watt Hangat", "28 x 29 x 25 cm / 3.4 kg", "NORMAL", True),
    ("KH-DP1800", "kompor-induksi-satu-tungku-1800w-karyahome", "KAT-DP", "Kompor Induksi Satu Tungku 1800W", "KaryaHome", 740000, 565000, "200-1800 Watt, 8 Level Suhu", "29 x 36 x 6 cm / 2.6 kg", "UNDERPRICED", False),
    ("KH-MW20DIG", "microwave-oven-20-liter-digital-karyahome", "KAT-DP", "Microwave Oven 20 Liter Digital", "KaryaHome", 1380000, 1050000, "700 Watt Output, Kapasitas 20L", "45 x 34 x 26 cm / 10.5 kg", "NORMAL", True),
    ("NT-AF45NS", "air-fryer-45-liter-non-stick-nusatech", "KAT-DP", "Air Fryer 4.5 Liter Non-Stick", "NusaTech", 940000, 680000, "1350 Watt, Suhu 80-200 C", "31 x 27 x 32 cm / 4.3 kg", "NORMAL", False),
    # KAT-MK
    ("DJ-MK210NF", "kulkas-2-pintu-no-frost-210l-dinginjaya", "KAT-MK", "Kulkas 2 Pintu No-Frost 210L", "DinginJaya", 3480000, 2790000, "95 Watt, Kapasitas Bersih 210L", "55 x 58 x 145 cm / 42 kg", "NORMAL", True),
    ("DJ-MK320I", "kulkas-inverter-2-pintu-320l-dinginjaya", "KAT-MK", "Kulkas Inverter 2 Pintu 320L", "DinginJaya", 5180000, 4050000, "110 Watt Inverter, 320 Liter", "60 x 66 x 165 cm / 54 kg", "UNDERPRICED", True),
    ("KH-WM8TOP", "mesin-cuci-top-loading-8-kg-karyahome", "KAT-MK", "Mesin Cuci Top Loading 8 Kg", "KaryaHome", 2680000, 2120000, "340 Watt Cuci, Kapasitas 8 Kg", "54 x 56 x 92 cm / 31 kg", "NORMAL", False),
    ("NT-WM9FRT", "mesin-cuci-front-loading-inverter-9-kg-nusatech", "KAT-MK", "Mesin Cuci Front Loading Inverter 9 Kg", "NusaTech", 5350000, 4320000, "450 Watt Inverter, 1200 RPM", "60 x 58 x 85 cm / 61 kg", "NORMAL", False),
    # KAT-LP
    ("NT-LP14I5", "laptop-kerja-14-inci-core-i5-16gb-512gb-nusatech", "KAT-LP", "Laptop Kerja 14 Inci Core i5 16GB/512GB", "NusaTech", 8250000, 6950000, "Core i5, RAM 16GB, SSD 512GB", "32 x 21 x 1.7 cm / 1.42 kg", "OVERPRICED", False),
    ("LP-MON24FHD", "monitor-ips-24-inci-100hz-full-hd-layarprima", "KAT-LP", "Monitor IPS 24 Inci 100Hz Full HD", "LayarPrima", 1640000, 1280000, "24 Watt, IPS 1920x1080 100Hz", "54 x 41 x 18 cm / 3.5 kg", "NORMAL", True),
    ("NT-PRN310W", "printer-ink-tank-all-in-one-wifi-nusatech", "KAT-LP", "Printer Ink Tank All-in-One Wi-Fi", "NusaTech", 2580000, 2080000, "14 Watt, Print/Scan/Copy Wi-Fi", "38 x 35 x 18 cm / 4.8 kg", "NORMAL", True),
    ("AP-AX1800", "router-wifi-6-dual-band-ax1800-aruspro", "KAT-LP", "Router Wi-Fi 6 Dual Band AX1800", "ArusPro", 740000, 540000, "12 Watt, Dual Band 1800 Mbps", "22 x 14 x 4 cm / 0.45 kg", "NORMAL", False),
    # KAT-AK
    ("VL-UPS650", "ups-650va-backup-listrik-kantor-voltara", "KAT-AK", "UPS 650VA Backup Listrik Kantor", "Voltara", 790000, 665000, "650VA / 390W, AVR + 2 Stop Kontak", "28 x 10 x 14 cm / 4.6 kg", "UNDERPRICED", False),
    ("VL-STV1000", "stabilizer-tegangan-1000va-digital-voltara", "KAT-AK", "Stabilizer Tegangan 1000VA Digital", "Voltara", 590000, 420000, "1000VA, Servo Motor Digital", "22 x 19 x 15 cm / 4.9 kg", "NORMAL", True),
    ("VL-SRG6L", "stop-kontak-6-lubang-surge-protector-voltara", "KAT-AK", "Stop Kontak 6 Lubang Surge Protector", "Voltara", 175000, 115000, "Maks 2500W 10A, Kabel 2 Meter", "32 x 6 x 4 cm / 0.55 kg", "NORMAL", True),
    ("AP-HDMI21", "kabel-hdmi-21-braided-2-meter-aruspro", "KAT-AK", "Kabel HDMI 2.1 Braided 2 Meter", "ArusPro", 95000, 56000, "48 Gbps, 8K 60Hz / 4K 120Hz", "Panjang 200 cm / 0.14 kg", "NORMAL", False),
]

# 3 NORMAL Toko 3 UNIT MPNs intentionally left NULL in inv_items to test name+brand entity resolution
TOKO3_NULL_MPN_TARGETS = {"LP-TV32HD", "KH-RC18DIG", "LP-MON24FHD"}

TOKO3_SPAREPARTS = [
    ("SVC-PART-001", "Modul PCB Inverter AC 1 PK", "DinginJaya", 480000, 690000, 9),
    ("SVC-PART-002", "Kompresor Kulkas 2 Pintu R600a", "DinginJaya", 540000, 780000, 6),
    ("SVC-PART-003", "Motor Fan Outdoor AC Split", "DinginJaya", 220000, 340000, 14),
    ("SVC-PART-004", "Backlight LED Strip TV 43 Inci Set", "LayarPrima", 165000, 275000, 18),
    ("SVC-PART-005", "Power Supply Board Smart TV 32-43", "LayarPrima", 240000, 385000, 11),
    ("SVC-PART-006", "Drain Pump Mesin Cuci Front Load", "NusaTech", 175000, 285000, 12),
    ("SVC-PART-007", "Baterai Replacement UPS 12V 7Ah", "Voltara", 145000, 230000, 22),
    ("SVC-PART-008", "Printhead Ink Tank Hitam/Warna", "NusaTech", 310000, 460000, 10),
]

TOKO3_SERVICES = [
    ("SVC-JASA-001", "Jasa Cuci & Isi Freon AC Split", "Service Center", 85000, 225000),
    ("SVC-JASA-002", "Jasa Perbaikan Modul TV & Kalibrasi", "Service Center", 95000, 260000),
    ("SVC-JASA-003", "Jasa Ganti Kompresor Kulkas & Vakum", "Service Center", 140000, 375000),
    ("SVC-JASA-004", "Jasa Servis Motherboard & Tune-up Laptop", "Service Center", 110000, 310000),
]

TOKO3_TECHNICIANS = [
    ("TECH-01", "Slamet Riyadi", "Pendingin Ruangan & Kulkas"),
    ("TECH-02", "Darmawan Putra", "Televisi & Audio"),
    ("TECH-03", "Heri Susanto", "Laptop & Printer"),
    ("TECH-04", "Bambang Wijoyo", "Mesin Cuci & Dapur"),
    ("TECH-05", "Rudi Hartono", "Pendingin Ruangan & Kelistrikan"),
    ("TECH-06", "Andi Pratama", "General Electronics"),
]

MARKETPLACE_SELLERS = [
    ("Gudang Elektronik Nusantara", "Jakarta", "4.9"),
    ("Sentra Listrik & Home", "Surabaya", "4.8"),
    ("Mega Elektronika Official", "Bandung", "4.9"),
    ("Cahaya Niaga Digital", "Tangerang", "4.7"),
    ("Surya Mandiri Appliance", "Semarang", "4.8"),
    ("Bintang Timur Elektronik", "Surabaya", "4.7"),
    ("Prima Karya Gadget", "Jakarta", "4.9"),
    ("Jaya Abadi Home Tech", "Bekasi", "4.6"),
    ("Mitra Distribusi Elektronik", "Sidoarjo", "4.8"),
    ("Kencana Electric Store", "Bandung", "4.7"),
    ("Indah Perkasa Elektronika", "Jakarta", "4.8"),
    ("Sumber Makmur Teknik", "Malang", "4.6"),
]

CUSTOMERS_POOL = [
    ("Budi Santoso", "Ritel", "Surabaya"),
    ("Rina Kartika", "Ritel", "Sidoarjo"),
    ("Hendra Wijaya", "Ritel", "Gresik"),
    ("Siti Rahmawati", "Ritel", "Malang"),
    ("Agus Prasetyo", "Ritel", "Jakarta"),
    ("Dewi Lestari", "Ritel", "Bandung"),
    ("Fajar Nugroho", "Ritel", "Semarang"),
    ("Indah Permata", "Ritel", "Surabaya"),
    ("Taufik Hidayat", "Ritel", "Sidoarjo"),
    ("Nadia Kusuma", "Ritel", "Jakarta"),
    ("Dedi Kurniawan", "Ritel", "Surabaya"),
    ("Lina Marlina", "Ritel", "Bandung"),
    ("Arif Budiman", "Ritel", "Malang"),
    ("Yuni Astuti", "Ritel", "Gresik"),
    ("Eko Saputra", "Ritel", "Semarang"),
    ("Maya Sari", "Ritel", "Surabaya"),
    ("Rizky Pratama", "Ritel", "Jakarta"),
    ("Wulan Anggraini", "Ritel", "Sidoarjo"),
    ("Bagus Setiawan", "Ritel", "Surabaya"),
    ("Ratna Dewi", "Ritel", "Malang"),
    ("Ilham Maulana", "Ritel", "Bandung"),
    ("Putri Ramadhani", "Ritel", "Surabaya"),
    ("Surya Dharma", "Ritel", "Jakarta"),
    ("Anisa Fitri", "Ritel", "Semarang"),
    ("Bayu Wicaksono", "Ritel", "Gresik"),
    ("Novi Handayani", "Ritel", "Sidoarjo"),
    ("Guntur Prakoso", "Ritel", "Surabaya"),
    ("Citra Kirana", "Ritel", "Jakarta"),
    ("Dimas Aditya", "Ritel", "Bandung"),
    ("Hesti Wulandari", "Ritel", "Malang"),
    ("PT Graha Karya Mandiri", "Korporat", "Surabaya"),
    ("CV Sentosa Abadi Teknik", "Korporat", "Sidoarjo"),
    ("Klinik Medika Sejahtera", "Korporat", "Jakarta"),
    ("Hotel Pelita Nusantara", "Korporat", "Bandung"),
    ("PT Maju Bersama Logistik", "Korporat", "Semarang"),
    ("Koperasi Karyawan Harapan", "Korporat", "Surabaya"),
    ("Sekolah Dasar Bina Bangsa", "Korporat", "Malang"),
    ("CV Cahaya Prima Konstruksi", "Korporat", "Gresik"),
    ("Toko Listrik Makmur Jaya", "Reseller", "Surabaya"),
    ("UD Sumber Rejeki Elektronik", "Reseller", "Sidoarjo"),
    ("Toko Sinar Terang", "Reseller", "Malang"),
    ("CV Jaya Utama Niaga", "Reseller", "Jakarta"),
    ("Toko Berkah Karya", "Reseller", "Bandung"),
    ("UD Mandiri Sejati", "Reseller", "Semarang"),
    ("Toko Pelangi Elektronik", "Reseller", "Gresik"),
]

MONTHS = ["2026-06", "2026-07", "2026-08", "2026-09", "2026-10", "2026-11"]
MON_ABBR = {6: "Jun", 7: "Jul", 8: "Aug", 9: "Sep", 10: "Oct", 11: "Nov"}


def _round5k(val: float) -> int:
    return max(5000, int(round(val / 5000.0) * 5000))


def _fmt_rp(val: int) -> str:
    return "Rp " + f"{int(val):,}".replace(",", ".")


def _sql_lit(v) -> str:
    if v is None:
        return "NULL"
    if isinstance(v, bool):
        return "TRUE" if v else "FALSE"
    if isinstance(v, (int, float)):
        return str(v)
    return "'" + str(v).replace("'", "''") + "'"


def _build_canonical_and_marketplace(rng: random.Random) -> list[dict]:
    cat_map = {c[0]: c for c in CATEGORIES}
    products = []
    for idx, spec in enumerate(CANONICAL_SPECS, start=1):
        mpn, slug, kat_id, nama, merek, ref_price, modal, daya, dim, role, in_t3 = spec
        _, cat_slug, cat_name, _, garansi = cat_map[kat_id]

        # 5 seller offers spanning roughly -8% to +12% around ref_price
        base_mults = [-0.075, -0.03, 0.015, 0.06, 0.115]
        jitter = (idx % 3 - 1) * 0.005
        picked_sellers = rng.sample(MARKETPLACE_SELLERS, 5)
        offers = []
        for s_idx, ((s_name, s_city, s_rating), mult) in enumerate(zip(picked_sellers, base_mults)):
            price = _round5k(ref_price * (1.0 + mult + jitter))
            # Guarantee strictly ascending distinct min/max spread
            if offers and price <= offers[-1]["price_idr"]:
                price = offers[-1]["price_idr"] + 5000
            offers.append(
                {
                    "seller_name": s_name,
                    "seller_city": s_city,
                    "rating": s_rating,
                    "stock_label": "Stok terbatas" if s_idx == 0 else "Tersedia",
                    "delivery_note": "Kirim hari ini" if s_idx % 2 == 0 else "Estimasi 1-2 hari",
                    "price_idr": price,
                }
            )

        harga_bawah = min(o["price_idr"] for o in offers)
        harga_atas = max(o["price_idr"] for o in offers)
        harga_rata = int(round(sum(o["price_idr"] for o in offers) / len(offers)))

        # Compute store catalog prices satisfying strict Insight AI rules
        if role == "NORMAL":
            # Safe window: after max 3% discount, still >= harga_bawah, and <= harga_atas
            low_safe = int((harga_bawah / 0.968) // 5000 + 1) * 5000
            mid_safe = _round5k((low_safe + harga_atas) * 0.5)
            t1_price = max(low_safe, min(harga_atas - 5000, mid_safe))
            t2_price = max(low_safe, min(harga_atas - 5000, t1_price + (10000 if idx % 2 == 0 else -10000)))
            t3_price = max(low_safe, min(harga_atas - 5000, t1_price + 5000)) if in_t3 else None
        elif role == "OVERPRICED":
            t1_price = _round5k(harga_atas * 1.185)
            t2_price = _round5k(harga_atas * 1.175)
            t3_price = _round5k(harga_atas * 1.19) if in_t3 else None
        else:  # UNDERPRICED
            if mpn == "VL-UPS650":
                # Deliberately below cost (harga_modal = 665000) AND 10-15% below harga_bawah
                t1_price = _round5k(harga_bawah * 0.87)
                if t1_price >= modal:
                    t1_price = modal - 25000
                t2_price = t1_price + 5000 if (t1_price + 5000) < modal else t1_price
                t3_price = None
            else:
                t1_price = _round5k(harga_bawah * 0.88)
                t2_price = _round5k(harga_bawah * 0.87)
                t3_price = _round5k(harga_bawah * 0.885) if in_t3 else None

        products.append(
            {
                "idx": idx,
                "mpn_code": mpn,
                "slug": slug,
                "kat_id": kat_id,
                "cat_slug": cat_slug,
                "cat_name": cat_name,
                "garansi_bln": garansi,
                "nama_kanonik": nama,
                "merek": merek,
                "harga_referensi": ref_price,
                "harga_modal": modal,
                "daya_kapasitas": daya,
                "dimensi_berat": dim,
                "expected_insight_flag": role,
                "in_toko3": in_t3,
                "toko1_sku": f"T1-{kat_id.split('-')[1]}-{idx:03d}",
                "toko2_sku": f"ELK2-{idx:03d}",
                "harga_toko1": t1_price,
                "harga_toko2": t2_price,
                "harga_toko3": t3_price,
                "harga_bawah": harga_bawah,
                "harga_rata_rata": harga_rata,
                "harga_atas": harga_atas,
                "offers": offers,
            }
        )
    return products


def _dirty_product_name(nama: str, merek: str, variant: int) -> str:
    if variant == 0:
        return f"  {nama}  "
    if variant == 1:
        return nama.replace("Inci", "in").replace("Liter", "L").upper()
    if variant == 2:
        return f"{merek}  {nama.replace('Smart TV LED', 'TV LED')}"
    return nama.lower()


def _generate_toko1_mysql(products: list[dict], rng: random.Random, sql_path: Path) -> dict:
    sql_path.parent.mkdir(parents=True, exist_ok=True)

    # Customers (45 rows with controlled dirty kota and no_hp formats)
    customers = []
    dirty_kota_count = 0
    dirty_phone_count = 0
    for idx, (nama, tipe, kota) in enumerate(CUSTOMERS_POOL[:45], start=1):
        base_num = f"812{10000000 + idx * 31731}"[:11]
        kota_val = kota
        hp_val = f"0{base_num}"
        if idx in (4, 15, 29):
            kota_val = "SBY" if kota == "Surabaya" else f"  {kota.lower()} "
            dirty_kota_count += 1
        elif idx in (11, 34):
            kota_val = None
            dirty_kota_count += 1

        if idx % 7 == 0:
            hp_val = f"+62 {base_num[:3]}-{base_num[3:7]}-{base_num[7:]}"
            dirty_phone_count += 1
        elif idx in (9, 25):
            hp_val = ""
            dirty_phone_count += 1
        elif idx in (18, 37):
            hp_val = None
            dirty_phone_count += 1

        tgl_gabung = (dt.date(2025, 2, 1) + dt.timedelta(days=idx * 9)).isoformat()
        customers.append(
            {
                "kd_cust": f"C1-{idx:03d}",
                "nama_cust": nama,
                "tipe_cust": tipe,
                "kota": kota_val,
                "no_hp": hp_val,
                "tgl_gabung": tgl_gabung,
            }
        )

    # Products table (24 rows; slight brand casing dirt on 2 rows)
    barang = []
    for p in products:
        merk_raw = p["merek"]
        if p["idx"] == 3:
            merk_raw = "nusatech"
        elif p["idx"] == 15:
            merk_raw = "Karya Home"
        barang.append(
            {
                "kd_barang": p["toko1_sku"],
                "kode_model": p["mpn_code"],
                "nama_barang": p["nama_kanonik"],
                "merk": merk_raw,
                "kd_kategori": p["kat_id"],
                "harga_beli": p["harga_modal"],
                "harga_jual": p["harga_toko1"],
                "stok_akhir": rng.randint(4, 28),
                "status_aktif": 1,
            }
        )

    # 180 base transactions (30/month)
    kasirs = ["Dina", "Riko", "Wati", "Bima"]
    headers = []
    details = []
    id_trx = 1
    id_det = 1

    # Reserve exact base indices (0-based out of 180) for isolated anomalies:
    dup_base_indices = {12, 54, 108, 159}
    mismatch_indices = {22, 88, 141}
    neg_qty_indices = {35, 127}
    zero_price_indices = {67, 165}

    dirty_status_count = 0
    dirty_payment_count = 0
    dirty_name_snap_count = 0

    anomaly_examples = {
        "duplicate_nota": [],
        "arithmetic_mismatch": [],
        "negative_qty": [],
        "zero_price": [],
    }

    clean_all_orders = 0
    clean_selesai_orders = 0
    clean_selesai_revenue = 0

    base_idx = 0
    for m_idx, bulan in enumerate(MONTHS):
        year, month = map(int, bulan.split("-"))
        max_day = calendar.monthrange(year, month)[1]
        days = sorted(rng.randint(1, max_day) for _ in range(30))
        for seq, day in enumerate(days, start=1):
            tgl = dt.date(year, month, day).isoformat()
            no_nota = f"T1/{year}/{month:02d}/{seq:04d}"
            cust = customers[rng.randrange(len(customers))]
            kasir = kasirs[base_idx % len(kasirs)]

            # Canonical status (about 88% Selesai, rest Batal/Retur/Diproses)
            if base_idx in neg_qty_indices or base_idx in zero_price_indices or base_idx in mismatch_indices or base_idx in dup_base_indices:
                canon_status = "Selesai"
            elif base_idx % 17 == 0:
                canon_status = "Batal"
            elif base_idx % 23 == 0:
                canon_status = "Retur"
            elif m_idx == 5 and seq >= 26:
                canon_status = "Diproses"
            else:
                canon_status = "Selesai"

            raw_status = canon_status
            if canon_status == "Selesai" and base_idx % 13 == 0:
                raw_status = "SELESAI" if base_idx % 2 == 0 else "Done"
                dirty_status_count += 1
            elif canon_status == "Batal" and base_idx % 2 == 0:
                raw_status = "Cancel"
                dirty_status_count += 1

            canon_pay = rng.choice(["Transfer Bank", "QRIS", "Kartu Kredit", "Tunai"])
            raw_pay = canon_pay
            if canon_pay == "Transfer Bank" and base_idx % 9 == 0:
                raw_pay = "TRF Bank" if base_idx % 2 == 0 else "transfer bank"
                dirty_payment_count += 1
            elif canon_pay == "QRIS" and base_idx % 11 == 0:
                raw_pay = "qris"
                dirty_payment_count += 1

            is_single_fault = base_idx in neg_qty_indices or base_idx in zero_price_indices
            n_items = 1 if is_single_fault else rng.choices([1, 2, 3], weights=[40, 40, 20], k=1)[0]

            # Guarantee all 24 SKUs appear in early clean transactions
            if base_idx < 24:
                chosen = [products[base_idx]]
                if n_items > 1:
                    others = [p for p in products if p["idx"] != products[base_idx]["idx"]]
                    chosen.extend(rng.sample(others, n_items - 1))
            else:
                chosen = rng.sample(products, n_items)

            tx_details = []
            total_kotor = 0
            potongan = 0
            for item_pos, prod in enumerate(chosen):
                qty = rng.choices([1, 2, 3], weights=[65, 25, 10], k=1)[0]
                harga = prod["harga_toko1"]
                # Keep discount <= 2.5% so normal realized net price stays strictly >= harga_bawah
                disc = _round5k(harga * qty * 0.02) if (cust["tipe_cust"] != "Ritel" and qty >= 2 and not is_single_fault) else 0
                if disc > int(harga * qty * 0.025):
                    disc = 0

                if base_idx in neg_qty_indices:
                    qty = -1
                    disc = 0
                elif base_idx in zero_price_indices:
                    qty = 1
                    harga = 0
                    disc = 0

                snap_name = prod["nama_kanonik"]
                if (base_idx + item_pos) % 14 == 0 and not is_single_fault:
                    snap_name = _dirty_product_name(prod["nama_kanonik"], prod["merek"], (base_idx + item_pos) % 3)
                    dirty_name_snap_count += 1

                gross = qty * harga
                sub = gross - disc
                tx_details.append(
                    {
                        "id_det": id_det,
                        "id_trx": id_trx,
                        "kd_barang": prod["toko1_sku"],
                        "nama_barang_snap": snap_name,
                        "qty": qty,
                        "harga_sat": harga,
                        "diskon_rp": disc,
                        "subtotal": sub,
                    }
                )
                id_det += 1
                total_kotor += gross
                potongan += disc

            true_netto = total_kotor - potongan
            recorded_netto = true_netto
            if base_idx in mismatch_indices:
                delta = [25000, -50000, 100000][sorted(mismatch_indices).index(base_idx)]
                recorded_netto = true_netto + delta
                anomaly_examples["arithmetic_mismatch"].append(
                    {"no_nota": no_nota, "recorded_total_netto": recorded_netto, "expected_total_netto": true_netto}
                )
            elif base_idx in neg_qty_indices:
                anomaly_examples["negative_qty"].append({"no_nota": no_nota, "qty": -1})
            elif base_idx in zero_price_indices:
                anomaly_examples["zero_price"].append({"no_nota": no_nota, "harga_sat": 0})

            hdr = {
                "id_trx": id_trx,
                "no_nota": no_nota,
                "tgl_jual": tgl,
                "kd_cust": cust["kd_cust"],
                "metode_bayar": raw_pay,
                "status_nota": raw_status,
                "total_kotor": total_kotor,
                "potongan": potongan,
                "total_netto": recorded_netto,
                "kasir": kasir,
            }
            headers.append(hdr)
            details.extend(tx_details)
            id_trx += 1

            # Ground-truth clean accounting (base rows minus 4 quarantined fault orders)
            if not is_single_fault:
                clean_all_orders += 1
                if canon_status == "Selesai":
                    clean_selesai_orders += 1
                    clean_selesai_revenue += true_netto

            # Duplicate this entire order (header + child lines) for the 4 duplicate targets
            if base_idx in dup_base_indices:
                dup_hdr = dict(hdr)
                dup_hdr["id_trx"] = id_trx
                headers.append(dup_hdr)
                for d in tx_details:
                    dup_d = dict(d)
                    dup_d["id_det"] = id_det
                    dup_d["id_trx"] = id_trx
                    details.append(dup_d)
                    id_det += 1
                anomaly_examples["duplicate_nota"].append(no_nota)
                id_trx += 1

            base_idx += 1

    # Emit MySQL 8 SQL dump
    sql_lines = [
        "-- Toko Elektronik 1 (Data Demo POC SYNCHRO - MySQL 8.0+)",
        "-- Menyertakan anomali data kotor terkendali untuk uji SYNCHRO Data Cleansing & Data Quality.",
        "SET NAMES utf8mb4;",
        "SET FOREIGN_KEY_CHECKS = 0;",
        "",
        "CREATE DATABASE IF NOT EXISTS toko_elektronik_1",
        "  CHARACTER SET utf8mb4",
        "  COLLATE utf8mb4_unicode_ci;",
        "USE toko_elektronik_1;",
        "",
        "DROP VIEW IF EXISTS v_sales_report_toko1;",
        "DROP TABLE IF EXISTS trx_penjualan_detail;",
        "DROP TABLE IF EXISTS trx_penjualan;",
        "DROP TABLE IF EXISTS mst_customer;",
        "DROP TABLE IF EXISTS mst_barang;",
        "DROP TABLE IF EXISTS mst_kategori;",
        "",
        "CREATE TABLE mst_kategori (",
        "  kd_kategori VARCHAR(16) PRIMARY KEY,",
        "  nama_kategori VARCHAR(100) NOT NULL,",
        "  garansi_bln INT NOT NULL",
        ") ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;",
        "",
        "CREATE TABLE mst_barang (",
        "  kd_barang VARCHAR(24) PRIMARY KEY,",
        "  kode_model VARCHAR(32) NOT NULL,",
        "  nama_barang VARCHAR(160) NOT NULL,",
        "  merk VARCHAR(64) NOT NULL,",
        "  kd_kategori VARCHAR(16) NOT NULL,",
        "  harga_beli BIGINT NOT NULL,",
        "  harga_jual BIGINT NOT NULL,",
        "  stok_akhir INT NOT NULL,",
        "  status_aktif TINYINT(1) NOT NULL DEFAULT 1,",
        "  CONSTRAINT fk_t1_barang_kat FOREIGN KEY (kd_kategori) REFERENCES mst_kategori(kd_kategori)",
        ") ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;",
        "",
        "CREATE TABLE mst_customer (",
        "  kd_cust VARCHAR(16) PRIMARY KEY,",
        "  nama_cust VARCHAR(120) NOT NULL,",
        "  tipe_cust VARCHAR(32) NOT NULL,",
        "  kota VARCHAR(64) NULL,",
        "  no_hp VARCHAR(32) NULL,",
        "  tgl_gabung DATE NOT NULL",
        ") ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;",
        "",
        "CREATE TABLE trx_penjualan (",
        "  id_trx INT AUTO_INCREMENT PRIMARY KEY,",
        "  no_nota VARCHAR(32) NOT NULL,",
        "  tgl_jual DATE NOT NULL,",
        "  kd_cust VARCHAR(16) NOT NULL,",
        "  metode_bayar VARCHAR(40) NOT NULL,",
        "  status_nota VARCHAR(32) NOT NULL,",
        "  total_kotor BIGINT NOT NULL,",
        "  potongan BIGINT NOT NULL,",
        "  total_netto BIGINT NOT NULL,",
        "  kasir VARCHAR(64) NOT NULL,",
        "  CONSTRAINT fk_t1_trx_cust FOREIGN KEY (kd_cust) REFERENCES mst_customer(kd_cust)",
        ") ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;",
        "",
        "CREATE INDEX idx_t1_no_nota ON trx_penjualan(no_nota);",
        "CREATE INDEX idx_t1_tgl_jual ON trx_penjualan(tgl_jual);",
        "",
        "CREATE TABLE trx_penjualan_detail (",
        "  id_det INT AUTO_INCREMENT PRIMARY KEY,",
        "  id_trx INT NOT NULL,",
        "  kd_barang VARCHAR(24) NOT NULL,",
        "  nama_barang_snap VARCHAR(180) NOT NULL,",
        "  qty INT NOT NULL,",
        "  harga_sat BIGINT NOT NULL,",
        "  diskon_rp BIGINT NOT NULL,",
        "  subtotal BIGINT NOT NULL,",
        "  CONSTRAINT fk_t1_det_trx FOREIGN KEY (id_trx) REFERENCES trx_penjualan(id_trx),",
        "  CONSTRAINT fk_t1_det_brg FOREIGN KEY (kd_barang) REFERENCES mst_barang(kd_barang)",
        ") ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;",
        "",
        "CREATE OR REPLACE VIEW v_sales_report_toko1 AS",
        "SELECT",
        "  t.id_trx,",
        "  t.no_nota,",
        "  t.tgl_jual,",
        "  t.kd_cust,",
        "  c.nama_cust,",
        "  c.tipe_cust,",
        "  c.kota,",
        "  c.no_hp,",
        "  t.metode_bayar,",
        "  t.status_nota,",
        "  t.total_kotor,",
        "  t.potongan,",
        "  t.total_netto,",
        "  t.kasir,",
        "  d.id_det,",
        "  d.kd_barang,",
        "  b.kode_model,",
        "  b.nama_barang AS nama_barang_master,",
        "  d.nama_barang_snap,",
        "  b.merk,",
        "  k.nama_kategori,",
        "  b.harga_beli,",
        "  b.harga_jual AS harga_katalog,",
        "  d.qty,",
        "  d.harga_sat,",
        "  d.diskon_rp,",
        "  d.subtotal",
        "FROM trx_penjualan t",
        "JOIN trx_penjualan_detail d ON d.id_trx = t.id_trx",
        "JOIN mst_barang b ON b.kd_barang = d.kd_barang",
        "JOIN mst_kategori k ON k.kd_kategori = b.kd_kategori",
        "JOIN mst_customer c ON c.kd_cust = t.kd_cust;",
        "",
        "SET FOREIGN_KEY_CHECKS = 1;",
        "START TRANSACTION;",
        "",
    ]

    for cid, _, cname, _, garansi in CATEGORIES:
        sql_lines.append(
            f"INSERT INTO mst_kategori (kd_kategori, nama_kategori, garansi_bln) "
            f"VALUES ({_sql_lit(cid)}, {_sql_lit(cname)}, {garansi});"
        )
    sql_lines.append("")
    for b in barang:
        cols = list(b.keys())
        vals = ", ".join(_sql_lit(b[c]) for c in cols)
        sql_lines.append(f"INSERT INTO mst_barang ({', '.join(cols)}) VALUES ({vals});")
    sql_lines.append("")
    for c in customers:
        cols = list(c.keys())
        vals = ", ".join(_sql_lit(c[k]) for k in cols)
        sql_lines.append(f"INSERT INTO mst_customer ({', '.join(cols)}) VALUES ({vals});")
    sql_lines.append("")
    for h in headers:
        cols = list(h.keys())
        vals = ", ".join(_sql_lit(h[k]) for k in cols)
        sql_lines.append(f"INSERT INTO trx_penjualan ({', '.join(cols)}) VALUES ({vals});")
    sql_lines.append("")
    for d in details:
        cols = list(d.keys())
        vals = ", ".join(_sql_lit(d[k]) for k in cols)
        sql_lines.append(f"INSERT INTO trx_penjualan_detail ({', '.join(cols)}) VALUES ({vals});")
    sql_lines.append("")
    sql_lines.append("COMMIT;")
    sql_lines.append("")

    sql_path.write_text("\n".join(sql_lines), encoding="utf-8")

    return {
        "file": "toko-1-mysql/toko1_mysql.sql",
        "dialect": "MySQL 8.0+",
        "baris_mentah": len(headers),
        "baris_detail_mentah": len(details),
        "baris_bersih_semua_status": clean_all_orders,
        "baris_bersih_selesai": clean_selesai_orders,
        "omzet_bersih_selesai_idr": clean_selesai_revenue,
        "anomalies": {
            "duplicate_nota_count": 4,
            "arithmetic_mismatch_count": 3,
            "negative_qty_count": 2,
            "zero_price_count": 2,
            "dirty_kota_customers": dirty_kota_count,
            "dirty_phone_customers": dirty_phone_count,
            "dirty_status_rows": dirty_status_count,
            "dirty_payment_rows": dirty_payment_count,
            "dirty_product_name_snaps": dirty_name_snap_count,
            "dirty_brand_master_rows": 2,
        },
        "examples": anomaly_examples,
    }


def _col_letter(idx_1: int) -> str:
    out = []
    n = idx_1
    while n > 0:
        n, rem = divmod(n - 1, 26)
        out.append(chr(65 + rem))
    return "".join(reversed(out))


def _xl_str(ref: str, value: str, style: int = 0) -> str:
    s = f' s="{style}"' if style else ""
    return f'<c r="{ref}"{s} t="inlineStr"><is><t>{xml_escape(str(value))}</t></is></c>'


def _xl_num(ref: str, value: int | float, style: int = 0) -> str:
    s = f' s="{style}"' if style else ""
    return f'<c r="{ref}"{s}><v>{value}</v></c>'


def _build_xl_sheet(rows_xml: list[tuple[int, list[str]]], widths: list[float], filter_ref: str | None = None) -> str:
    cols = "".join(f'<col min="{i}" max="{i}" width="{w:.1f}" customWidth="1"/>' for i, w in enumerate(widths, 1))
    rows = "".join(f'<row r="{r}">{"".join(cells)}</row>' for r, cells in rows_xml)
    af = f'<autoFilter ref="{filter_ref}"/>' if filter_ref else ""
    return (
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
        '<sheetViews><sheetView workbookViewId="0">'
        '<pane ySplit="1" topLeftCell="A2" activePane="bottomLeft" state="frozen"/>'
        "</sheetView></sheetViews>"
        '<sheetFormatPr defaultRowHeight="20"/>'
        f"<cols>{cols}</cols>"
        f"<sheetData>{rows}</sheetData>"
        f"{af}"
        "</worksheet>"
    )


def _write_two_sheet_xlsx(path: Path, sales_rows: list[dict], products: list[dict]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    headers = [
        "No_Invoice", "Tanggal", "Kode_Item", "Kode_Pabrikan", "Nama_Barang",
        "Kategori", "Merk", "Nama_Pembeli", "Kota", "Qty",
        "Harga_Satuan", "Diskon", "Total_Bayar", "Cara_Bayar", "Status",
    ]
    s1_rows = [(1, [_xl_str(f"{_col_letter(i)}1", h, 1) for i, h in enumerate(headers, 1)])]
    for r_idx, row in enumerate(sales_rows, start=2):
        if row.get("_blank"):
            s1_rows.append((r_idx, [_xl_str(f"A{r_idx}", "")]))
            continue
        cells = [
            _xl_str(f"A{r_idx}", row["No_Invoice"]),
            _xl_str(f"B{r_idx}", row["Tanggal"]),
            _xl_str(f"C{r_idx}", row["Kode_Item"]),
            _xl_str(f"D{r_idx}", row["Kode_Pabrikan"]),
            _xl_str(f"E{r_idx}", row["Nama_Barang"]),
            _xl_str(f"F{r_idx}", row["Kategori"]),
            _xl_str(f"G{r_idx}", row["Merk"]),
            _xl_str(f"H{r_idx}", row["Nama_Pembeli"]),
            _xl_str(f"I{r_idx}", row["Kota"]),
            _xl_num(f"J{r_idx}", row["Qty"], 3),
        ]
        if isinstance(row["Harga_Satuan"], str):
            cells.append(_xl_str(f"K{r_idx}", row["Harga_Satuan"]))
        else:
            cells.append(_xl_num(f"K{r_idx}", row["Harga_Satuan"], 2))
        cells.append(_xl_num(f"L{r_idx}", row["Diskon"], 2))
        if isinstance(row["Total_Bayar"], str):
            cells.append(_xl_str(f"M{r_idx}", row["Total_Bayar"]))
        else:
            cells.append(_xl_num(f"M{r_idx}", row["Total_Bayar"], 2))
        cells.append(_xl_str(f"N{r_idx}", row["Cara_Bayar"]))
        cells.append(_xl_str(f"O{r_idx}", row["Status"]))
        s1_rows.append((r_idx, cells))

    s1_xml = _build_xl_sheet(
        s1_rows,
        [21, 14, 12, 15, 38, 22, 14, 26, 15, 7, 17, 14, 17, 16, 13],
        filter_ref=f"A1:O{len(sales_rows) + 1}",
    )

    h2 = ["Kode_Item", "Kode_Pabrikan", "Nama_Barang", "Merk", "Harga_Jual_Toko2", "Stok_Akhir"]
    s2_rows = [(1, [_xl_str(f"{_col_letter(i)}1", h, 1) for i, h in enumerate(h2, 1)])]
    for r_idx, p in enumerate(products, start=2):
        s2_rows.append(
            (
                r_idx,
                [
                    _xl_str(f"A{r_idx}", p["toko2_sku"]),
                    _xl_str(f"B{r_idx}", p["mpn_code"]),
                    _xl_str(f"C{r_idx}", p["nama_kanonik"]),
                    _xl_str(f"D{r_idx}", p["merek"]),
                    _xl_num(f"E{r_idx}", p["harga_toko2"], 2),
                    _xl_num(f"F{r_idx}", 6 + (p["idx"] * 3) % 24, 3),
                ],
            )
        )
    s2_xml = _build_xl_sheet(
        s2_rows,
        [13, 15, 40, 15, 18, 12],
        filter_ref=f"A1:F{len(products) + 1}",
    )

    styles = """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
  <numFmts count="1"><numFmt numFmtId="164" formatCode="&quot;Rp&quot; #,##0"/></numFmts>
  <fonts count="2">
    <font><sz val="10"/><color rgb="FF181A1B"/><name val="Calibri"/></font>
    <font><b/><sz val="10"/><color rgb="FFFFFFFF"/><name val="Calibri"/></font>
  </fonts>
  <fills count="3">
    <fill><patternFill patternType="none"/></fill>
    <fill><patternFill patternType="gray125"/></fill>
    <fill><patternFill patternType="solid"><fgColor rgb="FF181A1B"/></patternFill></fill>
  </fills>
  <borders count="2">
    <border><left/><right/><top/><bottom/><diagonal/></border>
    <border>
      <left style="thin"><color rgb="FFD8D3C8"/></left>
      <right style="thin"><color rgb="FFD8D3C8"/></right>
      <top style="thin"><color rgb="FFD8D3C8"/></top>
      <bottom style="thin"><color rgb="FFD8D3C8"/></bottom>
      <diagonal/>
    </border>
  </borders>
  <cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>
  <cellXfs count="4">
    <xf numFmtId="0" fontId="0" fillId="0" borderId="1" xfId="0"/>
    <xf numFmtId="0" fontId="1" fillId="2" borderId="1" xfId="0"/>
    <xf numFmtId="164" fontId="0" fillId="0" borderId="1" xfId="0"/>
    <xf numFmtId="3" fontId="0" fillId="0" borderId="1" xfId="0"/>
  </cellXfs>
</styleSheet>"""

    content_types = """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
  <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
  <Default Extension="xml" ContentType="application/xml"/>
  <Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>
  <Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>
  <Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>
  <Override PartName="/xl/worksheets/sheet2.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>
</Types>"""

    root_rels = """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>
</Relationships>"""

    wb_xml = """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"
          xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">
  <sheets>
    <sheet name="Laporan_Penjualan" sheetId="1" r:id="rId1"/>
    <sheet name="Daftar_Harga_Toko2" sheetId="2" r:id="rId2"/>
  </sheets>
</workbook>"""

    wb_rels = """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>
  <Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet2.xml"/>
  <Relationship Id="rId3" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>
</Relationships>"""

    with zipfile.ZipFile(path, "w", compression=zipfile.ZIP_DEFLATED) as zf:
        zf.writestr("[Content_Types].xml", content_types)
        zf.writestr("_rels/.rels", root_rels)
        zf.writestr("xl/workbook.xml", wb_xml)
        zf.writestr("xl/_rels/workbook.xml.rels", wb_rels)
        zf.writestr("xl/styles.xml", styles)
        zf.writestr("xl/worksheets/sheet1.xml", s1_xml)
        zf.writestr("xl/worksheets/sheet2.xml", s2_xml)


def _generate_toko2_excel(products: list[dict], rng: random.Random, t2_dir: Path) -> dict:
    t2_dir.mkdir(parents=True, exist_ok=True)

    # 31 unique base rows per month * 6 months = 186 base rows.
    # Global index 0..185; reserve index 0 of each month (0, 31, 62, 93, 124, 155) as completely CLEAN rows to duplicate!
    dup_source_indices = {m * 31 for m in range(6)}

    # Assign exact non-overlapping anomaly indices across 0..185 (all disjoint from dup_source_indices!)
    slash_date_idx = {m * 31 + off for m in range(6) for off in (2, 8, 15, 22)}  # 24 rows
    mon_date_idx = {m * 31 + off for m in range(6) for off in (5, 19)}            # 12 rows
    rp_text_idx = {3, 11, 24, 34, 44, 57, 66, 78, 97, 109, 120, 129, 141, 160, 174}  # 15 rows
    missing_mpn_idx = {4, 17, 37, 52, 69, 86, 102, 118, 136, 168}                 # 10 rows
    dirty_kota_idx = {7, 29, 46, 73, 104, 132, 151, 179}                          # 8 rows
    missing_pay_idx = {14, 65, 115, 171}                                          # 4 rows
    arith_mismatch_idx = {10, 49, 112, 163}                                       # 4 rows

    # Sanity check: none of the duplicate source rows carry any of those exact-count anomalies
    for s in (slash_date_idx, mon_date_idx, rp_text_idx, missing_mpn_idx, dirty_kota_idx, missing_pay_idx, arith_mismatch_idx):
        assert dup_source_indices.isdisjoint(s)

    all_consolidated_rows = []
    monthly_files_meta = []
    clean_all_rows = 0
    clean_selesai_rows = 0
    clean_selesai_revenue = 0

    examples = {
        "duplicate_invoices": [],
        "arithmetic_mismatch": [],
        "rp_text_samples": [],
        "mixed_date_samples": [],
        "blank_row_files": ["sales_toko2_2026_07.xlsx", "sales_toko2_2026_10.xlsx"],
    }

    g_idx = 0
    for m_idx, bulan in enumerate(MONTHS):
        year, month = map(int, bulan.split("-"))
        max_day = calendar.monthrange(year, month)[1]
        days = sorted(rng.randint(1, max_day) for _ in range(31))
        month_rows = []

        for seq, day in enumerate(days, start=1):
            d_obj = dt.date(year, month, day)
            inv_no = f"T2-{year}{month:02d}-{seq:04d}"
            prod = products[(g_idx) % len(products)] if g_idx < 24 else rng.choice(products)
            cust_name, cust_seg, cust_city = CUSTOMERS_POOL[rng.randrange(len(CUSTOMERS_POOL))]

            qty = rng.choices([1, 2, 3], weights=[68, 24, 8], k=1)[0]
            harga = prod["harga_toko2"]
            disc = _round5k(harga * qty * 0.02) if (cust_seg != "Ritel" and qty >= 2 and g_idx not in dup_source_indices) else 0
            if disc > int(harga * qty * 0.025):
                disc = 0
            true_total = (qty * harga) - disc

            if g_idx in dup_source_indices or g_idx in arith_mismatch_idx:
                canon_status = "Selesai"
            elif g_idx % 19 == 0:
                canon_status = "Batal"
            elif g_idx % 29 == 0:
                canon_status = "Retur"
            else:
                canon_status = "Selesai"

            # Apply raw date formatting
            if g_idx in slash_date_idx:
                tgl_str = f"{day:02d}/{month:02d}/{year}"
                if len(examples["mixed_date_samples"]) < 4:
                    examples["mixed_date_samples"].append({"invoice": inv_no, "raw_date": tgl_str})
            elif g_idx in mon_date_idx:
                tgl_str = f"{day:02d}-{MON_ABBR[month]}-{year}"
                if len(examples["mixed_date_samples"]) < 6:
                    examples["mixed_date_samples"].append({"invoice": inv_no, "raw_date": tgl_str})
            else:
                tgl_str = d_obj.isoformat()

            # Apply MPN, product name, brand, city, payment, status dirtiness
            kode_pabrikan = prod["mpn_code"]
            if g_idx in missing_mpn_idx:
                kode_pabrikan = "" if g_idx % 2 == 0 else "-"

            nama_brg = prod["nama_kanonik"]
            merk_raw = prod["merek"]
            if g_idx not in dup_source_indices and g_idx % 12 == 1:
                nama_brg = _dirty_product_name(prod["nama_kanonik"], prod["merek"], g_idx % 3)
            if g_idx not in dup_source_indices and g_idx % 15 == 6:
                merk_raw = prod["merek"].lower() if g_idx % 2 == 0 else f" {prod['merek']} "

            kota_raw = cust_city
            if g_idx in dirty_kota_idx:
                kota_raw = ["", "-", "N/A"][g_idx % 3]
            elif g_idx not in dup_source_indices and g_idx % 11 == 3:
                kota_raw = "SBY" if cust_city == "Surabaya" else f"  {cust_city.upper()} "

            pay_raw = rng.choice(["Transfer Bank", "QRIS", "Tunai", "Kartu Kredit"])
            if g_idx in missing_pay_idx:
                pay_raw = ""
            elif g_idx not in dup_source_indices and pay_raw == "Transfer Bank" and g_idx % 8 == 2:
                pay_raw = "TRF" if g_idx % 2 == 0 else "Transfer  Bank"

            status_raw = canon_status
            if g_idx not in dup_source_indices:
                if canon_status == "Selesai" and g_idx % 10 == 6:
                    status_raw = "Lunas" if g_idx % 2 == 0 else "SELESAI "
                elif canon_status == "Batal" and g_idx % 2 == 1:
                    status_raw = "Cancel"

            recorded_total = true_total
            if g_idx in arith_mismatch_idx:
                delta = [50000, -30000, 75000, -25000][sorted(arith_mismatch_idx).index(g_idx)]
                recorded_total = true_total + delta
                examples["arithmetic_mismatch"].append(
                    {"invoice": inv_no, "recorded_total": recorded_total, "expected_total": true_total}
                )

            harga_cell: int | str = harga
            total_cell: int | str = recorded_total
            if g_idx in rp_text_idx:
                if g_idx % 2 == 0:
                    harga_cell = _fmt_rp(harga)
                    total_cell = _fmt_rp(recorded_total)
                else:
                    harga_cell = f"{harga:,}"
                    total_cell = f"{recorded_total:,}"
                if len(examples["rp_text_samples"]) < 4:
                    examples["rp_text_samples"].append({"invoice": inv_no, "harga_raw": harga_cell, "total_raw": total_cell})

            row_dict = {
                "No_Invoice": inv_no,
                "Tanggal": tgl_str,
                "Kode_Item": prod["toko2_sku"],
                "Kode_Pabrikan": kode_pabrikan,
                "Nama_Barang": nama_brg,
                "Kategori": prod["cat_name"],
                "Merk": merk_raw,
                "Nama_Pembeli": cust_name,
                "Kota": kota_raw,
                "Qty": qty,
                "Harga_Satuan": harga_cell,
                "Diskon": disc,
                "Total_Bayar": total_cell,
                "Cara_Bayar": pay_raw,
                "Status": status_raw,
            }
            month_rows.append(row_dict)

            clean_all_rows += 1
            if canon_status == "Selesai":
                clean_selesai_rows += 1
                clean_selesai_revenue += true_total

            if g_idx in dup_source_indices:
                month_rows.append(dict(row_dict))
                examples["duplicate_invoices"].append(inv_no)

            # Insert 1 blank separator row mid-table in July and October
            if bulan in ("2026-07", "2026-10") and seq == 16:
                month_rows.append({"_blank": True})

            g_idx += 1

        fname = f"sales_toko2_{year}_{month:02d}.xlsx"
        _write_two_sheet_xlsx(t2_dir / fname, month_rows, products)
        monthly_files_meta.append({"file": f"toko-2-excel/{fname}", "raw_rows": len(month_rows)})
        all_consolidated_rows.extend(month_rows)

    consol_path = t2_dir / "rekap_opsional" / "sales_toko2_gabungan_2026.xlsx"
    _write_two_sheet_xlsx(consol_path, all_consolidated_rows, products)

    return {
        "files": monthly_files_meta,
        "optional_consolidated_file": "toko-2-excel/rekap_opsional/sales_toko2_gabungan_2026.xlsx",
        "format": "Excel OOXML (.xlsx)",
        "baris_mentah": len(all_consolidated_rows),
        "baris_bersih_semua_status": clean_all_rows,
        "baris_bersih_selesai": clean_selesai_rows,
        "omzet_bersih_selesai_idr": clean_selesai_revenue,
        "anomalies": {
            "mixed_date_dd_mm_yyyy": 24,
            "mixed_date_dd_mon_yyyy": 12,
            "currency_stored_as_text": 15,
            "exact_duplicate_rows": 6,
            "blank_separator_rows": 2,
            "missing_kode_pabrikan": 10,
            "missing_or_placeholder_kota": 8,
            "missing_cara_bayar": 4,
            "arithmetic_mismatch_count": 4,
        },
        "examples": examples,
    }


def _generate_toko3_postgresql(products: list[dict], rng: random.Random, sql_path: Path) -> dict:
    sql_path.parent.mkdir(parents=True, exist_ok=True)

    # 12 canonical UNIT items + 8 SPAREPART + 4 JASA = 24 inv_items
    unit_prods = [p for p in products if p["in_toko3"]]
    assert len(unit_prods) == 12

    inv_items = []
    null_mpn_list = []
    for idx, p in enumerate(unit_prods, start=1):
        mpn_val = None if p["mpn_code"] in TOKO3_NULL_MPN_TARGETS else p["mpn_code"]
        if mpn_val is None:
            null_mpn_list.append({"item_id": f"SVC-UNIT-{idx:03d}", "item_name": p["nama_kanonik"], "true_mpn": p["mpn_code"]})
        inv_items.append(
            {
                "item_id": f"SVC-UNIT-{idx:03d}",
                "mpn_code": mpn_val,
                "item_type": "UNIT",
                "item_name": p["nama_kanonik"],
                "brand_name": p["merek"],
                "category_code": p["kat_id"],
                "cost_idr": p["harga_modal"],
                "sell_price_idr": p["harga_toko3"],
                "stock_qty": rng.randint(3, 18),
                "is_active": True,
            }
        )
    for item_id, name, brand, cost, sell, stk in TOKO3_SPAREPARTS:
        inv_items.append(
            {
                "item_id": item_id,
                "mpn_code": None,
                "item_type": "SPAREPART",
                "item_name": name,
                "brand_name": brand,
                "category_code": "KAT-SVC",
                "cost_idr": cost,
                "sell_price_idr": sell,
                "stock_qty": stk,
                "is_active": True,
            }
        )
    for item_id, name, brand, cost, sell in TOKO3_SERVICES:
        inv_items.append(
            {
                "item_id": item_id,
                "mpn_code": None,
                "item_type": "JASA",
                "item_name": name,
                "brand_name": brand,
                "category_code": "KAT-SVC",
                "cost_idr": cost,
                "sell_price_idr": sell,
                "stock_qty": 999,
                "is_active": True,
            }
        )

    unit_items = [i for i in inv_items if i["item_type"] == "UNIT"]
    part_items = [i for i in inv_items if i["item_type"] == "SPAREPART"]
    jasa_items = [i for i in inv_items if i["item_type"] == "JASA"]

    # 40 clients with dirty phone and city formats
    clients = []
    dirty_phones = 0
    dirty_cities = 0
    for idx, (nama, seg, kota) in enumerate(CUSTOMERS_POOL[:40], start=1):
        base_num = f"813{20000000 + idx * 41297}"[:11]
        phone = f"0{base_num}"
        if idx % 6 == 0:
            phone = f"+62 {base_num[:3]}-{base_num[3:7]}-{base_num[7:]}"
            dirty_phones += 1
        elif idx % 9 == 0:
            phone = f"62{base_num}"
            dirty_phones += 1
        elif idx in (13, 28):
            phone = "08123"
            dirty_phones += 1
        elif idx in (17, 35):
            phone = None
            dirty_phones += 1

        city_val = kota
        if idx in (3, 14, 26):
            city_val = f"Kota {kota}" if idx != 14 else "sby"
            dirty_cities += 1
        elif idx in (22, 38):
            city_val = None
            dirty_cities += 1

        clients.append(
            {
                "client_id": f"CL3-{idx:03d}",
                "full_name": nama,
                "client_segment": seg,
                "city_name": city_val,
                "phone_number": phone,
                "registered_at": (dt.date(2025, 3, 5) + dt.timedelta(days=idx * 8)).isoformat(),
            }
        )

    # 150 base orders (25/month) + 4 duplicates = 154 orders
    dup_base_indices = {11, 47, 95, 134}
    mismatch_indices = {19, 73, 121}
    bad_qty_indices = {31, 109}      # 1 qty=0, 1 qty=-1
    zero_price_indices = {58, 139}

    orders = []
    order_items = []
    order_seq = 1
    line_id = 1

    clean_all_orders = 0
    clean_selesai_orders = 0
    clean_selesai_revenue = 0
    dirty_status_rows = 0

    examples = {
        "duplicate_work_orders": [],
        "arithmetic_mismatch": [],
        "invalid_qty": [],
        "zero_price": [],
        "null_mpn_units": null_mpn_list,
    }

    base_idx = 0
    for m_idx, bulan in enumerate(MONTHS):
        year, month = map(int, bulan.split("-"))
        max_day = calendar.monthrange(year, month)[1]
        days = sorted(rng.randint(1, max_day) for _ in range(25))
        for seq, day in enumerate(days, start=1):
            order_date = dt.date(year, month, day).isoformat()
            wo_no = f"WO-T3-{year}{month:02d}-{seq:04d}"
            client = clients[rng.randrange(len(clients))]

            is_single_fault = base_idx in bad_qty_indices or base_idx in zero_price_indices
            if is_single_fault:
                order_type = "UNIT_SALE" if base_idx % 2 == 0 else "SERVICE"
            elif base_idx < 12:
                order_type = "UNIT_SALE"
            else:
                order_type = rng.choices(["SERVICE", "UNIT_SALE", "MIXED"], weights=[45, 35, 20], k=1)[0]

            tech_id = None if order_type == "UNIT_SALE" else TOKO3_TECHNICIANS[base_idx % len(TOKO3_TECHNICIANS)][0]

            if is_single_fault or base_idx in dup_base_indices or base_idx in mismatch_indices:
                canon_status = "Selesai"
            elif base_idx % 16 == 0:
                canon_status = "Batal"
            elif m_idx == 5 and seq >= 22:
                canon_status = "Diproses"
            else:
                canon_status = "Selesai"

            raw_status = canon_status
            if canon_status == "Selesai" and base_idx % 5 == 0:
                raw_status = "Completed" if base_idx % 2 == 0 else "SELESAI"
                dirty_status_rows += 1
            elif canon_status == "Batal" and base_idx % 2 == 0:
                raw_status = "Cancelled"
                dirty_status_rows += 1
            elif canon_status == "Diproses":
                raw_status = "In Progress"
                dirty_status_rows += 1

            pay_ch = rng.choice(["Transfer Bank", "QRIS", "Tunai", "Tempo 30 Hari"])

            # Select items according to order_type
            picked = []
            if is_single_fault:
                picked = [unit_items[base_idx % len(unit_items)]] if order_type == "UNIT_SALE" else [part_items[base_idx % len(part_items)]]
            elif base_idx < 12:
                picked = [unit_items[base_idx]]
            elif order_type == "UNIT_SALE":
                picked = rng.sample(unit_items, rng.choices([1, 2], weights=[75, 25], k=1)[0])
            elif order_type == "SERVICE":
                picked = [rng.choice(jasa_items), rng.choice(part_items)]
            else:
                picked = [rng.choice(jasa_items), rng.choice(unit_items)]

            lines_for_order = []
            service_fee = 0
            parts_units = 0
            discount_total = 0

            for pos, item in enumerate(picked):
                qty = 1 if item["item_type"] == "JASA" else rng.choices([1, 2], weights=[80, 20], k=1)[0]
                price = item["sell_price_idr"]
                disc = _round5k(price * qty * 0.02) if (item["item_type"] == "UNIT" and client["client_segment"] != "Ritel" and qty >= 2 and not is_single_fault) else 0
                if disc > int(price * qty * 0.025):
                    disc = 0

                if base_idx in bad_qty_indices:
                    qty = 0 if base_idx == min(bad_qty_indices) else -1
                    disc = 0
                    examples["invalid_qty"].append({"work_order_no": wo_no, "qty": qty})
                elif base_idx in zero_price_indices:
                    qty = 1
                    price = 0
                    disc = 0
                    examples["zero_price"].append({"work_order_no": wo_no, "unit_price_idr": 0})

                desc_raw = item["item_name"]
                if (base_idx + pos) % 11 == 0 and not is_single_fault:
                    desc_raw = f"{item['brand_name']}  {item['item_name']}"

                gross = qty * price
                line_total = gross - disc
                if item["item_type"] == "JASA":
                    service_fee += gross
                else:
                    parts_units += gross
                discount_total += disc

                lines_for_order.append(
                    {
                        "line_id": line_id,
                        "order_seq": order_seq,
                        "item_id": item["item_id"],
                        "item_desc_raw": desc_raw,
                        "qty": qty,
                        "unit_price_idr": price,
                        "line_discount_idr": disc,
                        "line_total_idr": line_total,
                    }
                )
                line_id += 1

            true_grand = service_fee + parts_units - discount_total
            recorded_grand = true_grand
            if base_idx in mismatch_indices:
                delta = [35000, -45000, 75000][sorted(mismatch_indices).index(base_idx)]
                recorded_grand = true_grand + delta
                examples["arithmetic_mismatch"].append(
                    {"work_order_no": wo_no, "recorded_grand_total": recorded_grand, "expected_grand_total": true_grand}
                )

            hdr = {
                "order_seq": order_seq,
                "work_order_no": wo_no,
                "order_date": order_date,
                "client_id": client["client_id"],
                "tech_id": tech_id,
                "order_type": order_type,
                "payment_channel": pay_ch,
                "order_status": raw_status,
                "service_fee_idr": service_fee,
                "parts_units_idr": parts_units,
                "discount_idr": discount_total,
                "grand_total_idr": recorded_grand,
            }
            orders.append(hdr)
            order_items.extend(lines_for_order)
            order_seq += 1

            if not is_single_fault:
                clean_all_orders += 1
                if canon_status == "Selesai":
                    clean_selesai_orders += 1
                    clean_selesai_revenue += true_grand

            if base_idx in dup_base_indices:
                dup_hdr = dict(hdr)
                dup_hdr["order_seq"] = order_seq
                orders.append(dup_hdr)
                for l in lines_for_order:
                    dup_l = dict(l)
                    dup_l["line_id"] = line_id
                    dup_l["order_seq"] = order_seq
                    order_items.append(dup_l)
                    line_id += 1
                examples["duplicate_work_orders"].append(wo_no)
                order_seq += 1

            base_idx += 1

    # Emit PostgreSQL 14+ SQL dump
    sql_lines = [
        "-- Service Elektronik Toko 3 (Data Demo POC SYNCHRO - PostgreSQL 14+)",
        "-- Menyertakan order servis, sparepart, penjualan unit, dan anomali data kotor terkendali.",
        "BEGIN;",
        "",
        "DROP VIEW IF EXISTS v_sales_report_toko3;",
        "DROP TABLE IF EXISTS svc_order_items CASCADE;",
        "DROP TABLE IF EXISTS svc_sales_orders CASCADE;",
        "DROP TABLE IF EXISTS svc_technicians CASCADE;",
        "DROP TABLE IF EXISTS crm_clients CASCADE;",
        "DROP TABLE IF EXISTS inv_items CASCADE;",
        "DROP TABLE IF EXISTS ref_service_categories CASCADE;",
        "",
        "CREATE TABLE ref_service_categories (",
        "  category_code VARCHAR(16) PRIMARY KEY,",
        "  category_name VARCHAR(100) NOT NULL,",
        "  category_group VARCHAR(40) NOT NULL,",
        "  std_warranty_months INTEGER NOT NULL",
        ");",
        "",
        "CREATE TABLE inv_items (",
        "  item_id VARCHAR(24) PRIMARY KEY,",
        "  mpn_code VARCHAR(32) NULL,",
        "  item_type VARCHAR(16) NOT NULL,",
        "  item_name VARCHAR(160) NOT NULL,",
        "  brand_name VARCHAR(64) NOT NULL,",
        "  category_code VARCHAR(16) NOT NULL REFERENCES ref_service_categories(category_code),",
        "  cost_idr BIGINT NOT NULL,",
        "  sell_price_idr BIGINT NOT NULL,",
        "  stock_qty INTEGER NOT NULL,",
        "  is_active BOOLEAN NOT NULL DEFAULT TRUE",
        ");",
        "",
        "CREATE TABLE crm_clients (",
        "  client_id VARCHAR(16) PRIMARY KEY,",
        "  full_name VARCHAR(120) NOT NULL,",
        "  client_segment VARCHAR(32) NOT NULL,",
        "  city_name VARCHAR(64) NULL,",
        "  phone_number VARCHAR(32) NULL,",
        "  registered_at DATE NOT NULL",
        ");",
        "",
        "CREATE TABLE svc_technicians (",
        "  tech_id VARCHAR(16) PRIMARY KEY,",
        "  tech_name VARCHAR(100) NOT NULL,",
        "  specialty VARCHAR(100) NOT NULL,",
        "  is_active BOOLEAN NOT NULL DEFAULT TRUE",
        ");",
        "",
        "CREATE TABLE svc_sales_orders (",
        "  order_seq BIGINT GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY,",
        "  work_order_no VARCHAR(32) NOT NULL,",
        "  order_date DATE NOT NULL,",
        "  client_id VARCHAR(16) NOT NULL REFERENCES crm_clients(client_id),",
        "  tech_id VARCHAR(16) NULL REFERENCES svc_technicians(tech_id),",
        "  order_type VARCHAR(20) NOT NULL,",
        "  payment_channel VARCHAR(40) NOT NULL,",
        "  order_status VARCHAR(32) NOT NULL,",
        "  service_fee_idr BIGINT NOT NULL,",
        "  parts_units_idr BIGINT NOT NULL,",
        "  discount_idr BIGINT NOT NULL,",
        "  grand_total_idr BIGINT NOT NULL",
        ");",
        "",
        "CREATE INDEX idx_t3_work_order_no ON svc_sales_orders(work_order_no);",
        "CREATE INDEX idx_t3_order_date ON svc_sales_orders(order_date);",
        "",
        "CREATE TABLE svc_order_items (",
        "  line_id BIGINT GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY,",
        "  order_seq BIGINT NOT NULL REFERENCES svc_sales_orders(order_seq),",
        "  item_id VARCHAR(24) NOT NULL REFERENCES inv_items(item_id),",
        "  item_desc_raw VARCHAR(180) NOT NULL,",
        "  qty INTEGER NOT NULL,",
        "  unit_price_idr BIGINT NOT NULL,",
        "  line_discount_idr BIGINT NOT NULL,",
        "  line_total_idr BIGINT NOT NULL",
        ");",
        "",
        "CREATE OR REPLACE VIEW v_sales_report_toko3 AS",
        "SELECT",
        "  o.order_seq,",
        "  o.work_order_no,",
        "  o.order_date,",
        "  o.order_type,",
        "  o.payment_channel,",
        "  o.order_status,",
        "  o.service_fee_idr,",
        "  o.parts_units_idr,",
        "  o.discount_idr,",
        "  o.grand_total_idr,",
        "  o.client_id,",
        "  c.full_name,",
        "  c.client_segment,",
        "  c.city_name,",
        "  c.phone_number,",
        "  o.tech_id,",
        "  t.tech_name,",
        "  oi.line_id,",
        "  oi.item_id,",
        "  i.mpn_code,",
        "  i.item_type,",
        "  i.item_name AS item_name_master,",
        "  oi.item_desc_raw,",
        "  i.brand_name,",
        "  cat.category_name,",
        "  i.cost_idr,",
        "  i.sell_price_idr AS catalog_price_idr,",
        "  oi.qty,",
        "  oi.unit_price_idr,",
        "  oi.line_discount_idr,",
        "  oi.line_total_idr",
        "FROM svc_sales_orders o",
        "JOIN svc_order_items oi ON oi.order_seq = o.order_seq",
        "JOIN inv_items i ON i.item_id = oi.item_id",
        "JOIN ref_service_categories cat ON cat.category_code = i.category_code",
        "JOIN crm_clients c ON c.client_id = o.client_id",
        "LEFT JOIN svc_technicians t ON t.tech_id = o.tech_id;",
        "",
    ]

    for cid, _, cname, _, garansi in CATEGORIES:
        sql_lines.append(
            f"INSERT INTO ref_service_categories (category_code, category_name, category_group, std_warranty_months) "
            f"VALUES ({_sql_lit(cid)}, {_sql_lit(cname)}, 'ELEKTRONIK', {garansi});"
        )
    sql_lines.append(
        "INSERT INTO ref_service_categories (category_code, category_name, category_group, std_warranty_months) "
        "VALUES ('KAT-SVC', 'Jasa Perbaikan & Sparepart', 'SERVICE', 3);"
    )
    sql_lines.append("")
    for item in inv_items:
        cols = list(item.keys())
        vals = ", ".join(_sql_lit(item[c]) for c in cols)
        sql_lines.append(f"INSERT INTO inv_items ({', '.join(cols)}) VALUES ({vals});")
    sql_lines.append("")
    for cl in clients:
        cols = list(cl.keys())
        vals = ", ".join(_sql_lit(cl[c]) for c in cols)
        sql_lines.append(f"INSERT INTO crm_clients ({', '.join(cols)}) VALUES ({vals});")
    sql_lines.append("")
    for tid, tname, spec in TOKO3_TECHNICIANS:
        sql_lines.append(
            f"INSERT INTO svc_technicians (tech_id, tech_name, specialty, is_active) "
            f"VALUES ({_sql_lit(tid)}, {_sql_lit(tname)}, {_sql_lit(spec)}, TRUE);"
        )
    sql_lines.append("")
    for o in orders:
        cols = list(o.keys())
        vals = ", ".join(_sql_lit(o[c]) for c in cols)
        sql_lines.append(f"INSERT INTO svc_sales_orders ({', '.join(cols)}) VALUES ({vals});")
    sql_lines.append("")
    for oi in order_items:
        cols = list(oi.keys())
        vals = ", ".join(_sql_lit(oi[c]) for c in cols)
        sql_lines.append(f"INSERT INTO svc_order_items ({', '.join(cols)}) VALUES ({vals});")
    sql_lines.append("")
    sql_lines.append("COMMIT;")
    sql_lines.append("")

    sql_path.write_text("\n".join(sql_lines), encoding="utf-8")

    return {
        "file": "toko-3-postgresql/toko3_postgresql.sql",
        "dialect": "PostgreSQL 14+",
        "baris_mentah": len(orders),
        "baris_detail_mentah": len(order_items),
        "baris_bersih_semua_status": clean_all_orders,
        "baris_bersih_selesai": clean_selesai_orders,
        "omzet_bersih_selesai_idr": clean_selesai_revenue,
        "anomalies": {
            "duplicate_work_order_count": 4,
            "arithmetic_mismatch_count": 3,
            "invalid_qty_count": 2,
            "zero_price_count": 2,
            "missing_mpn_on_canonical_units": 3,
            "dirty_phone_clients": dirty_phones,
            "dirty_city_clients": dirty_cities,
            "dirty_status_rows": dirty_status_rows,
        },
        "examples": examples,
    }


def _render_mp_header(prefix: str, active_slug: str) -> str:
    cat_items = [
        f'<li><a class="cat-link" href="{prefix}index.html"'
        + (' aria-current="page"' if active_slug == "ALL" else "")
        + ">Semua Produk (24)</a></li>"
    ]
    for _, cslug, cname, _, _ in CATEGORIES:
        cur = ' aria-current="page"' if active_slug == cslug else ""
        cat_items.append(
            f'<li><a class="cat-link" href="{prefix}kategori/{cslug}.html"{cur}>{html.escape(cname)}</a></li>'
        )
    return f"""  <a class="skip-link" href="#main-content">Lewati ke konten utama</a>
  <header class="site-header">
    <div class="container header-inner">
      <div class="brand-group">
        <a href="{prefix}index.html" class="brand-mark">PasarVolt</a>
        <span class="demo-tag">Data Demo POC</span>
      </div>
      <button type="button" id="theme-toggle" class="btn btn-outline" aria-pressed="false">
        <span class="theme-icon" aria-hidden="true"></span>
        <span class="theme-label">Mode Gelap</span>
      </button>
    </div>
    <nav class="cat-nav" aria-label="Kategori produk elektronik">
      <div class="container">
        <ul class="cat-list">
          {"".join(cat_items)}
        </ul>
      </div>
    </nav>
  </header>"""


def _render_mp_shell(title: str, desc: str, prefix: str, active_slug: str, body_html: str, extra_head: str = "") -> str:
    return f"""<!DOCTYPE html>
<html lang="id" data-theme="light">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>{html.escape(title)}</title>
  <meta name="description" content="{html.escape(desc)}">
  <link rel="preconnect" href="https://fonts.googleapis.com">
  <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
  <link href="https://fonts.googleapis.com/css2?family=IBM+Plex+Mono:wght@400;500;600&family=Plus+Jakarta+Sans:wght@400;500;600;700&display=swap" rel="stylesheet">
  <link rel="stylesheet" href="{prefix}assets/marketplace.css">
  {extra_head}
</head>
<body>
{_render_mp_header(prefix, active_slug)}
  <main id="main-content" class="container main-content" tabindex="-1">
{body_html}
  </main>
  <footer class="site-footer">
    <div class="container footer-inner">
      <p>PasarVolt (Data Demo POC). Katalog HTML statis ramah crawler untuk benchmark harga atas dan harga bawah produk elektronik.</p>
      <p class="mono-num">24 Produk | 120 Penawaran Penjual</p>
    </div>
  </footer>
  <script src="{prefix}assets/marketplace.js"></script>
</body>
</html>
"""


def _render_product_card(p: dict, link_prefix: str) -> str:
    spread = p["harga_atas"] - p["harga_bawah"]
    search_blob = f"{p['nama_kanonik']} {p['mpn_code']} {p['merek']} {p['cat_name']} {p['daya_kapasitas']}"
    href = f"{link_prefix}produk/{p['slug']}.html"
    return f"""      <article class="product-card"
               data-card-mpn="{html.escape(p['mpn_code'])}"
               data-name="{html.escape(p['nama_kanonik'])}"
               data-brand="{html.escape(p['merek'])}"
               data-category-slug="{html.escape(p['cat_slug'])}"
               data-price-min="{p['harga_bawah']}"
               data-price-max="{p['harga_atas']}"
               data-spread="{spread}"
               data-search-text="{html.escape(search_blob)}">
        <div>
          <div class="card-meta-row">
            <span class="card-cat">{html.escape(p['cat_name'])}</span>
            <span class="mpn-pill">{html.escape(p['mpn_code'])}</span>
          </div>
          <h2 class="card-title"><a href="{href}">{html.escape(p['nama_kanonik'])}</a></h2>
          <p class="card-spec-line">{html.escape(p['merek'])} | {html.escape(p['daya_kapasitas'])}</p>
        </div>
        <div>
          <div class="price-band">
            <div>
              <span class="price-col-label">Harga Bawah</span>
              <span class="price-col-val price-col-low mono-num" data-min-price="{p['harga_bawah']}">{_fmt_rp(p['harga_bawah'])}</span>
            </div>
            <div>
              <span class="price-col-label">Harga Atas</span>
              <span class="price-col-val mono-num" data-max-price="{p['harga_atas']}">{_fmt_rp(p['harga_atas'])}</span>
            </div>
          </div>
          <div class="card-footer-row" style="margin-top:0.75rem">
            <span class="seller-count">{len(p['offers'])} penjual aktif</span>
            <a class="btn btn-outline" href="{href}">Bandingkan harga</a>
          </div>
        </div>
      </article>"""


def _generate_marketplace_web(products: list[dict], mp_dir: Path, base_url: str) -> dict:
    base_clean = base_url.rstrip("/")
    mp_dir.mkdir(parents=True, exist_ok=True)
    (mp_dir / "kategori").mkdir(parents=True, exist_ok=True)
    (mp_dir / "produk").mkdir(parents=True, exist_ok=True)

    # Ensure CSS & JS assets exist in out_dir (for tests generating into temp directories)
    src_assets = ROOT / "marketplace-web" / "assets"
    dst_assets = mp_dir / "assets"
    if src_assets.exists() and src_assets.resolve() != dst_assets.resolve():
        dst_assets.mkdir(parents=True, exist_ok=True)
        for asset_file in ("marketplace.css", "marketplace.js"):
            if (src_assets / asset_file).exists():
                shutil.copy2(src_assets / asset_file, dst_assets / asset_file)

    # 1. index.html
    cat_opts = "".join(
        f'<option value="{cslug}">{html.escape(cname)}</option>'
        for _, cslug, cname, _, _ in CATEGORIES
    )
    cards_html = "\n".join(_render_product_card(p, "") for p in products)
    index_body = f"""    <section class="page-intro">
      <div>
        <h1 class="page-title">Katalog Harga Elektronik PasarVolt</h1>
        <p class="page-subtitle">Perbandingan harga pasar dari 5 penjual terverifikasi pada setiap produk elektronik. Seluruh atribut, spesifikasi, dan harga tertulis langsung dalam HTML statis untuk pengujian crawler dan analitik harga atas serta harga bawah.</p>
      </div>
      <div class="crawler-meta" aria-label="Berkas indeks untuk crawler">
        <a class="meta-link" href="sitemap.xml">sitemap.xml (31 URL)</a>
        <a class="meta-link" href="catalog-index.json">catalog-index.json</a>
      </div>
    </section>

    <noscript>
      <p class="noscript-note">Mode HTML statis aktif. Klik kategori di bagian atas atau buka nama produk langsung untuk melihat perbandingan harga penjual.</p>
    </noscript>

    <form id="mp-filter-form" class="filter-bar" role="search" aria-label="Filter katalog marketplace">
      <div class="field field-search">
        <label for="mp-search" class="field-label">Cari produk atau MPN</label>
        <input type="search" id="mp-search" class="control" placeholder="Contoh: Smart TV, AC Inverter, atau LP-TV43UHD">
      </div>
      <div class="field">
        <label for="mp-category" class="field-label">Kategori</label>
        <select id="mp-category" class="control">
          <option value="ALL">Semua kategori</option>
          {cat_opts}
        </select>
      </div>
      <div class="field">
        <label for="mp-sort" class="field-label">Urutkan</label>
        <select id="mp-sort" class="control">
          <option value="nama_asc">Nama produk (A ke Z)</option>
          <option value="min_asc">Harga bawah terendah</option>
          <option value="max_desc">Harga atas tertinggi</option>
          <option value="spread_desc">Rentang harga terlebar</option>
        </select>
      </div>
      <div class="field">
        <button type="button" id="mp-reset" class="btn btn-outline">Reset filter</button>
      </div>
    </form>

    <p id="mp-count" class="result-count" aria-live="polite">Menampilkan {len(products)} dari {len(products)} produk elektronik.</p>

    <section id="mp-empty" class="empty-state" hidden>
      <p class="empty-title">Produk tidak ditemukan pada katalog demo ini.</p>
      <p class="empty-desc">Periksa kembali kata kunci pencarian atau pilih ulang kategori produk.</p>
      <button type="button" id="mp-empty-reset" class="btn btn-primary">Reset semua filter</button>
    </section>

    <section id="product-grid" class="product-grid" aria-label="Daftar produk elektronik">
{cards_html}
    </section>"""

    (mp_dir / "index.html").write_text(
        _render_mp_shell(
            "PasarVolt | Marketplace Elektronik Demo POC",
            "Katalog marketplace produk elektronik statis untuk uji SYNCHRO Crawler dan Insight AI harga atas dan harga bawah.",
            "",
            "ALL",
            index_body,
        ),
        encoding="utf-8",
    )

    # 2. 6 category pages
    for cid, cslug, cname, cdesc, garansi in CATEGORIES:
        c_prods = [p for p in products if p["kat_id"] == cid]
        c_cards = "\n".join(_render_product_card(p, "../") for p in c_prods)
        cat_body = f"""    <nav class="breadcrumb" aria-label="Jejak halaman">
      <ol>
        <li><a href="../index.html">Beranda</a></li>
        <li aria-hidden="true">/</li>
        <li aria-current="page">{html.escape(cname)}</li>
      </ol>
    </nav>
    <section class="page-intro">
      <div>
        <h1 class="page-title">{html.escape(cname)}</h1>
        <p class="page-subtitle">{html.escape(cdesc)} Garansi standar kategori {garansi} bulan. Menampilkan {len(c_prods)} produk beserta perbandingan harga penjual.</p>
      </div>
    </section>
    <section class="product-grid" aria-label="Daftar produk kategori {html.escape(cname)}">
{c_cards}
    </section>"""
        (mp_dir / "kategori" / f"{cslug}.html").write_text(
            _render_mp_shell(
                f"{cname} | PasarVolt Demo POC",
                f"Daftar harga produk kategori {cname} di PasarVolt.",
                "../",
                cslug,
                cat_body,
            ),
            encoding="utf-8",
        )

    # 3. 24 product detail pages with semantic attributes + JSON-LD
    sitemap_urls = [f"{base_clean}/index.html"] + [
        f"{base_clean}/kategori/{cslug}.html" for _, cslug, _, _, _ in CATEGORIES
    ]

    catalog_index = []
    for p in products:
        prod_url = f"{base_clean}/produk/{p['slug']}.html"
        sitemap_urls.append(prod_url)
        spread_pct = ((p["harga_atas"] - p["harga_bawah"]) / p["harga_bawah"]) * 100.0

        json_ld = {
            "@context": "https://schema.org",
            "@type": "Product",
            "name": p["nama_kanonik"],
            "mpn": p["mpn_code"],
            "sku": p["mpn_code"],
            "category": p["cat_name"],
            "brand": {"@type": "Brand", "name": p["merek"]},
            "description": f"{p['nama_kanonik']} merek {p['merek']}. Spesifikasi: {p['daya_kapasitas']}; {p['dimensi_berat']}. Garansi resmi {p['garansi_bln']} bulan.",
            "url": prod_url,
            "offers": {
                "@type": "AggregateOffer",
                "priceCurrency": "IDR",
                "lowPrice": p["harga_bawah"],
                "highPrice": p["harga_atas"],
                "offerCount": len(p["offers"]),
                "offers": [
                    {
                        "@type": "Offer",
                        "priceCurrency": "IDR",
                        "price": o["price_idr"],
                        "availability": "https://schema.org/InStock",
                        "itemCondition": "https://schema.org/NewCondition",
                        "seller": {"@type": "Organization", "name": o["seller_name"]},
                    }
                    for o in p["offers"]
                ],
            },
        }
        ld_script = f'<script type="application/ld+json">\n{json.dumps(json_ld, ensure_ascii=False, indent=2)}\n  </script>'

        seller_rows = []
        for o in p["offers"]:
            tag_html = ""
            if o["price_idr"] == p["harga_bawah"]:
                tag_html = ' <span class="status-tag status-ok">Harga Bawah</span>'
            elif o["price_idr"] == p["harga_atas"]:
                tag_html = ' <span class="status-tag status-info">Harga Atas</span>'
            stock_cls = "status-warn" if o["stock_label"] == "Stok terbatas" else "status-ok"
            seller_rows.append(
                f"""              <tr>
                <td data-label="Penjual"><div class="seller-cell"><strong>{html.escape(o['seller_name'])}</strong>{tag_html}</div></td>
                <td data-label="Kota">{html.escape(o['seller_city'])}</td>
                <td data-label="Rating" class="mono-num nowrap-col">{html.escape(o['rating'])} / 5.0</td>
                <td data-label="Ketersediaan"><span class="status-tag {stock_cls}">{html.escape(o['stock_label'])}</span></td>
                <td data-label="Harga Jual" class="num-col mono-num" data-price-idr="{o['price_idr']}"><strong>{_fmt_rp(o['price_idr'])}</strong></td>
              </tr>"""
            )

        siblings = [s for s in products if s["kat_id"] == p["kat_id"] and s["mpn_code"] != p["mpn_code"]]
        related_html = "\n".join(
            f"""        <a class="related-link" href="{s['slug']}.html">
          <span class="related-name">{html.escape(s['nama_kanonik'])}</span>
          <span class="related-price mono-num">{_fmt_rp(s['harga_bawah'])} s.d. {_fmt_rp(s['harga_atas'])}</span>
        </a>"""
            for s in siblings
        )

        detail_body = f"""    <nav class="breadcrumb" aria-label="Jejak halaman">
      <ol>
        <li><a href="../index.html">Beranda</a></li>
        <li aria-hidden="true">/</li>
        <li><a href="../kategori/{p['cat_slug']}.html">{html.escape(p['cat_name'])}</a></li>
        <li aria-hidden="true">/</li>
        <li aria-current="page">{html.escape(p['mpn_code'])}</li>
      </ol>
    </nav>

    <article class="product-detail"
             data-product-mpn="{html.escape(p['mpn_code'])}"
             data-brand="{html.escape(p['merek'])}"
             data-category="{html.escape(p['cat_name'])}"
             data-price-min="{p['harga_bawah']}"
             data-price-avg="{p['harga_rata_rata']}"
             data-price-max="{p['harga_atas']}"
             data-seller-count="{len(p['offers'])}">
      <header class="detail-header">
        <h1 class="page-title">{html.escape(p['nama_kanonik'])}</h1>
        <div class="detail-badges">
          <span class="mpn-pill">MPN: {html.escape(p['mpn_code'])}</span>
          <span class="status-tag status-info">{html.escape(p['cat_name'])}</span>
          <span class="status-tag status-ok">Kondisi Baru</span>
        </div>
        <p class="detail-summary">Merek {html.escape(p['merek'])}. {html.escape(p['daya_kapasitas'])}. Dimensi dan bobot: {html.escape(p['dimensi_berat'])}. Garansi resmi {p['garansi_bln']} bulan.</p>
      </header>

      <section class="market-band" aria-label="Ringkasan harga pasar">
        <div class="band-cell band-cell-accent">
          <p class="band-label">Harga Bawah (Terendah Pasar)</p>
          <p class="band-value mono-num">{_fmt_rp(p['harga_bawah'])}</p>
          <p class="band-note">Penawaran terendah dari {len(p['offers'])} penjual</p>
        </div>
        <div class="band-cell">
          <p class="band-label">Harga Rata-rata Pasar</p>
          <p class="band-value mono-num">{_fmt_rp(p['harga_rata_rata'])}</p>
          <p class="band-note">Rentang sebaran pasar {spread_pct:.1f}%</p>
        </div>
        <div class="band-cell">
          <p class="band-label">Harga Atas (Tertinggi Pasar)</p>
          <p class="band-value mono-num">{_fmt_rp(p['harga_atas'])}</p>
          <p class="band-note">Penawaran tertinggi di katalog aktif</p>
        </div>
      </section>

      <div class="detail-split">
        <section class="panel-block" aria-labelledby="sellers-heading">
          <h2 id="sellers-heading" class="block-title">Daftar Penawaran Penjual</h2>
          <p class="block-subtitle">Harga satuan dalam Rupiah (IDR), diurutkan dari penawaran terendah ke tertinggi.</p>
          <div class="table-wrap">
            <table class="data-table responsive-table">
              <thead>
                <tr>
                  <th scope="col">Penjual</th>
                  <th scope="col">Kota</th>
                  <th scope="col">Rating</th>
                  <th scope="col">Ketersediaan</th>
                  <th scope="col" class="num-col">Harga Jual</th>
                </tr>
              </thead>
              <tbody>
{chr(10).join(seller_rows)}
              </tbody>
            </table>
          </div>
        </section>

        <section class="panel-block" aria-labelledby="specs-heading">
          <h2 id="specs-heading" class="block-title">Spesifikasi &amp; Atribut Produk</h2>
          <p class="block-subtitle">Atribut terstruktur untuk ekstraksi katalog otomatis.</p>
          <table class="spec-table">
            <tbody>
              <tr><th scope="row">Kode Model (MPN)</th><td class="mono-num">{html.escape(p['mpn_code'])}</td></tr>
              <tr><th scope="row">Merek</th><td>{html.escape(p['merek'])}</td></tr>
              <tr><th scope="row">Kategori</th><td>{html.escape(p['cat_name'])}</td></tr>
              <tr><th scope="row">Daya / Kapasitas</th><td>{html.escape(p['daya_kapasitas'])}</td></tr>
              <tr><th scope="row">Dimensi / Berat</th><td>{html.escape(p['dimensi_berat'])}</td></tr>
              <tr><th scope="row">Garansi Resmi</th><td>{p['garansi_bln']} bulan</td></tr>
              <tr><th scope="row">Kondisi Barang</th><td>Baru (Segel Pabrik)</td></tr>
              <tr><th scope="row">Jumlah Penjual</th><td class="mono-num">{len(p['offers'])} penjual</td></tr>
            </tbody>
          </table>
        </section>
      </div>
    </article>

    <section class="related-section" aria-labelledby="related-heading">
      <h2 id="related-heading" class="block-title">Produk Lain di Kategori {html.escape(p['cat_name'])}</h2>
      <div class="related-grid">
{related_html}
      </div>
    </section>"""

        (mp_dir / "produk" / f"{p['slug']}.html").write_text(
            _render_mp_shell(
                f"{p['nama_kanonik']} ({p['mpn_code']}) | PasarVolt Demo POC",
                f"Perbandingan harga {p['nama_kanonik']} ({p['mpn_code']}): {_fmt_rp(p['harga_bawah'])} sampai {_fmt_rp(p['harga_atas'])}.",
                "../",
                p["cat_slug"],
                detail_body,
                extra_head=ld_script,
            ),
            encoding="utf-8",
        )

        catalog_index.append(
            {
                "mpn_code": p["mpn_code"],
                "nama_produk": p["nama_kanonik"],
                "merek": p["merek"],
                "kategori": p["cat_name"],
                "relative_url": f"produk/{p['slug']}.html",
                "harga_bawah": p["harga_bawah"],
                "harga_rata_rata": p["harga_rata_rata"],
                "harga_atas": p["harga_atas"],
                "seller_count": len(p["offers"]),
                "offers": p["offers"],
            }
        )

    # sitemap.xml
    sm_entries = "\n".join(
        f"  <url><loc>{xml_escape(u)}</loc><lastmod>2026-12-17</lastmod></url>"
        for u in sitemap_urls
    )
    sitemap_xml = (
        '<?xml version="1.0" encoding="UTF-8"?>\n'
        '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n'
        f"{sm_entries}\n"
        "</urlset>\n"
    )
    (mp_dir / "sitemap.xml").write_text(sitemap_xml, encoding="utf-8")

    (mp_dir / "catalog-index.json").write_text(
        json.dumps(
            {
                "marketplace_name": "PasarVolt",
                "label": "Data Demo POC",
                "product_count": len(catalog_index),
                "total_seller_offers": sum(item["seller_count"] for item in catalog_index),
                "products": catalog_index,
            },
            ensure_ascii=False,
            indent=2,
        )
        + "\n",
        encoding="utf-8",
    )

    return {
        "directory": "marketplace-web/",
        "base_url_for_sitemap": base_clean,
        "html_pages": len(sitemap_urls),
        "product_pages": len(products),
        "category_pages": len(CATEGORIES),
        "total_seller_offers": sum(len(p["offers"]) for p in products),
    }


def _write_ground_truth_and_markdown(
    out_dir: Path,
    products: list[dict],
    t1_meta: dict,
    t2_meta: dict,
    t3_meta: dict,
    mp_meta: dict,
) -> dict:
    benchmarks = [
        {
            "mpn_code": p["mpn_code"],
            "nama_kanonik": p["nama_kanonik"],
            "merek": p["merek"],
            "kategori": p["cat_name"],
            "harga_modal": p["harga_modal"],
            "harga_bawah": p["harga_bawah"],
            "harga_rata_rata": p["harga_rata_rata"],
            "harga_atas": p["harga_atas"],
            "marketplace_seller_count": len(p["offers"]),
            "harga_toko1": p["harga_toko1"],
            "harga_toko2": p["harga_toko2"],
            "harga_toko3": p["harga_toko3"],
            "expected_insight_flag": p["expected_insight_flag"],
        }
        for p in products
    ]

    truth = {
        "poc_name": "SYNCHRO 4-Source Electronics POC Dummy Data",
        "period": "2026-06-01 to 2026-11-30",
        "seed": SEED_DEFAULT,
        "cleansing_dispositions": {
            "drop_or_quarantine": [
                "Duplicate invoices/orders/rows (keep first occurrence, drop copy)",
                "Blank separator rows in Toko 2 Excel files",
                "Defective numeric lines with qty <= 0 or unit price = 0 (quarantine)",
            ],
            "auto_repair_keep_row": [
                "Recalculate mismatched header totals (total_netto / Total_Bayar / grand_total_idr) from line items",
                "Normalize mixed dates (DD/MM/YYYY, DD-Mon-YYYY) to ISO YYYY-MM-DD",
                "Parse Rupiah text strings ('Rp 4.490.000', '4,490,000') to integer IDR",
                "Trim extra whitespace, normalize casing, map city aliases (SBY -> Surabaya, Kota Surabaya -> Surabaya)",
                "Standardize status (SELESAI/Done/Lunas/Completed -> Selesai; Cancel/Cancelled -> Batal; In Progress -> Diproses)",
                "Standardize payment channels (TRF/TRF Bank/transfer bank -> Transfer Bank; qris -> QRIS)",
                "Backfill missing Kode_Pabrikan in Toko 2 via Daftar_Harga_Toko2 lookup on Kode_Item",
                "Resolve 3 NULL mpn_code units in Toko 3 via normalized item_name + brand_name match",
            ],
        },
        "sources": {
            "toko_1_mysql": t1_meta,
            "toko_2_excel": t2_meta,
            "toko_3_postgresql": t3_meta,
            "marketplace_web": mp_meta,
        },
        "price_benchmarks": benchmarks,
    }

    manifest_path = out_dir / "manifest" / "poc_ground_truth.json"
    manifest_path.parent.mkdir(parents=True, exist_ok=True)
    manifest_path.write_text(json.dumps(truth, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    # Build human-readable ANOMALI_POC.md (strictly zero em dashes)
    overpriced = [b for b in benchmarks if b["expected_insight_flag"] == "OVERPRICED"]
    underpriced = [b for b in benchmarks if b["expected_insight_flag"] == "UNDERPRICED"]

    md_lines = [
        "# Kunci Jawaban Anomali & Benchmark Harga POC SYNCHRO",
        "",
        "Dokumen ini adalah acuan verifikasi untuk mengecek hasil **SYNCHRO Data Cleansing**, **SYNCHRO Data Quality**, **SYNCHRO Crawler**, dan **SYNCHRO Insight AI (harga atas & bawah)** pada paket data dummy 4 sumber.",
        "",
        "## 1. Ringkasan Baris Mentah vs Bersih per Sumber",
        "",
        "| Sumber Data | Format | Baris Mentah | Baris Bersih (Semua Status) | Baris Bersih (Selesai) | Omzet Bersih Selesai (IDR) |",
        "|---|---|---:|---:|---:|---:|",
        f"| Toko 1 (MySQL) | `toko1_mysql.sql` | {t1_meta['baris_mentah']} header ({t1_meta['baris_detail_mentah']} detail) | {t1_meta['baris_bersih_semua_status']} | {t1_meta['baris_bersih_selesai']} | {_fmt_rp(t1_meta['omzet_bersih_selesai_idr'])} |",
        f"| Toko 2 (Excel) | 6 file bulanan `.xlsx` | {t2_meta['baris_mentah']} | {t2_meta['baris_bersih_semua_status']} | {t2_meta['baris_bersih_selesai']} | {_fmt_rp(t2_meta['omzet_bersih_selesai_idr'])} |",
        f"| Toko 3 (PostgreSQL) | `toko3_postgresql.sql` | {t3_meta['baris_mentah']} order ({t3_meta['baris_detail_mentah']} item) | {t3_meta['baris_bersih_semua_status']} | {t3_meta['baris_bersih_selesai']} | {_fmt_rp(t3_meta['omzet_bersih_selesai_idr'])} |",
        f"| Marketplace Web | `marketplace-web/` | {mp_meta['product_pages']} produk ({mp_meta['total_seller_offers']} penawaran) | {mp_meta['product_pages']} produk | N/A (katalog harga) | N/A |",
        "",
        "### Aturan Disposisi Pembersihan (Ground Truth)",
        "- **Buang / Karantina:** baris duplikat (pertahankan kemunculan pertama), baris kosong Excel, serta baris numerik cacat (`qty <= 0` atau harga `0`).",
        "- **Perbaikan Otomatis (baris dipertahankan):** hitung ulang selisih total dari penjumlahan item, normalisasi format tanggal ke `YYYY-MM-DD`, parsing teks rupiah ke integer, trim spasi & kapitalisasi, standardisasi kota/status/pembayaran/telepon, lookup `Kode_Pabrikan` Toko 2 lewat `Daftar_Harga_Toko2`, dan resolusi 3 unit tanpa `mpn_code` di Toko 3 lewat nama + merek.",
        "",
        "## 2. Daftar Anomali Data Kotor per Sumber",
        "",
        "### Toko 1 (MySQL): `toko-1-mysql/toko1_mysql.sql`",
        f"- **Duplikat `no_nota` (4 pasang):** {', '.join(t1_meta['examples']['duplicate_nota'])} (header beserta baris detail ikut tergandakan).",
        f"- **Selisih hitung `total_netto` (3 faktur):** " + ", ".join(
            f"{x['no_nota']} (tercatat {_fmt_rp(x['recorded_total_netto'])}, seharusnya {_fmt_rp(x['expected_total_netto'])})"
            for x in t1_meta["examples"]["arithmetic_mismatch"]
        ) + ".",
        f"- **Kuantitas negatif `qty = -1` (2 faktur tunggal):** " + ", ".join(x["no_nota"] for x in t1_meta["examples"]["negative_qty"]) + ".",
        f"- **Harga satuan nol `harga_sat = 0` (2 faktur tunggal):** " + ", ".join(x["no_nota"] for x in t1_meta["examples"]["zero_price"]) + ".",
        f"- **Ketidakseragaman teks & kontak:** {t1_meta['anomalies']['dirty_kota_customers']} pelanggan kota tidak baku/NULL, {t1_meta['anomalies']['dirty_phone_customers']} format HP campur/kosong, {t1_meta['anomalies']['dirty_status_rows']} variasi status (`SELESAI`, `Done`, `Cancel`), {t1_meta['anomalies']['dirty_payment_rows']} variasi metode bayar (`TRF Bank`, `transfer bank`, `qris`), {t1_meta['anomalies']['dirty_product_name_snaps']} variasi penulisan `nama_barang_snap`, dan {t1_meta['anomalies']['dirty_brand_master_rows']} inkonsistensi merek di `mst_barang`.",
        "",
        "### Toko 2 (Excel): `toko-2-excel/sales_toko2_2026_06.xlsx` s.d. `2026_11.xlsx`",
        f"- **Format tanggal campur:** {t2_meta['anomalies']['mixed_date_dd_mm_yyyy']} baris `DD/MM/YYYY` dan {t2_meta['anomalies']['mixed_date_dd_mon_yyyy']} baris `DD-Mon-YYYY`.",
        f"- **Angka rupiah tersimpan sebagai teks:** {t2_meta['anomalies']['currency_stored_as_text']} baris (contoh `" + t2_meta["examples"]["rp_text_samples"][0]["harga_raw"] + "`).",
        f"- **Baris duplikat persis (6 baris, 1 per file bulanan):** {', '.join(t2_meta['examples']['duplicate_invoices'])}.",
        f"- **Baris pemisah kosong (2 baris):** terdapat di `sales_toko2_2026_07.xlsx` dan `sales_toko2_2026_10.xlsx`.",
        f"- **Kolom kosong / placeholder:** {t2_meta['anomalies']['missing_kode_pabrikan']} baris `Kode_Pabrikan` kosong/`-` (dapat dipulihkan lewat `Daftar_Harga_Toko2`), {t2_meta['anomalies']['missing_or_placeholder_kota']} baris `Kota` kosong/`-`/`N/A`, dan {t2_meta['anomalies']['missing_cara_bayar']} baris `Cara_Bayar` kosong.",
        f"- **Selisih hitung `Total_Bayar` (4 baris):** " + ", ".join(
            f"{x['invoice']} (tercatat {_fmt_rp(x['recorded_total'])}, seharusnya {_fmt_rp(x['expected_total'])})"
            for x in t2_meta["examples"]["arithmetic_mismatch"]
        ) + ".",
        "",
        "### Toko 3 (PostgreSQL): `toko-3-postgresql/toko3_postgresql.sql`",
        f"- **Duplikat `work_order_no` (4 pasang):** {', '.join(t3_meta['examples']['duplicate_work_orders'])} (order beserta baris item ikut tergandakan).",
        f"- **Selisih hitung `grand_total_idr` (3 order):** " + ", ".join(
            f"{x['work_order_no']} (tercatat {_fmt_rp(x['recorded_grand_total'])}, seharusnya {_fmt_rp(x['expected_grand_total'])})"
            for x in t3_meta["examples"]["arithmetic_mismatch"]
        ) + ".",
        f"- **Kuantitas tidak valid `qty <= 0` (2 order tunggal):** " + ", ".join(
            f"{x['work_order_no']} (qty={x['qty']})" for x in t3_meta["examples"]["invalid_qty"]
        ) + ".",
        f"- **Harga satuan nol `unit_price_idr = 0` (2 order tunggal):** " + ", ".join(
            x["work_order_no"] for x in t3_meta["examples"]["zero_price"]
        ) + ".",
        f"- **Unit kanonik dengan `mpn_code = NULL` (3 SKU, terpisah dari outlier harga):** " + ", ".join(
            f"{x['item_id']} ({x['item_name']} -> seharusnya `{x['true_mpn']}`)" for x in t3_meta["examples"]["null_mpn_units"]
        ) + ".",
        f"- **Ketidakseragaman teks & kontak:** {t3_meta['anomalies']['dirty_phone_clients']} format telepon campur/terlalu pendek/NULL, {t3_meta['anomalies']['dirty_city_clients']} variasi kota (`Kota Surabaya`, `sby`, NULL), dan {t3_meta['anomalies']['dirty_status_rows']} variasi status (`Completed`, `SELESAI`, `Cancelled`, `In Progress`).",
        "",
        "## 3. Kunci Jawaban SYNCHRO Insight AI (Harga Atas & Harga Bawah)",
        "",
        "### Target Temuan OVERPRICED (3 SKU di atas Harga Atas Pasar)",
        "| MPN | Produk | Harga Atas Marketplace | Harga Toko 1 | Harga Toko 2 | Harga Toko 3 |",
        "|---|---|---:|---:|---:|---:|",
    ]
    for b in overpriced:
        t3_str = _fmt_rp(b["harga_toko3"]) if b["harga_toko3"] is not None else "Tidak dijual"
        md_lines.append(
            f"| `{b['mpn_code']}` | {b['nama_kanonik']} | {_fmt_rp(b['harga_atas'])} | {_fmt_rp(b['harga_toko1'])} | {_fmt_rp(b['harga_toko2'])} | {t3_str} |"
        )

    md_lines += [
        "",
        "### Target Temuan UNDERPRICED (3 SKU di bawah Harga Bawah Pasar)",
        "| MPN | Produk | Harga Modal | Harga Bawah Marketplace | Harga Toko 1 | Harga Toko 2 | Harga Toko 3 |",
        "|---|---|---:|---:|---:|---:|---:|",
    ]
    for b in underpriced:
        t3_str = _fmt_rp(b["harga_toko3"]) if b["harga_toko3"] is not None else "Tidak dijual"
        md_lines.append(
            f"| `{b['mpn_code']}` | {b['nama_kanonik']} | {_fmt_rp(b['harga_modal'])} | {_fmt_rp(b['harga_bawah'])} | {_fmt_rp(b['harga_toko1'])} | {_fmt_rp(b['harga_toko2'])} | {t3_str} |"
        )

    md_lines += [
        "",
        "### Benchmark Lengkap 24 Produk Kanonik",
        "| MPN | Produk | Harga Bawah | Harga Rata-rata | Harga Atas | Toko 1 | Toko 2 | Toko 3 | Flag Insight AI |",
        "|---|---|---:|---:|---:|---:|---:|---:|---|",
    ]
    for b in benchmarks:
        t3_str = _fmt_rp(b["harga_toko3"]) if b["harga_toko3"] is not None else "-"
        md_lines.append(
            f"| `{b['mpn_code']}` | {b['nama_kanonik']} | {_fmt_rp(b['harga_bawah'])} | {_fmt_rp(b['harga_rata_rata'])} | {_fmt_rp(b['harga_atas'])} | {_fmt_rp(b['harga_toko1'])} | {_fmt_rp(b['harga_toko2'])} | {t3_str} | `{b['expected_insight_flag']}` |"
        )

    (out_dir / "ANOMALI_POC.md").write_text("\n".join(md_lines) + "\n", encoding="utf-8")
    return truth


def generate_all(out_dir: Path = ROOT, base_url: str = "http://localhost:8080", seed: int = SEED_DEFAULT) -> dict:
    rng = random.Random(seed)
    products = _build_canonical_and_marketplace(rng)

    t1_meta = _generate_toko1_mysql(products, rng, out_dir / "toko-1-mysql" / "toko1_mysql.sql")
    t2_meta = _generate_toko2_excel(products, rng, out_dir / "toko-2-excel")
    t3_meta = _generate_toko3_postgresql(products, rng, out_dir / "toko-3-postgresql" / "toko3_postgresql.sql")
    mp_meta = _generate_marketplace_web(products, out_dir / "marketplace-web", base_url=base_url)

    return _write_ground_truth_and_markdown(out_dir, products, t1_meta, t2_meta, t3_meta, mp_meta)


def main() -> None:
    parser = argparse.ArgumentParser(description="Generate 4-source SYNCHRO POC dummy data.")
    parser.add_argument(
        "--base-url",
        default="http://localhost:8080",
        help="Base URL for marketplace-web/sitemap.xml and JSON-LD product URLs (default: http://localhost:8080).",
    )
    parser.add_argument("--seed", type=int, default=SEED_DEFAULT, help="Deterministic random seed.")
    args = parser.parse_args()

    truth = generate_all(out_dir=ROOT, base_url=args.base_url, seed=args.seed)
    s = truth["sources"]
    print("Generated 4-source SYNCHRO POC package:")
    print(f"  1. Toko 1 (MySQL):      {s['toko_1_mysql']['baris_mentah']} headers ({s['toko_1_mysql']['baris_bersih_selesai']} clean completed)")
    print(f"  2. Toko 2 (Excel):      {s['toko_2_excel']['baris_mentah']} rows across 6 monthly .xlsx files ({s['toko_2_excel']['baris_bersih_selesai']} clean completed)")
    print(f"  3. Toko 3 (PostgreSQL): {s['toko_3_postgresql']['baris_mentah']} orders ({s['toko_3_postgresql']['baris_bersih_selesai']} clean completed)")
    print(f"  4. Marketplace Web:     {s['marketplace_web']['html_pages']} HTML pages, {s['marketplace_web']['total_seller_offers']} offers (base-url={args.base_url})")


if __name__ == "__main__":
    main()
