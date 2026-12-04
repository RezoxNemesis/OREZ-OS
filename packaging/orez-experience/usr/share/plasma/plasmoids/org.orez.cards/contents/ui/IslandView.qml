import QtQuick

// OREZ Island: one small glass pill that says what is happening right now. Pure QtQuick.
// It decides for itself what to show, most important first, and reports "active" when it has something.
Item {
    id: i
    property var media: ({})
    property var toggles: ({})
    property var notices: []
    property real gpu: 0
    property int busyFor: 0                      // seconds the GPU has been above 85 %
    signal mediaAct(string what)
    signal act(string cmd)
    readonly property var item: {
        if (busyFor >= 45) { return { kind: "work", ring: gpu / 100, title: "Heavy work on the GPU", sub: Math.round(gpu) + "% for " + (busyFor >= 120 ? Math.round(busyFor / 60) + " min" : busyFor + " s"), btn: "" }; }
        if (media.ok === true && media.playing === true) { return { kind: "media", ring: (media.len || 0) > 0 ? Math.min(1, (media.pos || 0) / media.len) : 0, title: media.title || "Playing", sub: media.artist || "Now playing", btn: "⏸" }; }
        for (var k = 0; k < notices.length; k++) { if (String(notices[k].t).indexOf("update ready") >= 0) { return { kind: "note", ring: 1, title: notices[k].t, sub: "click to install", btn: "", cmd: notices[k].c }; } }
        if (toggles.creator === true) { return { kind: "creator", ring: 1, title: "Creator Mode is on", sub: "full power, no sleep", btn: "" }; }
        return null;
    }
    readonly property bool active: item !== null
    implicitWidth: Math.max(300, Math.min(520, 150 + Math.max(t1.implicitWidth, t2.implicitWidth)))
    implicitHeight: 64

    Rectangle { anchors.fill: parent; radius: height / 2; gradient: Gradient { GradientStop { position: 0; color: Qt.rgba(0.30, 0.30, 0.32, 0.86) } GradientStop { position: 1; color: Qt.rgba(0.04, 0.04, 0.05, 0.92) } } border.width: 1.5; border.color: Qt.rgba(1, 1, 1, 0.6) }
    MouseArea { anchors.fill: parent; enabled: i.item !== null && !!i.item.cmd; onClicked: i.act(i.item.cmd) }
    Canvas {
        id: ring; x: 12; width: 44; height: 44; anchors.verticalCenter: parent.verticalCenter
        property real f: i.item ? i.item.ring : 0
        onFChanged: requestPaint()
        onPaint: { var c = getContext("2d"); c.reset(); var r = 17, cx = 22, cy = 22;
            c.lineWidth = 2; c.strokeStyle = "rgba(255,255,255,0.35)"; c.beginPath(); c.arc(cx, cy, r, 0, Math.PI * 2); c.stroke();
            c.lineWidth = 4.5; c.lineCap = "round"; c.strokeStyle = "#fff"; c.beginPath(); c.arc(cx, cy, r, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * Math.max(0.01, f)); c.stroke(); }
        Text { anchors.centerIn: parent; color: "white"; font.pixelSize: 13; text: !i.item ? "" : i.item.kind === "media" ? "♪" : i.item.kind === "work" ? Math.round(i.gpu) : i.item.kind === "creator" ? "⚡" : "↓" }
    }
    Rectangle { x: 66; width: 1; height: 34; anchors.verticalCenter: parent.verticalCenter; color: Qt.rgba(1, 1, 1, 0.4) }
    Column {
        x: 80; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 80 - (btn.visible ? 62 : 22)
        Text { id: t1; width: parent.width; elide: Text.ElideRight; text: i.item ? i.item.title : ""; color: "white"; font.pixelSize: 16; font.weight: Font.DemiBold }
        Text { id: t2; width: parent.width; elide: Text.ElideRight; text: i.item ? i.item.sub : ""; color: Qt.rgba(1, 1, 1, 0.75); font.pixelSize: 13 }
    }
    Rectangle {
        id: btn; visible: i.item !== null && i.item.btn !== ""
        anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter; width: 40; height: 40; radius: 20
        color: bm.containsMouse ? Qt.rgba(1, 1, 1, 0.2) : "transparent"; border.width: 1.2; border.color: Qt.rgba(1, 1, 1, 0.7)
        Text { anchors.centerIn: parent; text: i.item ? i.item.btn : ""; color: "white"; font.pixelSize: 15 }
        MouseArea { id: bm; anchors.fill: parent; hoverEnabled: true; onClicked: i.mediaAct("play") }
    }
}
