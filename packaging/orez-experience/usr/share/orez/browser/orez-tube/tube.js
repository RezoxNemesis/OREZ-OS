// OREZ Tube on youtube.com (isolated world). Look, keys, HUD, notes, palette, search filters, focus and cinema modes.
// Keys:  Alt+K palette   [ ] speed (\ resets)   Alt+N notes   Alt+Z focus   Alt+C cinema   Alt+S save frame   Alt+L loop A→B→off
//        Up above 100 % boosts the volume (up to 300 %), Shift+wheel on the player changes the volume.
(() => {
  if (window.__orezTube) { return; }
  window.__orezTube = true;
  const { get, set, local, put, fmt, el, videoId } = OREZ;
  const root = document.documentElement;
  let S = { ...OREZ.DEFAULTS };

  // ------------------------------------------------------------ settings -> classes on <html>
  function apply() {
    root.classList.toggle('orez', !!S.look);
    if (S.look && !root.hasAttribute('dark')) { root.setAttribute('dark', 'true'); }   // OREZ is always night: YouTube's own dark theme under the glass
    root.classList.toggle('orez-noshorts', !!S.noShorts);
    root.dataset.orezQuality = S.quality;
    root.dataset.orezTheater = S.theater ? '1' : '0';
    redHour();
  }
  new MutationObserver(() => { if (S.look && !root.hasAttribute('dark')) { root.setAttribute('dark', 'true'); } }).observe(root, { attributes: true, attributeFilter: ['dark'] });
  function redHour() { root.classList.toggle('orez-red', !!(S.look && S.redHour && new Date().getMinutes() < 5)); }
  setInterval(redHour, 20000);
  apply();
  get().then((s) => { S = s; apply(); });
  if (chrome.storage) { chrome.storage.onChanged.addListener((ch, area) => { if (area === 'sync') { for (const k in ch) { S[k] = ch[k].newValue; } apply(); } }); }

  const video = () => document.querySelector('#movie_player video, video.html5-main-video');
  const player = () => document.querySelector('#movie_player');
  const typing = (t) => t && (t.isContentEditable || /^(INPUT|TEXTAREA|SELECT)$/.test(t.tagName));

  // ------------------------------------------------------------ HUD: a glass pill over the player
  let hudTimer = 0;
  function hud(text) {
    if (!S.hud) { return; }
    const p = player(); if (!p) { return; }
    let h = p.querySelector('.orez-hud');
    if (!h) { h = el('div', { class: 'orez-hud' }); p.append(h); }
    h.textContent = text; h.classList.add('on');
    clearTimeout(hudTimer); hudTimer = setTimeout(() => h.classList.remove('on'), 900);
  }

  // ------------------------------------------------------------ speed (remembered per channel)
  const channel = () => (document.querySelector('ytd-watch-metadata ytd-channel-name a, #owner ytd-channel-name a, ytd-video-owner-renderer #channel-name a') || {}).textContent?.trim() || '';
  async function setSpeed(r, remember) {
    const v = video(); if (!v) { return; }
    r = Math.round(Math.max(0.25, Math.min(4, r)) * 100) / 100; v.playbackRate = r; hud(r.toFixed(2).replace(/0$/, '') + '×');
    if (remember && S.speedMemory && channel()) { const m = await local('speeds', {}); if (r === 1) { delete m[channel()]; } else { m[channel()] = r; } put('speeds', m); }
  }
  async function restoreSpeed() {
    if (!S.speedMemory) { return; }
    const v = video(), c = channel(); if (!v || !c) { return; }
    const m = await local('speeds', {}); if (m[c] && Math.abs(v.playbackRate - m[c]) > 0.01) { v.playbackRate = m[c]; hud(m[c] + '×  ·  ' + c); }
  }

  // ------------------------------------------------------------ volume boost (Web Audio gain above 100 %)
  let ctx = null, gain = null, boostOf = null;
  function boost(level) {
    const v = video(); if (!v || !S.boost) { return; }
    try {
      if (boostOf !== v) { ctx = ctx || new AudioContext(); const src = ctx.createMediaElementSource(v); gain = ctx.createGain(); src.connect(gain).connect(ctx.destination); boostOf = v; }
      ctx.resume(); gain.gain.value = level; hud('🔊 ' + Math.round(level * 100) + '%');
    } catch (e) { hud('🔊 100%'); }
  }
  const boosted = () => (gain && boostOf === video()) ? gain.gain.value : 1;

  // ------------------------------------------------------------ loop A -> B
  let loopA = null, loopB = null;
  function loopKey() {
    const v = video(); if (!v) { return; }
    if (loopA === null) { loopA = v.currentTime; hud('Loop from ' + fmt(loopA)); }
    else if (loopB === null) { loopB = Math.max(loopA + 0.5, v.currentTime); hud('Loop ' + fmt(loopA) + ' → ' + fmt(loopB)); }
    else { loopA = loopB = null; hud('Loop off'); }
  }
  document.addEventListener('timeupdate', (e) => { const v = e.target; if (loopB !== null && v === video() && v.currentTime >= loopB) { v.currentTime = loopA; } }, true);

  // ------------------------------------------------------------ save the current frame as a picture
  function saveFrame() {
    const v = video(); if (!v || !v.videoWidth) { return; }
    const c = el('canvas'); c.width = v.videoWidth; c.height = v.videoHeight; c.getContext('2d').drawImage(v, 0, 0);
    c.toBlob((b) => { const a = el('a', { href: URL.createObjectURL(b), download: (document.title.replace(/ - YouTube$/, '').replace(/[\\/:*?"<>|]+/g, ' ').trim() || 'frame') + ' ' + fmt(v.currentTime).replace(/:/g, '-') + '.png' }); a.click(); setTimeout(() => URL.revokeObjectURL(a.href), 4000); hud('Frame saved'); }, 'image/png');
  }

  // ------------------------------------------------------------ cinema: everything but the player fades to black
  function cinema() {
    let c = document.querySelector('.orez-cinema-veil');
    if (c) { c.classList.remove('on'); setTimeout(() => c.remove(), 400); root.classList.remove('orez-cinema'); return; }
    c = el('div', { class: 'orez-cinema-veil', onclick: cinema }); document.body.append(c); root.classList.add('orez-cinema'); requestAnimationFrame(() => c.classList.add('on'));
  }
  function focusMode() { const on = !root.classList.contains('orez-focus'); root.classList.toggle('orez-focus', on); toast(on ? 'Focus: no recommendations, comments or end cards' : 'Focus off'); }

  function toast(t) {
    let n = document.querySelector('.orez-toast'); if (!n) { n = el('div', { class: 'orez-toast' }); document.body.append(n); }
    n.textContent = t; n.classList.add('on'); clearTimeout(n._t); n._t = setTimeout(() => n.classList.remove('on'), 1800);
  }

  // ------------------------------------------------------------ notes: timestamped, per video, copy as chapters
  async function notes(open) {
    let d = document.querySelector('.orez-notes');
    if (d && open !== true) { d.classList.remove('on'); setTimeout(() => d.remove(), 300); return; }
    const id = videoId(); if (!id) { toast('Open a video to write notes on it'); return; }
    if (!d) {
      d = el('div', { class: 'orez-notes' }); document.body.append(d);
    }
    const key = 'notes:' + id;
    let list = await local(key, []);
    const save = () => { if (list.length) { put(key, list); } else if (chrome.storage) { chrome.storage.local.remove(key); } put('notesIndex:' + id, document.title.replace(/ - YouTube$/, '')); };
    const draw = () => {
      d.replaceChildren(
        el('div', { class: 'orez-notes-head' }, el('b', { text: 'Notes' }), el('span', { text: document.title.replace(/ - YouTube$/, '') }),
          el('button', { class: 'orez-x', text: '×', title: 'Close (Alt+N)', onclick: () => notes() })),
        input,
        el('div', { class: 'orez-notes-list' }, ...(list.length ? list.map((n, i) => el('div', { class: 'orez-note' },
          el('button', { class: 'orez-t', text: fmt(n.t), title: 'Jump there', onclick: () => { const v = video(); if (v) { v.currentTime = n.t; v.play(); } } }),
          el('span', { text: n.text }),
          el('button', { class: 'orez-del', text: '×', title: 'Delete', onclick: () => { list.splice(i, 1); save(); draw(); } }))) : [el('div', { class: 'orez-empty', text: 'Type and press Enter: the note is pinned to the moment in the video. Click a time to jump back.' })])),
        el('div', { class: 'orez-notes-foot' },
          el('button', { text: 'Copy as chapters', title: 'For a description: 0:00 Intro …', onclick: () => copy(chapters(list), 'Chapters copied') }),
          el('button', { text: 'Copy all', onclick: () => copy(list.map((n) => fmt(n.t) + '  ' + n.text).join('\n'), 'Notes copied') })));
      input.focus();
    };
    const input = el('textarea', { class: 'orez-notes-in', rows: '2', placeholder: 'A note at ' + fmt(video()?.currentTime || 0) + '…' });
    input.addEventListener('keydown', (e) => {
      e.stopPropagation();
      if (e.key === 'Enter' && !e.shiftKey && input.value.trim()) { e.preventDefault(); list.push({ t: Math.floor(video()?.currentTime || 0), text: input.value.trim() }); list.sort((a, b) => a.t - b.t); input.value = ''; save(); draw(); }
      if (e.key === 'Escape') { notes(); }
    });
    input.addEventListener('focus', () => { input.placeholder = 'A note at ' + fmt(video()?.currentTime || 0) + '…'; });
    draw(); requestAnimationFrame(() => d.classList.add('on'));
  }
  function chapters(list) { const l = [...list]; if (!l.length || l[0].t !== 0) { l.unshift({ t: 0, text: 'Intro' }); } return l.map((n) => fmt(n.t) + ' ' + n.text).join('\n'); }
  function copy(text, msg) { navigator.clipboard.writeText(text).then(() => toast(msg), () => toast('Could not copy')); }

  // ------------------------------------------------------------ search filters (YouTube's own "sp" filter code, built here so filters combine)
  const F = { date: { label: ['Any time', 'Last hour', 'Today', 'This week', 'This month', 'This year'], tag: 0x08 },
              len: { label: ['Any length', 'Under 4 min', 'Over 20 min', '4–20 min'], tag: 0x18 } };
  const FEAT = [['4K', 0x70], ['HD', 0x20], ['Subtitles', 0x28], ['Live', 0x40]];
  function parseSp(sp) {
    const o = { date: 0, len: 0, feat: new Set() };
    try { const b = atob(decodeURIComponent(sp || '')); if (b.charCodeAt(0) !== 0x12) { return o; } const n = b.charCodeAt(1);
      for (let i = 2; i < 2 + n; i += 2) { const t = b.charCodeAt(i), v = b.charCodeAt(i + 1); if (t === 0x08) { o.date = v; } else if (t === 0x18) { o.len = v; } else { o.feat.add(t); } } } catch (e) { }
    return o;
  }
  function makeSp(o) {
    const bytes = []; if (o.date) { bytes.push(0x08, o.date); } if (o.len) { bytes.push(0x18, o.len); } for (const t of o.feat) { bytes.push(t, 1); }
    return bytes.length ? encodeURIComponent(btoa(String.fromCharCode(0x12, bytes.length, ...bytes))) : '';
  }
  function searchUrl(q, o) { const sp = o ? makeSp(o) : ''; return '/results?search_query=' + encodeURIComponent(q) + (sp ? '&sp=' + sp : ''); }
  function filterBar() {
    document.querySelector('.orez-filters')?.remove();
    if (location.pathname !== '/results') { return; }
    const u = new URL(location.href), q = u.searchParams.get('search_query') || '', o = parseSp(u.searchParams.get('sp'));
    rememberSearch(q);
    const go = (p) => { location.href = searchUrl(q, p); };
    const chip = (text, on, fn) => el('button', { class: 'orez-chip' + (on ? ' on' : ''), text, onclick: fn });
    const bar = el('div', { class: 'orez-filters' },
      ...F.date.label.map((t, i) => chip(t, o.date === i, () => go({ ...o, date: i }))), el('i'),
      ...F.len.label.map((t, i) => chip(t, o.len === i, () => go({ ...o, len: i }))), el('i'),
      ...FEAT.map(([t, tag]) => chip(t, o.feat.has(tag), () => { const f = new Set(o.feat); if (f.has(tag)) { f.delete(tag); } else { f.add(tag); } go({ ...o, feat: f }); })));
    const host = document.querySelector('ytd-search #header-container, ytd-search ytd-section-list-renderer #header, ytd-search #container');
    if (host) { host.prepend(bar); } else { document.body.append(bar); bar.classList.add('floating'); }
  }
  async function rememberSearch(q) {
    q = (q || '').trim(); if (!q) { return; }
    const l = (await local('searches', [])).filter((x) => x.toLowerCase() !== q.toLowerCase()); l.unshift(q); put('searches', l.slice(0, 30));
  }

  // ------------------------------------------------------------ the palette (Alt+K): switch tabs, search with filters, go places, act
  const PLACES = [['Home', '/'], ['Subscriptions', '/feed/subscriptions'], ['History', '/feed/history'], ['Watch later', '/playlist?list=WL'], ['Liked videos', '/playlist?list=LL'], ['Playlists', '/feed/playlists'], ['YouTube Studio', 'https://studio.youtube.com/']];
  async function palette() {
    if (document.querySelector('.orez-pal')) { closePal(); return; }
    const tabs = await new Promise((r) => { try { chrome.runtime.sendMessage({ op: 'tabs' }, (x) => r(chrome.runtime.lastError ? [] : (x || []))); } catch (e) { r([]); } });
    const searches = await local('searches', []);
    const box = el('div', { class: 'orez-pal' });
    const veil = el('div', { class: 'orez-pal-veil', onclick: closePal });
    const inp = el('input', { class: 'orez-pal-in', placeholder: 'Search YouTube, switch tabs, go to…   (try "w: query" for this week, "l: query" for long videos)' });
    const ul = el('div', { class: 'orez-pal-list' });
    box.append(inp, ul); document.body.append(veil, box);
    let items = [], sel = 0;
    const acts = [['Notes on this video', 'Alt+N', () => notes(true)], ['Focus mode', 'Alt+Z', focusMode], ['Cinema', 'Alt+C', cinema], ['Save this frame', 'Alt+S', saveFrame], ['Loop A → B', 'Alt+L', loopKey], ['Picture in picture', '', () => video()?.requestPictureInPicture?.()]];
    const prefix = { 'w:': { date: 3 }, 't:': { date: 2 }, 'm:': { date: 4 }, 'l:': { len: 2 }, 's:': { len: 1 }, '4k:': { feat: new Set([0x70]) } };
    function build() {
      const q = inp.value.trim(), lq = q.toLowerCase(); items = [];
      let p = null, qq = q; for (const k in prefix) { if (lq.startsWith(k)) { p = { date: 0, len: 0, feat: new Set(), ...prefix[k] }; qq = q.slice(k.length).trim(); } }
      if (qq) { items.push({ kind: 'Search', text: qq + (p ? '  ·  ' + (p.date ? F.date.label[p.date] : p.len ? F.len.label[p.len] : '4K') : ''), run: () => { location.href = searchUrl(qq, p); } }); }
      if (qq && !p) { items.push({ kind: 'Search', text: qq + '  ·  This week', run: () => { location.href = searchUrl(qq, { date: 3, len: 0, feat: new Set() }); } }); items.push({ kind: 'Search', text: qq + '  ·  Over 20 min', run: () => { location.href = searchUrl(qq, { date: 0, len: 2, feat: new Set() }); } }); }
      const m = (s) => !lq || s.toLowerCase().includes(lq);
      for (const t of tabs) { if (!t.active && m(t.title)) { items.push({ kind: 'Tab', text: t.title.replace(/ - YouTube$/, ''), run: () => chrome.runtime.sendMessage({ op: 'focus', id: t.id, win: t.windowId }) }); } }
      for (const s of searches) { if (m(s) && s.toLowerCase() !== lq) { items.push({ kind: 'Recent', text: s, run: () => { location.href = searchUrl(s); } }); } }
      for (const [n, u] of PLACES) { if (m(n)) { items.push({ kind: 'Go', text: n, run: () => { location.href = u; } }); } }
      for (const [n, k, f] of acts) { if (m(n)) { items.push({ kind: 'Do', text: n, key: k, run: f }); } }
      items = items.slice(0, 14); sel = 0; draw();
    }
    function draw() { ul.replaceChildren(...items.map((it, i) => el('div', { class: 'orez-pal-item' + (i === sel ? ' sel' : ''), onmousedown: (e) => { e.preventDefault(); closePal(); it.run(); } }, el('em', { text: it.kind }), el('span', { text: it.text }), it.key ? el('kbd', { text: it.key }) : null))); }
    inp.addEventListener('input', build);
    inp.addEventListener('keydown', (e) => {
      e.stopPropagation();
      if (e.key === 'Escape') { closePal(); }
      else if (e.key === 'ArrowDown') { sel = Math.min(items.length - 1, sel + 1); draw(); e.preventDefault(); }
      else if (e.key === 'ArrowUp') { sel = Math.max(0, sel - 1); draw(); e.preventDefault(); }
      else if (e.key === 'Enter' && items[sel]) { const it = items[sel]; closePal(); it.run(); }
    });
    build(); requestAnimationFrame(() => { box.classList.add('on'); veil.classList.add('on'); inp.focus(); });
  }
  function closePal() { document.querySelectorAll('.orez-pal, .orez-pal-veil').forEach((n) => { n.classList.remove('on'); setTimeout(() => n.remove(), 200); }); }

  // ------------------------------------------------------------ keys
  window.addEventListener('keydown', (e) => {
    const k = e.key, t = e.target;
    if (e.altKey && !e.ctrlKey && !e.metaKey) {
      const map = { k: palette, n: notes, z: focusMode, c: cinema, s: saveFrame, l: loopKey };
      const f = map[k.toLowerCase()]; if (f && !(typing(t) && k.toLowerCase() !== 'k' && k.toLowerCase() !== 'n')) { e.preventDefault(); e.stopPropagation(); f(); return; }
    }
    if (typing(t) || e.ctrlKey || e.altKey || e.metaKey) { return; }
    const v = video(); if (!v || location.pathname !== '/watch') { return; }
    if (k === ']') { setSpeed(v.playbackRate + (v.playbackRate >= 2 ? 0.25 : 0.1), true); e.preventDefault(); e.stopPropagation(); }
    else if (k === '[') { setSpeed(v.playbackRate - (v.playbackRate > 2 ? 0.25 : 0.1), true); e.preventDefault(); e.stopPropagation(); }
    else if (k === '\\') { setSpeed(1, true); e.preventDefault(); e.stopPropagation(); }
    else if (k === 'ArrowUp' && S.boost && v.volume >= 0.999 && !v.muted && document.activeElement?.closest?.('#movie_player, body')) {
      const b = boosted(); if (b < 3) { boost(Math.min(3, b + 0.25)); } e.preventDefault(); e.stopPropagation();
    } else if (k === 'ArrowDown' && boosted() > 1) { boost(Math.max(1, boosted() - 0.25)); e.preventDefault(); e.stopPropagation(); }
  }, true);
  // Shift + wheel over the player (or any wheel in full screen): volume
  window.addEventListener('wheel', (e) => {
    const p = player(); if (!p || !p.contains(e.target) || !(e.shiftKey || document.fullscreenElement)) { return; }
    const v = video(); if (!v) { return; }
    e.preventDefault(); e.stopPropagation();
    const step = (e.deltaY || e.deltaX) < 0 ? 0.05 : -0.05;
    if (boosted() > 1 && step < 0) { boost(Math.max(1, boosted() - 0.25)); return; }
    v.muted = false; v.volume = Math.max(0, Math.min(1, v.volume + step)); hud('🔊 ' + Math.round(v.volume * 100) + '%');
  }, { capture: true, passive: false });

  // ------------------------------------------------------------ comment drafts survive a reload or a closed tab
  document.addEventListener('input', (e) => {
    const box = e.target.closest?.('ytd-commentbox #contenteditable-root, #contenteditable-root'); const id = videoId();
    if (box && id) { put('draft:' + id, box.innerText); }
  }, true);
  document.addEventListener('focusin', async (e) => {
    const box = e.target.closest?.('ytd-commentbox #contenteditable-root'); const id = videoId();
    if (!box || !id || box.innerText.trim()) { return; }
    const d = await local('draft:' + id, ''); if (!d.trim()) { return; }
    const chip = el('button', { class: 'orez-chip orez-draft', text: '↺ Your unsent comment', onmousedown: (ev) => { ev.preventDefault(); box.focus(); document.execCommand('insertText', false, d); chip.remove(); } });
    box.closest('ytd-commentbox')?.prepend(chip); setTimeout(() => chip.remove(), 15000);
  }, true);
  document.addEventListener('click', (e) => { const b = e.target.closest?.('ytd-commentbox #submit-button'); const id = videoId(); if (b && id && chrome.storage) { chrome.storage.local.remove('draft:' + id); } }, true);

  // ------------------------------------------------------------ every page change inside YouTube
  function onPage() {
    loopA = loopB = null; filterBar();
    if (location.pathname === '/watch') { setTimeout(restoreSpeed, 1500); }
    if (document.querySelector('.orez-notes') && !videoId()) { notes(); } else if (document.querySelector('.orez-notes')) { notes(true); }
  }
  document.addEventListener('yt-navigate-finish', onPage);
  window.addEventListener('load', onPage);
})();
