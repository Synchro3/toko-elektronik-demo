# DESIGN.md: PasarVolt (Marketplace Elektronik Demo untuk POC SYNCHRO)

Direction source: Adapted from approved warm technical ledger visual system (2026-12-16) and approved 4-source POC spec (2026-12-17).

## Identity
- Product name: PasarVolt
- Kind: Static multi-page electronics price-comparison marketplace designed for SYNCHRO Crawler extraction, Insight AI (harga atas & bawah) benchmarking, and human POC presentation
- Audience: SYNCHRO Crawler automated HTTP extractor, Insight AI analyst, and prospective clients reviewing the POC data flow
- Logo treatment: Clean typographic wordmark ("PasarVolt") with no fabricated graphic icon or emblem (R-23)
- Transparency marker: Explicit functional `Data Demo POC` tag in header and footer on every page

## Dials
Dial: ENERGY 2 / RHYTHM 2 / MOTION 1

- ENERGY 2 (Balanced): Calm catalog legibility with copper accent reserved for active navigation, primary links, and highlighted market price range indicators.
- RHYTHM 2 (Consistent with breaks): Distinct structure between storefront catalog (`index.html`), focused category pages (`kategori/*.html`), and detailed specification + seller comparison sheets (`produk/*.html`).
- MOTION 1 (Hover and focus transitions only): Crisp 120ms border/background transitions on cards and buttons; zero scroll animations, floating elements, or pulsing loops.

## Palette (WCAG AA Verified with contrast-check.py)
Core colors: Warm Paper (`#F7F5F0`), Charcoal Ink (`#181A1B`), Accent Copper (`#C2410C`).

### Light Mode (Default)
- Canvas background: `#F7F5F0`
- Card / table surface: `#FFFFFF`
- Elevated subtle surface: `#EFECE4`
- Primary text: `#181A1B` (17.46:1 on `#FFFFFF`, 16.03:1 on `#F7F5F0`)
- Secondary / muted text: `#525659` (7.41:1 on `#FFFFFF`, 6.80:1 on `#F7F5F0`)
- Accent copper: `#C2410C` (5.18:1 on `#FFFFFF`, 4.75:1 on `#F7F5F0`; white text `#FFFFFF` on `#C2410C` is 5.18:1)
- Accent hover: `#9A3412` (7.31:1 with white text)
- Structural hairline divider: `#D8D3C8`
- Interactive control border: `#73767A` (4.56:1 on `#FFFFFF`)
- Semantic badges: Lowest price / ready stock `#14532D` on `#E6F4EA` (8.02:1); Limited stock / Demo tag `#7C2D12` on `#FEF0E6` (8.40:1); Highest price badge `#1E3A5F` on `#E8F0FA` (10.01:1).

### Dark Mode (Toggleable in header, persisted in localStorage)
- Canvas background: `#131517`
- Card / table surface: `#1C1F22`
- Elevated subtle surface: `#25292E`
- Primary text: `#F1EFEA` (14.41:1 on `#1C1F22`, 15.93:1 on `#131517`)
- Secondary / muted text: `#B0B5BA` (8.01:1 on `#1C1F22`, 8.86:1 on `#131517`)
- Accent copper bright: `#F27D42` (6.14:1 on `#1C1F22`, 6.79:1 on `#131517`; dark text `#131517` on `#F27D42` is 6.79:1)
- Accent hover: `#FA9661` (8.37:1 with `#131517`)
- Structural hairline divider: `#2D3238`
- Interactive control border: `#7A8189` (4.20:1 on `#1C1F22`)
- Semantic badges: Lowest price / ready stock `#86EFAC` on `#14291E` (10.95:1); Limited stock / Demo tag `#FDBA74` on `#2F1D10` (9.55:1); Highest price badge `#93C5FD` on `#17253B` (8.54:1).

## Typography
- UI and headings: `Plus Jakarta Sans` with system fallback (`-apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif`).
- MPN codes, Rupiah prices, seller ratings, and spec metrics: `IBM Plex Mono` with `font-variant-numeric: tabular-nums`.
- Fluid type via `clamp()` ensuring clean reflow across 375px, 768px, 1280px, and 200% text zoom.

## Visual Decisions & Reasons (R-31)
- Palette reason: Warm paper background and charcoal ink keep dense electronics specifications and seller price tables comfortable to scan during client demos without generic dark-blue AI tropes.
- Layout reason: Semantic static HTML storefront (header + category links + searchable product catalog + dedicated product specification & 5-seller comparison pages) serves both human browsing and zero-JS HTTP crawlers.
- Radius reason: Stepped radii (`4px` for tags/buttons/inputs, `8px` for product cards and spec tables) create hierarchy without pill-shaped uniformity.
- Shadow reason: Flat 1px-bordered surfaces keep catalog cards crisp; no decorative drop shadows or glows.
- Motion reason: Hover/focus color transitions only (MOTION 1) avoid distractions during live POC demos.
- Icon reason: Only minimal geometric sun/moon SVG inside the theme toggle paired with explicit text labels (`Mode Gelap` / `Mode Terang`).
