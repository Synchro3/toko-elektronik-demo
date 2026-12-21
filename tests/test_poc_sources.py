import json
import re
import sqlite3
import tempfile
import unittest
import xml.etree.ElementTree as ET
import zipfile
from html.parser import HTMLParser
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "scripts"))

import generate_poc_sources as gen

NS_XL = "http://schemas.openxmlformats.org/spreadsheetml/2006/main"
NS_SM = "http://www.sitemaps.org/schemas/sitemap/0.9"


class SimpleHtmlExtractor(HTMLParser):
    def __init__(self):
        super().__init__()
        self.links = []
        self.json_lds = []
        self._in_json_ld = False
        self._buf = []
        self.product_root_attrs = {}
        self.seller_prices = []
        self.card_mpns = []

    def handle_starttag(self, tag, attrs):
        attr_map = dict(attrs)
        if tag == "a" and "href" in attr_map:
            self.links.append(attr_map["href"])
        if tag == "script" and attr_map.get("type") == "application/ld+json":
            self._in_json_ld = True
            self._buf = []
        if "data-product-mpn" in attr_map:
            self.product_root_attrs = attr_map
        if "data-card-mpn" in attr_map:
            self.card_mpns.append(attr_map["data-card-mpn"])
        if "data-price-idr" in attr_map:
            self.seller_prices.append(int(attr_map["data-price-idr"]))

    def handle_data(self, data):
        if self._in_json_ld:
            self._buf.append(data)

    def handle_endtag(self, tag):
        if tag == "script" and self._in_json_ld:
            self._in_json_ld = False
            self.json_lds.append(json.loads("".join(self._buf)))


def _mysql_to_sqlite(sql_text: str) -> str:
    """Translate MySQL 8 DDL keywords to SQLite so every INSERT and VIEW executes in-memory."""
    sql_text = re.sub(r"CREATE\s+DATABASE\s+[^;]+;", "", sql_text, flags=re.I | re.S)
    lines = []
    for line in sql_text.splitlines():
        stripped = line.strip()
        if stripped.upper().startswith(("USE ", "SET NAMES", "SET FOREIGN_KEY_CHECKS")):
            continue
        if stripped.upper().startswith(("START TRANSACTION", "COMMIT;")):
            continue
        line = re.sub(r"\bINT\s+AUTO_INCREMENT\s+PRIMARY\s+KEY\b", "INTEGER PRIMARY KEY AUTOINCREMENT", line, flags=re.I)
        line = re.sub(r"\)\s*ENGINE\s*=\s*InnoDB[^;]*;", ");", line, flags=re.I)
        line = re.sub(r"\bCREATE\s+OR\s+REPLACE\s+VIEW\b", "CREATE VIEW", line, flags=re.I)
        lines.append(line)
    return "PRAGMA foreign_keys = ON;\n" + "\n".join(lines)


def _pg_to_sqlite(sql_text: str) -> str:
    """Translate PostgreSQL 14+ DDL keywords to SQLite so every INSERT and VIEW executes in-memory."""
    lines = []
    for line in sql_text.splitlines():
        stripped = line.strip()
        if stripped.upper().startswith(("BEGIN;", "COMMIT;", "SET ")):
            continue
        line = re.sub(r"\bCASCADE\b", "", line, flags=re.I)
        line = re.sub(
            r"\bBIGINT\s+GENERATED\s+BY\s+DEFAULT\s+AS\s+IDENTITY\s+PRIMARY\s+KEY\b",
            "INTEGER PRIMARY KEY AUTOINCREMENT",
            line,
            flags=re.I,
        )
        line = re.sub(r"\bCREATE\s+OR\s+REPLACE\s+VIEW\b", "CREATE VIEW", line, flags=re.I)
        lines.append(line)
    return "PRAGMA foreign_keys = ON;\n" + "\n".join(lines)


