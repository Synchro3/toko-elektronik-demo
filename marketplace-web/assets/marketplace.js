(function () {
  'use strict';

  function initTheme() {
    const toggle = document.getElementById('theme-toggle');
    if (!toggle) return;
    const html = document.documentElement;
    let stored = null;
    try {
      stored = localStorage.getItem('pasarvolt_theme');
    } catch (_) {
      stored = null;
    }
    const initial = stored === 'dark' || stored === 'light' ? stored : 'light';
    applyTheme(initial);

    toggle.addEventListener('click', () => {
      const next = html.getAttribute('data-theme') === 'dark' ? 'light' : 'dark';
      applyTheme(next);
      try {
        localStorage.setItem('pasarvolt_theme', next);
      } catch (_) {
        // Ignore storage restrictions under file://
      }
    });

    function applyTheme(theme) {
      html.setAttribute('data-theme', theme);
      const isDark = theme === 'dark';
      toggle.setAttribute('aria-pressed', String(isDark));
      const label = toggle.querySelector('.theme-label');
      const icon = toggle.querySelector('.theme-icon');
      if (label) label.textContent = isDark ? 'Mode Terang' : 'Mode Gelap';
      if (icon) {
        icon.innerHTML = isDark
          ? '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75"><circle cx="12" cy="12" r="4"/><path d="M12 2v3M12 19v3M4.9 4.9l2.1 2.1M17 17l2.1 2.1M2 12h3M19 12h3M4.9 19.1L7 17M17 7l2.1-2.1"/></svg>'
          : '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75"><path d="M21 12.8A9 9 0 1 1 11.2 3a7 7 0 0 0 9.8 9.8Z"/></svg>';
      }
    }
  }

  function initCatalogFilter() {
    const form = document.getElementById('mp-filter-form');
    const grid = document.getElementById('product-grid');
    if (!form || !grid) return;

    const searchInput = document.getElementById('mp-search');
    const catSelect = document.getElementById('mp-category');
    const sortSelect = document.getElementById('mp-sort');
    const resetBtn = document.getElementById('mp-reset');
    const emptyResetBtn = document.getElementById('mp-empty-reset');
    const emptyBox = document.getElementById('mp-empty');
    const countEl = document.getElementById('mp-count');

    const allCards = Array.from(grid.querySelectorAll('.product-card'));
    const totalCount = allCards.length;

    function applyFilter() {
      const q = (searchInput.value || '').trim().toLowerCase();
      const cat = catSelect ? catSelect.value : 'ALL';
      const sort = sortSelect ? sortSelect.value : 'nama_asc';

      const visible = [];
      allCards.forEach((card) => {
        const text = (card.dataset.searchText || '').toLowerCase();
        const cardCat = card.dataset.categorySlug || '';
        const matchQ = !q || text.includes(q);
        const matchCat = cat === 'ALL' || cardCat === cat;
        const ok = matchQ && matchCat;
        card.hidden = !ok;
        if (ok) visible.push(card);
      });

      visible.sort((a, b) => {
        if (sort === 'min_asc') return Number(a.dataset.priceMin) - Number(b.dataset.priceMin);
        if (sort === 'max_desc') return Number(b.dataset.priceMax) - Number(a.dataset.priceMax);
        if (sort === 'spread_desc') return Number(b.dataset.spread) - Number(a.dataset.spread);
        return (a.dataset.name || '').localeCompare(b.dataset.name || '');
      });

      visible.forEach((card) => grid.appendChild(card));

      if (countEl) {
        countEl.textContent = `Menampilkan ${visible.length} dari ${totalCount} produk elektronik.`;
      }
      if (emptyBox) {
        emptyBox.hidden = visible.length > 0;
      }
      grid.hidden = visible.length === 0;
    }

    function resetAll() {
      searchInput.value = '';
      if (catSelect) catSelect.value = 'ALL';
      if (sortSelect) sortSelect.value = 'nama_asc';
      applyFilter();
    }

    form.addEventListener('submit', (e) => e.preventDefault());
    searchInput.addEventListener('input', applyFilter);
    if (catSelect) catSelect.addEventListener('change', applyFilter);
    if (sortSelect) sortSelect.addEventListener('change', applyFilter);
    if (resetBtn) resetBtn.addEventListener('click', resetAll);
    if (emptyResetBtn) emptyResetBtn.addEventListener('click', resetAll);

    applyFilter();
  }

  document.addEventListener('DOMContentLoaded', () => {
    initTheme();
    initCatalogFilter();
  });
})();
