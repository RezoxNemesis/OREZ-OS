// OREZ Tube, page side (runs in YouTube's own page so it can use the player's API): theatre size and quality.
(() => {
  if (window.__orezTubePage) { return; }
  window.__orezTubePage = true;
  const root = document.documentElement;
  let done = '';
  function tune() {
    const id = new URL(location.href).searchParams.get('v');
    if (location.pathname !== '/watch' || !id || done === id) { return; }
    const p = document.getElementById('movie_player');
    if (!p || typeof p.getAvailableQualityLevels !== 'function') { return; }
    const levels = p.getAvailableQualityLevels() || [];
    if (!levels.length) { return; }
    done = id;
    const want = root.dataset.orezQuality || 'auto';
    if (want !== 'auto') {
      const order = ['highres', 'hd2160', 'hd1440', 'hd1080', 'hd720', 'large', 'medium', 'small', 'tiny'];
      const cap = want === 'highest' ? 0 : order.indexOf(want);
      const q = levels.find((l) => order.indexOf(l) >= cap) || levels[0];
      try { p.setPlaybackQualityRange(q, q); } catch (e) { }
      try { p.setPlaybackQuality(q); } catch (e) { }
    }
    const flexy = document.querySelector('ytd-watch-flexy');
    if (root.dataset.orezTheater === '1' && flexy && !flexy.hasAttribute('theater') && !flexy.hasAttribute('fullscreen')) {
      document.querySelector('.ytp-size-button')?.click();
    }
  }
  document.addEventListener('yt-navigate-finish', () => { done = ''; });
  setInterval(tune, 1000);
})();
