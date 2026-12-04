// OREZ Glass fix-ups after the first hardware test (3.0.4). Safe to run more than once.
// 1. The three bars always float and move out of the way of windows (so a maximised window covers the whole screen).
// 2. Wi-Fi, Bluetooth and volume of the tray go behind the arrow; the bubbles replace them. Clock without the date.
// 3. The ring clock moves to the right of the desktop icons instead of sitting on top of them.
var log = [];
function has(p, type) { var ws = p.widgets(); for (var i = 0; i < ws.length; i++) { if (ws[i].type == type) { return true; } } return false; }
function set(o, k, v) { try { o[k] = v; return true; } catch (e) { log.push(k + "-fail"); return false; } }
var ps = panels(), bars = 0;
for (var i = 0; i < ps.length; i++) {
    var p = ps[i];
    if (!(has(p, "org.orez.bubble") || has(p, "org.orez.quick") || has(p, "org.kde.plasma.icontasks") || has(p, "org.kde.plasma.taskmanager"))) { continue; }
    set(p, "floating", true); set(p, "hiding", "dodgewindows"); set(p, "opacity", "translucent"); bars++;
    if (has(p, "org.kde.plasma.icontasks") || has(p, "org.kde.plasma.taskmanager")) { set(p, "height", 76); }   // bigger dock icons
    var ws = p.widgets();
    for (var j = 0; j < ws.length; j++) {
        var w = ws[j];
        if (w.type == "org.kde.plasma.systemtray") {
            var hide = "org.kde.plasma.networkmanagement,org.kde.plasma.bluetooth,org.kde.plasma.volume";
            try {
                // Older Plasma keeps the tray's settings in an inner containment; newer Plasma keeps them on the tray itself.
                w.currentConfigGroup = [];
                var innerId = w.readConfig("SystrayContainmentId");
                var inner = (innerId !== undefined && innerId !== null && String(innerId) !== "" && Number(innerId) > 0) ? desktopById(innerId) : null;
                var target = inner ? inner : w;
                target.currentConfigGroup = ["General"];
                target.writeConfig("hiddenItems", hide);
                target.writeConfig("scaleIconsToFit", false);   // small icons in two rows keep the right bar narrow
                target.reloadConfig();
                log.push(inner ? "tray=ok-inner" : "tray=ok-own");
            } catch (e) { log.push("tray-fail:" + e); }
        } else if (w.type == "org.kde.plasma.digitalclock") {
            try { w.currentConfigGroup = ["Appearance"]; w.writeConfig("showDate", false); w.writeConfig("autoFontAndSize", false); w.writeConfig("fontSize", 13); w.reloadConfig(); log.push("clock=ok"); } catch (e) { log.push("clock-fail"); }
        }
    }
}
log.push("bars=" + bars);
var ds = desktops();
for (var d = 0; d < ds.length; d++) {
    var g = { x: 0, y: 0, width: 1920, height: 1080 };
    try { g = screenGeometry(ds[d].screen); } catch (e) { }
    if (typeof RESIZE_CARDS !== "undefined" && RESIZE_CARDS) {   // 3.1: the cards column is taller (switches, Now Playing, Nexus); tasks are carried over
        var oc = ds[d].widgets("org.orez.cards"), tasks = "[]";
        for (var c = 0; c < oc.length; c++) {
            try { oc[c].currentConfigGroup = ["General"]; var tv = oc[c].readConfig("tasks", "[]"); if (tv && String(tv).length > 2) { tasks = String(tv); } } catch (e) { }
            try { oc[c].remove(); } catch (e) { log.push("cards-rm-fail"); }
        }
        try {
            var nc = ds[d].addWidget("org.orez.cards", Math.round(g.width * 0.775), Math.round(g.height * 0.03), Math.round(g.width * 0.21), Math.round(g.height * 0.88));
            nc.currentConfigGroup = ["General"]; nc.writeConfig("tasks", tasks); nc.reloadConfig(); log.push("cards=resized");
        } catch (e) { log.push("cards-fail:" + e); }
    }
    if (typeof MOVE_HOME === "undefined" || !MOVE_HOME) { break; }
    var old = ds[d].widgets("org.orez.home");
    for (var k = 0; k < old.length; k++) { try { old[k].remove(); } catch (e) { log.push("home-rm-fail"); } }
    try { ds[d].addWidget("org.orez.home", Math.round(g.width * 0.205), Math.round(g.height * 0.05), Math.round(g.width * 0.37), Math.round(g.height * 0.31)); log.push("home=moved"); }
    catch (e) { try { ds[d].addWidget("org.orez.home"); log.push("home=readded-default"); } catch (e2) { log.push("home-fail"); } }
    break;
}
print(log.join(" "));
