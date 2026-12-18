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
    view: 'brands',      // 'brands' | 'salons'
    sheetOpen: false,
    stack: [],           // sheet navigation: { type: 'brand', b } | { type: 'salon', s } | { type: 'city', city }
    openBrand: null,     // brand shown in the sheet right now, if any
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

  // ---------- Salons index ----------
  const BRAND_BY_ID = new Map(BRANDS.map(b => [b.id, b]));
  SALONS.forEach(s => {
    s._brands = s.brands.map(id => BRAND_BY_ID.get(id)).filter(Boolean).sort(sorters.prestige);
    s._fields = [s.name, s.place, s.city].map(norm);
    s._address = [s.address, s.postal].map(norm);
  });
  const SALON_BY_ID = new Map(SALONS.map(s => [s.id, s]));
  const CITIES = new Map();
  SALONS.forEach(s => {
    if (!CITIES.has(s.city)) CITIES.set(s.city, []);
    CITIES.get(s.city).push(s);
  });
  const cityBrands = (city) => {
    const ids = new Set(CITIES.get(city).flatMap(s => s.brands));
    return BRANDS.filter(b => ids.has(b.id)).sort(sorters.prestige);
  };
  // Brands W.KRUK sells without a published salon list (shown as a hint in salon views).
  const UNLISTED = BRANDS.filter(b => !b._salons.length).sort(sorters.prestige);

  // Returns null if no match, otherwise { brands?: Set of matched brand ids }.
  // Street addresses are searched only when nothing else matches
  // (so "Kraków" doesn't also list salons on Krakowskie Przedmieście).
  const matchSalon = (s, q, withAddress = false) => {
    if (!q) return {};
    if (s._fields.some(f => f.includes(q))) return {};
    const hits = s._brands.filter(b => b._name.includes(q));
    if (hits.length) return { brands: new Set(hits.map(b => b.id)) };
    return withAddress && s._address.some(f => f.includes(q)) ? {} : null;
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
    card.addEventListener('click', () => openSheet({ type: 'brand', b }));
    card.addEventListener('keydown', (e) => { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); openSheet({ type: 'brand', b }); } });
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

  function render(opts = {}) {
    if (state.view === 'salons') renderSalonList();
    else renderBrands(opts);
  }

  function renderBrands({ animate = false } = {}) {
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

  // ---------- Salons view ----------
  const salonListEl = $('#salon-list');

  const salonRowHTML = (s, matched) => {
    const names = s._brands.map(b => matched && matched.has(b.id) ? `<span class="hl">${esc(b.name)}</span>` : esc(b.name)).join(' · ');
    const n = s._brands.length;
    return `
      <button class="salon salon-pick" type="button" data-salon="${esc(s.id)}" aria-label="${esc(`${s.name}, ${s.place}, ${s.address}, ${s.postal} ${s.city}. ${n} ${plural(n, 'marka', 'marki', 'marek')}`)}">
        <span class="salon-pin">${icon('pin')}</span>
        <span class="salon-body">
          <b>${esc(s.name)}</b>
          <span class="salon-place">${esc(s.place)}</span>
          <span class="salon-address">${esc(s.address)}, <span class="nowrap">${esc(s.postal)} ${esc(s.city)}</span></span>${s.note ? `<span class="salon-extra">${esc(s.note)}</span>` : ''}
          <span class="salon-brands">${names}</span>
        </span>
        <span class="salon-go">${n}${icon('chevron')}</span>
      </button>`;
  };

  function renderSalonList() {
    const q = norm(state.query);
    let found = SALONS.map(s => ({ s, m: matchSalon(s, q) })).filter(r => r.m);
    if (!found.length) found = SALONS.map(s => ({ s, m: matchSalon(s, q, true) })).filter(r => r.m);
    const total = found.length;
    const byCity = new Map();
    found.forEach(r => {
      if (!byCity.has(r.s.city)) byCity.set(r.s.city, []);
      byCity.get(r.s.city).push(r);
    });
    const cities = [...byCity.keys()].sort((a, z) => (CITIES.get(z).length - CITIES.get(a).length) || collator.compare(a, z));
    salonListEl.innerHTML = cities.map(city => {
      const all = CITIES.get(city);
      const nb = cityBrands(city).length;
      return `
      <section class="city-group">
        <div class="city-head">
          <h3>${esc(city)}<span>${all.length}</span></h3>
          ${all.length > 1 ? `<button class="city-brands" type="button" data-city="${esc(city)}">${nb} ${plural(nb, 'marka', 'marki', 'marek')} w mieście${icon('chevron')}</button>` : ''}
        </div>
        <div class="city-rows">${byCity.get(city).map(({ s, m }) => salonRowHTML(s, m.brands)).join('')}</div>
      </section>`;
    }).join('');

    countEl.textContent = `${total} ${plural(total, 'salon', 'salony', 'salonów')}` +
      (cities.length > 1 ? ` · ${cities.length} ${plural(cities.length, 'miasto', 'miasta', 'miast')}` : '');
    emptyEl.hidden = total > 0;
    if (!total) {
      emptyEl.querySelector('.empty-icon').innerHTML = icon('search');
      $('#empty-title').textContent = 'Nie znaleziono salonów';
      $('#empty-text').textContent = `Brak wyników dla „${state.query.trim()}”. Wpisz miasto, galerię albo markę.`;
    }
  }

  salonListEl.addEventListener('click', (e) => {
    const city = e.target.closest('[data-city]');
    if (city) return openSheet({ type: 'city', city: city.dataset.city });
    const salon = e.target.closest('[data-salon]');
    if (salon) openSheet({ type: 'salon', s: SALON_BY_ID.get(salon.dataset.salon) });
  });

  // ---------- View switch (Marki / Salony) ----------
  const segmentBtns = [...document.querySelectorAll('#segment [data-view]')];
  const PLACEHOLDERS = { brands: 'Szukaj marki, kolekcji, miasta…', salons: 'Szukaj miasta, galerii lub marki…' };
  function setView(view) {
    if (state.view === view) return;
    state.view = view;
    haptic();
    segmentBtns.forEach(b => b.setAttribute('aria-selected', String(b.dataset.view === view)));
    $('#search').placeholder = PLACEHOLDERS[view];
    $('#search').setAttribute('aria-label', view === 'brands' ? 'Szukaj marki' : 'Szukaj salonu');
    $('#chips').hidden = view !== 'brands';
    $('#sort').hidden = view !== 'brands';
    grid.hidden = view !== 'brands';
    salonListEl.hidden = view !== 'salons';
    render({ animate: true });
    // If the list was scrolled, start the new one from the top (toolbar stays pinned).
    const tb = $('#toolbar');
    if (tb.classList.contains('stuck')) {
      const resultsTop = $('.results').getBoundingClientRect().top + window.scrollY;
      window.scrollTo({ top: resultsTop - tb.offsetHeight - safeTop() });
    }
  }
  segmentBtns.forEach(b => b.addEventListener('click', () => setView(b.dataset.view)));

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
    renderSalons(b);
    renderModels(b);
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
      // Watch brands: checked on wkruk.pl watch pages. Jewelry: W.KRUK publishes no salon lists either.
      const watch = b.categories.includes('watches') && !b.categories.includes('jewelry');
      const item = watch ? 'zegarek' : 'produkt';
      list.innerHTML = `
        <div class="salon-empty">
          <p>${watch
            ? `W.KRUK sprzedaje markę <b>${esc(b.name)}</b> w&nbsp;salonach i&nbsp;na wkruk.pl — nie tylko online, ale też nie w&nbsp;każdym salonie. Listy salonów z&nbsp;tą marką W.KRUK nie publikuje, a&nbsp;dostępność konkretnego modelu widać na żywo w&nbsp;sklepie:`
            : `Markę <b>${esc(b.name)}</b> znajdziesz na wkruk.pl i&nbsp;w&nbsp;salonach W.KRUK, ale listy salonów z&nbsp;tą marką W.KRUK nie publikuje. Dostępność konkretnego produktu widać w&nbsp;sklepie:`}</p>
          <ol class="salon-steps">
            <li>Otwórz wybrany ${item} na wkruk.pl.</li>
            <li>Sprawdź dostępność w&nbsp;salonie — wybierz miasto i&nbsp;salon.</li>
            <li>Zarezerwuj ${item} albo zamów go z&nbsp;bezpłatnym odbiorem w&nbsp;wybranym salonie${watch ? ' (do 12&nbsp;dni roboczych)' : ''}.</li>
          </ol>${watch && TIERS[b.tier].premium ? `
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

  // ---------- Models on wkruk.pl ----------
  // Loaded on first use (models.js is large): links to each model's page on wkruk.pl,
  // where W.KRUK's own "Sprawdź dostępność w salonie" button shows salon stock.
  const MODELS_PAGE = 20;
  let modelsLoad = null;
  const loadModels = () => modelsLoad || (modelsLoad = new Promise((resolve, reject) => {
    if (window.MODELS) return resolve(window.MODELS);
    const sc = document.createElement('script');
    sc.src = 'models.js';
    sc.onload = () => resolve(window.MODELS || {});
    sc.onerror = () => { modelsLoad = null; reject(new Error('models.js')); };
    document.head.appendChild(sc);
  }));
  // Windows app (Electron): model links carry a mark, so the app opens the page in its own
  // window and presses W.KRUK's "Sprawdź dostępność w salonie" button (see windows/main.js).
  const IN_DESKTOP_APP = /\bElectron\//.test(navigator.userAgent);
  const MODEL_MARK = IN_DESKTOP_APP ? '#wkm-dostepnosc' : '';
  if (IN_DESKTOP_APP) {
    const hint = document.querySelector('.models-hint');
    if (hint) hint.firstChild.textContent = 'Kliknij model — aplikacja otworzy jego stronę W.KRUK i od razu naciśnie „Sprawdź dostępność w salonie”. ';
  }
  const priceFmt = new Intl.NumberFormat('pl-PL', { maximumFractionDigits: 2 });
  const models = { brand: null, list: [], shown: MODELS_PAGE, open: false };
  const modelsSec = $('#d-models-sec');
  const modelsQ = $('#d-models-q');
  const modelsMore = $('#d-models-more');
  const modelsToggle = $('#d-models-toggle');
  const modelsBody = $('#d-models-body');

  function setModelsOpen(open) {
    models.open = open;
    modelsBody.hidden = !open;
    modelsToggle.setAttribute('aria-expanded', String(open));
    $('#d-models-box').classList.toggle('open', open);
    const n = models.list.length;
    $('#d-models-sub').textContent = open
      ? 'Ukryj listę'
      : `${n} ${plural(n, 'model', 'modele', 'modeli')} · rozwiń, aby wyszukać`;
    if (open) drawModels();
    else { $('#d-models').innerHTML = ''; modelsMore.hidden = true; }
  }

  function renderModels(b) {
    models.brand = b;
    models.list = [];
    models.shown = MODELS_PAGE;
    modelsQ.value = '';
    modelsSec.hidden = true;
    setModelsOpen(false);
    loadModels().then((all) => {
      if (models.brand !== b) return;
      const entry = all[b.id];
      if (!entry || !entry.m.length) return;
      models.list = entry.m.map(([name, path, price]) => ({
        name, price, url: 'https://wkruk.pl/' + entry.p + path, _n: norm(name),
      }));
      $('#d-models-ic').innerHTML = `<use href="#i-${b.categories.includes('watches') ? 'watch' : 'gem'}"/>`;
      setModelsOpen(false);
      modelsSec.hidden = false;
    }).catch(() => {});
  }

  function drawModels() {
    const q = norm(modelsQ.value);
    const words = q.split(/\s+/).filter(Boolean);
    const hits = words.length ? models.list.filter(m => words.every(w => m._n.includes(w))) : models.list;
    $('#d-models-count').textContent = words.length
      ? `Znaleziono: ${hits.length} z ${models.list.length}.`
      : '';
    const show = hits.slice(0, models.shown);
    $('#d-models').innerHTML = show.length ? show.map(m => `
      <a class="model" href="${esc(m.url + MODEL_MARK)}" target="_blank" rel="noopener" aria-label="${esc(`${models.brand.name} ${m.name}${m.price ? `, ${priceFmt.format(m.price)} zł` : ''} — sprawdź dostępność na wkruk.pl`)}">
        <span class="model-name">${esc(m.name)}</span>
        ${m.price ? `<span class="model-price">${priceFmt.format(m.price)}&nbsp;zł</span>` : ''}
        <span class="model-go">${icon('arrow')}</span>
      </a>`).join('') : `<p class="models-none">Brak modeli pasujących do „${esc(modelsQ.value.trim())}”.</p>`;
    const rest = hits.length - show.length;
    modelsMore.hidden = rest <= 0;
    if (rest > 0) modelsMore.textContent = `Pokaż więcej (${rest})`;
  }

  modelsToggle.addEventListener('click', () => {
    haptic();
    setModelsOpen(!models.open);
    if (models.open && !isIOS) modelsQ.focus({ preventScroll: true });
  });
  modelsQ.addEventListener('input', () => { models.shown = MODELS_PAGE; drawModels(); });
  modelsQ.addEventListener('keydown', (e) => { if (e.key === 'Enter') modelsQ.blur(); });
  modelsMore.addEventListener('click', () => { models.shown += 40; drawModels(); });

  // Salon or city sheet: which brands are available there.
  const sheetPlace = $('#sheet-place');
  const sheetBrand = $('#sheet-brand');
  const backBtn = $('#sheet-back');

  const brandRowHTML = (b, sub) => `
    <button class="brand-row" type="button" data-brand="${esc(b.id)}">
      ${monogramHTML(b, 'monogram-sm')}
      <span class="brand-row-body"><b>${esc(b.name)}</b><span>${sub ? esc(sub) : `${TIERS[b.tier].label} · ${esc(b.country)}`}</span></span>
      ${icon('chevron')}
    </button>`;

  const unlistedNote = () => {
    const names = UNLISTED.slice(0, 3).map(b => b.name).join(', ');
    return `<p class="p-note">Lista obejmuje marki, dla których W.KRUK lub producent publikuje salony. Inne marki z&nbsp;oferty (np. ${esc(names)}) też mogą tu być — dostępność konkretnego modelu sprawdzisz na <a href="${SALON_FINDER_URL}" target="_blank" rel="noopener">wkruk.pl</a>.</p>`;
  };

  function fillPlace(entry) {
    if (entry.type === 'salon') {
      const s = entry.s;
      const n = s._brands.length;
      sheetPlace.innerHTML = `
        <div class="p-hero"><div class="d-glow"></div><div class="p-icon">${icon('pin')}</div></div>
        <div class="d-head">
          <span class="p-eyebrow">Salon W.KRUK · ${esc(s.city)}</span>
          <h2 class="d-name" id="p-name">${esc(s.place)}</h2>
          <p class="d-tagline">${esc(s.name)}</p>
          <p class="p-address">${esc(s.address)}, <span class="nowrap">${esc(s.postal)} ${esc(s.city)}</span></p>${s.note ? `
          <p class="p-address salon-extra">${esc(s.note)}</p>` : ''}
        </div>
        <a class="btn-outline p-map" href="${mapsURL(s)}" target="_blank" rel="noopener">${icon('pin')}<span>Pokaż na mapie</span></a>
        <div class="section">
          <h3 class="section-title"><span>Marki w salonie</span><span class="section-count">${n}</span></h3>
          <div class="brand-rows">${s._brands.map(b => brandRowHTML(b)).join('')}</div>
        </div>
        ${unlistedNote()}`;
    } else {
      const city = entry.city;
      const salons = CITIES.get(city);
      const brands = cityBrands(city);
      sheetPlace.innerHTML = `
        <div class="p-hero"><div class="d-glow"></div><div class="p-icon">${icon('store')}</div></div>
        <div class="d-head">
          <span class="p-eyebrow">Miasto</span>
          <h2 class="d-name" id="p-name">${esc(city)}</h2>
          <p class="d-tagline">${salons.length} ${plural(salons.length, 'salon', 'salony', 'salonów')} W.KRUK</p>
        </div>
        <div class="section">
          <h3 class="section-title"><span>Marki w mieście</span><span class="section-count">${brands.length}</span></h3>
          <div class="brand-rows">${brands.map(b => brandRowHTML(b, salons.filter(s => s.brands.includes(b.id)).map(s => s.place).join(' · '))).join('')}</div>
        </div>
        <div class="section">
          <h3 class="section-title"><span>Salony</span><span class="section-count">${salons.length}</span></h3>
          <div class="city-rows">${salons.map(s => salonRowHTML(s)).join('')}</div>
        </div>
        ${unlistedNote()}`;
    }
  }

  sheetPlace.addEventListener('click', (e) => {
    const brand = e.target.closest('[data-brand]');
    if (brand) return pushSheet({ type: 'brand', b: BRAND_BY_ID.get(brand.dataset.brand) });
    const salon = e.target.closest('[data-salon]');
    if (salon) pushSheet({ type: 'salon', s: SALON_BY_ID.get(salon.dataset.salon) });
  });

  function showEntry(entry, scrollTop = 0) {
    const isBrand = entry.type === 'brand';
    state.openBrand = isBrand ? entry.b : null;
    sheetBrand.hidden = !isBrand;
    sheetPlace.hidden = isBrand;
    if (isBrand) fillSheet(entry.b); else fillPlace(entry);
    sheet.setAttribute('aria-labelledby', isBrand ? 'd-name' : 'p-name');
    backBtn.hidden = state.stack.length < 2;
    sheetScroll.scrollTop = scrollTop;
  }

  function pushSheet(entry) {
    state.stack[state.stack.length - 1].scroll = sheetScroll.scrollTop;
    state.stack.push(entry);
    showEntry(entry);
    haptic();
  }

  backBtn.addEventListener('click', () => {
    if (state.stack.length < 2) return;
    state.stack.pop();
    const top = state.stack[state.stack.length - 1];
    showEntry(top, top.scroll || 0);
    haptic();
  });

  function syncSheetFav() {
    const b = state.openBrand;
    if (!b) return;
    const on = state.favorites.has(b.id);
    dFav.classList.toggle('on', on);
    dFav.innerHTML = `${favIcon(on)}<span>${on ? 'W ulubionych' : 'Ulubione'}</span>`;
    dFav.setAttribute('aria-pressed', String(on));
  }

  let lastFocus = null;
  function openSheet(entry) {
    state.sheetOpen = true;
    state.stack = [entry];
    toastEl.classList.remove('show');
    showEntry(entry);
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
    if (!state.sheetOpen) return;
    state.sheetOpen = false;
    state.openBrand = null;
    state.stack = [];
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
    if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === 'f' && !state.sheetOpen) {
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
      if (!state.sheetOpen || e.touches.length !== 1) return;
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
