const ROWS = [['look', 'OREZ look', 'glass, white bar, soft thumbnails'], ['redHour', 'The red hour', 'the bar turns red at :00–:05'], ['theater', 'Theatre size', 'videos open wide'],
  ['noShorts', 'Hide Shorts', 'home, search and the side menu'], ['speedMemory', 'Speed per channel', 'remembers [ ] speed'], ['boost', 'Volume boost', 'up to 300 % with ↑'], ['hud', 'Glass HUD', 'shows speed and volume']];
(async () => {
  const s = await OREZ.get();
  if (new Date().getMinutes() < 5) { document.querySelector('.moon').classList.add('red'); }
  const box = document.getElementById('opts');
  for (const [k, title, sub] of ROWS) {
    const sw = OREZ.el('div', { class: 'sw' + (s[k] ? ' on' : '') });
    sw.addEventListener('click', () => { s[k] = !s[k]; sw.classList.toggle('on', s[k]); OREZ.set({ [k]: s[k] }); });
    box.append(OREZ.el('div', { class: 'row' }, OREZ.el('div', {}, OREZ.el('span', { text: title }), OREZ.el('small', { text: sub })), sw));
  }
  const q = document.getElementById('quality'); q.value = s.quality; q.addEventListener('change', () => OREZ.set({ quality: q.value }));
})();
