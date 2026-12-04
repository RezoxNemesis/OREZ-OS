// OREZ Glass layout. Run once, by the owner's choice, through Plasma's own scripting.
// It never rewrites the list of pinned apps: the dock is the owner's existing bar, kept with its launchers in their order.
var log = [];
function has(p, type) { var ws = p.widgets(); for (var i = 0; i < ws.length; i++) { if (ws[i].type == type) { return true; } } return false; }
var ps = panels(), dock = null, top = null;
for (var i = 0; i < ps.length; i++) {
    if (has(ps[i], "org.orez.tabs")) { top = ps[i]; }
    if (!dock && (has(ps[i], "org.kde.plasma.icontasks") || has(ps[i], "org.kde.plasma.taskmanager"))) { dock = ps[i]; }
}
if (top) {
    log.push("bars=already");
} else if (!dock) {
    log.push("bars=no-task-bar-found");
} else {
    var kicon = "";
    var gone = { "org.kde.plasma.kickoff": 1, "org.kde.plasma.kicker": 1, "org.kde.plasma.kickerdash": 1, "org.kde.plasma.pager": 1,
                 "org.kde.plasma.systemtray": 1, "org.kde.plasma.digitalclock": 1, "org.kde.plasma.showdesktop": 1,
                 "org.kde.plasma.minimizeall": 1, "org.kde.plasma.marginsseparator": 1, "org.kde.plasma.panelspacer": 1, "org.kde.plasma.trash": 1 };
    var ws = dock.widgets(), rm = [];
    for (var j = 0; j < ws.length; j++) {
        if (gone[ws[j].type]) {
            if (ws[j].type.indexOf("kick") >= 0) { try { ws[j].currentConfigGroup = ["General"]; kicon = String(ws[j].readConfig("icon", "")); } catch (e) { } }
            rm.push(ws[j]);
        }
    }
    for (var k = 0; k < rm.length; k++) { try { rm[k].remove(); } catch (e) { log.push("rm-fail"); } }
    try { dock.location = "bottom"; } catch (e) { }
    try { dock.height = 60; } catch (e) { }
    try { dock.lengthMode = "fit"; } catch (e) { log.push("fit-fail"); }
    try { dock.alignment = "center"; } catch (e) { }
    try { dock.floating = true; } catch (e) { }
    try { dock.hiding = "none"; } catch (e) { }
    try { dock.addWidget("org.kde.plasma.trash"); } catch (e) { }
    try {
        top = new Panel;
        top.location = "top"; top.height = 36;
        try { top.lengthMode = "fill"; } catch (e) { }
        try { top.floating = false; } catch (e) { }
        var ko = top.addWidget("org.kde.plasma.kickoff");
        if (ko && kicon) { ko.currentConfigGroup = ["General"]; ko.writeConfig("icon", kicon); ko.reloadConfig(); }
        try { top.addWidget("org.orez.tabs"); } catch (e) { log.push("tabs-fail"); }
        top.addWidget("org.kde.plasma.panelspacer");
        top.addWidget("org.kde.plasma.systemtray");
        top.addWidget("org.kde.plasma.digitalclock");
        log.push("bars=made");
    } catch (e) { log.push("top-fail:" + e); }
}
var ds = desktops();
for (var d = 0; d < ds.length; d++) {
    var have = {}, dw = ds[d].widgets();
    for (var m = 0; m < dw.length; m++) { have[dw[m].type] = 1; }
    var g = { x: 0, y: 0, width: 1920, height: 1080 };
    try { g = screenGeometry(ds[d].screen); } catch (e) { }
    var W = g.width, H = g.height;
    if (!have["org.orez.home"]) {
        try { ds[d].addWidget("org.orez.home", Math.round(W * 0.085), Math.round(H * 0.09), Math.round(W * 0.60), Math.round(H * 0.62)); log.push("home=added"); }
        catch (e) { try { ds[d].addWidget("org.orez.home"); log.push("home=added-default"); } catch (e2) { log.push("home-fail:" + e2); } }
    }
    if (!have["org.orez.cards"]) {
        try { ds[d].addWidget("org.orez.cards", Math.round(W * 0.775), Math.round(H * 0.09), Math.round(W * 0.205), Math.round(H * 0.50)); log.push("cards=added"); }
        catch (e) { try { ds[d].addWidget("org.orez.cards"); log.push("cards=added-default"); } catch (e2) { log.push("cards-fail:" + e2); } }
    }
}
print(log.join(" "));