def _read_xlsx_sheets(xlsx_path: Path) -> dict[str, list[dict[str, tuple[str | None, str | None]]]]:
    result = {}
    with zipfile.ZipFile(xlsx_path, "r") as zf:
        wb = ET.fromstring(zf.read("xl/workbook.xml"))
        sheet_names = [
            el.attrib["name"]
            for el in wb.findall(f".//{{{NS_XL}}}sheets/{{{NS_XL}}}sheet")
        ]
        for idx, name in enumerate(sheet_names, start=1):
            root = ET.fromstring(zf.read(f"xl/worksheets/sheet{idx}.xml"))
            rows = []
            for row_el in root.findall(f".//{{{NS_XL}}}sheetData/{{{NS_XL}}}row"):
                row_map = {}
                for c in row_el.findall(f"{{{NS_XL}}}c"):
                    col = "".join(ch for ch in c.attrib["r"] if ch.isalpha())
                    t = c.attrib.get("t")
                    if t == "inlineStr":
                        t_el = c.find(f"{{{NS_XL}}}is/{{{NS_XL}}}t")
                        val = t_el.text if (t_el is not None and t_el.text is not None) else ""
                    else:
                        v_el = c.find(f"{{{NS_XL}}}v")
                        val = v_el.text if v_el is not None else ""
                    row_map[col] = (t, val)
                rows.append(row_map)
            result[name] = rows
    return result


