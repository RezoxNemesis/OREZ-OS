// OREZ Glass layout, version 2: three floating bars along the bottom and the Home desktop.
// Run once, by the owner's choice, through Plasma's own scripting.
// It never rewrites the list of pinned apps: the middle bar is the owner's existing bar, kept with its launchers in their order.
var log = [];
function has(p, type) { var ws = p.widgets(); for (var i = 0; i < ws.length; i++) { if (ws[i].type == type) { return true; } } return false; }
function set(o, k, v) { try { o[k] = v; return true; } catch (e) { log.push(k + "-fail"); return false; } }
function cfg(w, k, v) { try { w.currentConfigGroup = ["General"]; w.writeConfig(k, v); w.reloadConfig(); } catch (e) { log.push("cfg-fail:" + k); } }
var ps = panels(), dock = null, done = false;
for (var i = 0; i < ps.length; i++) { if (has(ps[i], "org.orez.bubble")) { done = true; } }
// the top bar of the first 3.0 build is no longer wanted
for (var t = 0; t < ps.length; t++) { if (has(ps[t], "org.orez.tabs")) { try { ps[t].remove(); log.push("topbar=removed"); } catch (e) { log.push("topbar-rm-fail"); } } }
ps = panels();
for (var d0 = 0; d0 < ps.length; d0++) { if (!dock && (has(ps[d0], "org.kde.plasma.icontasks") || has(ps[d0], "org.kde.plasma.taskmanager"))) { dock = ps[d0]; } }
if (done) {
    log.push("bars=already");
} else if (!dock) {
    log.push("bars=no-task-bar-found");
} else {
    var keep = { "org.kde.plasma.icontasks": 1, "org.kde.plasma.taskmanager": 1 };
    var ws = dock.widgets(), rm = [];
    for (var j = 0; j < ws.length; j++) { if (!keep[ws[j].type]) { rm.push(ws[j]); } }
    for (var k = 0; k < rm.length; k++) { try { rm[k].remove(); } catch (e) { log.push("rm-fail"); } }
    set(dock, "location", "bottom"); set(dock, "height", 64); set(dock, "lengthMode", "fit"); set(dock, "alignment", "center"); set(dock, "floating", true); set(dock, "hiding", "none");
    try { dock.addWidget("org.kde.plasma.trash"); } catch (e) { }
    try {
        var left = new Panel;
        set(left, "location", "bottom"); set(left, "height", 64); set(left, "lengthMode", "fit"); set(left, "alignment", "left"); set(left, "floating", true);
        var ko = left.addWidget("org.kde.plasma.kickoff"); cfg(ko, "icon", "orez-ring");
        var q1 = left.addWidget("org.orez.quick"); cfg(q1, "mode", "search");
        try { left.addWidget("org.kde.plasma.notifications"); } catch (e) { log.push("bell-fail"); }
        var q2 = left.addWidget("org.orez.quick"); cfg(q2, "mode", "control");
        log.push("left=made");
    } catch (e) { log.push("left-fail:" + e); }
    try {
        var right = new Panel;
        set(right, "location", "bottom"); set(right, "height", 64); set(right, "lengthMode", "fit"); set(right, "alignment", "right"); set(right, "floating", true);
        var tray = right.addWidget("org.kde.plasma.systemtray");
        try {   // Wi-Fi, Bluetooth and volume move behind the arrow, because the bubbles replace them on the bar
            var inner = desktopById(tray.readConfig("SystrayContainmentId"));
            inner.currentConfigGroup = ["General"];
            inner.writeConfig("hiddenItems", "org.kde.plasma.networkmanagement,org.kde.plasma.bluetooth,org.kde.plasma.volume");
            inner.reloadConfig();
        } catch (e) { log.push("tray-hide-fail"); }
        var modes = ["wifi", "bt", "vol"];
        for (var m = 0; m < modes.length; m++) { var bw = right.addWidget("org.orez.bubble"); cfg(bw, "mode", modes[m]); }
        right.addWidget("org.kde.plasma.digitalclock");
        log.push("right=made");
    } catch (e) { log.push("right-fail:" + e); }
}
var ds = desktops();
for (var d = 0; d < ds.length; d++) {
    var have = {}, dw = ds[d].widgets();
    for (var n = 0; n < dw.length; n++) { have[dw[n].type] = (have[dw[n].type] || 0) + 1; }
    var g = { x: 0, y: 0, width: 1920, height: 1080 };
    try { g = screenGeometry(ds[d].screen); } catch (e) { }
    var W = g.width, H = g.height, x0 = Math.round(W * 0.03);
    function add(type, x, y, w, h) { try { return ds[d].addWidget(type, x, y, w, h); } catch (e) { try { return ds[d].addWidget(type); } catch (e2) { log.push(type + "-fail"); return null; } } }
    if (!have["org.orez.home"]) { if (add("org.orez.home", Math.round(W * 0.205), Math.round(H * 0.05), Math.round(W * 0.37), Math.round(H * 0.31))) { log.push("home=added"); } }
    if (!have["org.orez.cards"]) { if (add("org.orez.cards", Math.round(W * 0.775), Math.round(H * 0.03), Math.round(W * 0.21), Math.round(H * 0.88))) { log.push("cards=added"); } }
    // Glass folders are not placed here: the owner adds them himself (right-click the ring clock or a card → New glass folder).
    break;   // the first screen only
}
print(log.join(" "));
