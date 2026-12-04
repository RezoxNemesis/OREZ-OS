import QtQuick

// A closed glass folder. Its size decides what it shows: small = a grid of small icons;
// stretched = the first apps become big tiles. Clicking any app opens it; clicking the glass or +N opens the folder. Pure QtQuick.
Item {
    id: v
    property string name: "Folder"
    property string shape: "square"          // square | rectangle | circle | free
    property var apps: []                     // [{name, icon, id}]
    property Component iconDelegate           // gets: iconName
    property real cell: 62
    property real pad: 14
    signal launch(string id)
    signal open()
    signal dropped(string url)

    readonly property real labelH: 40
    readonly property real bw: width
    readonly property real bh: Math.max(40, height - labelH)
    readonly property bool round: shape === "circle"
    readonly property bool squareish: shape === "square" || round
    readonly property real boxW: squareish ? Math.min(bw, bh) : bw
    readonly property real boxH: squareish ? Math.min(bw, bh) : bh
    readonly property int cols: Math.max(1, Math.floor((boxW - 2 * pad) / cell))
    readonly property int rows: Math.max(1, Math.floor((boxH - 2 * pad) / cell))
    property string caption: ""
    property bool settled: false

    // -> [{x, y, s, big, app, more}] in box coordinates
    function plan() {
        var out = [], n = apps.length, i, k;
        if (round) {
            var D = boxW, s = Math.max(34, Math.min(72, D * 0.25)), cx = D / 2, cy = D / 2, R = D * 0.29;
            var ring = Math.min(n, 6);
            if (ring === 1) { out.push({ x: cx - s / 2, y: cy - s / 2, s: s, big: false, app: apps[0], more: 0 }); return out; }
            for (i = 0; i < ring; i++) {
                var a = -Math.PI / 2 + i * 2 * Math.PI / ring;
                out.push({ x: cx + R * Math.cos(a) - s / 2, y: cy + R * Math.sin(a) - s / 2, s: s, big: false, app: apps[i], more: 0 });
            }
            if (n > 6) { out.push({ x: cx - s / 2, y: cy - s / 2, s: s, big: false, app: null, more: n - 6 }); }
            return out;
        }
        var nBig = 0, wide = false;
        if (rows >= 3 && cols >= 4) { nBig = Math.min(3, Math.floor(cols / 2)); }
        else if (rows === 2 && cols >= 4) { nBig = Math.max(1, Math.min(3, Math.floor((cols - 2) / 2))); wide = true; }
        else if (rows >= 4 && cols >= 2) { nBig = 1; }
        nBig = Math.min(nBig, n);
        var gw = cols * cell, gh = rows * cell, ox = (boxW - gw) / 2, oy = (boxH - gh) / 2;
        for (i = 0; i < nBig; i++) { out.push({ x: ox + i * 2 * cell, y: oy, s: 2 * cell, big: true, app: apps[i], more: 0 }); }
        var slots = [];
        if (nBig === 0) { for (k = 0; k < rows * cols; k++) { slots.push([k % cols, Math.floor(k / cols)]); } }
        else if (wide) { for (var r = 0; r < 2; r++) { for (var c = nBig * 2; c < cols; c++) { slots.push([c, r]); } } }
        else {
            for (var r1 = 0; r1 < 2; r1++) { for (var c1 = nBig * 2; c1 < cols; c1++) { slots.push([c1, r1]); } }
            for (var r2 = 2; r2 < rows; r2++) { for (var c2 = 0; c2 < cols; c2++) { slots.push([c2, r2]); } }
        }
        var rest = n - nBig;
        for (k = 0; k < slots.length && k < rest; k++) {
            var last = (k === slots.length - 1) && rest > slots.length;
            out.push({ x: ox + slots[k][0] * cell, y: oy + slots[k][1] * cell, s: cell, big: false, app: last ? null : apps[nBig + k], more: last ? rest - k : 0 });
        }
        return out;
    }
    function describe() {
        var p = plan(), b = 0, s = 0;
        for (var i = 0; i < p.length; i++) { if (p[i].big) { b++; } else { s++; } }
        return b > 0 ? b + " big + " + s + " small" : s + " small";
    }
    onWidthChanged: note()
    onHeightChanged: note()
    function note() { if (settled) { caption = describe(); hide.restart(); } }
    Timer { interval: 1500; running: true; onTriggered: v.settled = true }
    Timer { id: hide; interval: 1600; onTriggered: v.caption = "" }

    Item {
        id: box
        width: v.boxW; height: v.boxH
        x: (v.bw - width) / 2; y: (v.bh - height) / 2
        Glass { anchors.fill: parent; radius: v.round ? width / 2 : Math.min(30, Math.min(width, height) * 0.2); strength: 0.64; hovered: bg.containsMouse }
        MouseArea { id: bg; anchors.fill: parent; hoverEnabled: true; onClicked: v.open() }
        Repeater {
            model: v.plan()
            Item {
                id: cellI
                x: modelData.x; y: modelData.y; width: modelData.s; height: modelData.s
                z: m.containsMouse ? 10 : 0
                property real pop: 1
                opacity: 0
                SequentialAnimation { running: true; PauseAnimation { duration: Math.min(400, index * 24) } NumberAnimation { target: cellI; property: "opacity"; to: 1; duration: 240; easing.type: Easing.OutCubic } }
                SequentialAnimation { id: popA
                    NumberAnimation { target: cellI; property: "pop"; to: 0.82; duration: 80 }
                    NumberAnimation { target: cellI; property: "pop"; to: 1.22; duration: 150; easing.type: Easing.OutCubic }
                    NumberAnimation { target: cellI; property: "pop"; to: 1; duration: 220; easing.type: Easing.OutBack } }
                Rectangle { id: rip; anchors.centerIn: parent; width: parent.width * 0.8; height: width; radius: width / 2; color: "transparent"; border.width: 2; border.color: "white"; opacity: 0; scale: 0.6 }
                ParallelAnimation { id: ripA
                    NumberAnimation { target: rip; property: "scale"; from: 0.6; to: 1.55; duration: 420; easing.type: Easing.OutCubic }
                    NumberAnimation { target: rip; property: "opacity"; from: 0.85; to: 0; duration: 420 } }
                Glass { visible: modelData.big; anchors.fill: parent; anchors.margins: 5; radius: 20; strength: 0.5; hovered: m.containsMouse }
                Loader {
                    visible: modelData.app !== null
                    width: modelData.big ? parent.width * 0.50 : parent.width * 0.88; height: width
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: modelData.big ? parent.height * 0.13 : (parent.height - height) / 2
                    sourceComponent: v.iconDelegate
                    onLoaded: if (modelData.app) item.iconName = modelData.app.icon
                    scale: (m.containsMouse && modelData.app !== null ? 1.14 : 1) * cellI.pop
                    Behavior on scale { NumberAnimation { duration: 170; easing.type: Easing.OutBack } }
                }
                Rectangle {     // the app's name, above a small icon while the mouse is on it
                    visible: opacity > 0.01; opacity: (m.containsMouse && !modelData.big && modelData.app !== null) ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 140 } }
                    anchors.horizontalCenter: parent.horizontalCenter; y: -18; width: chip.implicitWidth + 16; height: 22; radius: 11; color: Qt.rgba(0, 0, 0, 0.78); border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.35)
                    Text { id: chip; anchors.centerIn: parent; text: modelData.app ? modelData.app.name : ""; color: "white"; font.pixelSize: 12 }
                }
                Text {
                    visible: modelData.big; text: modelData.app ? modelData.app.name : ""; color: "white"; font.pixelSize: 14
                    anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 14
                    width: parent.width - 22; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                }
                Rectangle {
                    visible: modelData.app === null; anchors.centerIn: parent; width: parent.width * 0.74; height: width; radius: width * 0.28
                    color: Qt.rgba(1, 1, 1, 0.10); border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.35)
                    Text { anchors.centerIn: parent; text: "+" + modelData.more; color: "white"; font.pixelSize: Math.max(11, parent.width * 0.34) }
                }
                MouseArea {
                    id: m; anchors.fill: parent; hoverEnabled: true
                    scale: pressed ? 0.95 : 1
                    onClicked: { if (modelData.app) { popA.restart(); ripA.restart(); v.launch(modelData.app.id); } else { v.open(); } }   // an app opens at once; "+N" and the empty glass open the folder
                }
            }
        }
        Text { visible: v.apps.length === 0; anchors.centerIn: parent; text: "Empty\nclick to add apps"; horizontalAlignment: Text.AlignHCenter; color: Qt.rgba(1, 1, 1, 0.7); font.pixelSize: 13 }
        Rectangle {
            visible: v.caption.length > 0; anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 6
            width: cap.implicitWidth + 20; height: 24; radius: 12; color: Qt.rgba(0, 0, 0, 0.75); border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.5)
            Text { id: cap; anchors.centerIn: parent; text: v.caption; color: "white"; font.pixelSize: 12 }
        }
        DropArea {
            anchors.fill: parent
            onDropped: (drop) => { if (drop.hasUrls) { for (var i = 0; i < drop.urls.length; i++) { v.dropped(String(drop.urls[i])); } drop.accept(); } }
        }
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter; y: box.y + box.height + 6
        width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
        text: v.name; color: "white"; font.pixelSize: 22; font.weight: Font.Medium; style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.6)
        MouseArea { anchors.fill: parent; onClicked: v.open() }
    }
}
