(() => {
  'use strict';

  // ---------- Data & config ----------
  const BRANDS = (window.BRANDS || []).slice();
  const SALONS = (window.SALONS || []).slice();
  const SALON_FINDER_URL = 'https://wkruk.pl/1840/salony';
  // W.KRUK premium watch sales expert (listed on wkruk.pl premium brand pages)
  const PREMIUM_PHONE = '+48 726 150 099';
  const PREMIUM_EMAIL = 'zegarki.premium@wkruk.pl';

  const TIERS = {
    luxury:   { label: 'Luxury',  rank: 0, premium: true },
    premium:  { label: 'Premium', rank: 1, premium: true },
    standard: { label: 'Classic', rank: 2, premium: false },
    fashion:  { label: 'Fashion', rank: 3, premium: false },
  };
  const CATEGORIES = {
    watches:     { label: 'Zegarki',   icon: 'watch' },
    jewelry:     { label: 'Biżuteria', icon: 'gem' },
    accessories: { label: 'Akcesoria', icon: 'bag' },
  };
  const FILTERS = [
    { id: 'all',         label: 'Wszystkie', icon: 'grid' },
    { id: 'premium',     label: 'Premium',   icon: 'crown' },
    { id: 'favorites',   label: 'Ulubione',  icon: 'heart' },
    { id: 'watches',     label: 'Zegarki',   icon: 'watch' },
    { id: 'jewelry',     label: 'Biżuteria', icon: 'gem' },
    { id: 'accessories', label: 'Akcesoria', icon: 'bag' },
  ];
  const SORTS = [
    { id: 'alpha',    label: 'Alfabetycznie' },
    { id: 'prestige', label: 'Prestiż' },
    { id: 'founded',  label: 'Rok założenia' },
  ];

  const FAV_KEY = 'wkruk.favorites';
  const SORT_KEY = 'wkruk.sort';
  const INSTALL_KEY = 'wkruk.installDismissed';

  const store = {
    get(key, fallback) {
      try { const v = localStorage.getItem(key); return v == null ? fallback : JSON.parse(v); }
      catch { return fallback; }
    },
    set(key, value) { try { localStorage.setItem(key, JSON.stringify(value)); } catch { /* private mode */ } },
  };

  const state = {
    query: '',
    filter: 'all',
    sort: SORTS.some(s => s.id === store.get(SORT_KEY)) ? store.get(SORT_KEY) : 'alpha',
    favorites: new Set(store.get(FAV_KEY, [])),
    openBrand: null,
  };

  // ---------- Helpers ----------
  const $ = (sel) => document.querySelector(sel);
  const el = (tag, cls, html) => {
    const n = document.createElement(tag);
    if (cls) n.className = cls;
    if (html != null) n.innerHTML = html;
    return n;
  };
  const icon = (name) => `<svg aria-hidden="true"><use href="#i-${name}"/></svg>`;
  const esc = (s) => String(s).replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
  const norm = (s) => String(s).normalize('NFD').replace(/[̀-ͯ]/g, '').replace(/ł/g, 'l').replace(/Ł/g, 'L').toLowerCase().trim();
  const collator = new Intl.Collator('pl', { sensitivity: 'base' });
  const isIOS = /iPhone|iPad|iPod/.test(navigator.userAgent) || (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1);
  const haptic = (ms = 8) => { if (navigator.vibrate) navigator.vibrate(ms); };

  const plural = (n, one, few, many) => {
    if (n === 1) return one;
    const m10 = n % 10, m100 = n % 100;
    return m10 >= 2 && m10 <= 4 && !(m100 >= 12 && m100 <= 14) ? few : many;
  };

  const monogram = (name) => {
    const words = name.split(/\s+/);
    const first = words[0];
    if (first.length <= 3 && first === first.toUpperCase() && /[A-Z]/.test(first)) return first;
    if (words.length >= 2) return (words[0][0] + words[1][0]).toUpperCase();
    return first[0].toUpperCase();
  };

  // Brand page on wkruk.pl, or the watch department when a brand has none
  // (wkruk.pl search has no linkable results page).
  const shopURL = (b) => b.wkrukPage || 'https://wkruk.pl/zegarki';

  // Precompute search index
  BRANDS.forEach((b, i) => {
    b._order = i;
    b._mono = monogram(b.name);
    b._name = norm(b.name);
    b._fields = [b.country, b.tagline, TIERS[b.tier].label, ...b.categories.map(c => CATEGORIES[c].label)].map(norm);
    b._collections = b.collections.map(c => ({ raw: c, n: norm(c) }));
    b._salons = SALONS.filter(s => s.brands.includes(b.id));
    b._salonIndex = b._salons.flatMap(s => [s.city, s.place].map(raw => ({ raw: s.city, n: norm(raw) })));
  });

  // Returns null if no match, otherwise { collection?: string }
  const match = (b, q) => {
    if (!q) return {};
    if (b._name.includes(q)) return {};
    const col = b._collections.find(c => c.n.includes(q));
    if (col) return { collection: col.raw };
    const salon = b._salonIndex.find(x => x.n.includes(q));
    if (salon) return { salonCity: salon.raw };
    if (b._fields.some(f => f.includes(q))) return {};
    return null;
  };

  const inFilter = (b) => {
    switch (state.filter) {
      case 'all': return true;
      case 'premium': return TIERS[b.tier].premium;
      case 'favorites': return state.favorites.has(b.id);
      default: return b.categories.includes(state.filter);
    }
  };

  const countFor = (id) => {
    switch (id) {
      case 'all': return BRANDS.length;
      case 'premium': return BRANDS.filter(b => TIERS[b.tier].premium).length;
      case 'favorites': return BRANDS.filter(b => state.favorites.has(b.id)).length;
      default: return BRANDS.filter(b => b.categories.includes(id)).length;
    }
  };

  const sorters = {
    alpha: (a, b) => collator.compare(a.name, b.name),
    // Within a tier, keep the curated order from brands.js (most prestigious first).
    prestige: (a, b) => (TIERS[a.tier].rank - TIERS[b.tier].rank) || (a._order - b._order),
    founded: (a, b) => a.founded - b.founded,
  };

  // ---------- Building blocks ----------
  const monogramHTML = (b, extra = '') => {
    const cls = ['monogram', extra, TIERS[b.tier].premium ? 'accent' : '', b._mono.length > 2 ? 'long' : ''].filter(Boolean).join(' ');
    return `<div class="${cls}"><span>${esc(b._mono)}</span></div>`;
  };

  const badgeHTML = (tier) =>
    `<span class="badge ${tier}">${tier === 'luxury' ? icon('crown-fill') : ''}${TIERS[tier].label}</span>`;

  const favIcon = (on) => icon(on ? 'heart-fill' : 'heart');

  // ---------- Cards ----------
  const grid = $('#grid');
  const cards = new Map();

  BRANDS.forEach(b => {
    const card = el('article', `card ${b.tier}`);
    card.tabIndex = 0;
    card.setAttribute('role', 'button');
    card.setAttribute('aria-label', `${b.name}, ${TIERS[b.tier].label}, ${b.country}`);
    card.innerHTML = `
      <div class="card-top">
        ${monogramHTML(b)}
        <button class="fav-btn" type="button" aria-label="Dodaj do ulubionych">${favIcon(false)}</button>
      </div>
      <div class="card-body">
        <h2 class="card-name">${esc(b.name)}</h2>
        <div class="card-meta"></div>
      </div>
      <div class="card-foot">
        ${badgeHTML(b.tier)}
        <span class="card-cats">${b._salons.length ? `<span class="card-salons" title="Salony W.KRUK">${icon('pin')}${b._salons.length}</span>` : ''}${b.categories.map(c => icon(CATEGORIES[c].icon)).join('')}</span>
      </div>`;
    const favBtn = card.querySelector('.fav-btn');
    favBtn.addEventListener('click', (e) => { e.stopPropagation(); toggleFavorite(b); });
    card.addEventListener('click', () => openSheet(b));
    card.addEventListener('keydown', (e) => { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); openSheet(b); } });
    cards.set(b.id, { card, favBtn, meta: card.querySelector('.card-meta') });
    syncFavButton(b);
  });

  function syncFavButton(b) {
    const c = cards.get(b.id);
    const on = state.favorites.has(b.id);
    c.favBtn.classList.toggle('on', on);
    c.favBtn.innerHTML = favIcon(on);
    c.favBtn.setAttribute('aria-label', on ? 'Usuń z ulubionych' : 'Dodaj do ulubionych');
    c.favBtn.setAttribute('aria-pressed', String(on));
  }

  // ---------- Chips ----------
  // Category chips appear only when some brand is in that category.
  const shownFilters = FILTERS.filter(f => !(f.id in CATEGORIES) || countFor(f.id) > 0);
  const chipsEl = $('#chips');
  const chipEls = new Map();
  shownFilters.forEach(f => {
    const chip = el('button', 'chip');
    chip.type = 'button';
    chip.setAttribute('role', 'tab');
    chip.dataset.id = f.id;
    chip.addEventListener('click', () => {
      if (state.filter === f.id) return;
      state.filter = f.id;
      haptic();
      render({ animate: true });
      chip.scrollIntoView({ behavior: 'smooth', inline: 'nearest', block: 'nearest' });
    });
    chipsEl.appendChild(chip);
    chipEls.set(f.id, chip);
  });

  function renderChips() {
    shownFilters.forEach(f => {
      const chip = chipEls.get(f.id);
      const sel = state.filter === f.id;
      const ic = sel && (f.icon === 'crown' || f.icon === 'heart') ? `${f.icon}-fill` : f.icon;
      chip.innerHTML = `${icon(ic)}<span>${f.label}</span><span class="count">${countFor(f.id)}</span>`;
      chip.setAttribute('aria-selected', String(sel));
    });
  }

  // ---------- Sort menu ----------
  const sortBtn = $('#sort-btn');
  const sortMenu = $('#sort-menu');
  const sortLabel = $('#sort-label');
  SORTS.forEach(s => {
    const opt = el('button', 'sort-option', `<span>${s.label}</span>${icon('check')}`);
    opt.type = 'button';
    opt.setAttribute('role', 'menuitemradio');
    opt.dataset.id = s.id;
    opt.addEventListener('click', () => {
      state.sort = s.id;
      store.set(SORT_KEY, s.id);
      closeSort();
      haptic();
      render({ animate: true });
    });
    sortMenu.appendChild(opt);
  });
  const openSort = () => { sortMenu.classList.add('open'); sortBtn.setAttribute('aria-expanded', 'true'); };
  const closeSort = () => { sortMenu.classList.remove('open'); sortBtn.setAttribute('aria-expanded', 'false'); };
  sortBtn.addEventListener('click', (e) => { e.stopPropagation(); sortMenu.classList.contains('open') ? closeSort() : openSort(); });
  document.addEventListener('click', (e) => { if (!sortMenu.contains(e.target)) closeSort(); });

  function renderSort() {
    sortLabel.textContent = SORTS.find(s => s.id === state.sort).label;
    sortMenu.querySelectorAll('.sort-option').forEach(o => o.setAttribute('aria-checked', String(o.dataset.id === state.sort)));
  }

  // ---------- Main render ----------
  const countEl = $('#results-count');
  const emptyEl = $('#empty');

  function render({ animate = false } = {}) {
    const q = norm(state.query);
    const results = [];
    BRANDS.forEach(b => {
      if (!inFilter(b)) return;
      const m = match(b, q);
      if (m) results.push({ b, m });
    });
    results.sort((x, y) => sorters[state.sort](x.b, y.b));

    results.forEach(({ b, m }, i) => {
      const c = cards.get(b.id);
      c.meta.innerHTML = m.collection
        ? `Kolekcja: <span class="hl">${esc(m.collection)}</span>`
        : m.salonCity
        ? `Salon: <span class="hl">${esc(m.salonCity)}</span>`
        : `${esc(b.country)} · ${b.founded}`;
      c.card.style.setProperty('--i', Math.min(i, 12));
    });

    grid.classList.toggle('stagger', animate);
    grid.replaceChildren(...results.map(r => cards.get(r.b.id).card));
    if (animate) {
      clearTimeout(render._t);
      render._t = setTimeout(() => grid.classList.remove('stagger'), 900);
    }

    countEl.textContent = `${results.length} ${plural(results.length, 'marka', 'marki', 'marek')}`;

    const empty = results.length === 0;
    emptyEl.hidden = !empty;
    if (empty) {
      const favEmpty = state.filter === 'favorites' && !q;
      emptyEl.querySelector('.empty-icon').innerHTML = icon(favEmpty ? 'heart' : 'search');
      $('#empty-title').textContent = favEmpty ? 'Brak ulubionych marek' : 'Nie znaleziono marek';
      $('#empty-text').textContent = favEmpty
        ? 'Stuknij serce na karcie marki, aby dodać ją do ulubionych.'
        : `Brak wyników dla „${state.query.trim()}”. Spróbuj innej frazy lub zmień filtr.`;
    }

    renderChips();
    renderSort();
  }

  // ---------- Search ----------
  const searchInput = $('#search');
  const searchWrap = searchInput.closest('.search');
  searchInput.addEventListener('input', () => {
    state.query = searchInput.value;
    searchWrap.classList.toggle('has-text', !!state.query);
    render();
  });
  searchInput.addEventListener('keydown', (e) => { if (e.key === 'Enter') searchInput.blur(); });
  $('#search-clear').addEventListener('click', () => {
    searchInput.value = '';
    state.query = '';
    searchWrap.classList.remove('has-text');
    render({ animate: true });
    searchInput.focus();
  });
  // When the search field gets focus, bring the toolbar to the top so results are visible.
  searchInput.addEventListener('focus', () => {
    const tb = $('#toolbar');
    const top = tb.getBoundingClientRect().top;
    if (top > safeTop() + 1) {
      window.scrollBy({ top: top - safeTop(), behavior: 'smooth' });
    }
  });

  // ---------- Favorites ----------
  const toastEl = $('#toast');
  function toast(msg) {
    toastEl.textContent = msg;
    toastEl.classList.add('show');
    clearTimeout(toast._t);
    toast._t = setTimeout(() => toastEl.classList.remove('show'), 1600);
  }

  function toggleFavorite(b) {
    const on = !state.favorites.has(b.id);
    on ? state.favorites.add(b.id) : state.favorites.delete(b.id);
    store.set(FAV_KEY, [...state.favorites]);
    syncFavButton(b);
    const c = cards.get(b.id);
    c.favBtn.classList.remove('pop'); void c.favBtn.offsetWidth; c.favBtn.classList.add('pop');
    haptic(on ? 12 : 6);
    if (state.openBrand === b) syncSheetFav();
    else toast(on ? `${b.name} — dodano do ulubionych` : `${b.name} — usunięto z ulubionych`);
    if (state.filter === 'favorites') render(); else renderChips();
  }

  // ---------- Sticky toolbar ----------
  const toolbar = $('#toolbar');
  const satProbe = el('div');
  satProbe.style.cssText = 'position:fixed;top:0;height:env(safe-area-inset-top,0px);visibility:hidden;pointer-events:none';
  document.body.appendChild(satProbe);
  const safeTop = () => satProbe.offsetHeight;
  let ticking = false;
  const onScroll = () => {
    if (ticking) return;
    ticking = true;
    requestAnimationFrame(() => {
      toolbar.classList.toggle('stuck', toolbar.getBoundingClientRect().top <= safeTop() + 0.5);
      ticking = false;
    });
  };
  window.addEventListener('scroll', onScroll, { passive: true });
  window.addEventListener('resize', onScroll);

  // ---------- Detail sheet ----------
  const sheet = $('#sheet');
  const backdrop = $('#backdrop');
  const sheetScroll = $('#sheet-scroll');
  const dFav = $('#d-fav');

  function fillSheet(b) {
    $('#d-mono').outerHTML = monogramHTML(b, 'monogram-xl').replace('<div class="', '<div id="d-mono" class="');
    $('#d-tier').innerHTML = badgeHTML(b.tier);
    $('#d-name').textContent = b.name;
    $('#d-tagline').textContent = b.tagline;
    $('#d-country').textContent = b.country;
    $('#d-founded').textContent = b.founded;
    $('#d-cats').textContent = b.categories.map(c => CATEGORIES[c].label).join(', ');
    $('#d-cat-ic').innerHTML = `<use href="#i-${CATEGORIES[b.categories[0]].icon}"/>`;
    $('#d-desc').textContent = b.description;
    $('#d-collections').innerHTML = b.collections.map(c => `<span class="tag">${esc(c)}</span>`).join('');
    renderSalons(b);
    $('#d-shop').href = shopURL(b);
    syncSheetFav();
  }

  const mapsURL = (s) => {
    const q = encodeURIComponent(`W.KRUK ${s.place}, ${s.address}, ${s.postal} ${s.city}`);
    return isIOS ? `https://maps.apple.com/?q=${q}` : `https://www.google.com/maps/search/?api=1&query=${q}`;
  };

  function renderSalons(b) {
    const list = $('#d-salons');
    const count = $('#d-salons-count');
    const salons = b._salons;
    count.textContent = salons.length ? String(salons.length) : '';
    if (!salons.length) {
      list.innerHTML = `
        <div class="salon-empty">
          <p>W.KRUK sprzedaje markę <b>${esc(b.name)}</b> w&nbsp;salonach i&nbsp;na wkruk.pl — nie tylko online, ale też nie w&nbsp;każdym salonie. Listy salonów z&nbsp;tą marką W.KRUK nie publikuje, a&nbsp;dostępność konkretnego modelu widać na żywo w&nbsp;sklepie:</p>
          <ol class="salon-steps">
            <li>Otwórz wybrany zegarek na wkruk.pl.</li>
            <li>Sprawdź dostępność w&nbsp;salonie — wybierz miasto i&nbsp;salon.</li>
            <li>Zarezerwuj zegarek albo zamów go z&nbsp;bezpłatnym odbiorem w&nbsp;wybranym salonie (do 12&nbsp;dni roboczych).</li>
          </ol>${TIERS[b.tier].premium ? `
          <p class="salon-expert">Przy markach premium pomoże też ekspert W.KRUK: <a href="tel:${PREMIUM_PHONE.replace(/\s/g, '')}">${PREMIUM_PHONE}</a>, <a href="mailto:${PREMIUM_EMAIL}">${PREMIUM_EMAIL}</a></p>` : ''}
          <div class="salon-empty-actions">
            <a class="salon-live" href="${shopURL(b)}" target="_blank" rel="noopener">${icon('globe')}<span>Sprawdź dostępność na wkruk.pl</span>${icon('arrow')}</a>
            <a class="salon-finder" href="${SALON_FINDER_URL}" target="_blank" rel="noopener">${icon('pin')}<span>Znajdź salon W.KRUK</span>${icon('arrow')}</a>
          </div>
        </div>`;
      return;
    }
    const byCity = new Map();
    salons.forEach(s => {
      if (!byCity.has(s.city)) byCity.set(s.city, []);
      byCity.get(s.city).push(s);
    });
    const cities = [...byCity.keys()].sort((a, z) => (byCity.get(z).length - byCity.get(a).length) || collator.compare(a, z));
    list.innerHTML = cities.map(city => `
      <div class="salon-city">
        <h4>${esc(city)}<span>${byCity.get(city).length}</span></h4>
        ${byCity.get(city).map(s => `
          <a class="salon" href="${mapsURL(s)}" target="_blank" rel="noopener" aria-label="${esc(`${s.name}, ${s.place}, ${s.address}, ${s.postal} ${s.city} — pokaż na mapie`)}">
            <span class="salon-pin">${icon('pin')}</span>
            <span class="salon-body">
              <b>${esc(s.name)}</b>
              <span class="salon-place">${esc(s.place)}</span>
              <span class="salon-address">${esc(s.address)}, <span class="nowrap">${esc(s.postal)} ${esc(s.city)}</span></span>${s.note ? `<span class="salon-extra">${esc(s.note)}</span>` : ''}
            </span>
            <span class="salon-map">Mapa ${icon('arrow')}</span>
          </a>`).join('')}
      </div>`).join('') + `
      <p class="salon-note">Dostępność modeli może się różnić — przed wizytą warto zadzwonić do salonu.</p>`;
  }

  function syncSheetFav() {
    const b = state.openBrand;
    if (!b) return;
    const on = state.favorites.has(b.id);
    dFav.classList.toggle('on', on);
    dFav.innerHTML = `${favIcon(on)}<span>${on ? 'W ulubionych' : 'Ulubione'}</span>`;
    dFav.setAttribute('aria-pressed', String(on));
  }

  let lastFocus = null;
  function openSheet(b) {
    state.openBrand = b;
    toastEl.classList.remove('show');
    fillSheet(b);
    sheetScroll.scrollTop = 0;
    lastFocus = document.activeElement;
    searchInput.blur();
    sheet.style.transform = '';
    sheet.classList.add('open');
    backdrop.classList.add('open');
    sheet.setAttribute('aria-hidden', 'false');
    document.body.classList.add('locked');
    haptic();
    setTimeout(() => $('#sheet-close').focus({ preventScroll: true }), 350);
  }

  function closeSheet() {
    if (!state.openBrand) return;
    state.openBrand = null;
    sheet.style.transform = '';
    sheet.classList.remove('open', 'dragging');
    backdrop.classList.remove('open');
    backdrop.style.opacity = '';
    sheet.setAttribute('aria-hidden', 'true');
    document.body.classList.remove('locked');
    if (lastFocus && lastFocus.focus) lastFocus.focus({ preventScroll: true });
  }

  $('#sheet-close').addEventListener('click', closeSheet);
  backdrop.addEventListener('click', closeSheet);
  backdrop.addEventListener('touchmove', (e) => e.preventDefault(), { passive: false });
  document.addEventListener('keydown', (e) => {
    if (e.key === 'Escape') { closeSheet(); closeSort(); }
    // Ctrl+F / Cmd+F jumps to the search field (desktop app).
    if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === 'f' && !state.openBrand) {
      e.preventDefault();
      searchInput.focus();
      searchInput.select();
    }
  });
  dFav.addEventListener('click', () => state.openBrand && toggleFavorite(state.openBrand));

  $('#d-share').addEventListener('click', async () => {
    const b = state.openBrand;
    if (!b) return;
    const data = { title: `${b.name} — W.KRUK`, text: `${b.name} w W.KRUK: ${b.tagline}`, url: shopURL(b) };
    if (navigator.share) {
      try { await navigator.share(data); } catch { /* cancelled */ }
    } else if (navigator.clipboard) {
      try { await navigator.clipboard.writeText(data.url); toast('Skopiowano link'); } catch { /* ignore */ }
    }
  });

  // Swipe down to dismiss
  (() => {
    let startY = 0, lastY = 0, lastT = 0, velocity = 0, dragging = false, eligible = false;
    const height = () => sheet.getBoundingClientRect().height;

    sheet.addEventListener('touchstart', (e) => {
      if (!state.openBrand || e.touches.length !== 1) return;
      const onGrab = e.target.closest('#sheet-grab');
      eligible = onGrab || sheetScroll.scrollTop <= 0;
      startY = lastY = e.touches[0].clientY;
      lastT = performance.now();
      velocity = 0;
      dragging = false;
    }, { passive: true });

    sheet.addEventListener('touchmove', (e) => {
      if (!eligible) return;
      const y = e.touches[0].clientY;
      const dy = y - startY;
      if (!dragging) {
        if (dy > 0 && sheetScroll.scrollTop <= 0) {
          dragging = true;
          sheet.classList.add('dragging');
        } else if (dy < -2) {
          eligible = false;
          return;
        } else {
          return;
        }
      }
      e.preventDefault();
      const now = performance.now();
      velocity = (y - lastY) / Math.max(1, now - lastT);
      lastY = y; lastT = now;
      const offset = Math.max(0, dy);
      sheet.style.transform = `translateY(${offset}px)`;
      backdrop.style.opacity = String(Math.max(0, 1 - offset / height()));
    }, { passive: false });

    const end = () => {
      if (!dragging) { eligible = false; return; }
      dragging = false;
      eligible = false;
      sheet.classList.remove('dragging');
      const offset = lastY - startY;
      if (offset > height() * 0.25 || velocity > 0.6) {
        closeSheet();
      } else {
        sheet.style.transform = '';
        backdrop.style.opacity = '';
      }
    };
    sheet.addEventListener('touchend', end);
    sheet.addEventListener('touchcancel', end);
  })();

  // ---------- Stats ----------
  function animateNumber(node, to) {
    const start = performance.now(), dur = 900;
    const step = (t) => {
      const p = Math.min(1, (t - start) / dur);
      const eased = 1 - Math.pow(1 - p, 3);
      node.textContent = Math.round(to * eased);
      if (p < 1) requestAnimationFrame(step);
    };
    requestAnimationFrame(step);
  }
  const stats = [
    ['#stat-brands', BRANDS.length, ['marka', 'marki', 'marek']],
    ['#stat-premium', BRANDS.filter(b => TIERS[b.tier].premium).length, ['premium', 'premium', 'premium']],
  ];
  stats.forEach(([sel, n, forms]) => {
    const node = $(sel);
    node.nextElementSibling.textContent = plural(n, ...forms);
    animateNumber(node, n);
  });

  // ---------- Install hint ----------
  const isStandalone = navigator.standalone === true || window.matchMedia('(display-mode: standalone)').matches;
  if (isIOS && !isStandalone && !store.get(INSTALL_KEY, false)) {
    $('#install').hidden = false;
    document.body.classList.add('has-install');
  }
  $('#install-close').addEventListener('click', () => {
    $('#install').hidden = true;
    document.body.classList.remove('has-install');
    store.set(INSTALL_KEY, true);
  });

  // ---------- Offline ----------
  if ('serviceWorker' in navigator && location.protocol !== 'file:') {
    window.addEventListener('load', () => navigator.serviceWorker.register('sw.js').catch(() => {}));
  }

  render({ animate: true });
  onScroll();
})();
