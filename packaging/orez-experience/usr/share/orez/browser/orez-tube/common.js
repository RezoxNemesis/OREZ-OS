// OREZ Tube: settings and small helpers shared by the YouTube and YouTube Studio scripts.
const OREZ = (() => {
  const DEFAULTS = {
    look: true,          // the OREZ glass look
    redHour: true,       // the progress bar turns red for the first five minutes of every hour
    noShorts: false,     // hide Shorts everywhere
    theater: true,       // open videos in theatre size
    quality: 'auto',     // auto | hd1080 | hd1440 | highest
    speedMemory: true,   // remember the speed for each channel
    boost: true,         // volume above 100 % with the Up key
    hud: true            // the glass HUD for speed and volume
  };
  const store = (globalThis.chrome && chrome.storage) ? chrome.storage : null;
  async function get() {
    if (!store) { return { ...DEFAULTS }; }
    try { return { ...DEFAULTS, ...(await store.sync.get(DEFAULTS)) }; } catch (e) { return { ...DEFAULTS }; }
  }
  async function set(patch) { if (store) { try { await store.sync.set(patch); } catch (e) { } } }
  async function local(key, fallback) { if (!store) { return fallback; } try { const r = await store.local.get(key); return r[key] === undefined ? fallback : r[key]; } catch (e) { return fallback; } }
  async function put(key, value) { if (store) { try { await store.local.set({ [key]: value }); } catch (e) { } } }
  function fmt(s) {
    s = Math.max(0, Math.floor(s)); const h = Math.floor(s / 3600), m = Math.floor((s % 3600) / 60), r = s % 60;
    return (h ? h + ':' + String(m).padStart(2, '0') : m) + ':' + String(r).padStart(2, '0');
  }
  function el(tag, attrs, ...kids) {
    const e = document.createElement(tag);
    for (const [k, v] of Object.entries(attrs || {})) {
      if (k === 'class') { e.className = v; } else if (k === 'text') { e.textContent = v; } else if (k.startsWith('on')) { e.addEventListener(k.slice(2), v); } else { e.setAttribute(k, v); }
    }
    for (const k of kids) { if (k !== null && k !== undefined) { e.append(k); } }
    return e;
  }
  function videoId(url) { try { const u = new URL(url || location.href); if (u.pathname === '/watch') { return u.searchParams.get('v'); } const m = u.pathname.match(/^\/(?:shorts|video|live)\/([\w-]{6,})/); return m ? m[1] : null; } catch (e) { return null; } }
  return { DEFAULTS, get, set, local, put, fmt, el, videoId };
})();
