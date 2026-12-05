// OREZ Tube background: lists the open YouTube tabs for the palette and brings one to the front.
chrome.runtime.onMessage.addListener((m, sender, reply) => {
  if (m.op === 'tabs') {
    chrome.tabs.query({ url: ['*://www.youtube.com/*', '*://studio.youtube.com/*', '*://music.youtube.com/*'] }, (tabs) => {
      reply(tabs.map((t) => ({ id: t.id, windowId: t.windowId, title: t.title || t.url, active: sender.tab && t.id === sender.tab.id })));
    });
    return true;
  }
  if (m.op === 'focus') {
    chrome.tabs.update(m.id, { active: true });
    if (m.win !== undefined) { chrome.windows.update(m.win, { focused: true }); }
  }
  return false;
});
