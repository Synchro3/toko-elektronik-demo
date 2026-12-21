# Sinar Daya Elektronik Demo Package Implementation Plan

> **For agentic workers:** Execute task-by-task with TDD (RED then GREEN then verify) and full cross-format integrity checks.

**Goal:** Build a 100% synchronized, read-only static electronics store demo dataset (`Sinar Daya Elektronik`) in SQLite (`.db` + `.sql`), Excel (`.xlsx` with live formulas), and a lightweight static HTML/CSS/JS explorer that works directly via `file://`.

**Architecture:** One zero-dependency Python 3 generator (`scripts/generate_demo_data.py`) builds deterministic relational data (`kategori`, `produk`, `pelanggan`, `transaksi`, `detail_transaksi`) for 6 complete months (June to November 2026) and writes SQLite `.db`, `.sql` dump with 3 research views, OOXML `.xlsx` with live portable formulas and cached results, plus `data/store-data.js` and `data/store-data.json`. A static frontend (`index.html`, `assets/styles.css`, `assets/app.js`) computes all summaries directly from `window.STORE_DATA` with zero hardcoded figures.

**Tech Stack:** Python 3 stdlib (`sqlite3`, `zipfile`, `xml`, `json`, `unittest`), SQLite 3, OOXML `.xlsx`, Vanilla HTML5, CSS3, ES6 JavaScript, Headless Brave Browser via CDP for real-browser verification.

**Spec:** `docs/superpowers/specs/2026-12-16-toko-elektronik-demo-design.md`

## Global Constraints
- Zero external Python or Node runtime dependencies (`pip`/`npm` install forbidden for running the generator or site).
- Website MUST work via direct `file://` double-click (loads `data/store-data.js` via `<script>`, never relies on `fetch()` for primary data).
- Zero CRUD features; strictly read-only demo explorer.
- 100% Rupiah-exact accounting parity across SQLite views, Excel cached formulas, and JS calculations (`diskon_item` at line-item level; `laba_kotor` net of discount; only `status_produk = 'Aktif'` counted for restock).
- Strict `antislop` (During mode) compliance: zero em dashes (`—`), verified WCAG AA contrast in light and dark modes, real empty/loading/error states, keyboard operability, mobile reflow without horizontal overflow.

## Review Focus
1. Opening `index.html` over `file://` (no HTTP server): data renders cleanly with zero CORS errors, and download links resolve via relative paths.
2. Excel `.xlsx` portability: every formula uses standard functions (`SUMIF`, `SUMIFS`, `COUNTIF`, `COUNTIFS`, `COUNTA`, `IF`), zero legacy CSE array formulas, valid XML structure, and exact cached `<v>` values matching SQLite.
3. Accounting edge cases: transactions with `Dibatalkan`, `Retur`, `Diproses`, and multi-item `diskon_item > 0` never leak into completed revenue/profit, and category totals sum cleanly to `Total Omzet Selesai`.
4. Inactive product edge case: the 2 `Nonaktif` products never inflate `Produk Aktif Perlu Restok` in Excel, SQLite, or the web UI, even if their stock is `0`.
5. Browser resilience: corrupted or missing `window.STORE_DATA` renders an actionable error screen; unmatched search/filter terms render an empty state with a working reset action; narrow mobile viewports (375px), tablet (768px), desktop (1280px), and 200% zoom show zero horizontal overflow.

---

### Task 1: Core Data Generator & SQLite/SQL Output (TDD)
**Files:**
- Create: `tests/test_generator.py`
- Create: `scripts/generate_demo_data.py`
- Output: `database/toko_elektronik.db`, `database/schema_and_seed.sql`, `data/store-data.json`, `data/store-data.js`

**Interfaces:**
- Produces: `build_dataset(seed: int = 20261216) -> dict`, `write_sqlite_and_sql(dataset: dict, db_path: Path, sql_path: Path) -> None`, `write_web_data(dataset: dict, json_path: Path, js_path: Path, file_meta: dict) -> None`

- [ ] **Step 1:** Write failing unit tests in `tests/test_generator.py` asserting row counts (6 kategori, 36 produk with 34 Aktif / 2 Nonaktif / 2 Aktif Habis / 6 Aktif Menipis, 60 pelanggan, 240 transaksi across `2026-06`..`2026-11`), FK integrity, `diskon_item` reconciliation (`SUM(subtotal_bersih) == total_bayar`), SQLite `PRAGMA foreign_key_check`, and exact parity between SQLite views (`v_ringkasan_bulanan`, `v_performa_produk`, `v_ringkasan_kategori`) and Python totals.
- [ ] **Step 2:** Run `python3 -m unittest tests/test_generator.py -v` and confirm FAIL (module missing).
- [ ] **Step 3:** Implement dataset generation, SQLite DB + SQL dump + 3 views, and JSON/JS export in `scripts/generate_demo_data.py`.
- [ ] **Step 4:** Re-run `python3 -m unittest tests/test_generator.py -v` and confirm PASS.

