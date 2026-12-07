import Foundation

/// Runs inside mobile YouTube (m.youtube.com). Port of the extension's content scripts:
/// Relax hides Shorts + comments and turns autoplay off, Accessibility turns captions on
/// with larger text, Discover swaps the home feed for 8 topics you don't usually watch.
/// Original autoplay/caption values are saved first and put back when the mode ends.
enum FeedomScript {
    static let source = #"""
(function () {
  if (window.__feedom) return;
  // Only ever touch YouTube. Links out of YouTube (video descriptions, sign-in) stay untouched.
  if (!/(^|\.)youtube\.com$/.test(location.hostname)) return;
  var state = window.__feedomInit || { mode: null };
  var STYLE_ID = 'feedom-style';
  var OVERLAY_ID = 'feedom-discover';

  function post(msg) {
    try { window.webkit.messageHandlers.feedom.postMessage(msg); } catch (e) {}
  }

  // ---- Page selectors (mobile YouTube). Kept together so they're easy to update. ----
  var RELAX_HIDE = [
    // Shorts shelves, Shorts results and the Shorts tab
    'ytm-reel-shelf-renderer',
    'ytm-rich-section-renderer:has(ytm-reel-shelf-renderer)',
    'ytm-shorts-lockup-view-model', 'ytm-shorts-lockup-view-model-v2',
    'grid-shelf-view-model:has(ytm-shorts-lockup-view-model)',
    'grid-shelf-view-model:has(ytm-shorts-lockup-view-model-v2)',
    'ytm-rich-section-renderer:has(ytm-shorts-lockup-view-model)',
    'ytm-rich-section-renderer:has(ytm-shorts-lockup-view-model-v2)',
    'ytm-rich-item-renderer:has(a[href^="/shorts/"])',
    'ytm-video-with-context-renderer:has(a[href^="/shorts/"])',
    'ytm-compact-video-renderer:has(a[href^="/shorts/"])',
    'ytm-pivot-bar-item-renderer:has(.pivot-shorts)',
    'ytm-pivot-bar-item-renderer:has(a[href^="/shorts"])',
    // Comments
    'ytm-comments-entry-point-header-renderer',
    'ytm-comment-section-renderer',
    'ytm-item-section-renderer[section-identifier="comment-item-section"]',
    'ytm-item-section-renderer[data-content-type="comments"]',
    'ytm-engagement-panel-section-list-renderer[panel-target-id*="comment"]',
    'ytm-engagement-panel-section-list-renderer[target-id*="comment"]',
    '[class*="comments-entry-point"]',
    'ytm-comments-entry-point-teaser-renderer',
    'ytm-comment-thread-renderer', 'ytm-comments-simplebox-renderer',
    'ytm-engagement-panel-section-list-renderer:has(ytm-comment-thread-renderer)',
    'ytm-engagement-panel-section-list-renderer:has(ytm-comments-simplebox-renderer)',
    '#comments'
  ];
  var RELAX_CSS = RELAX_HIDE.join(',\n') + ' { display: none !important; }';

  var A11Y_CSS =
    '.ytp-caption-segment, .caption-visual-line .ytp-caption-segment {' +
    ' font-size: 21px !important; line-height: 1.4 !important; }' +
    '.ytp-fullscreen .ytp-caption-segment { font-size: 32px !important; }';

  var DISCOVER_CSS =
    'html.feedom-home ytm-browse ytm-rich-grid-renderer,' +
    'html.feedom-home ytm-browse ytm-section-list-renderer,' +
    'html.feedom-home ytm-browse ytm-feed-filter-chip-bar-renderer,' +
    'html.feedom-home ytm-browse ytm-chip-cloud-renderer { visibility: hidden !important; }' +
    'html.feedom-home body { overflow: hidden !important; }';

  // ---- Helpers ----
  function setStyle(css) {
    var el = document.getElementById(STYLE_ID);
    if (!css) { if (el) el.remove(); return; }
    if (!el) {
      el = document.createElement('style');
      el.id = STYLE_ID;
      (document.head || document.documentElement).appendChild(el);
    }
    if (el.textContent !== css) el.textContent = css;
  }

  function getRestore() {
    try { return JSON.parse(localStorage.getItem('feedom.restore')) || {}; } catch (e) { return {}; }
  }
  function setRestore(r) {
    try { localStorage.setItem('feedom.restore', JSON.stringify(r)); } catch (e) {}
  }

  function player() {
    return document.getElementById('movie_player') || document.querySelector('.html5-video-player');
  }
  function videoId() {
    try { return new URL(location.href).searchParams.get('v') || ''; } catch (e) { return ''; }
  }

  // ---- Relax: autoplay ----
  var lastAutoplayClick = 0;
  function autoplayButton() {
    var list = document.querySelectorAll(
      '.ytm-autonav-toggle-button-container, button[aria-label*="utoplay"], ' +
      '[role="switch"][aria-label*="utoplay"], .ytp-autonav-toggle-button');
    for (var i = 0; i < list.length; i++) {
      var b = list[i];
      if (b.hasAttribute('aria-pressed') || b.hasAttribute('aria-checked')) return b;
    }
    return null;
  }
  function autoplayOn(b) {
    return (b.getAttribute('aria-pressed') || b.getAttribute('aria-checked')) === 'true';
  }
  function turnAutoplayOff() {
    var b = autoplayButton();
    if (!b) return;
    var r = getRestore();
    if (r.autoplay === undefined || r.autoplay === null) { r.autoplay = autoplayOn(b); setRestore(r); }
    if (autoplayOn(b) && Date.now() - lastAutoplayClick > 4000) { lastAutoplayClick = Date.now(); b.click(); }
  }
  function restoreAutoplay() {
    var r = getRestore();
    if (r.autoplay === undefined || r.autoplay === null) return;
    var b = autoplayButton();
    if (!b) return; // try again on the next video page
    if (autoplayOn(b) !== r.autoplay) b.click();
    delete r.autoplay; setRestore(r);
  }

  // Backup for autoplay: if the page moves on to a different video by itself right after one ended, pause it.
  // (An ad ending and the chosen video starting keeps the same ?v=, so it isn't touched.)
  var ended = null, lastTouch = 0;
  function markTouch() { lastTouch = Date.now(); ended = null; }
  document.addEventListener('touchstart', markTouch, true);
  document.addEventListener('keydown', markTouch, true);
  document.addEventListener('click', function (e) { if (e.isTrusted) markTouch(); }, true);
  document.addEventListener('ended', function (e) {
    if (state.mode === 'relax' && e.target && e.target.tagName === 'VIDEO') ended = { at: Date.now(), vid: videoId() };
  }, true);
  document.addEventListener('playing', function (e) {
    if (state.mode !== 'relax' || !ended || !e.target || e.target.tagName !== 'VIDEO') return;
    var vid = videoId();
    if (Date.now() - ended.at < 60000 && vid && vid !== ended.vid && lastTouch < ended.at) {
      e.target.pause();
      post({ type: 'toast', mode: 'relax', text: 'Autoplay is off while Relax is on. Tap play to watch.' });
    }
    ended = null;
  }, true);

  // Mobile YouTube's comments box is a carousel titled "Comments"; hide that card (and undo it later).
  function hideCommentCards() {
    document.querySelectorAll('.ytCarouselTitleViewModelTitle, yt-carousel-title-view-model h2').forEach(function (h) {
      if (!/^\s*Comments\b/i.test(h.textContent || '')) return;
      var card = h.closest('yt-video-metadata-carousel-view-model') || h.closest('yt-carousel-title-view-model');
      if (card && !card.hasAttribute('data-feedom-hidden')) {
        card.setAttribute('data-feedom-hidden', '1');
        card.style.setProperty('display', 'none', 'important');
      }
    });
  }
  function showCommentCards() {
    document.querySelectorAll('[data-feedom-hidden]').forEach(function (el) {
      el.removeAttribute('data-feedom-hidden');
      el.style.removeProperty('display');
    });
  }

  function blockShorts() {
    if (location.pathname.indexOf('/shorts') === 0) {
      post({ type: 'toast', mode: 'relax', text: 'Shorts are hidden while Relax is on.' });
      location.replace('/');
    }
  }

  // ---- Accessibility: captions ----
  var captionState = { vid: null, done: false, lastLoad: 0 };

  function captionTrackOn(p) {
    try { var t = p.getOption('captions', 'track'); return !!(t && t.languageCode); } catch (e) { return null; }
  }

  function captionsOnNow() {
    var p = player();
    if (!p || typeof p.getOption !== 'function') return;
    var vid = videoId() || 'current';
    if (captionState.vid !== vid) captionState = { vid: vid, done: false, lastLoad: 0 };
    if (captionState.done) return;

    var r = getRestore();
    if (r.captions === undefined || r.captions === null) {
      // Wait until the player has settled (playing, paused or buffering) so YouTube's own choice is in place,
      // and save it BEFORE loading the captions module (loading it can switch captions on).
      var ps = -1;
      try { ps = p.getPlayerState(); } catch (e) {}
      if ([1, 2, 3].indexOf(ps) < 0) return;
      var before = captionTrackOn(p);
      if (before === null) return; // couldn't read it; try again next tick
      var size = 0;
      try { size = p.getOption('captions', 'fontSize') || 0; } catch (e) {}
      r.captions = before;
      r.captionSize = size;
      setRestore(r);
    }

    if (Date.now() - captionState.lastLoad > 3000) {
      captionState.lastLoad = Date.now();
      try { if (p.loadModule) p.loadModule('captions'); } catch (e) {}
    }
    var list = [];
    try { list = p.getOption('captions', 'tracklist') || []; } catch (e) {}
    if (!list.length) return; // not loaded yet, or the video has no captions: keep checking
    if (!captionTrackOn(p)) {
      var pick = list.filter(function (t) { return /^en/.test(t.languageCode || ''); })[0] || list[0];
      try { p.setOption('captions', 'track', pick); } catch (e) {}
    }
    try { p.setOption('captions', 'fontSize', 2); } catch (e) {}
    // Only stop once captions are really on.
    if (captionTrackOn(p)) captionState.done = true;
  }

  function restoreCaptions() {
    captionState = { vid: null, done: false, lastLoad: 0 };
    var r = getRestore();
    if (r.captions === undefined || r.captions === null) return;
    var p = player();
    if (!p || typeof p.getOption !== 'function') return; // try again on the next video page
    try { p.setOption('captions', 'fontSize', r.captionSize || 0); } catch (e) {}
    if (r.captions === false && captionTrackOn(p)) {
      try { p.setOption('captions', 'track', {}); } catch (e) {}
      try { if (p.unloadModule) p.unloadModule('captions'); } catch (e) {}
    }
    // Keep the saved values until the player really shows the original state.
    var now = captionTrackOn(p);
    if (now === null || (r.captions === false && now === true)) return;
    delete r.captions; delete r.captionSize; setRestore(r);
  }

  // ---- Discover ----
  function isHome() { return location.pathname === '/' || location.pathname === ''; }

  function seeded(seedText) {
    var h = 2166136261;
    for (var i = 0; i < seedText.length; i++) { h ^= seedText.charCodeAt(i); h = Math.imul(h, 16777619); }
    return function () { h = Math.imul(h ^ (h >>> 15), 2246822507); h = Math.imul(h ^ (h >>> 13), 3266489909); h ^= h >>> 16; return (h >>> 0) / 4294967296; };
  }

  function readUsual() {
    var chips = '';
    document.querySelectorAll('ytm-chip-cloud-chip-renderer, yt-chip-cloud-chip-renderer, ytm-feed-filter-chip-bar-renderer button')
      .forEach(function (e) { chips += ' ' + (e.textContent || '').toLowerCase(); });
    var titles = [];
    document.querySelectorAll('ytm-rich-item-renderer h3, .media-item-headline, ytm-video-with-context-renderer h3, ytm-media-item h3')
      .forEach(function (e) { titles.push((e.textContent || '').toLowerCase()); });
    return { chips: chips, titles: titles };
  }

  function pickTopics() {
    var round = shuffleRound();
    var key = 'feedom.discover.' + state.session + '.' + round;
    try { var saved = JSON.parse(sessionStorage.getItem(key)); if (saved && saved.length) return saved; } catch (e) {}
    var u = readUsual();
    var topics = (state.topics || []).filter(function (t) {
      return !t.keys.some(function (k) {
        if (u.chips.indexOf(k) >= 0) return true;
        return u.titles.filter(function (x) { return x.indexOf(k) >= 0; }).length >= 2;
      });
    });
    var rand = seeded(String(state.session) + ':' + round);
    topics.sort(function () { return rand() - 0.5; });
    // One from each group first so the 8 feel varied, then fill.
    var picked = [], groups = {};
    topics.forEach(function (t) { if (!groups[t.group] && picked.length < 8) { groups[t.group] = 1; picked.push(t); } });
    topics.forEach(function (t) { if (picked.length < 8 && picked.indexOf(t) < 0) picked.push(t); });
    try { sessionStorage.setItem(key, JSON.stringify(picked)); } catch (e) {}
    return picked;
  }

  var discoverReadyAt = 0;

  function shuffleRound() {
    try { return parseInt(sessionStorage.getItem('feedom.discover.round.' + state.session) || '0', 10) || 0; } catch (e) { return 0; }
  }
  function shuffleTopics() {
    try { sessionStorage.setItem('feedom.discover.round.' + state.session, String(shuffleRound() + 1)); } catch (e) {}
    var grid = document.querySelector('#' + OVERLAY_ID + ' .fd-grid');
    if (grid) { grid.dataset.filled = ''; discoverReadyAt = 0; }
    discoverTick();
  }

  // YouTube enforces Trusted Types, so build everything with createElement (no innerHTML).
  function make(tag, cls, text) {
    var e = document.createElement(tag);
    if (cls) e.className = cls;
    if (text) e.textContent = text;
    return e;
  }

  function discoverTick() {
    if (!isHome()) { removeDiscover(); return; }
    document.documentElement.classList.add('feedom-home');
    var el = document.getElementById(OVERLAY_ID);
    if (!el) {
      if (!document.body) return;
      el = buildDiscoverShell();
      document.body.appendChild(el);
      discoverReadyAt = Date.now() + 3500; // latest moment to pick, even if the feed never shows (signed out)
    }
    // Sit between YouTube's top bar and its bottom tab bar.
    var top = 48, bottom = 0;
    var header = document.querySelector('ytm-mobile-topbar-renderer');
    if (header) top = Math.max(0, header.getBoundingClientRect().bottom);
    var pivot = document.querySelector('ytm-pivot-bar-renderer');
    if (pivot) {
      var r = pivot.getBoundingClientRect();
      if (r.height > 0 && r.top > top) bottom = Math.max(0, window.innerHeight - r.top);
    }
    el.style.top = top + 'px';
    el.style.bottom = bottom + 'px';
    var grid = el.querySelector('.fd-grid');
    var evidence = readUsual();
    var seen = evidence.titles.length + (evidence.chips.trim() ? 1 : 0);
    // Picked before the feed loaded? Pick again once, now that we can see what they usually watch.
    if (grid && grid.dataset.filled === 'early' && seen > 0) {
      try { sessionStorage.removeItem('feedom.discover.' + state.session + '.' + shuffleRound()); } catch (e) {}
      grid.dataset.filled = '';
    }
    if (grid && !grid.dataset.filled && (seen >= 4 || Date.now() >= discoverReadyAt)) {
      grid.dataset.filled = seen > 0 ? '1' : 'early';
      while (grid.firstChild) grid.removeChild(grid.firstChild);
      pickTopics().forEach(function (t, i) {
        var a = make('a', 'fd-card');
        a.href = '/results?search_query=' + encodeURIComponent(t.query);
        a.style.animationDelay = (i * 45) + 'ms';
        a.appendChild(make('span', 'fd-group', t.group));
        a.appendChild(make('strong', '', t.name));
        a.appendChild(make('span', 'fd-go', 'Search ›'));
        grid.appendChild(a);
      });
    }
  }

  var DISCOVER_PANEL_CSS =
    '#feedom-discover{position:fixed;left:0;right:0;z-index:3;overflow-y:auto;-webkit-overflow-scrolling:touch;' +
    'font-family:-apple-system,BlinkMacSystemFont,sans-serif;color:#0f1728;padding:22px 16px 28px;box-sizing:border-box;' +
    'background:radial-gradient(120% 70% at 0% 0%,#ffd9b8,transparent 60%),radial-gradient(100% 80% at 100% 10%,#ffd0d4,transparent 55%),' +
    'radial-gradient(120% 80% at 50% 100%,#fff3e8,transparent 60%),#fbf6f2;}' +
    '#feedom-discover .fd-kicker{font:700 11px/1 -apple-system,sans-serif;letter-spacing:.12em;color:#a84b00;margin:0 0 10px}' +
    '#feedom-discover h2{font:700 26px/1.15 -apple-system,sans-serif;letter-spacing:-.02em;margin:0 0 6px;color:#0f1728}' +
    '#feedom-discover p{font:500 15px/1.4 -apple-system,sans-serif;color:#44506a;margin:0 0 18px}' +
    '#feedom-discover .fd-grid{display:grid;grid-template-columns:1fr 1fr;gap:12px}' +
    '#feedom-discover .fd-card{position:relative;overflow:hidden;display:flex;flex-direction:column;min-height:112px;padding:14px;' +
    'border-radius:20px;text-decoration:none;color:#fff;background:linear-gradient(140deg,#a84b00,#a8323a);' +
    'box-shadow:0 10px 20px -10px #a84b00,inset 0 1px 0 rgba(255,255,255,.35);animation:fdIn .45s cubic-bezier(.2,.8,.2,1) both}' +
    '#feedom-discover .fd-card:nth-child(4n+2){background:linear-gradient(140deg,#b5541a,#8f2f5a)}' +
    '#feedom-discover .fd-card:nth-child(4n+3){background:linear-gradient(140deg,#9a3f12,#b8452c)}' +
    '#feedom-discover .fd-card:nth-child(4n){background:linear-gradient(140deg,#a8323a,#7a2a55)}' +
    '#feedom-discover .fd-card::after{content:"";position:absolute;right:-22px;top:-22px;width:80px;height:80px;border-radius:50%;background:rgba(255,255,255,.16)}' +
    '#feedom-discover .fd-group{font:700 11px/1 -apple-system,sans-serif;letter-spacing:.1em;text-transform:uppercase;opacity:.85}' +
    '#feedom-discover .fd-card strong{font:700 18px/1.2 -apple-system,sans-serif;margin-top:auto;padding-top:18px}' +
    '#feedom-discover .fd-go{font:600 13px/1 -apple-system,sans-serif;opacity:.9;margin-top:6px}' +
    '#feedom-discover .fd-skel{background:rgba(168,75,0,.12);box-shadow:none;animation:fdPulse 1.1s ease-in-out infinite alternate}' +
    '#feedom-discover .fd-shuffle{display:block;margin:18px auto 0;border:1px solid rgba(15,23,40,.16);background:rgba(255,255,255,.85);' +
    'color:#0f1728;font:600 15px/1 -apple-system,sans-serif;padding:13px 22px;border-radius:999px;box-shadow:0 6px 14px -8px rgba(168,75,0,.6)}' +
    '#feedom-discover .fd-shuffle:active{transform:scale(.97)}' +
    '#feedom-discover .fd-foot{text-align:center;font-size:13px;margin:14px 0 0}' +
    '@keyframes fdIn{from{opacity:0;transform:translateY(10px) scale(.97)}to{opacity:1;transform:none}}' +
    '@keyframes fdPulse{from{opacity:.5}to{opacity:1}}';

  function buildDiscoverShell() {
    var root = make('div');
    root.id = OVERLAY_ID;
    root.appendChild(make('style', '', DISCOVER_PANEL_CSS));
    root.appendChild(make('div', 'fd-kicker', 'DISCOVER IS ON'));
    root.appendChild(make('h2', '', 'Step outside your usual feed.'));
    root.appendChild(make('p', '', 'Eight topics you don’t usually watch. Tap one to see what’s out there.'));
    var grid = make('div', 'fd-grid');
    for (var i = 0; i < 8; i++) grid.appendChild(make('div', 'fd-card fd-skel'));
    root.appendChild(grid);
    var shuffle = make('button', 'fd-shuffle', '↻  Shuffle topics');
    shuffle.type = 'button';
    shuffle.addEventListener('click', shuffleTopics);
    root.appendChild(shuffle);
    root.appendChild(make('p', 'fd-foot', 'Your home feed comes back when Discover ends.'));
    return root;
  }

  function removeDiscover() {
    document.documentElement.classList.remove('feedom-home');
    var el = document.getElementById(OVERLAY_ID);
    if (el) el.remove();
  }

  // ---- Main loop ----
  function apply() {
    var m = state.mode;
    setStyle(m === 'relax' ? RELAX_CSS : m === 'accessibility' ? A11Y_CSS : m === 'discover' ? DISCOVER_CSS : '');
    if (m === 'relax') { blockShorts(); hideCommentCards(); turnAutoplayOff(); }
    else { showCommentCards(); restoreAutoplay(); }
    if (m === 'accessibility') captionsOnNow(); else restoreCaptions();
    if (m === 'discover') discoverTick(); else removeDiscover();
  }

  window.__feedom = {
    set: function (next) {
      state = next || { mode: null };
      ended = null;
      removeDiscover();
      apply();
    },
    state: function () { return state; }
  };

  setInterval(apply, 600);
  document.addEventListener('DOMContentLoaded', apply);
  window.addEventListener('state-navigateend', apply);
  window.addEventListener('yt-navigate-finish', apply);
  apply();
})();
"""#
}
