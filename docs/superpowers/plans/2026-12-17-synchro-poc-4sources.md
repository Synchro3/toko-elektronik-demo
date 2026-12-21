# SYNCHRO POC 4-Source Dummy Data Implementation Plan

> **For agentic workers:** Execute task-by-task with TDD (RED then GREEN then verify), clean up old single-store files, and run full cross-source and real-browser verification.

**Goal:** Replace the previous single-store demo with 4 synchronized, static dummy data sources matching the SYNCHRO POC diagram (`Toko 1 MySQL`, `Toko 2 Excel`, `Toko 3 Service PostgreSQL`, and `PasarVolt` static crawler-ready Marketplace website) with documented dirty-data anomalies and Insight AI price benchmarks.

**Architecture:** One zero-dependency Python 3 generator (`scripts/generate_poc_sources.py`, seed `20261217`, supporting `--base-url`) generates the canonical 24-product catalog, 5-seller Marketplace price spreads, controlled dirty data anomalies, MySQL 8 SQL dump, 6 monthly + 1 optional consolidated OOXML Excel workbooks, PostgreSQL 14+ SQL dump, 31 static HTML Marketplace pages + `sitemap.xml` + `catalog-index.json`, and objective ground truth (`ANOMALI_POC.md` + `manifest/poc_ground_truth.json`).

**Tech Stack:** Python 3 stdlib (`json`, `random`, `zipfile`, `datetime`, `html`, `sqlite3`, `unittest`, `xml`), MySQL 8 SQL, PostgreSQL 14+ SQL, OOXML `.xlsx`, static HTML5/CSS3/progressive JS, Brave Browser headless via CDP.

**Spec:** `docs/superpowers/specs/2026-12-17-synchro-poc-4sources-design.md`

## Global Constraints
- Zero external Python or Node dependencies (`pip`/`npm` install forbidden).
- Both SQL scripts (`toko1_mysql.sql`, `toko3_postgresql.sql`) MUST import cleanly without constraint/syntax failures while preserving every deliberate dirty anomaly.
- `marketplace-web/` MUST render 100% of product attributes, specs, seller prices, links, and JSON-LD directly in static HTML (readable with JS disabled) while working over both `file://` and HTTP (`--base-url`).
- Price-band isolation: 18 normal SKUs stay strictly inside `[harga_bawah, harga_atas]` both at catalog price and after max 3% discount; 3 `OVERPRICED` SKUs stay 16%-22% above `harga_atas`; 3 `UNDERPRICED` SKUs stay 10%-15% below `harga_bawah`; Toko 3's 3 `mpn_code = NULL` SKUs are strictly disjoint from the 6 price outliers.
- Strict `antislop` (During mode) compliance: zero em dashes (`—`), verified WCAG AA contrast in light/dark modes, responsive 375px/768px/1280px + 200% zoom with 0px horizontal overflow, >=44px mobile tap targets, real empty/error states, full keyboard navigation.

## Review Focus
1. SQL import safety under real MySQL 8 and PostgreSQL 14+: no conflicting UNIQUE/CHECK constraints blocking dirty duplicates or negative qty/zero prices, valid escaping, and views (`v_sales_report_toko1`, `v_sales_report_toko3`) preserving duplicates and nullable `tech_id` via `LEFT JOIN`.
2. Excel folder scanning: placing `sales_toko2_gabungan_2026.xlsx` in `rekap_opsional/` so scanning `toko-2-excel/*.xlsx` ingests exactly the 6 monthly files without double-counting, while each `.xlsx` holds real OOXML mixed date strings, Rupiah text strings, blank separator rows, and exact duplicate rows.
3. Zero-JS crawler extraction on `marketplace-web/`: Python HTML parser (no JS) verifies all 31 HTML files, 24 MPNs, 5 seller rows per product, valid JSON-LD `Product` + `AggregateOffer`, and exact `min`/`avg`/`max` match with `manifest/poc_ground_truth.json`.
4. `--base-url` portability: passing `--base-url https://demo.example.com/mp` regenerates `sitemap.xml` and JSON-LD `url` cleanly while HTML links remain relative.
5. Browser resilience: opening `marketplace-web/index.html`, category pages, and product detail pages directly via `file://` in headless Brave passes with 0 console errors, working filter/empty-state/reset, theme toggle, and 0px overflow.

