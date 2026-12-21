import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { spawn } from 'node:child_process';
import { pathToFileURL } from 'node:url';

const ROOT = path.resolve(import.meta.dirname, '..');
const MP_INDEX_URL = pathToFileURL(path.join(ROOT, 'marketplace-web', 'index.html')).href;
const MP_PROD_URL = pathToFileURL(
  path.join(ROOT, 'marketplace-web', 'produk', 'smart-tv-led-43-inci-4k-uhd-layarprima.html')
).href;
const BRAVE_BIN = '/Applications/Brave Browser.app/Contents/MacOS/Brave Browser';

class CdpClient {
  constructor(wsUrl) {
    this.ws = new WebSocket(wsUrl);
    this.nextId = 1;
    this.pending = new Map();
    this.listeners = new Map();
  }

  async connect() {
    await new Promise((resolve, reject) => {
      this.ws.addEventListener('open', resolve, { once: true });
      this.ws.addEventListener('error', reject, { once: true });
    });
    this.ws.addEventListener('message', (ev) => {
      const msg = JSON.parse(ev.data);
      if (msg.id && this.pending.has(msg.id)) {
        const { resolve, reject } = this.pending.get(msg.id);
        this.pending.delete(msg.id);
        if (msg.error) reject(new Error(msg.error.message));
        else resolve(msg.result);
      } else if (msg.method && this.listeners.has(msg.method)) {
        for (const fn of this.listeners.get(msg.method)) fn(msg.params);
      }
    });
  }

  on(method, fn) {
    if (!this.listeners.has(method)) this.listeners.set(method, []);
    this.listeners.get(method).push(fn);
  }

  send(method, params = {}) {
    const id = this.nextId++;
    return new Promise((resolve, reject) => {
      this.pending.set(id, { resolve, reject });
      this.ws.send(JSON.stringify({ id, method, params }));
    });
  }

  async navigateAndWait(url) {
    const done = new Promise((resolve) => {
      const handler = () => {
        const list = this.listeners.get('Page.loadEventFired') || [];
        const idx = list.indexOf(handler);
        if (idx >= 0) list.splice(idx, 1);
        resolve();
      };
      this.on('Page.loadEventFired', handler);
    });
    await this.send('Page.navigate', { url });
    await done;
    await new Promise((r) => setTimeout(r, 220));
  }

  async eval(expression) {
    const res = await this.send('Runtime.evaluate', {
      expression,
      returnByValue: true,
      awaitPromise: true,
    });
    if (res.exceptionDetails) {
      throw new Error(`Page exception: ${res.exceptionDetails.text}`);
    }
    return res.result ? res.result.value : undefined;
  }

  close() {
    this.ws.close();
  }
}

async function waitForPort(port, timeoutMs = 10000) {
  const start = Date.now();
  while (Date.now() - start < timeoutMs) {
    try {
      const res = await fetch(`http://127.0.0.1:${port}/json/list`);
      if (res.ok) return await res.json();
    } catch (_) {
      // Wait for headless browser listener
    }
    await new Promise((r) => setTimeout(r, 150));
  }
  throw new Error('Timed out waiting for headless browser CDP port');
}