### Task 2: Pure-Python OOXML Excel Writer with Live Formulas (TDD)
**Files:**
- Create: `tests/test_excel.py`
- Modify: `scripts/generate_demo_data.py` (add `write_excel_workbook(dataset: dict, xlsx_path: Path) -> None` and CLI `main()` + built-in parity self-check)
- Output: `excel/toko_elektronik.xlsx`

**Interfaces:**
- Consumes: `build_dataset()` from Task 1
- Produces: valid 6-sheet OOXML `.xlsx` (`Ringkasan`, `kategori`, `produk`, `pelanggan`, `transaksi`, `detail_transaksi`) with live formulas and cached values.

- [ ] **Step 1:** Write failing tests in `tests/test_excel.py` inspecting the generated `.xlsx` zip XML directly: 6 sheet names in order, presence of `SUMIF`/`SUMIFS`/`COUNTIF`/`COUNTIFS`/`COUNTA`/`IF` formulas on `Ringkasan`, `produk`, `transaksi`, and `detail_transaksi`, zero CSE/array formula attributes, exact row counts matching SQLite, and exact equality between cached `<v>` KPI totals on `Ringkasan` (omzet, laba kotor, diskon, transaksi selesai, produk aktif perlu restok) and SQLite queries.
- [ ] **Step 2:** Run `python3 -m unittest tests/test_excel.py -v` and confirm FAIL.
- [ ] **Step 3:** Implement the pure-Python OOXML workbook builder (shared strings / inline strings, styles with Rp currency & percent formats, frozen header rows, auto-filters, fitted column widths, formulas with cached values) and `main()` end-to-end generator + integrity checker in `scripts/generate_demo_data.py`.
- [ ] **Step 4:** Run `python3 scripts/generate_demo_data.py` and `python3 -m unittest discover -s tests -v` and confirm ALL PASS.

### Task 3: Static Website (HTML, CSS, JS)
**Files:**
- Create: `index.html`
- Create: `assets/styles.css`
- Create: `assets/app.js`
- Test: `tests/test_web_logic.mjs` (Node unit test for aggregation/filtering logic)

**Interfaces:**
- Consumes: `window.STORE_DATA` from `data/store-data.js`
- Produces: Complete accessible 4-tab static viewer (`Ringkasan`, `Katalog Produk`, `Riwayat Transaksi`, `Skema & Excel`) with light/dark mode toggle, interactive monthly bar chart, product & invoice modals, copyable SQL queries, loading/empty/error states, and full keyboard/mobile support.

- [ ] **Step 1:** Write failing Node test `tests/test_web_logic.mjs` testing pure computation helpers (computed KPI totals match `data/store-data.json` ground truth, category breakdown sums to `Total Omzet Selesai`, `Nonaktif` excluded from restock count, product & transaction filtering/sorting, and missing-data error detection).
- [ ] **Step 2:** Run `node --test tests/test_web_logic.mjs` and confirm FAIL.
- [ ] **Step 3:** Implement `index.html`, `assets/styles.css` (following `DESIGN.md` tokens, fluid type, 3-state responsive layout, accessible focus styles), and `assets/app.js` (exposing testable pure helpers when imported/evaluated in Node while booting cleanly in browser over `file://`).
- [ ] **Step 4:** Run `node --test tests/test_web_logic.mjs` and confirm PASS.

### Task 4: Real Browser Click-Through, Responsive, Contrast & Accessibility Verification (R-25, R-35)
**Files:**
- Create: `tests/verify_browser.mjs` (runs headless Brave Browser via CDP against `file://.../index.html`)

- [ ] **Step 1:** Run `contrast-check.py` against all CSS foreground/background pairs in `assets/styles.css` (light and dark modes).
- [ ] **Step 2:** Run `node tests/verify_browser.mjs` opening `file:///.../index.html` directly in headless Brave to:
  - Verify zero console errors and zero uncaught page errors.
  - Click every single interactive control: all 4 nav tabs, theme toggle (light -> dark -> light), monthly chart bar drill-down into filtered Transactions, product search/category/stock/sort/reset, product modal open + Escape close, transaction search/month/payment/status/pagination/reset, invoice modal open + Escape close, schema table switcher, copy SQL buttons, and verify every download link target exists on disk.
  - Verify empty states (search for nonexistent query -> empty state + reset button restores rows) and error state (missing `STORE_DATA` renders error panel with retry button).
  - Verify zero horizontal overflow (`scrollWidth <= innerWidth`) across `375x812` (mobile), `768x1024` (tablet), `1280x800` (desktop), and 200% font-size zoom, plus tap targets >= 44px on mobile.

### Task 5: Documentation & Final Delivery Gate Audit
**Files:**
- Create: `README.md`

- [ ] **Step 1:** Write clear Indonesian `README.md` documenting how to open the website (`index.html`), Excel file, SQLite database + sample SQL queries, and how to regenerate data.
- [ ] **Step 2:** Run full test suite (`python3 -m unittest discover -s tests -v`, `node --test tests/test_web_logic.mjs`, `node tests/verify_browser.mjs`, em-dash check across all deliverables, and code-comment hygiene review).
- [ ] **Step 3:** Produce complete `antislop` Delivery Gate PASS/FAIL report with concrete evidence.
