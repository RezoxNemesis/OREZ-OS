import QtQuick

// OREZ Island: a small glass pill at the top of the screen that says what is happening right now,
// and opens into a control panel for everything that is playing (music, or a video in the background) and a timer.
// Pure QtQuick. The window around it is IslandDialog.qml.
Item {
    id: i
    property var players: []                     // from orez-live: [{id, app, title, artist, art, playing, pos, len, seek, next, vol}]
    property var timer: ({})                     // {active, left, total, label}
    property var toggles: ({})
    property var notices: []
    property real gpu: 0
    property int busyFor: 0                      // seconds the GPU has been above 85 %
    property bool fullscreen: false              // the window in front fills the whole screen (a film, a game)
    property bool maximized: false               // the window in front is maximised: the Island shrinks so it does not sit on its tabs
    property string frontTitle: ""               // title and app of the window in front, and all windows that are not minimised
    property string frontApp: ""
    property var openWins: []
    property int woken: 0                        // seconds the pill stays out after the black block was clicked
    property bool expanded: false
    property bool covered: false                 // a window's title bar lies under the Island
    property bool edgeNear: false                // ...and its close/minimise buttons are right under the middle of the screen (two windows side by side)
    property string dismissed: ""                // the thing the user closed with the x; it stays away until something else happens
    property bool grow: false                    // the last change of form made it bigger (it springs open) or smaller (it settles)
    property int chimeLeft: 0                    // seconds the hour chime still shows
    property int lastChime: -1
    property var clock: new Date()
    property bool redMin: false                  // the first five minutes of the hour: the red moon is up
    property var game: ({})                      // from orez-live: {on, since, title, temp, util, memUsed, memTotal}
    property var opts: ({})                      // OREZ settings: hud, gameAuto, brief, h24
    property var summary: null                   // the game that just ended: {title, minutes, todayMinutes}
    property int summaryLeft: 0
    property var brief: null                     // the morning brief: {title, sub}
    property int briefLeft: 0
    readonly property bool h24: opts.h24 === true
    readonly property color accent: (opts.accent && String(opts.accent).length === 7) ? opts.accent : "#ffffff"   // OREZ Studio > Look > Accent
    signal playerAct(string id, string what, string arg)
    signal timerAct(string what, string arg)
    signal act(string cmd)

    // ---- clocks, in seconds. drift = since the last data arrived, so progress keeps moving between two polls
    property real drift: 0
    property int pausedFor: 0                    // how long the main player has been paused
    property int announce: 0                     // a new song or video shows the whole pill for a few seconds
    property int away: 99                        // since the mouse left the Island
    property int noteLeft: 0
    property int creatorLeft: 0
    property string lastTrack: ""
    property string lastNote: ""
    property bool lastCreator: false
    onPlayersChanged: drift = 0
    HoverHandler { id: hover; onHoveredChanged: if (hovered) { i.away = 0; } }
    Timer {
        interval: 1000; running: true; repeat: true
        onTriggered: {
            i.drift += 1;
            var d = new Date(); if (d.getMinutes() === 0 && d.getSeconds() < 4 && i.lastChime !== d.getHours()) { i.lastChime = d.getHours(); i.clock = d; i.chimeLeft = 9; if (!i.fullscreen && i.game.on !== true) { i.act("orez-chime play"); } }
            if (i.chimeLeft > 0) { i.chimeLeft -= 1; }
            i.redMin = d.getMinutes() < 5;
            i.pausedFor = (i.main && !i.main.playing) ? i.pausedFor + 1 : 0;
            if (i.announce > 0) { i.announce -= 1; }
            if (i.noteLeft > 0) { i.noteLeft -= 1; }
            if (i.creatorLeft > 0) { i.creatorLeft -= 1; }
            if (i.summaryLeft > 0) { i.summaryLeft -= 1; }
            if (i.briefLeft > 0 && !hover.hovered) { i.briefLeft -= 1; }
            i.away = hover.hovered ? 0 : i.away + 1;
            if (i.woken > 0 && !hover.hovered) { i.woken -= 1; }
            if (i.expanded && i.away >= 5) { i.expanded = false; }      // the panel folds back 5 s after the mouse leaves
        }
    }

    function hm(min) { min = Math.max(0, Math.round(min)); return min >= 60 ? Math.floor(min / 60) + " h " + (min % 60) + " min" : min + " min"; }
    function hourText(d) { var h = d.getHours(); if (i.h24) { return (h < 10 ? "0" : "") + h; } h = h % 12; return String(h === 0 ? 12 : h); }
    readonly property int playMin: game.on === true ? Math.max(0, Math.floor((clock2.getTime() / 1000 - (game.since || 0)) / 60)) : 0
    property var clock2: new Date()
    Timer { interval: 30000; running: i.game.on === true; repeat: true; onTriggered: i.clock2 = new Date() }
    onGameChanged: clock2 = new Date()
    function showSummary(s) { summary = s; summaryLeft = 12; dismissed = ""; }
    function showBrief(b) { brief = b; briefLeft = 12; dismissed = ""; }
    function fmt(s) { s = Math.max(0, Math.round(s)); var m = Math.floor(s / 60), r = s % 60; return m + ":" + (r < 10 ? "0" : "") + r; }
    function posOf(p) { return Math.min(p.len > 0 ? p.len : 1e9, p.pos + (p.playing ? drift : 0)); }
    readonly property var main: players.length > 0 ? players[0] : null
    onMainChanged: { var k = main ? main.id + "|" + main.title : ""; if (k !== lastTrack) { lastTrack = k; if (main && main.playing) { announce = 5; } } }
    readonly property var note: { for (var k = 0; k < notices.length; k++) { if (String(notices[k].t).indexOf("update ready") >= 0) { return notices[k]; } } return null; }
    onNoteChanged: { var k = note ? String(note.t) : ""; if (k !== lastNote) { lastNote = k; noteLeft = note ? 14 : 0; } }
    onTogglesChanged: { var c = toggles.creator === true; if (c && !lastCreator) { creatorLeft = 8; } lastCreator = c; }
    onFullscreenChanged: if (fullscreen) { expanded = false; }
    onExpandedChanged: if (expanded) { away = 0; }
    onFrontTitleChanged: if (expanded && away >= 2) { expanded = false; }      // you went to work in another window: the panel folds
    readonly property string key: item ? item.kind + "|" + item.title : ""
    readonly property string kind: item ? item.kind : ""
    onKeyChanged: if (dismissed !== "" && key !== "" && key !== dismissed) { dismissed = ""; }

    // What the Island has to say right now, or null. Things that are over step aside by themselves:
    // paused for 20 s -> gone until it plays again; an update note shows 14 s; Creator Mode 8 s.
    readonly property var item: {
        if (chimeLeft > 0) { var hh = hourText(clock); var ap = i.h24 ? "" : (clock.getHours() < 12 ? " AM" : " PM"); return { kind: "hour", ring: 1, title: '<font color="#ff3b30"><b>' + hh + '</b></font>:00' + ap, sub: "the red moon is up  ·  until " + hh + ":05", glyph: "◐", short: hh + ":00" }; }   // on the stroke of every hour, the hour in red
        if (game.on === true && fullscreen && opts.hud !== false) { return { kind: "hud", ring: (game.util || gpu) / 100, title: "Game", sub: "", glyph: "", short: hudText }; }   // over a full-screen game: a tiny glass HUD
        if (summary && summaryLeft > 0) { return { kind: "summary", ring: 1, title: "You played " + hm(summary.minutes), sub: (summary.title ? summary.title + "  ·  " : "") + "today " + hm(summary.todayMinutes || summary.minutes), glyph: "🎮", short: hm(summary.minutes) }; }
        if (timer.active === true) { var left = Math.max(0, (timer.left || 0) - drift); return { kind: "timer", ring: timer.total > 0 ? 1 - left / timer.total : 0, title: timer.label || "Timer", sub: fmt(left) + " left", glyph: "⏱", short: fmt(left) }; }
        if (game.on === true) { return { kind: "game", ring: (game.util || gpu) / 100, title: "Game Mode  ·  " + hm(playMin), sub: (game.title ? game.title + "  ·  " : "") + "full power, notifications quiet" + (game.temp ? "  ·  GPU " + game.temp + "°C" : ""), glyph: "🎮", short: hm(playMin) }; }
        if (brief && briefLeft > 0) { return { kind: "brief", ring: 1, title: brief.title, sub: brief.sub, glyph: "☀", short: "" }; }
        if (busyFor >= 45) { return { kind: "work", ring: gpu / 100, title: "Heavy work on the GPU", sub: Math.round(gpu) + "% for " + (busyFor >= 120 ? Math.round(busyFor / 60) + " min" : busyFor + " s"), glyph: String(Math.round(gpu)), short: Math.round(gpu) + "%" }; }
        if (main && (main.playing || pausedFor < 20 || expanded)) { return { kind: "media", ring: main.len > 0 ? Math.min(1, posOf(main) / main.len) : 0, title: main.title, sub: (main.artist ? main.artist + "  ·  " : "") + main.app + (main.playing ? "" : "  ·  paused"), glyph: "♪", short: "" }; }
        if (note && noteLeft > 0) { return { kind: "note", ring: 1, title: note.t, sub: "click to install", glyph: "↓", cmd: note.c, short: "" }; }
        if (toggles.creator === true && creatorLeft > 0) { return { kind: "creator", ring: 1, title: "Creator Mode is on", sub: "full power, no sleep", glyph: "⚡", short: "" }; }
        return null;
    }
    // Is the thing that plays on screen? A browser counts only when the window's title carries the track (so another tab does not count).
    function shows(title, app) {
        if (!main) { return false; }
        var t = String(main.title || "").toLowerCase().substring(0, 28), wt = String(title).toLowerCase(), wa = String(app).toLowerCase(), pa = String(main.app || "").toLowerCase();
        if (t.length >= 4 && wt.indexOf(t) >= 0) { return true; }
        if (/brave|chrom|firefox|edge|vivaldi|opera|browser/.test(pa)) { return false; }
        var first = pa.split(" ")[0];
        return first.length >= 3 && wa.indexOf(first) >= 0;
    }
    readonly property bool playerOnScreen: {
        if (!main) { return false; }
        if (shows(frontTitle, frontApp)) { return true; }                 // it is the window in front
        if (maximized) { return false; }                                  // something else covers the screen
        for (var k = 0; k < openWins.length; k++) { if (shows(openWins[k].title, openWins[k].app)) { return true; } }   // open beside other windows
        return false;
    }
    // hidden: nothing to say, or a full-screen window is in front.
    // block: the black block at the top. It rests there while what plays is on screen itself, or while a maximised window is in front. A click brings the pill back.
    // sliver: a thin line on the screen's edge. Two windows side by side put their buttons under the middle of the screen; nothing may sit on them.
    // The pill never comes out by itself over a window: a new song only makes the block or the line pulse. On a free desktop the pill folds to the block after 25 quiet seconds.
    readonly property bool tight: covered && edgeNear
    readonly property bool calm: item !== null && item.kind === "media" && announce === 0 && away >= 25
    readonly property bool resting: item !== null && item.kind !== "note" && woken === 0
        && ((item.kind === "media" && playerOnScreen) || maximized || covered || calm)
    readonly property string hudText: (game.util !== undefined ? game.util : Math.round(gpu)) + "%" + (game.temp ? "  " + game.temp + "°" : "") + "  " + hm(playMin)
    readonly property string mode: expanded ? "panel" : (item !== null && item.kind === "hud") ? "mini"
        : (item === null || fullscreen || (dismissed !== "" && dismissed === key)) ? "hidden"
        : (tight && woken === 0 && item.kind !== "note") ? "sliver" : resting ? "mini" : "pill"
    property string shape: "pill"                // the last visible mode, so it keeps its form while fading out
    function rank(m) { return m === "panel" ? 3 : m === "pill" ? 2 : m === "mini" ? 1 : 0; }
    onModeChanged: if (mode !== "hidden") { grow = rank(mode) > rank(shape); shape = mode; }
    property real show: mode === "hidden" ? 0 : 1
    Behavior on show { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
    readonly property bool active: mode !== "hidden" || show > 0.01

    readonly property real pillW: Math.max(320, Math.min(540, 170 + Math.max(t1.implicitWidth, t2.implicitWidth)))
    readonly property real miniW: (item && item.short !== "") ? 62 + mt.implicitWidth : 124
    property real w: shape === "panel" ? 560 : shape === "mini" ? miniW : shape === "sliver" ? 104 : pillW
    property real h: shape === "panel" ? panel.implicitHeight : shape === "mini" ? 34 : shape === "sliver" ? 10 : 64
    property real rad: shape === "panel" ? 30 : 32
    // opening springs a little past its size and settles; closing glides in
    Behavior on w { NumberAnimation { duration: i.grow ? 430 : 270; easing.type: i.grow ? Easing.OutBack : Easing.OutCubic; easing.overshoot: 1.25 } }
    Behavior on h { NumberAnimation { duration: i.grow ? 430 : 270; easing.type: i.grow ? Easing.OutBack : Easing.OutCubic; easing.overshoot: 1.1 } }
    Behavior on rad { NumberAnimation { duration: 280 } }
    implicitWidth: w
    implicitHeight: h

    Item {
    id: body
    anchors.fill: parent; clip: true
    opacity: i.show; scale: 0.8 + 0.2 * i.show; transformOrigin: Item.Top
    transform: Translate { y: -18 * (1 - i.show) }      // it drops in from the edge and lifts back out

    Rectangle {
        anchors.fill: parent; radius: Math.min(i.rad, height / 2)
        gradient: Gradient { GradientStop { position: 0; color: Qt.rgba(0.30, 0.30, 0.32, 0.90) } GradientStop { position: 1; color: Qt.rgba(0.04, 0.04, 0.05, 0.95) } }
        border.width: 1.5; border.color: Qt.rgba(1, 1, 1, 0.6)
    }
    Rectangle { anchors.fill: parent; radius: height / 2; color: "black"; opacity: (i.shape === "mini" || i.shape === "sliver") ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 200 } } }
    // the sliver shows only how far the song or timer is; a click brings the pill back for a while
    Item {
        anchors.fill: parent; visible: i.shape === "sliver"
        Rectangle { height: parent.height; width: parent.width * (i.item ? Math.max(0.05, i.item.ring) : 0); radius: height / 2; color: "white"; opacity: 0.92 }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { i.woken = 8; i.away = 0; } }
    }
    // while the red moon is up, the Island's edge glows red with it
    Rectangle {
        anchors.fill: parent; radius: Math.min(i.rad, height / 2); color: "transparent"; border.width: 2; border.color: "#ff3b30"
        opacity: i.redMin ? redGlow.v : 0
        Behavior on opacity { NumberAnimation { duration: 1200 } }
        QtObject { id: redGlow; property real v: 0.45 }
        SequentialAnimation { running: i.redMin; loops: Animation.Infinite
            NumberAnimation { target: redGlow; property: "v"; to: 0.95; duration: 1800; easing.type: Easing.InOutSine }
            NumberAnimation { target: redGlow; property: "v"; to: 0.4; duration: 1800; easing.type: Easing.InOutSine } }
    }
    // a sweep of light across the glass when the Island starts saying something new
    Item {
        anchors.fill: parent; clip: true; visible: i.shape === "pill"
        Rectangle {
            id: sweep; width: 90; height: parent.height * 2; rotation: 20; y: -parent.height / 2; x: -160; opacity: 0.0
            gradient: Gradient { orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "transparent" } GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, 0.22) } GradientStop { position: 1; color: "transparent" } }
        }
        Connections { target: i; function onKindChanged() { if (i.kind !== "" && i.kind !== "media") { sweepRun.restart(); } } }
        ParallelAnimation {
            id: sweepRun
            NumberAnimation { target: sweep; property: "x"; from: -160; to: body.width + 60; duration: 900; easing.type: Easing.InOutCubic }
            SequentialAnimation { NumberAnimation { target: sweep; property: "opacity"; to: 1; duration: 150 } PauseAnimation { duration: 600 } NumberAnimation { target: sweep; property: "opacity"; to: 0; duration: 150 } }
        }
    }
    // something new while it rests: the outline breathes instead of the pill jumping out over your window
    Rectangle {
        anchors.fill: parent; radius: Math.min(i.rad, height / 2); color: "transparent"; border.width: 2; border.color: "white"; opacity: 0
        SequentialAnimation on opacity {
            running: (i.announce > 0 || i.chimeLeft > 0) && i.shape !== "pill" && i.shape !== "panel"; loops: Animation.Infinite; alwaysRunToEnd: true
            NumberAnimation { to: 0.95; duration: 420; easing.type: Easing.OutCubic }
            NumberAnimation { to: 0; duration: 700; easing.type: Easing.InCubic }
        }
    }

    // ------------------------------------------------------------ the small form, over a maximised window
    Item {
        id: mini
        width: parent.width; height: 34; opacity: i.shape === "mini" ? 1 : 0; visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 150 } }
        MouseArea { anchors.fill: parent; enabled: i.shape === "mini"; cursorShape: Qt.PointingHandCursor; onClicked: { i.woken = 8; i.away = 0; } }   // a click brings the normal pill back for a while
        Canvas {
            id: mring; x: 10; width: 26; height: 26; scale: 0.7; opacity: 0.85; anchors.verticalCenter: parent.verticalCenter
            property real f: i.item ? i.item.ring : 0
            onFChanged: requestPaint()
            onPaint: { var c = getContext("2d"); c.reset();
                c.lineWidth = 1.5; c.strokeStyle = "rgba(255,255,255,0.35)"; c.beginPath(); c.arc(13, 13, 10, 0, Math.PI * 2); c.stroke();
                c.lineWidth = 3; c.lineCap = "round"; c.strokeStyle = String(i.accent); c.beginPath(); c.arc(13, 13, 10, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * Math.max(0.01, f)); c.stroke(); }
        }
        Text { id: mt; x: 42; anchors.verticalCenter: parent.verticalCenter; visible: text !== ""; text: i.item ? i.item.short : ""; color: "white"; font.pixelSize: 14; font.weight: Font.DemiBold }
        // three bars that move while something plays
        Row {
            visible: i.item !== null && i.item.kind === "media"; anchors.right: parent.right; anchors.rightMargin: 16; anchors.verticalCenter: parent.verticalCenter; height: 20; spacing: 4; scale: 0.75; opacity: 0.9
            Repeater {
                model: 3
                Item {
                    id: bar; width: 5; height: 20
                    property int n: index
                    Rectangle {
                        width: 5; radius: 2.5; color: "white"; anchors.bottom: parent.bottom
                        height: 6 + (18 - bar.n * 4 - 6) * bar.beat
                    }
                    property real beat: 0
                    SequentialAnimation on beat {
                        running: mini.visible && i.main !== null && i.main.playing; loops: Animation.Infinite
                        NumberAnimation { to: 1; duration: 320 + bar.n * 90; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 0.1; duration: 380 + bar.n * 70; easing.type: Easing.InOutSine }
                    }
                }
            }
        }
        Text { visible: i.item !== null && i.item.kind !== "media" && i.item.short === ""; x: 46; anchors.verticalCenter: parent.verticalCenter; text: i.item ? i.item.glyph : ""; color: "white"; font.pixelSize: 15 }
    }

    // ------------------------------------------------------------ the pill
    Item {
        width: parent.width; height: 64; opacity: i.shape === "pill" ? 1 : 0; visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 170 } }
        MouseArea { anchors.fill: parent; enabled: i.shape === "pill"; onClicked: { if (i.item && i.item.cmd) { i.act(i.item.cmd); i.noteLeft = 0; } else { i.expanded = true; i.away = 0; } } }
        Canvas {
            id: ring; x: 12; width: 44; height: 44; anchors.verticalCenter: parent.verticalCenter
            property real f: i.item ? i.item.ring : 0
            onFChanged: requestPaint()
            Connections { target: i; function onAccentChanged() { ring.requestPaint(); mring.requestPaint(); } }
            onPaint: { var c = getContext("2d"); c.reset(); var r = 17, cx = 22, cy = 22;
                c.lineWidth = 2; c.strokeStyle = "rgba(255,255,255,0.35)"; c.beginPath(); c.arc(cx, cy, r, 0, Math.PI * 2); c.stroke();
                c.lineWidth = 4.5; c.lineCap = "round"; c.strokeStyle = String(i.accent); c.beginPath(); c.arc(cx, cy, r, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * Math.max(0.01, f)); c.stroke(); }
            Text { anchors.centerIn: parent; color: "white"; font.pixelSize: 13; text: i.item ? i.item.glyph : "" }
        }
        Rectangle { x: 66; width: 1; height: 34; anchors.verticalCenter: parent.verticalCenter; color: Qt.rgba(1, 1, 1, 0.4) }
        Column {
            x: 80; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 80 - (quick.visible ? quick.width + 22 : 22)
            Text { id: t1; width: parent.width; elide: Text.ElideRight; text: i.item ? i.item.title : ""; color: "white"; font.pixelSize: 16; font.weight: Font.DemiBold }
            Text { id: t2; width: parent.width; elide: Text.ElideRight; text: i.item ? i.item.sub : ""; color: Qt.rgba(1, 1, 1, 0.75); font.pixelSize: 13 }
        }
        Row {
            id: quick; visible: i.item !== null && i.item.kind === "media" && i.main !== null
            anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter; spacing: 6
            Repeater {
                model: i.main ? [{ a: "play", s: i.main.playing ? "⏸" : "▶" }, { a: "next", s: "⏭" }] : []
                Rectangle {
                    width: 40; height: 40; radius: 20; color: qm.containsMouse ? Qt.rgba(1, 1, 1, 0.2) : "transparent"; border.width: 1.2; border.color: Qt.rgba(1, 1, 1, 0.7)
                    Text { anchors.centerIn: parent; text: modelData.s; color: "white"; font.pixelSize: 15 }
                    MouseArea { id: qm; anchors.fill: parent; hoverEnabled: true; enabled: i.shape === "pill"; onClicked: i.playerAct(i.main.id, modelData.a, "") }
                }
            }
        }
    }

    // ------------------------------------------------------------ the open panel
    // close: the Island goes away until something else happens (another song, a timer, an update, the next hour)
    Rectangle {
        z: 9; visible: i.shape === "pill" && hover.hovered && i.show > 0.9; x: parent.width - width - 7; y: 5; width: 18; height: 18; radius: 9
        color: xa.containsMouse ? Qt.rgba(1, 1, 1, 0.38) : Qt.rgba(0, 0, 0, 0.6); border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.5)
        Text { anchors.centerIn: parent; text: "×"; color: "white"; font.pixelSize: 13 }
        MouseArea { id: xa; anchors.fill: parent; hoverEnabled: true; onClicked: { i.dismissed = i.key; i.expanded = false; } }
    }
    Column {
        id: panel
        width: 560; x: (parent.width - 560) / 2; padding: 20; spacing: 14
        opacity: i.shape === "panel" ? 1 : 0; visible: opacity > 0.01; enabled: i.shape === "panel"
        Behavior on opacity { NumberAnimation { duration: 220 } }
        Item {
            width: parent.width - 40; height: 30
            Text { text: "OREZ Island"; color: "white"; font.pixelSize: 19; font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter }
            Rectangle {
                anchors.right: parent.right; width: 34; height: 30; radius: 15; color: cm.containsMouse ? Qt.rgba(1, 1, 1, 0.2) : "transparent"; border.width: 1.2; border.color: Qt.rgba(1, 1, 1, 0.7)
                Text { anchors.centerIn: parent; text: "⌃"; color: "white"; font.pixelSize: 16 }
                MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; onClicked: i.expanded = false }
            }
        }
        Text { visible: i.players.length === 0; width: parent.width - 40; wrapMode: Text.WordWrap; text: "Nothing is playing. Start a song or a video in any app and its controls appear here, even when that window is in the background."; color: Qt.rgba(1, 1, 1, 0.75); font.pixelSize: 14 }

        Repeater {
            model: i.players
            Item {
                id: pl
                width: panel.width - 40; height: 122
                property var p: modelData
                Rectangle { anchors.fill: parent; radius: 20; color: Qt.rgba(1, 1, 1, 0.06); border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.22) }
                Rectangle {
                    id: cover; x: 12; y: 12; width: 98; height: 98; radius: 14; color: Qt.rgba(1, 1, 1, 0.10); border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.4); clip: true
                    Text { anchors.centerIn: parent; text: "♪"; color: "white"; font.pixelSize: 36; visible: art.status !== Image.Ready }
                    Image { id: art; anchors.fill: parent; anchors.margins: 1; source: pl.p.art || ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; visible: status === Image.Ready }
                }
                Text { x: 124; y: 10; width: parent.width - 124 - 96; elide: Text.ElideRight; text: pl.p.title; color: "white"; font.pixelSize: 17; font.weight: Font.DemiBold }
                Text { x: 124; y: 33; width: parent.width - 124 - 96; elide: Text.ElideRight; text: (pl.p.artist ? pl.p.artist + "  ·  " : "") + pl.p.app; color: Qt.rgba(1, 1, 1, 0.75); font.pixelSize: 13 }
                // open the app that is playing
                Rectangle {
                    anchors.right: parent.right; anchors.rightMargin: 12; y: 10; width: 78; height: 28; radius: 14; color: om.containsMouse ? Qt.rgba(1, 1, 1, 0.2) : "transparent"; border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.6)
                    Text { anchors.centerIn: parent; text: "Open  ↗"; color: "white"; font.pixelSize: 12 }
                    MouseArea { id: om; anchors.fill: parent; hoverEnabled: true; onClicked: i.playerAct(pl.p.id, "raise", "") }
                }
                // seek bar
                Text { x: 124; y: 60; text: i.fmt(i.posOf(pl.p)); color: Qt.rgba(1, 1, 1, 0.8); font.pixelSize: 11 }
                Text { anchors.right: parent.right; anchors.rightMargin: 12; y: 60; text: pl.p.len > 0 ? i.fmt(pl.p.len) : "live"; color: Qt.rgba(1, 1, 1, 0.8); font.pixelSize: 11 }
                Item {
                    id: bar; x: 160; y: 58; width: parent.width - 160 - 50; height: 18
                    property real f: pl.p.len > 0 ? Math.max(0, Math.min(1, i.posOf(pl.p) / pl.p.len)) : 0
                    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 4; radius: 2; color: Qt.rgba(1, 1, 1, 0.3) }
                    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width * (sm.pressed ? sm.f : bar.f); height: 4; radius: 2; color: "white" }
                    Rectangle { visible: pl.p.seek && pl.p.len > 0; x: parent.width * (sm.pressed ? sm.f : bar.f) - 6; anchors.verticalCenter: parent.verticalCenter; width: 12; height: 12; radius: 6; color: "white" }
                    MouseArea {
                        id: sm; anchors.fill: parent; anchors.margins: -6; enabled: pl.p.seek && pl.p.len > 0
                        property real f: 0
                        onPressed: (m) => { f = Math.max(0, Math.min(1, (m.x - 6) / bar.width)); }
                        onPositionChanged: (m) => { if (pressed) { f = Math.max(0, Math.min(1, (m.x - 6) / bar.width)); } }
                        onReleased: i.playerAct(pl.p.id, "pos", String(Math.round(f * pl.p.len)))
                    }
                }
                // transport
                Row {
                    x: 124; y: 82; spacing: 8
                    Repeater {
                        model: [{ a: "prev", s: "⏮", arg: "", on: true }, { a: "seek", s: "−10", arg: "-10", on: pl.p.seek }, { a: "play", s: pl.p.playing ? "⏸" : "▶", arg: "", on: true }, { a: "seek", s: "+10", arg: "10", on: pl.p.seek }, { a: "next", s: "⏭", arg: "", on: pl.p.next }]
                        Rectangle {
                            width: modelData.a === "play" ? 44 : 38; height: 32; radius: 16; opacity: modelData.on ? 1 : 0.35
                            color: modelData.a === "play" ? (tm.containsMouse ? "#dddddd" : "white") : (tm.containsMouse ? Qt.rgba(1, 1, 1, 0.2) : "transparent"); border.width: 1.2; border.color: Qt.rgba(1, 1, 1, 0.7)
                            Text { anchors.centerIn: parent; text: modelData.s; color: modelData.a === "play" ? "black" : "white"; font.pixelSize: modelData.s.length > 1 ? 12 : 14 }
                            MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; enabled: modelData.on; onClicked: i.playerAct(pl.p.id, modelData.a, modelData.arg) }
                        }
                    }
                }
                // the player's own volume
                Item {
                    visible: pl.p.vol >= 0
                    anchors.right: parent.right; anchors.rightMargin: 12; y: 86; width: 108; height: 24
                    Text { text: "🔈"; color: "white"; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
                    Rectangle { x: 22; anchors.verticalCenter: parent.verticalCenter; width: 86; height: 4; radius: 2; color: Qt.rgba(1, 1, 1, 0.3) }
                    Rectangle { x: 22; anchors.verticalCenter: parent.verticalCenter; width: 86 * (vm.pressed ? vm.f : Math.max(0, pl.p.vol) / 100); height: 4; radius: 2; color: "white" }
                    MouseArea {
                        id: vm; x: 16; width: 98; height: parent.height
                        property real f: 0
                        function set(mx) { f = Math.max(0, Math.min(1, (mx - 6) / 86)); }
                        onPressed: (m) => set(m.x)
                        onPositionChanged: (m) => { if (pressed) { set(m.x); } }
                        onReleased: i.playerAct(pl.p.id, "vol", String(Math.round(f * 100)))
                    }
                }
            }
        }

        // modes: Game Mode, Focus, Quiet
        Item {
            width: panel.width - 40; height: 52
            Rectangle { anchors.fill: parent; radius: 20; color: Qt.rgba(1, 1, 1, 0.06); border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.22) }
            Text { x: 16; anchors.verticalCenter: parent.verticalCenter; text: i.game.on === true ? "🎮  Playing  " + i.hm(i.playMin) : "Modes"; color: "white"; font.pixelSize: 15 }
            Row {
                anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter; spacing: 8
                Repeater {
                    model: [{ n: i.game.on === true ? "End game" : "Game", c: "orez-game toggle", on: i.game.on === true },
                            { n: "Focus 25", c: "orez-focus 25", on: false }, { n: "Focus 50", c: "orez-focus 50", on: false },
                            { n: "Quiet", c: "orez-live toggle dnd", on: i.toggles.dnd === true }]
                    Rectangle {
                        width: mt2.implicitWidth + 24; height: 32; radius: 16; color: modelData.on ? "white" : (gm.containsMouse ? Qt.rgba(1, 1, 1, 0.2) : "transparent"); border.width: 1.2; border.color: Qt.rgba(1, 1, 1, 0.7)
                        Text { id: mt2; anchors.centerIn: parent; text: modelData.n; color: modelData.on ? "black" : "white"; font.pixelSize: 13 }
                        MouseArea { id: gm; anchors.fill: parent; hoverEnabled: true; onClicked: i.act(modelData.c) }
                    }
                }
            }
        }
        // timer
        Item {
            width: panel.width - 40; height: 52
            Rectangle { anchors.fill: parent; radius: 20; color: Qt.rgba(1, 1, 1, 0.06); border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.22) }
            Text { x: 16; anchors.verticalCenter: parent.verticalCenter; text: i.timer.active === true ? "⏱  " + (i.timer.label || "Timer") + "   " + i.fmt(Math.max(0, (i.timer.left || 0) - i.drift)) : "⏱  Timer"; color: "white"; font.pixelSize: 15 }
            Row {
                anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter; spacing: 8
                Repeater {
                    model: i.timer.active === true ? [{ n: "Stop", a: "stop", arg: "" }] : [{ n: "5", a: "start", arg: "5" }, { n: "15", a: "start", arg: "15" }, { n: "25", a: "start", arg: "25" }, { n: "45", a: "start", arg: "45" }, { n: "60", a: "start", arg: "60" }]
                    Rectangle {
                        width: modelData.n.length > 2 ? 64 : 44; height: 32; radius: 16; color: xm.containsMouse ? Qt.rgba(1, 1, 1, 0.2) : "transparent"; border.width: 1.2; border.color: Qt.rgba(1, 1, 1, 0.7)
                        Text { anchors.centerIn: parent; text: modelData.n + (modelData.a === "start" ? "m" : ""); color: "white"; font.pixelSize: 13 }
                        MouseArea { id: xm; anchors.fill: parent; hoverEnabled: true; onClicked: i.timerAct(modelData.a, modelData.arg) }
                    }
                }
            }
        }
        Item { width: 1; height: 2 }
    }
    }
}