async function main() {
  const port = 9322 + Math.floor(Math.random() * 400);
  const userDataDir = fs.mkdtempSync(path.join(os.tmpdir(), 'pv-brave-'));
  const proc = spawn(
    BRAVE_BIN,
    [
      '--headless=new',
      `--remote-debugging-port=${port}`,
      `--user-data-dir=${userDataDir}`,
      '--no-first-run',
      '--no-default-browser-check',
      '--disable-gpu',
      'about:blank',
    ],
    { stdio: 'ignore' }
  );

  const consoleErrors = [];
  const pageExceptions = [];
  const clickLog = [];

  try {
    const targets = await waitForPort(port);
    const pageTarget = targets.find((t) => t.type === 'page');
    assert.ok(pageTarget, 'No page target found');

    const cdp = new CdpClient(pageTarget.webSocketDebuggerUrl);
    await cdp.connect();
    await cdp.send('Page.enable');
    await cdp.send('Runtime.enable');
    await cdp.send('Emulation.setDeviceMetricsOverride', {
      width: 1280,
      height: 840,
      deviceScaleFactor: 1,
      mobile: false,
    });

    cdp.on('Runtime.consoleAPICalled', (p) => {
      if (p.type === 'error') consoleErrors.push(p.args.map((a) => a.value || a.description).join(' '));
    });
    cdp.on('Runtime.exceptionThrown', (p) => {
      pageExceptions.push(p.exceptionDetails.text);
    });

    // 1. Load marketplace-web/index.html over file://
    await cdp.navigateAndWait(MP_INDEX_URL);
    const homeState = await cdp.eval(`(() => ({
      cards: document.querySelectorAll('#product-grid .product-card:not([hidden])').length,
      countText: document.getElementById('mp-count').textContent.trim(),
      emptyHidden: document.getElementById('mp-empty').hidden,
      metaLinks: Array.from(document.querySelectorAll('.meta-link')).map(a => a.getAttribute('href'))
    }))()`);
    assert.equal(homeState.cards, 24);
    assert.equal(homeState.countText, 'Menampilkan 24 dari 24 produk elektronik.');
    assert.equal(homeState.emptyHidden, true);
    for (const rel of homeState.metaLinks) {
      assert.ok(fs.existsSync(path.join(ROOT, 'marketplace-web', rel)), `Missing file: ${rel}`);
    }
    clickLog.push('marketplace-web/index.html (file://) -> rendered 24 static product cards & verified sitemap.xml / catalog-index.json');

    // 2. Test search, category dropdown, sort, empty state, reset
    const filterCheck = await cdp.eval(`(() => {
      const search = document.getElementById('mp-search');
      const cat = document.getElementById('mp-category');
      const sort = document.getElementById('mp-sort');
      const reset = document.getElementById('mp-reset');

      search.value = 'LP-TV43UHD';
      search.dispatchEvent(new Event('input', { bubbles: true }));
      const mpnMatches = document.querySelectorAll('#product-grid .product-card:not([hidden])').length;

      search.value = 'produk-tidak-ada-xyz';
      search.dispatchEvent(new Event('input', { bubbles: true }));
      const emptyVisible = !document.getElementById('mp-empty').hidden;
      document.getElementById('mp-empty-reset').click();
      const restored = document.querySelectorAll('#product-grid .product-card:not([hidden])').length;

      cat.value = 'pendingin-ruangan';
      cat.dispatchEvent(new Event('change', { bubbles: true }));
      const acCount = document.querySelectorAll('#product-grid .product-card:not([hidden])').length;

      reset.click();
      sort.value = 'min_asc';
      sort.dispatchEvent(new Event('change', { bubbles: true }));
      const mins = Array.from(document.querySelectorAll('#product-grid .product-card')).map(c => Number(c.dataset.priceMin));
      const sortedAsc = mins[0] <= mins[1] && mins[1] <= mins[mins.length - 1];

      reset.click();
      return { mpnMatches, emptyVisible, restored, acCount, sortedAsc };
    })()`);
    assert.equal(filterCheck.mpnMatches, 1);
    assert.equal(filterCheck.emptyVisible, true);
    assert.equal(filterCheck.restored, 24);
    assert.equal(filterCheck.acCount, 4);
    assert.equal(filterCheck.sortedAsc, true);
    clickLog.push('Marketplace filter -> MPN search (1 card), unmatched query -> empty state + reset (24 cards), category filter (4 cards), sort min_asc');

    // 3. Test theme toggle + real click navigation to category page and product detail page
    const darkOn = await cdp.eval(`(() => {
      document.getElementById('theme-toggle').click();
      return {
        theme: document.documentElement.getAttribute('data-theme'),
        pressed: document.getElementById('theme-toggle').getAttribute('aria-pressed'),
        label: document.querySelector('#theme-toggle .theme-label').textContent
      };
    })()`);
    assert.equal(darkOn.theme, 'dark');
    assert.equal(darkOn.pressed, 'true');
    assert.equal(darkOn.label, 'Mode Terang');

    const catHref = await cdp.eval(`document.querySelector('a.cat-link[href*="televisi-audio"]').href`);
    await cdp.navigateAndWait(catHref);
    const catCheck = await cdp.eval(`(() => ({
      cards: document.querySelectorAll('.product-card').length,
      activeNav: document.querySelector('.cat-link[aria-current="page"]').textContent.trim(),
      firstProdHref: document.querySelector('.product-card .card-title a').href
    }))()`);
    assert.equal(catCheck.cards, 4);
    assert.equal(catCheck.activeNav, 'Televisi & Audio');
    clickLog.push('Category page (kategori/televisi-audio.html) -> 4 product cards & active nav indicator');

    await cdp.navigateAndWait(catCheck.firstProdHref);
    const detailCheck = await cdp.eval(`(() => {
      const ld = JSON.parse(document.querySelector('script[type="application/ld+json"]').textContent);
      return {
        sellerRows: document.querySelectorAll('table.responsive-table tbody tr').length,
        specRows: document.querySelectorAll('table.spec-table tbody tr').length,
        relatedCount: document.querySelectorAll('.related-link').length,
        ldType: ld['@type'],
        ldOffers: ld.offers.offerCount,
        homeHref: document.querySelector('.breadcrumb a').href
      };
    })()`);
    assert.equal(detailCheck.sellerRows, 5);
    assert.equal(detailCheck.specRows, 8);
    assert.equal(detailCheck.relatedCount, 3);
    assert.equal(detailCheck.ldType, 'Product');
    assert.equal(detailCheck.ldOffers, 5);
    clickLog.push('Product detail page -> 5 seller rows, 8 spec attributes, 3 related links, valid schema.org/Product JSON-LD');

    // 4. Responsive overflow & tap target audit on index.html AND product detail page across 1280/768/375 in BOTH themes
    const pagesToAudit = [
      { name: 'index', url: MP_INDEX_URL },
      { name: 'product-detail', url: MP_PROD_URL },
    ];
    const viewports = [
      { name: 'desktop-1280', width: 1280, height: 840, mobile: false },
      { name: 'tablet-768', width: 768, height: 1024, mobile: false },
      { name: 'mobile-375', width: 375, height: 812, mobile: true },
    ];

    for (const pg of pagesToAudit) {
      await cdp.navigateAndWait(pg.url);
      for (const theme of ['light', 'dark']) {
        await cdp.eval(`(() => {
          if (document.documentElement.getAttribute('data-theme') !== '${theme}') {
            document.getElementById('theme-toggle').click();
          }
        })()`);
        for (const vp of viewports) {
          await cdp.send('Emulation.setDeviceMetricsOverride', {
            width: vp.width,
            height: vp.height,
            deviceScaleFactor: 1,
            mobile: vp.mobile,
          });
          const check = await cdp.eval(`(() => {
            const overflow = document.documentElement.scrollWidth - window.innerWidth;
            const smallTargets = [];
            if (${vp.mobile}) {
              for (const el of document.querySelectorAll('button, a, input, select')) {
                const r = el.getBoundingClientRect();
                if (r.width === 0 || r.height === 0) continue;
                if (r.height < 43.5) {
                  smallTargets.push({ text: (el.textContent || el.id).trim().slice(0, 32), h: Math.round(r.height) });
                }
              }
            }
            return { overflow, smallTargets };
          })()`);
          assert.ok(check.overflow <= 0, `Overflow ${check.overflow}px on ${pg.name} ${vp.name} (${theme})`);
          assert.equal(
            check.smallTargets.length,
            0,
            `Undersized tap targets on ${pg.name} ${vp.name} (${theme}): ${JSON.stringify(check.smallTargets)}`
          );
        }
      }
    }
    clickLog.push('Responsive audit -> 0px overflow on index & product detail at 1280px, 768px, 375px (light & dark); all mobile tap targets >= 44px');

    // 5. 200% text zoom on 375px viewport
    await cdp.navigateAndWait(MP_INDEX_URL);
    await cdp.send('Emulation.setDeviceMetricsOverride', { width: 375, height: 812, deviceScaleFactor: 1, mobile: true });
    const zoomOverflow = await cdp.eval(`(() => {
      document.documentElement.style.fontSize = '200%';
      return document.documentElement.scrollWidth - window.innerWidth;
    })()`);
    assert.ok(zoomOverflow <= 0, `200% zoom overflow: ${zoomOverflow}px`);
    clickLog.push('200% text zoom on 375px mobile -> 0px horizontal overflow');

    assert.equal(consoleErrors.length, 0, `Console errors: ${JSON.stringify(consoleErrors)}`);
    assert.equal(pageExceptions.length, 0, `Page exceptions: ${JSON.stringify(pageExceptions)}`);

    cdp.close();
    console.log('ALL MARKETPLACE BROWSER CHECKS PASSED (0 console errors, 0 exceptions):');
    for (const line of clickLog) console.log('  - ' + line);
  } finally {
    proc.kill('SIGTERM');
    await new Promise((r) => setTimeout(r, 300));
    try {
      fs.rmSync(userDataDir, { recursive: true, force: true });
    } catch (_) {
      // Ignore transient lock files
    }
  }
}

main().catch((err) => {
  console.error('MARKETPLACE BROWSER VERIFICATION FAILED:', err);
  process.exit(1);
});
