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
    property bool expanded: false
    signal playerAct(string id, string what, string arg)
    signal timerAct(string what, string arg)
    signal act(string cmd)

    // seconds since the last data arrived, so progress keeps moving between two polls
    property real drift: 0
    onPlayersChanged: drift = 0
    Timer { interval: 1000; running: true; repeat: true; onTriggered: { i.drift += 1; if (i.expanded && !hover.hovered) { i.idle += 1; if (i.idle > 25) { i.expanded = false; } } else { i.idle = 0; } } }
    property int idle: 0
    HoverHandler { id: hover }

    function fmt(s) { s = Math.max(0, Math.round(s)); var m = Math.floor(s / 60), r = s % 60; return m + ":" + (r < 10 ? "0" : "") + r; }
    function posOf(p) { return Math.min(p.len > 0 ? p.len : 1e9, p.pos + (p.playing ? drift : 0)); }
    readonly property var main: players.length > 0 ? players[0] : null
    readonly property var item: {
        if (timer.active === true) { var left = Math.max(0, (timer.left || 0) - drift); return { kind: "timer", ring: timer.total > 0 ? 1 - left / timer.total : 0, title: timer.label || "Timer", sub: fmt(left) + " left", glyph: "⏱" }; }
        if (busyFor >= 45) { return { kind: "work", ring: gpu / 100, title: "Heavy work on the GPU", sub: Math.round(gpu) + "% for " + (busyFor >= 120 ? Math.round(busyFor / 60) + " min" : busyFor + " s"), glyph: String(Math.round(gpu)) }; }
        if (main) { return { kind: "media", ring: main.len > 0 ? Math.min(1, posOf(main) / main.len) : 0, title: main.title, sub: (main.artist ? main.artist + "  ·  " : "") + main.app + (main.playing ? "" : "  ·  paused"), glyph: "♪" }; }
        for (var k = 0; k < notices.length; k++) { if (String(notices[k].t).indexOf("update ready") >= 0) { return { kind: "note", ring: 1, title: notices[k].t, sub: "click to install", glyph: "↓", cmd: notices[k].c }; } }
        if (toggles.creator === true) { return { kind: "creator", ring: 1, title: "Creator Mode is on", sub: "full power, no sleep", glyph: "⚡" }; }
        return null;
    }
    readonly property bool active: item !== null || expanded
    readonly property real pillW: Math.max(320, Math.min(540, 170 + Math.max(t1.implicitWidth, t2.implicitWidth)))
    implicitWidth: expanded ? 560 : pillW
    implicitHeight: expanded ? panel.implicitHeight : 64

    Rectangle {
        anchors.fill: parent; radius: i.expanded ? 30 : height / 2
        gradient: Gradient { GradientStop { position: 0; color: Qt.rgba(0.30, 0.30, 0.32, 0.90) } GradientStop { position: 1; color: Qt.rgba(0.04, 0.04, 0.05, 0.95) } }
        border.width: 1.5; border.color: Qt.rgba(1, 1, 1, 0.6)
    }

    // ------------------------------------------------------------ the pill
    Item {
        visible: !i.expanded; anchors.fill: parent
        MouseArea { anchors.fill: parent; onClicked: { if (i.item && i.item.cmd) { i.act(i.item.cmd); } else { i.expanded = true; i.idle = 0; } } }
        Canvas {
            id: ring; x: 12; width: 44; height: 44; anchors.verticalCenter: parent.verticalCenter
            property real f: i.item ? i.item.ring : 0
            onFChanged: requestPaint()
            onPaint: { var c = getContext("2d"); c.reset(); var r = 17, cx = 22, cy = 22;
                c.lineWidth = 2; c.strokeStyle = "rgba(255,255,255,0.35)"; c.beginPath(); c.arc(cx, cy, r, 0, Math.PI * 2); c.stroke();
                c.lineWidth = 4.5; c.lineCap = "round"; c.strokeStyle = "#fff"; c.beginPath(); c.arc(cx, cy, r, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * Math.max(0.01, f)); c.stroke(); }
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
                    MouseArea { id: qm; anchors.fill: parent; hoverEnabled: true; onClicked: i.playerAct(i.main.id, modelData.a, "") }
                }
            }
        }
    }

    // ------------------------------------------------------------ the open panel
    Column {
        id: panel
        visible: i.expanded; width: parent.width; padding: 20; spacing: 14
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
