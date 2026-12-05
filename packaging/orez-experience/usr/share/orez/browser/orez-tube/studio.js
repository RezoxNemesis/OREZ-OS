// OREZ Tube in YouTube Studio: snippets for titles and descriptions (your links, credits, a subscribe line),
// and your OREZ notes on the video turned into chapters, inserted where the cursor is.
(() => {
  const { el, local, put, videoId } = OREZ;
  const START = [
    { name: 'Credits', text: 'Made by Vikas with VideoStudio · voices by VolTune' },
    { name: 'Subscribe line', text: 'If this stayed with you, subscribe for the next story.' },
    { name: 'Hashtags', text: '#animation #shortfilm #story' }
  ];
  let box = null, btn = null, menu = null;
  const editable = (n) => n && n.isContentEditable && n.closest('#textbox, ytcp-social-suggestions-textbox, ytcp-mention-textbox');
  document.addEventListener('focusin', (e) => {
    const t = editable(e.target); if (!t) { return; }
    box = t; place();
  }, true);
  document.addEventListener('focusout', () => setTimeout(() => { if (!menu && !editable(document.activeElement)) { btn?.remove(); btn = null; } }, 200), true);
  window.addEventListener('scroll', () => { if (btn) { place(); } }, true);
  function place() {
    if (!box) { return; }
    const r = box.getBoundingClientRect();
    if (!btn) { btn = el('button', { class: 'orez-snip-btn', text: '✎ OREZ snippets', onmousedown: (e) => { e.preventDefault(); toggle(); } }); document.body.append(btn); }
    btn.style.left = Math.max(8, r.right - 160) + 'px'; btn.style.top = Math.max(8, r.top - 40) + 'px';
  }
  function insert(text) { box.focus(); document.execCommand('insertText', false, text); close(); }
  function close() { menu?.remove(); menu = null; }
  async function toggle() {
    if (menu) { close(); return; }
    const snips = await local('snippets', START);
    const id = videoId();
    const notes = id ? await local('notes:' + id, []) : [];
    const fmt = OREZ.fmt;
    const save = (l) => put('snippets', l);
    menu = el('div', { class: 'orez-snip-menu' });
    const r = btn.getBoundingClientRect(); menu.style.left = Math.max(8, r.right - 330) + 'px'; menu.style.top = (r.bottom + 6) + 'px';
    const draw = () => {
      menu.replaceChildren(
        el('h4', { text: 'SNIPPETS' }),
        ...snips.map((s, i) => el('div', { class: 'it', onmousedown: (e) => { e.preventDefault(); if (!e.target.classList.contains('del')) { insert(s.text); } } },
          el('b', { text: s.name }), el('small', { text: s.text.slice(0, 26) + (s.text.length > 26 ? '…' : '') }),
          el('span', { class: 'del', text: '×', title: 'Delete', onmousedown: (e) => { e.preventDefault(); e.stopPropagation(); snips.splice(i, 1); save(snips); draw(); } }))),
        el('hr'),
        el('div', { class: 'it', onmousedown: (e) => { e.preventDefault(); const sel = String(window.getSelection() || '').trim(); if (!sel) { alertish('Select some text in the box first'); return; } snips.push({ name: sel.split('\n')[0].slice(0, 24), text: sel }); save(snips); draw(); } },
          el('b', { text: '+ Save the selected text as a snippet' })),
        notes.length ? el('div', { class: 'it', onmousedown: (e) => { e.preventDefault(); const l = [...notes]; if (l[0].t !== 0) { l.unshift({ t: 0, text: 'Intro' }); } insert('\n' + l.map((n) => fmt(n.t) + ' ' + n.text).join('\n') + '\n'); } },
          el('b', { text: 'Insert chapters from your notes' }), el('small', { text: notes.length + ' notes' })) : el('div', { class: 'it' }, el('small', { text: 'Notes you write on this video on YouTube (Alt+N) can be inserted here as chapters.' })));
    };
    function alertish(t) { menu.prepend(el('div', { class: 'it' }, el('small', { text: t }))); }
    draw(); document.body.append(menu);
  }
  document.addEventListener('mousedown', (e) => { if (menu && !menu.contains(e.target) && e.target !== btn) { close(); } }, true);
})();
