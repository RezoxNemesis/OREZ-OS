// OREZ Mini Window: Meta+M turns the active window into a small always-on-top tile in the bottom-right corner.
// Several mini windows stack upwards. Meta+M on a mini window restores its old place and size.
var saved = {};
function count() { var n = 0; for (var k in saved) { if (saved[k]) n++; } return n; }
function toggleMini() {
    var w = workspace.activeWindow;
    if (!w || !w.normalWindow || !w.resizeable) { return; }
    var id = String(w.internalId);
    if (saved[id]) {
        w.keepAbove = false;
        w.frameGeometry = saved[id];
        saved[id] = null;
        return;
    }
    var area = workspace.clientArea(KWin.PlacementArea, w);
    var g = w.frameGeometry;
    var slot = count();
    saved[id] = { x: g.x, y: g.y, width: g.width, height: g.height };
    var nw = Math.max(w.minSize.width, Math.round(area.width * 0.24));
    var nh = Math.max(w.minSize.height, Math.round(nw * 9 / 16) + 30);
    if (w.maximizeMode !== undefined && w.setMaximize) { w.setMaximize(false, false); }
    var y = area.y + area.height - (nh + 12) * (slot + 1);
    if (y < area.y) { y = area.y; }
    w.frameGeometry = { x: area.x + area.width - nw - 12, y: y, width: nw, height: nh };
    w.keepAbove = true;
}
workspace.windowRemoved.connect(function (w) { if (w) { saved[String(w.internalId)] = null; } });
registerShortcut("OREZ Mini Window", "OREZ: mini window in the corner (toggle)", "Meta+M", toggleMini);