class TestPocFourSources(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp_obj = tempfile.TemporaryDirectory()
        cls.out_dir = Path(cls.tmp_obj.name)
        cls.result = gen.generate_all(
            out_dir=cls.out_dir,
            base_url="http://localhost:8080",
            seed=20261217,
        )
        cls.truth = json.loads(
            (cls.out_dir / "manifest" / "poc_ground_truth.json").read_text(encoding="utf-8")
        )

    @classmethod
    def tearDownClass(cls):
        cls.tmp_obj.cleanup()

    def test_canonical_catalog_and_insight_ai_price_bands(self):
        benchmarks = self.truth["price_benchmarks"]
        self.assertEqual(len(benchmarks), 24)

        by_flag = {"NORMAL": [], "OVERPRICED": [], "UNDERPRICED": []}
        for b in benchmarks:
            by_flag[b["expected_insight_flag"]].append(b)
            self.assertEqual(b["marketplace_seller_count"], 5)
            self.assertLess(b["harga_bawah"], b["harga_rata_rata"])
            self.assertLess(b["harga_rata_rata"], b["harga_atas"])

            t1 = b["harga_toko1"]
            t2 = b["harga_toko2"]
            t3 = b["harga_toko3"]
            store_prices = [p for p in (t1, t2, t3) if p is not None]
            self.assertGreaterEqual(len(store_prices), 2)

            if b["expected_insight_flag"] == "NORMAL":
                for sp in store_prices:
                    self.assertGreaterEqual(sp, b["harga_bawah"])
                    self.assertLessEqual(sp, b["harga_atas"])
                    # Even after max 3% line discount, net price stays >= harga_bawah
                    self.assertGreaterEqual(int(sp * 0.97), b["harga_bawah"])
            elif b["expected_insight_flag"] == "OVERPRICED":
                for sp in store_prices:
                    ratio = sp / b["harga_atas"]
                    self.assertGreaterEqual(ratio, 1.15)
                    self.assertLessEqual(ratio, 1.23)
                    self.assertGreater(int(sp * 0.97), b["harga_atas"] * 1.12)
            elif b["expected_insight_flag"] == "UNDERPRICED":
                for sp in store_prices:
                    ratio = sp / b["harga_bawah"]
                    self.assertLessEqual(ratio, 0.905)
                    self.assertGreaterEqual(ratio, 0.84)

        self.assertEqual(len(by_flag["NORMAL"]), 18)
        self.assertEqual(len(by_flag["OVERPRICED"]), 3)
        self.assertEqual(len(by_flag["UNDERPRICED"]), 3)

        # At least one underpriced SKU sells below cost to showcase negative-margin risk
        below_cost = [
            b for b in by_flag["UNDERPRICED"] if b["harga_toko1"] < b["harga_modal"]
        ]
        self.assertGreaterEqual(len(below_cost), 1)

    def test_toko1_mysql_dialect_execution_and_anomalies(self):
        sql_path = self.out_dir / "toko-1-mysql" / "toko1_mysql.sql"
        self.assertTrue(sql_path.exists())
        sql_text = sql_path.read_text(encoding="utf-8")

        self.assertIn("CREATE DATABASE IF NOT EXISTS toko_elektronik_1", sql_text)
        self.assertIn("ENGINE=InnoDB", sql_text)
        self.assertIn("utf8mb4", sql_text)
        self.assertIn("AUTO_INCREMENT", sql_text)
        self.assertIn("CREATE OR REPLACE VIEW v_sales_report_toko1", sql_text)

        conn = sqlite3.connect(":memory:")
        conn.executescript(_mysql_to_sqlite(sql_text))
        self.assertEqual(conn.execute("PRAGMA foreign_key_check").fetchall(), [])

        self.assertEqual(conn.execute("SELECT COUNT(*) FROM mst_kategori").fetchone()[0], 6)
        self.assertEqual(conn.execute("SELECT COUNT(*) FROM mst_barang").fetchone()[0], 24)
        self.assertEqual(conn.execute("SELECT COUNT(*) FROM mst_customer").fetchone()[0], 45)
        self.assertEqual(conn.execute("SELECT COUNT(*) FROM trx_penjualan").fetchone()[0], 184)

        # Every one of the 24 SKUs appears in transactions
        sold_skus = conn.execute("SELECT COUNT(DISTINCT kd_barang) FROM trx_penjualan_detail").fetchone()[0]
        self.assertEqual(sold_skus, 24)

        # Duplicate invoices (4 duplicate pairs) preserved in BOTH base table and view
        dup_notas = conn.execute(
            "SELECT no_nota FROM trx_penjualan GROUP BY no_nota HAVING COUNT(*) > 1"
        ).fetchall()
        self.assertEqual(len(dup_notas), 4)

        view_rows = conn.execute("SELECT COUNT(*) FROM v_sales_report_toko1").fetchone()[0]
        detail_rows = conn.execute("SELECT COUNT(*) FROM trx_penjualan_detail").fetchone()[0]
        self.assertEqual(view_rows, detail_rows)

        # Invalid numeric anomalies: 2 qty=-1, 2 harga_sat=0
        neg_qty = conn.execute("SELECT COUNT(*) FROM trx_penjualan_detail WHERE qty < 0").fetchone()[0]
        zero_price = conn.execute("SELECT COUNT(*) FROM trx_penjualan_detail WHERE harga_sat = 0").fetchone()[0]
        self.assertEqual(neg_qty, 2)
        self.assertEqual(zero_price, 2)

        # Arithmetic mismatches on trx_penjualan (3 rows where total_netto != SUM(subtotal))
        mismatches = conn.execute(
            """
            SELECT t.id_trx
            FROM trx_penjualan t
            JOIN (
                SELECT id_trx, SUM(subtotal) AS sum_sub
                FROM trx_penjualan_detail
                GROUP BY id_trx
            ) d ON d.id_trx = t.id_trx
            WHERE t.total_netto != d.sum_sub
            """
        ).fetchall()
        self.assertEqual(len(mismatches), 3)
        conn.close()

    def test_toko2_excel_monthly_files_and_anomalies(self):
        t2_dir = self.out_dir / "toko-2-excel"
        monthly_files = sorted(t2_dir.glob("*.xlsx"))
        self.assertEqual(
            [f.name for f in monthly_files],
            [
                "sales_toko2_2026_06.xlsx",
                "sales_toko2_2026_07.xlsx",
                "sales_toko2_2026_08.xlsx",
                "sales_toko2_2026_09.xlsx",
                "sales_toko2_2026_10.xlsx",
                "sales_toko2_2026_11.xlsx",
            ],
        )
        consol_path = t2_dir / "rekap_opsional" / "sales_toko2_gabungan_2026.xlsx"
        self.assertTrue(consol_path.exists())

        slash_dates = 0
        mon_dates = 0
        rp_text_cells = 0
        blank_rows = 0
        missing_mpn = 0
        dirty_kota = 0
        missing_pay = 0
        exact_dups = 0
        arith_mismatch = 0
        total_raw_rows = 0

        seen_rows = set()
        for f in monthly_files:
            sheets = _read_xlsx_sheets(f)
            self.assertEqual(list(sheets.keys()), ["Laporan_Penjualan", "Daftar_Harga_Toko2"])
            # Daftar_Harga_Toko2 stays 100% populated (header + 24 rows)
            harga_rows = sheets["Daftar_Harga_Toko2"]
            self.assertEqual(len(harga_rows), 25)
            for hr in harga_rows[1:]:
                self.assertTrue(hr["B"][1] and hr["B"][1] != "-")

            sales = sheets["Laporan_Penjualan"]
            for row in sales[1:]:
                total_raw_rows += 1
                vals = [row.get(col, (None, ""))[1] for col in "ABCDEFGHIJKLMNO"]
                if all(v == "" for v in vals):
                    blank_rows += 1
                    continue
                sig = tuple(vals)
                if sig in seen_rows:
                    exact_dups += 1
                else:
                    seen_rows.add(sig)

                tgl = row["B"][1]
                if re.match(r"^\d{2}/\d{2}/\d{4}$", tgl):
                    slash_dates += 1
                elif re.match(r"^\d{2}-[A-Za-z]{3}-\d{4}$", tgl):
                    mon_dates += 1

                if row["D"][1] in ("", "-"):
                    missing_mpn += 1
                if row["I"][1] in ("", "-", "N/A"):
                    dirty_kota += 1
                if row["N"][1] == "":
                    missing_pay += 1

                t_harga, v_harga = row["K"]
                t_total, v_total = row["M"]
                if t_harga == "inlineStr" or t_total == "inlineStr":
                    rp_text_cells += 1

                # Parse numeric values to detect arithmetic mismatch
                def _parse_rp(s):
                    digits = re.sub(r"[^0-9\-]", "", str(s))
                    return int(digits) if digits else 0

                qty = int(row["J"][1])
                harga = _parse_rp(v_harga)
                diskon = _parse_rp(row["L"][1])
                total = _parse_rp(v_total)
                if total != (qty * harga) - diskon:
                    arith_mismatch += 1

        self.assertEqual(slash_dates, 24)
        self.assertEqual(mon_dates, 12)
        self.assertEqual(rp_text_cells, 15)
        self.assertEqual(blank_rows, 2)
        self.assertEqual(exact_dups, 6)
        self.assertEqual(missing_mpn, 10)
        self.assertEqual(dirty_kota, 8)
        self.assertEqual(missing_pay, 4)
        self.assertEqual(arith_mismatch, 4)

        t2_truth = self.truth["sources"]["toko_2_excel"]
        self.assertEqual(t2_truth["baris_mentah"], total_raw_rows)

    def test_toko3_postgresql_dialect_execution_and_anomalies(self):
        sql_path = self.out_dir / "toko-3-postgresql" / "toko3_postgresql.sql"
        self.assertTrue(sql_path.exists())
        sql_text = sql_path.read_text(encoding="utf-8")

        self.assertIn("DROP TABLE IF EXISTS svc_order_items CASCADE;", sql_text)
        self.assertIn("GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY", sql_text)
        self.assertIn("LEFT JOIN svc_technicians", sql_text)
        self.assertIn("CREATE OR REPLACE VIEW v_sales_report_toko3", sql_text)

        conn = sqlite3.connect(":memory:")
        conn.executescript(_pg_to_sqlite(sql_text))
        self.assertEqual(conn.execute("PRAGMA foreign_key_check").fetchall(), [])

        self.assertEqual(conn.execute("SELECT COUNT(*) FROM ref_service_categories").fetchone()[0], 7)
        self.assertEqual(conn.execute("SELECT COUNT(*) FROM inv_items").fetchone()[0], 24)
        self.assertEqual(conn.execute("SELECT COUNT(*) FROM inv_items WHERE item_type = 'UNIT'").fetchone()[0], 12)
        self.assertEqual(conn.execute("SELECT COUNT(*) FROM inv_items WHERE item_type = 'SPAREPART'").fetchone()[0], 8)
        self.assertEqual(conn.execute("SELECT COUNT(*) FROM inv_items WHERE item_type = 'JASA'").fetchone()[0], 4)
        self.assertEqual(conn.execute("SELECT COUNT(*) FROM svc_sales_orders").fetchone()[0], 154)

        # 3 UNIT items have mpn_code IS NULL and are strictly disjoint from the 6 price-outlier SKUs
        null_mpn_units = conn.execute(
            "SELECT item_id, item_name FROM inv_items WHERE item_type = 'UNIT' AND mpn_code IS NULL"
        ).fetchall()
        self.assertEqual(len(null_mpn_units), 3)

        outlier_names = {
            b["nama_kanonik"]
            for b in self.truth["price_benchmarks"]
            if b["expected_insight_flag"] != "NORMAL"
        }
        for _, uname in null_mpn_units:
            self.assertNotIn(uname, outlier_names)

        # 4 duplicate work_order_no preserved in base and view
        dup_wos = conn.execute(
            "SELECT work_order_no FROM svc_sales_orders GROUP BY work_order_no HAVING COUNT(*) > 1"
        ).fetchall()
        self.assertEqual(len(dup_wos), 4)

        view_rows = conn.execute("SELECT COUNT(*) FROM v_sales_report_toko3").fetchone()[0]
        detail_rows = conn.execute("SELECT COUNT(*) FROM svc_order_items").fetchone()[0]
        self.assertEqual(view_rows, detail_rows)

        # Ensure UNIT_SALE rows with NULL tech_id survived LEFT JOIN in view
        null_tech_view = conn.execute(
            "SELECT COUNT(*) FROM v_sales_report_toko3 WHERE tech_id IS NULL"
        ).fetchone()[0]
        self.assertGreater(null_tech_view, 0)

        # Numeric anomalies
        bad_qty = conn.execute("SELECT COUNT(*) FROM svc_order_items WHERE qty <= 0").fetchone()[0]
        zero_price = conn.execute("SELECT COUNT(*) FROM svc_order_items WHERE unit_price_idr = 0").fetchone()[0]
        self.assertEqual(bad_qty, 2)
        self.assertEqual(zero_price, 2)

        # 3 grand_total_idr arithmetic mismatches
        mismatches = conn.execute(
            """
            SELECT order_seq FROM svc_sales_orders
            WHERE grand_total_idr != (service_fee_idr + parts_units_idr - discount_idr)
            """
        ).fetchall()
        self.assertEqual(len(mismatches), 3)
        conn.close()

    def test_marketplace_zero_js_crawl_jsonld_and_base_url(self):
        mp_dir = self.out_dir / "marketplace-web"
        index_html = mp_dir / "index.html"
        self.assertTrue(index_html.exists())

        cat_pages = sorted((mp_dir / "kategori").glob("*.html"))
        prod_pages = sorted((mp_dir / "produk").glob("*.html"))
        self.assertEqual(len(cat_pages), 6)
        self.assertEqual(len(prod_pages), 24)

        # Parse index.html without JS
        idx_parser = SimpleHtmlExtractor()
        idx_parser.feed(index_html.read_text(encoding="utf-8"))
        self.assertEqual(len(idx_parser.card_mpns), 24)
        for href in idx_parser.links:
            if href.startswith("#") or href.startswith("http"):
                continue
            self.assertTrue((mp_dir / href).exists(), f"Broken link in index.html: {href}")

        # Verify sitemap.xml has 31 URLs
        sm_root = ET.fromstring((mp_dir / "sitemap.xml").read_text(encoding="utf-8"))
        locs = [el.text for el in sm_root.findall(f"{{{NS_SM}}}url/{{{NS_SM}}}loc")]
        self.assertEqual(len(locs), 31)
        self.assertTrue(all(loc.startswith("http://localhost:8080/") for loc in locs))

        # Crawl every product detail page with zero JS
        bench_by_mpn = {b["mpn_code"]: b for b in self.truth["price_benchmarks"]}
        seen_mpns = set()
        for page in prod_pages:
            p = SimpleHtmlExtractor()
            p.feed(page.read_text(encoding="utf-8"))
            mpn = p.product_root_attrs.get("data-product-mpn")
            self.assertIn(mpn, bench_by_mpn)
            seen_mpns.add(mpn)

            self.assertEqual(len(p.seller_prices), 5)
            b = bench_by_mpn[mpn]
            self.assertEqual(min(p.seller_prices), b["harga_bawah"])
            self.assertEqual(max(p.seller_prices), b["harga_atas"])
            self.assertEqual(int(p.product_root_attrs["data-price-min"]), b["harga_bawah"])
            self.assertEqual(int(p.product_root_attrs["data-price-max"]), b["harga_atas"])

            self.assertEqual(len(p.json_lds), 1)
            ld = p.json_lds[0]
            self.assertEqual(ld["@type"], "Product")
            self.assertEqual(ld["mpn"], mpn)
            self.assertEqual(ld["offers"]["@type"], "AggregateOffer")
            self.assertEqual(ld["offers"]["lowPrice"], b["harga_bawah"])
            self.assertEqual(ld["offers"]["highPrice"], b["harga_atas"])
            self.assertEqual(ld["offers"]["offerCount"], 5)
            self.assertEqual(len(ld["offers"]["offers"]), 5)

            for href in p.links:
                if href.startswith("#") or href.startswith("http"):
                    continue
                self.assertTrue((page.parent / href).resolve().exists(), f"Broken link in {page.name}: {href}")

        self.assertEqual(len(seen_mpns), 24)

        # Verify --base-url regeneration updates sitemap.xml and JSON-LD URLs while keeping HTML relative
        with tempfile.TemporaryDirectory() as tmp2:
            out2 = Path(tmp2)
            gen.generate_all(out_dir=out2, base_url="https://poc.example.org/mp/", seed=20261217)
            sm2 = ET.fromstring((out2 / "marketplace-web" / "sitemap.xml").read_text(encoding="utf-8"))
            locs2 = [el.text for el in sm2.findall(f"{{{NS_SM}}}url/{{{NS_SM}}}loc")]
            self.assertTrue(all(loc.startswith("https://poc.example.org/mp/") for loc in locs2))
            first_prod = sorted((out2 / "marketplace-web" / "produk").glob("*.html"))[0]
            p2 = SimpleHtmlExtractor()
            p2.feed(first_prod.read_text(encoding="utf-8"))
            self.assertTrue(p2.json_lds[0]["url"].startswith("https://poc.example.org/mp/produk/"))
            self.assertIn("../index.html", p2.links)

    def test_ground_truth_markdown_and_json_complete(self):
        md_path = self.out_dir / "ANOMALI_POC.md"
        self.assertTrue(md_path.exists())
        md = md_path.read_text(encoding="utf-8")
        self.assertNotIn("—", md)
        self.assertIn("Toko 1 (MySQL)", md)
        self.assertIn("Toko 2 (Excel)", md)
        self.assertIn("Toko 3 (PostgreSQL)", md)
        self.assertIn("OVERPRICED", md)
        self.assertIn("UNDERPRICED", md)
        for key in ("toko_1_mysql", "toko_2_excel", "toko_3_postgresql"):
            src = self.truth["sources"][key]
            self.assertGreater(src["baris_mentah"], src["baris_bersih_semua_status"])
            self.assertGreaterEqual(src["baris_bersih_semua_status"], src["baris_bersih_selesai"])
            self.assertGreater(src["omzet_bersih_selesai_idr"], 0)


if __name__ == "__main__":
    unittest.main()
