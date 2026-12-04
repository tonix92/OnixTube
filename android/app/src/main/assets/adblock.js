/*
 * OnixTube – injektohet në YouTube para se faqja të ngarkohet.
 * Heq reklamat, SponsorBlock, luajtje në sfond, PiP, shpejtësi.
 * Cilësimet vijnë nga app-i si window.__tubefreeCfg.
 */
(function () {
  'use strict';
  if (window.__tubefree) return;
  // Vetëm për YouTube dhe YouTube Music.
  if (!/(^|\.)youtube\.com$/.test(location.hostname)) return;

  var cfg = {
    adblock: true, hideShorts: false, sponsorblock: true,
    sb_sponsor: true, sb_selfpromo: true, sb_interaction: true,
    sb_intro: false, sb_outro: false, sb_music_offtopic: false,
    backgroundPlay: true, speed: 1
  };
  var given = window.__tubefreeCfg || {};
  for (var key in given) cfg[key] = given[key];

  /* ---------- Luajtje në sfond: faqja mendon se është gjithmonë e dukshme ---------- */
  if (cfg.backgroundPlay) {
    try {
      Object.defineProperty(document, 'hidden', { configurable: true, get: function () { return false; } });
      Object.defineProperty(document, 'webkitHidden', { configurable: true, get: function () { return false; } });
      Object.defineProperty(document, 'visibilityState', { configurable: true, get: function () { return 'visible'; } });
      Object.defineProperty(document, 'webkitVisibilityState', { configurable: true, get: function () { return 'visible'; } });
    } catch (e) {}
    var stop = function (e) { e.stopImmediatePropagation(); };
    document.addEventListener('visibilitychange', stop, true);
    document.addEventListener('webkitvisibilitychange', stop, true);
  }

  /* ---------- Bllokimi i reklamave ---------- */
  var AD_KEYS = ['adPlacements', 'playerAds', 'adSlots', 'adBreakHeartbeatParams', 'adParams'];
  var AD_RENDERERS = ['adSlotRenderer', 'promotedSparklesWebRenderer', 'promotedSparklesTextSearchRenderer',
    'compactPromotedVideoRenderer', 'promotedVideoRenderer', 'displayAdRenderer', 'searchPyvRenderer',
    'statementBannerRenderer', 'mealbarPromoRenderer', 'brandVideoShelfRenderer', 'brandVideoSingletonRenderer',
    'primetimePromoRenderer', 'companionAdRenderer', 'tvMastheadRenderer'];
  var SHORTS_RENDERERS = ['reelShelfRenderer', 'shortsLockupViewModel', 'reelItemRenderer'];

  function isAdItem(item) {
    if (!item || typeof item !== 'object') return false;
    var i;
    for (i = 0; i < AD_RENDERERS.length; i++) if (item[AD_RENDERERS[i]]) return true;
    if (cfg.hideShorts) {
      for (i = 0; i < SHORTS_RENDERERS.length; i++) if (item[SHORTS_RENDERERS[i]]) return true;
      var rich = item.richItemRenderer || item.richSectionRenderer;
      if (rich && rich.content && (rich.content.reelItemRenderer || rich.content.shortsLockupViewModel ||
          rich.content.richShelfRenderer && JSON.stringify(rich.content.richShelfRenderer.title || '').indexOf('Shorts') !== -1)) return true;
    }
    if (item.richItemRenderer && item.richItemRenderer.content && item.richItemRenderer.content.adSlotRenderer) return true;
    return false;
  }

  function clean(obj, depth) {
    if (!obj || typeof obj !== 'object' || depth > 40) return;
    if (Array.isArray(obj)) {
      for (var i = obj.length - 1; i >= 0; i--) {
        if (isAdItem(obj[i])) obj.splice(i, 1);
        else clean(obj[i], depth + 1);
      }
      return;
    }
    for (var j = 0; j < AD_KEYS.length; j++) if (AD_KEYS[j] in obj) delete obj[AD_KEYS[j]];
    for (var k in obj) {
      if (Object.prototype.hasOwnProperty.call(obj, k) && obj[k] && typeof obj[k] === 'object') clean(obj[k], depth + 1);
    }
  }
  function cleanSafe(r) {
    if (cfg.adblock && r && typeof r === 'object') { try { clean(r, 0); } catch (e) {} }
    return r;
  }

  // 1) JSON.parse
  var origParse = JSON.parse;
  JSON.parse = function () { return cleanSafe(origParse.apply(this, arguments)); };

  // 2) fetch(...).json()
  if (window.Response && Response.prototype.json) {
    var origJson = Response.prototype.json;
    Response.prototype.json = function () { return origJson.apply(this, arguments).then(cleanSafe); };
  }

  // 3) Të dhënat fillestare të faqes (var ytInitialPlayerResponse = {...})
  ['ytInitialPlayerResponse', 'ytInitialData'].forEach(function (name) {
    var value;
    try {
      Object.defineProperty(window, name, {
        configurable: true,
        get: function () { return value; },
        set: function (v) { value = cleanSafe(v); }
      });
    } catch (e) {}
  });

  // 4) CSS: fshih çdo element reklame që mbetet
  var css = '';
  if (cfg.adblock) {
    css += 'ytm-promoted-sparkles-web-renderer, ytm-promoted-sparkles-text-search-renderer, ytm-companion-ad-renderer,' +
      'ad-slot-renderer, ytm-ad-slot-renderer, ytm-promoted-video-renderer, ytm-statement-banner-renderer,' +
      'ytm-mealbar-promo-renderer, ytm-brand-video-singleton-renderer, ytm-brand-video-shelf-renderer,' +
      '.ytp-ad-module, .ytp-ad-overlay-container, .ytm-companion-slot, ytm-paid-content-overlay-renderer' +
      '{ display: none !important; }';
  }
  if (cfg.hideShorts) {
    css += 'ytm-reel-shelf-renderer, ytm-shorts-lockup-view-model, ytm-rich-section-renderer:has(ytm-shorts-lockup-view-model),' +
      'ytm-pivot-bar-item-renderer:has(.pivot-shorts), ytm-video-with-context-renderer:has(a[href^="/shorts/"])' +
      '{ display: none !important; }';
  }
  function addStyle() {
    if (!css || document.getElementById('tubefree-css')) return;
    var st = document.createElement('style');
    st.id = 'tubefree-css';
    st.textContent = css;
    (document.head || document.documentElement).appendChild(st);
  }
  addStyle();
  document.addEventListener('DOMContentLoaded', addStyle);

  // 5) Rrjeti i sigurisë: nëse reklama luhet, kapërceje
  function skipVisibleAd() {
    if (!cfg.adblock) return;
    var ad = document.querySelector('.ad-showing, .ad-interrupting');
    var v = getVideo();
    if (ad && v && isFinite(v.duration) && v.duration > 0) {
      v.muted = true;
      v.currentTime = v.duration;
    }
    var btn = document.querySelector('.ytp-ad-skip-button, .ytp-ad-skip-button-modern, .ytp-skip-ad-button');
    if (btn) btn.click();
  }

  /* ---------- Ndihmës ---------- */
  function getVideo() { return document.querySelector('video'); }
  function getVideoId() {
    var m = /[?&]v=([\w-]{11})/.exec(location.search) || /\/shorts\/([\w-]{11})/.exec(location.pathname);
    return m ? m[1] : null;
  }

  var toastEl, toastTimer;
  function toast(msg) {
    if (!document.body) return;
    if (!toastEl) {
      toastEl = document.createElement('div');
      toastEl.style.cssText = 'position:fixed;left:50%;bottom:90px;transform:translateX(-50%);z-index:2147483647;' +
        'padding:10px 18px;background:rgba(20,20,20,.92);color:#fff;font:600 15px -apple-system,sans-serif;' +
        'border-radius:20px;border-left:4px solid #4caf50;transition:opacity .3s;pointer-events:none;opacity:0;white-space:nowrap';
      document.body.appendChild(toastEl);
    }
    toastEl.textContent = msg;
    toastEl.style.opacity = '1';
    clearTimeout(toastTimer);
    toastTimer = setTimeout(function () { toastEl.style.opacity = '0'; }, 2200);
  }

  /* ---------- SponsorBlock ---------- */
  var SB_CATS = ['sponsor', 'selfpromo', 'interaction', 'intro', 'outro', 'music_offtopic'];
  var sq = /^sq/i.test(navigator.language || '');
  var SB_NAMES = sq
    ? { sponsor: 'sponsorin', selfpromo: 'vetë-promovimin', interaction: 'thirrjen për abonim',
        intro: 'hyrjen', outro: 'mbylljen', music_offtopic: 'pjesën jo-muzikore' }
    : { sponsor: 'sponsor', selfpromo: 'self-promotion', interaction: 'subscribe reminder',
        intro: 'intro', outro: 'outro', music_offtopic: 'non-music part' };
  var sbVideo = null, sbSegments = [], sbSkipped = {};

  function loadSegments(id) {
    sbVideo = id; sbSegments = []; sbSkipped = {};
    var cats = SB_CATS.filter(function (c) { return cfg['sb_' + c]; });
    if (!cfg.sponsorblock || !cats.length) return;
    var url = 'https://sponsor.ajay.app/api/skipSegments?videoID=' + id +
      '&categories=' + encodeURIComponent(JSON.stringify(cats));
    var xhr = new XMLHttpRequest();
    xhr.open('GET', url);
    xhr.onload = function () {
      if (xhr.status !== 200 || sbVideo !== id) return;
      try {
        sbSegments = origParse(xhr.responseText).map(function (s) {
          return { start: s.segment[0], end: s.segment[1], cat: s.category, uuid: s.UUID };
        });
      } catch (e) {}
    };
    xhr.send();
  }
  function checkSegments(v) {
    if (!cfg.sponsorblock || !sbSegments.length || v.paused) return;
    var t = v.currentTime;
    for (var i = 0; i < sbSegments.length; i++) {
      var s = sbSegments[i];
      if (t >= s.start && t < s.end - 0.5 && !sbSkipped[s.uuid]) {
        sbSkipped[s.uuid] = true;
        v.currentTime = s.end;
        toast((sq ? '⏭ U kapërcye ' : '⏭ Skipped ') + (SB_NAMES[s.cat] || s.cat));
        return;
      }
    }
  }

  /* ---------- Cikli kryesor ---------- */
  setInterval(function () {
    skipVisibleAd();
    var id = getVideoId();
    if (id && id !== sbVideo) loadSegments(id);
    var v = getVideo();
    if (!v) return;
    // Lejo PiP edhe nëse YouTube e çaktivizon
    if (v.hasAttribute('disablepictureinpicture')) v.removeAttribute('disablepictureinpicture');
    if (v.disablePictureInPicture) v.disablePictureInPicture = false;
    if (id) {
      if (cfg.speed !== 1 && v.playbackRate !== cfg.speed && !document.querySelector('.ad-showing')) v.playbackRate = cfg.speed;
      checkSegments(v);
    }
  }, 400);

  /* ---------- API për app-in (Swift) ---------- */
  function setPiP(on) {
    var v = getVideo();
    if (!v || typeof v.webkitSetPresentationMode !== 'function') return false;
    if (on && !v.webkitSupportsPresentationMode('picture-in-picture')) return false;
    v.webkitSetPresentationMode(on ? 'picture-in-picture' : 'inline');
    return true;
  }
  window.__tubefree = {
    clean: clean,
    togglePiP: function () {
      var v = getVideo();
      if (!v) { toast(sq ? 'Hap një video fillimisht' : 'Open a video first'); return; }
      var inPiP = v.webkitPresentationMode === 'picture-in-picture';
      if (!inPiP && v.paused) v.play();
      if (!setPiP(!inPiP)) toast(sq ? 'PiP nuk mbështetet këtu' : 'PiP is not supported here');
    },
    autoPiP: function () {
      var v = getVideo();
      if (v && !v.paused && v.webkitPresentationMode !== 'picture-in-picture') setPiP(true);
    },
    setSpeed: function (s) {
      cfg.speed = s;
      var v = getVideo();
      if (v) v.playbackRate = s;
      toast('⚡ ' + s + 'x');
    },
    pause: function () {
      var v = getVideo();
      if (v) v.pause();
      toast('🌙');
    },
    toast: toast
  };
})();
