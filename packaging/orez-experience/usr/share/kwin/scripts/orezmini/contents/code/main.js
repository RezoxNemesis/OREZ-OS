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

// OREZ Float: video windows opened by orez-float (YouTube embed pages) become small tiles that stay on top,
// placed side by side along the bottom, from the right.
var floats = [];
function isFloat(w) {
    var c = String(w.resourceClass || "") + " " + String(w.resourceName || "") + " " + String(w.caption || "");
    return c.indexOf("youtube.com__embed") >= 0 || c.indexOf("youtube.com/embed") >= 0;
}
function placeFloat(w) {
    if (!w || !w.normalWindow || !isFloat(w) || floats.indexOf(String(w.internalId)) >= 0) { return; }
    var area = workspace.clientArea(KWin.PlacementArea, w);
    var nw = Math.max(w.minSize.width, Math.round(area.width * 0.25));
    var nh = Math.max(w.minSize.height, Math.round(nw * 9 / 16) + 30);
    var slot = floats.length;
    var perRow = Math.max(1, Math.floor(area.width / (nw + 12)));
    var col = slot % perRow, row = Math.floor(slot / perRow);
    floats.push(String(w.internalId));
    if (w.setMaximize) { w.setMaximize(false, false); }
    w.frameGeometry = { x: area.x + area.width - (nw + 12) * (col + 1), y: area.y + area.height - (nh + 12) * (row + 1), width: nw, height: nh };
    w.keepAbove = true;
}
workspace.windowAdded.connect(function (w) {
    if (!w) { return; }
    placeFloat(w);
    // the page title arrives a moment after the window does
    if (w.captionChanged) { w.captionChanged.connect(function () { placeFloat(w); }); }
});
workspace.windowRemoved.connect(function (w) { if (!w) { return; } var i = floats.indexOf(String(w.internalId)); if (i >= 0) { floats.splice(i, 1); } });