---

### Task 1: Workspace Cleanup & Failing Cross-Source Test Suite (RED)
**Files:**
- Delete obsolete single-store files: `index.html`, `assets/`, `data/`, `database/`, `excel/`, `scripts/generate_demo_data.py`, `tests/test_generator.py`, `tests/test_excel.py`, `tests/test_web_logic.mjs`, `tests/verify_browser.mjs`
- Create: `tests/test_poc_sources.py`

- [ ] **Step 1:** Remove obsolete single-store demo files while keeping `docs/superpowers/`.
- [ ] **Step 2:** Write comprehensive failing tests in `tests/test_poc_sources.py` covering canonical catalog, Insight AI price-outlier bounds (catalog AND net post-discount), MySQL 8 dialect & SQLite-simulated execution of all `INSERT`s + `v_sales_report_toko1`, Excel OOXML validity + exact anomaly counts across 6 monthly + 1 consolidated files, PostgreSQL 14+ dialect & SQLite-simulated execution of all `INSERT`s + `v_sales_report_toko3` (including `LEFT JOIN svc_technicians` and disjoint `mpn_code = NULL`), zero-JS HTML/JSON-LD crawler test of all 31 Marketplace pages + `sitemap.xml` + `--base-url`, and `ANOMALI_POC.md` / `manifest/poc_ground_truth.json` parity.
- [ ] **Step 3:** Run `python3 -m unittest tests/test_poc_sources.py -v` and confirm FAIL.

### Task 2: 4-Source Generator & Static Marketplace Assets (GREEN)
**Files:**
- Create: `marketplace-web/assets/marketplace.css`
- Create: `marketplace-web/assets/marketplace.js`
- Create: `scripts/generate_poc_sources.py`

- [ ] **Step 1:** Write `marketplace-web/assets/marketplace.css` and `marketplace-web/assets/marketplace.js` matching `DESIGN.md` (WCAG AA light/dark tokens, fluid responsive grid, progressive search/filter/sort/empty-state/reset, accessible focus styles, mobile card reflow for seller comparison tables).
- [ ] **Step 2:** Implement `scripts/generate_poc_sources.py` generating all 4 sources (`toko-1-mysql/toko1_mysql.sql`, `toko-2-excel/*.xlsx`, `toko-3-postgresql/toko3_postgresql.sql`, `marketplace-web/` 31 pages + `sitemap.xml` + `catalog-index.json`), `ANOMALI_POC.md`, and `manifest/poc_ground_truth.json`.
- [ ] **Step 3:** Run `python3 scripts/generate_poc_sources.py` and `python3 -m unittest discover -s tests -v` and confirm ALL PASS.

### Task 3: Real Headless Browser Verification & Visual Inspection
**Files:**
- Create: `tests/verify_marketplace_browser.mjs`

- [ ] **Step 1:** Run `node tests/verify_marketplace_browser.mjs` in headless Brave via CDP over `file://`: click every interactive control on `marketplace-web/index.html`, navigate to category & product detail pages, test search/category/sort/empty-state/reset, test light/dark toggle, verify 0 console errors, 0px overflow at 1280px/768px/375px + 200% zoom, and tap targets >= 44px.
- [ ] **Step 2:** Capture and visually inspect screenshots (`index.html` light/dark/mobile and one `produk/*.html` detail page) via `read_file`; fix any layout/wrapping issues immediately.

### Task 4: README Update & Final Delivery Gate Audit
**Files:**
- Update: `README.md`

- [ ] **Step 1:** Write concise Indonesian `README.md` explaining the 4 POC sources, MySQL/PostgreSQL import commands, Excel folder layout, static HTTP serving + `--base-url` for SYNCHRO Crawler, and how to use `ANOMALI_POC.md`.
- [ ] **Step 2:** Run full verification suite (`unittest`, `verify_marketplace_browser.mjs`, `contrast-check.py`, zero em-dash check) and compile the complete `antislop` Delivery Gate report.
