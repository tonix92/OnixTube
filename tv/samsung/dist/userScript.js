/*
 * TubeFree – skript për YouTube TV (youtube.com/tv). Punon në LG webOS dhe Samsung Tizen (TizenBrew).
 * Veçoritë:
 *   - Heq reklamat nga përgjigjet e YouTube (para se të shfaqen)
 *   - Kapërcen automatikisht një reklamë nëse arrin të shfaqet
 *   - SponsorBlock (kapërcen segmentet e sponsorizuara)
 *   - Mban mend shpejtësinë e luajtjes
 *   - Sleep timer (ndalon videon pas X minutash)
 *
 * Butonat me ngjyra në telekomandë:
 *   🔴 E KUQE   – ndrysho shpejtësinë (1x → 1.25x → 1.5x → 1.75x → 2x)
 *   🟢 JESHILE  – hap/mbyll panelin e cilësimeve
 *   🟡 E VERDHË – kapërce 10 sekonda pa ndaluar (p.sh. hyrje e gjatë)
 *   🔵 BLU      – sleep timer (fikur → 15 → 30 → 60 → 90 min)
 */
(function () {
  'use strict';
  if (window.__tubefreeLoaded) return;
  window.__tubefreeLoaded = true;

  /* ---------------- Splash: "By ToniX" ---------------- */
  (function splash() {
    function show() {
      if (!document.body) { setTimeout(show, 50); return; }
      var s = document.createElement('div');
      s.id = 'tubefree-splash';
      s.style.cssText = 'position:fixed;left:0;top:0;width:100%;height:100%;z-index:2147483647;' +
        'background:#0f0f0f;display:-webkit-box;display:-webkit-flex;display:flex;' +
        '-webkit-box-orient:vertical;-webkit-flex-direction:column;flex-direction:column;' +
        '-webkit-box-align:center;-webkit-align-items:center;align-items:center;' +
        '-webkit-box-pack:center;-webkit-justify-content:center;justify-content:center;' +
        'font-family:Roboto,Arial,sans-serif;opacity:1;-webkit-transition:opacity .6s;transition:opacity .6s;';
      s.innerHTML =
        '<div style="font-size:96px;font-weight:900;color:#fff;letter-spacing:2px">Tube<span style="color:#ff2d2d">Free</span></div>' +
        '<div style="margin-top:18px;font-size:40px;color:#a88cfa;letter-spacing:6px">By ToniX</div>';
      document.body.appendChild(s);
      setTimeout(function () { s.style.opacity = '0'; }, 2200);
      setTimeout(function () { if (s.parentNode) s.parentNode.removeChild(s); }, 2900);
    }
    show();
  })();

  var KEY = { RED: 403, GREEN: 404, YELLOW: 405, BLUE: 406, UP: 38, DOWN: 40, LEFT: 37, RIGHT: 39, OK: 13, BACK: 461, BACK_TIZEN: 10009 };

  // Samsung Tizen: butonat me ngjyra duhen regjistruar që t'i marrë faqja.
  try {
    if (window.tizen && tizen.tvinputdevice) {
      ['ColorF0Red', 'ColorF1Green', 'ColorF2Yellow', 'ColorF3Blue'].forEach(function (n) {
        try { tizen.tvinputdevice.registerKey(n); } catch (e) {}
      });
    }
  } catch (e) {}

  /* ---------------- Cilësimet ---------------- */
  var DEFAULTS = {
    adblock: true,
    removeShorts: false,
    sponsorblock: true,
    sb_sponsor: true,
    sb_selfpromo: true,
    sb_interaction: true,
    sb_intro: false,
    sb_outro: false,
    sb_music_offtopic: false,
    rememberSpeed: true,
    speed: 1
  };
  var LABELS = {
    adblock: 'Blloko reklamat',
    removeShorts: 'Fshih Shorts nga faqja kryesore',
    sponsorblock: 'SponsorBlock',
    sb_sponsor: '  • Sponsor',
    sb_selfpromo: '  • Vetë-promovim',
    sb_interaction: '  • "Abonohu / Like"',
    sb_intro: '  • Hyrja (intro)',
    sb_outro: '  • Mbyllja (outro)',
    sb_music_offtopic: '  • Pjesë jo-muzikore',
    rememberSpeed: 'Mbaj mend shpejtësinë'
  };
  var cfg = load();

  function load() {
    var c = {};
    try { c = JSON.parse(localStorage.getItem('tubefree.cfg') || '{}'); } catch (e) {}
    for (var k in DEFAULTS) if (!(k in c)) c[k] = DEFAULTS[k];
    return c;
  }
  function save() {
    try { localStorage.setItem('tubefree.cfg', JSON.stringify(cfg)); } catch (e) {}
  }

  /* ---------------- Bllokimi i reklamave ---------------- */
  var AD_KEYS = ['adPlacements', 'playerAds', 'adSlots', 'adBreakHeartbeatParams', 'adParams'];
  var AD_RENDERERS = ['adSlotRenderer', 'tvMastheadRenderer', 'promotedSparklesWebRenderer',
    'displayAdRenderer', 'statementBannerRenderer', 'compactPromotedVideoRenderer'];

  function isAdItem(item) {
    if (!item || typeof item !== 'object') return false;
    for (var i = 0; i < AD_RENDERERS.length; i++) if (item[AD_RENDERERS[i]]) return true;
    if (cfg.removeShorts) {
      var t = item.tileRenderer;
      if (t && t.contentType === 'TILE_CONTENT_TYPE_SHORTS') return true;
      if (item.shelfRenderer && JSON.stringify(item.shelfRenderer.headerRenderer || '').indexOf('Shorts') !== -1) return true;
    }
    return false;
  }

  // Pastron objektin rekursivisht: heq çelësat e reklamave dhe elementët e reklamave në lista.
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

  var origParse = JSON.parse;
  JSON.parse = function () {
    var r = origParse.apply(this, arguments);
    if (cfg.adblock && r && typeof r === 'object') {
      try { clean(r, 0); } catch (e) {}
    }
    return r;
  };
  window.__tubefreeClean = clean; // për testim

  // Rrjeti i sigurisë: nëse një reklamë arrin të luhet, kapërceje.
  function skipVisibleAd() {
    if (!cfg.adblock) return;
    var player = document.querySelector('.ad-showing, .ad-interrupting');
    var video = document.querySelector('video');
    if (player && video && isFinite(video.duration)) {
      video.muted = true;
      video.currentTime = video.duration;
    }
    var btn = document.querySelector('.ytp-ad-skip-button, .ytp-ad-skip-button-modern, .ytlr-skip-ad-button, [class*="skip-ad"]');
    if (btn) btn.click();
  }

  /* ---------------- Ndihmës ---------------- */
  function getVideo() { return document.querySelector('video'); }
  function getVideoId() {
    var m = /[?&]v=([\w-]{11})/.exec(location.hash) || /[?&]v=([\w-]{11})/.exec(location.search);
    return m ? m[1] : null;
  }

  var toastEl, toastTimer;
  function toast(msg) {
    if (!document.body) return;
    if (!toastEl) {
      toastEl = document.createElement('div');
      toastEl.style.cssText = 'position:fixed;top:48px;right:64px;z-index:2147483647;padding:18px 30px;' +
        'background:rgba(20,20,20,.92);color:#fff;font:600 28px sans-serif;border-radius:14px;' +
        'border-left:6px solid #4caf50;transition:opacity .3s;pointer-events:none;opacity:0';
      document.body.appendChild(toastEl);
    }
    toastEl.textContent = msg;
    toastEl.style.opacity = '1';
    clearTimeout(toastTimer);
    toastTimer = setTimeout(function () { toastEl.style.opacity = '0'; }, 2200);
  }

  /* ---------------- SponsorBlock ---------------- */
  var SB_CATS = ['sponsor', 'selfpromo', 'interaction', 'intro', 'outro', 'music_offtopic'];
  var SB_NAMES = { sponsor: 'sponsorin', selfpromo: 'vetë-promovimin', interaction: 'thirrjen për abonim',
    intro: 'hyrjen', outro: 'mbylljen', music_offtopic: 'pjesën jo-muzikore' };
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

  function checkSegments(video) {
    if (!cfg.sponsorblock || !sbSegments.length || video.paused) return;
    var t = video.currentTime;
    for (var i = 0; i < sbSegments.length; i++) {
      var s = sbSegments[i];
      if (t >= s.start && t < s.end - 0.5 && !sbSkipped[s.uuid]) {
        sbSkipped[s.uuid] = true;
        video.currentTime = s.end;
        toast('⏭ U kapërcye ' + (SB_NAMES[s.cat] || s.cat));
        return;
      }
    }
  }

  /* ---------------- Shpejtësia ---------------- */
  var SPEEDS = [1, 1.25, 1.5, 1.75, 2];
  function applySpeed(video) {
    if (!cfg.rememberSpeed) return;
    var want = cfg.speed;
    if (video.playbackRate !== want && !document.querySelector('.ad-showing')) video.playbackRate = want;
  }
  function cycleSpeed() {
    var i = SPEEDS.indexOf(cfg.speed);
    cfg.speed = SPEEDS[(i + 1) % SPEEDS.length];
    save();
    var v = getVideo(); if (v) v.playbackRate = cfg.speed;
    toast('⚡ Shpejtësia: ' + cfg.speed + 'x');
  }

  /* ---------------- Sleep timer ---------------- */
  var SLEEP = [0, 15, 30, 60, 90], sleepIdx = 0, sleepAt = 0;
  function cycleSleep() {
    sleepIdx = (sleepIdx + 1) % SLEEP.length;
    var m = SLEEP[sleepIdx];
    sleepAt = m ? Date.now() + m * 60000 : 0;
    toast(m ? '🌙 Videoja ndalon pas ' + m + ' min' : '🌙 Sleep timer: fikur');
  }
  function checkSleep(video) {
    if (sleepAt && Date.now() >= sleepAt) {
      sleepAt = 0; sleepIdx = 0;
      video.pause();
      toast('🌙 Natën e mirë! Videoja u ndalua.');
    }
  }

  /* ---------------- Paneli i cilësimeve (butoni JESHIL) ---------------- */
  var panel = null, rows = [], sel = 0;
  var ORDER = ['adblock', 'removeShorts', 'sponsorblock', 'sb_sponsor', 'sb_selfpromo', 'sb_interaction',
    'sb_intro', 'sb_outro', 'sb_music_offtopic', 'rememberSpeed'];

  function renderPanel() {
    for (var i = 0; i < rows.length; i++) {
      var k = ORDER[i], on = !!cfg[k];
      rows[i].innerHTML = '<span>' + LABELS[k] + '</span><span style="color:' + (on ? '#4caf50' : '#888') + '">' +
        (on ? '● PO' : '○ JO') + '</span>';
      rows[i].style.background = i === sel ? 'rgba(76,175,80,.25)' : 'transparent';
      rows[i].style.outline = i === sel ? '3px solid #4caf50' : 'none';
    }
  }
  function openPanel() {
    panel = document.createElement('div');
    panel.style.cssText = 'position:fixed;top:50%;left:50%;transform:translate(-50%,-50%);z-index:2147483647;' +
      'width:820px;background:#181818;color:#fff;font:26px sans-serif;border-radius:20px;padding:36px 40px;' +
      'box-shadow:0 20px 80px rgba(0,0,0,.8)';
    var h = document.createElement('div');
    h.innerHTML = '<b style="font-size:38px">Tube<span style="color:#4caf50">Free</span></b>' +
      '<div style="color:#aaa;margin:8px 0 22px;font-size:22px">▲▼ zgjidh · OK ndrysho · JESHIL/BACK mbyll</div>';
    panel.appendChild(h);
    rows = ORDER.map(function () {
      var r = document.createElement('div');
      r.style.cssText = 'display:flex;justify-content:space-between;padding:12px 18px;border-radius:10px;margin:4px 0';
      panel.appendChild(r);
      return r;
    });
    var f = document.createElement('div');
    f.style.cssText = 'color:#777;margin-top:20px;font-size:20px';
    f.textContent = '🔴 shpejtësia · 🟡 +10s · 🔵 sleep timer';
    panel.appendChild(f);
    document.body.appendChild(panel);
    renderPanel();
  }
  function closePanel() {
    if (panel) panel.remove();
    panel = null;
    var id = getVideoId();
    if (id) loadSegments(id); // rifresko SponsorBlock me cilësimet e reja
  }

  document.addEventListener('keydown', function (e) {
    var k = e.keyCode;
    if (panel) {
      // Kur paneli është hapur, mos ia kalo tastet YouTube-it.
      e.preventDefault(); e.stopImmediatePropagation();
      if (k === KEY.UP) sel = (sel - 1 + ORDER.length) % ORDER.length;
      else if (k === KEY.DOWN) sel = (sel + 1) % ORDER.length;
      else if (k === KEY.OK || k === KEY.LEFT || k === KEY.RIGHT) { cfg[ORDER[sel]] = !cfg[ORDER[sel]]; save(); }
      else if (k === KEY.GREEN || k === KEY.BACK || k === KEY.BACK_TIZEN) { closePanel(); return; }
      renderPanel();
      return;
    }
    var v = getVideo();
    if (k === KEY.GREEN) { e.preventDefault(); e.stopImmediatePropagation(); openPanel(); }
    else if (k === KEY.RED) { e.preventDefault(); e.stopImmediatePropagation(); cycleSpeed(); }
    else if (k === KEY.BLUE) { e.preventDefault(); e.stopImmediatePropagation(); cycleSleep(); }
    else if (k === KEY.YELLOW && v) {
      e.preventDefault(); e.stopImmediatePropagation();
      v.currentTime = Math.min(v.currentTime + 10, v.duration || Infinity);
      toast('⏩ +10 sekonda');
    }
  }, true);

  /* ---------------- Cikli kryesor ---------------- */
  setInterval(function () {
    skipVisibleAd();
    var id = getVideoId();
    if (id && id !== sbVideo) loadSegments(id);
    var v = getVideo();
    if (v && id) {
      applySpeed(v);
      checkSegments(v);
      checkSleep(v);
    }
  }, 400);

  document.addEventListener('DOMContentLoaded', function () {
    setTimeout(function () { toast('TubeFree aktiv · 🟢 cilësimet'); }, 3000);
  });
})();
