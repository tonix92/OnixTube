/*
 * OnixTube (Android) – injektohet në çdo faqe.
 * Lejon PiP: e zmadhon videon të mbushë gjithë dritaren kur app-i kalon në PiP,
 * dhe i tregon app-it kur luhet ose ndalet një video.
 */
(function () {
  if (window.__onixAndroid) return;
  window.__onixAndroid = true;

  function addStyle() {
    if (document.getElementById('onix-pip-style')) return;
    var st = document.createElement('style');
    st.id = 'onix-pip-style';
    st.textContent =
      'video.onix-pip{position:fixed!important;left:0!important;top:0!important;width:100vw!important;' +
      'height:100vh!important;max-width:none!important;max-height:none!important;z-index:2147483647!important;' +
      'background:#000!important;object-fit:contain!important;transform:none!important;margin:0!important}' +
      'html.onix-pip-mode,html.onix-pip-mode body{overflow:hidden!important}';
    (document.head || document.documentElement).appendChild(st);
  }

  function pick() {
    var list = Array.prototype.slice.call(document.querySelectorAll('video'));
    var playing = list.filter(function (v) { return !v.paused; });
    if (playing.length) return playing[0];
    list.sort(function (a, b) { return b.clientWidth * b.clientHeight - a.clientWidth * a.clientHeight; });
    return list[0] || null;
  }

  window.__onixEnterPiP = function () {
    var v = pick();
    if (!v) return false;
    addStyle();
    v.classList.add('onix-pip');
    document.documentElement.classList.add('onix-pip-mode');
    if (v.paused) { try { v.play(); } catch (e) {} }
    return true;
  };

  window.__onixExitPiP = function () {
    var list = document.querySelectorAll('video.onix-pip');
    for (var i = 0; i < list.length; i++) list[i].classList.remove('onix-pip');
    document.documentElement.classList.remove('onix-pip-mode');
  };

  window.__onixPause = function () {
    var list = document.querySelectorAll('video');
    for (var i = 0; i < list.length; i++) { try { list[i].pause(); } catch (e) {} }
  };

  function report(state) { try { OnixBridge.playing(state); } catch (e) {} }
  document.addEventListener('play', function () { report(true); }, true);
  document.addEventListener('playing', function () { report(true); }, true);
  document.addEventListener('pause', function () { report(false); }, true);
  document.addEventListener('ended', function () { report(false); }, true);
})();
