import QtQuick

// OREZ welcome screen (Plasma splash). It picks up where the login left off: a red ring that closes from the edges of the screen
// around the OREZ name, draws itself white all the way round (on its own in about two seconds, sooner if Plasma is quick), flashes
// once when it closes, then opens out onto the desktop.
// Your name comes from who.qml, which OREZ writes into your own copy of this screen; without it the screen just says "Welcome home".
Rectangle {
    id: root
    color: "black"
    property int stage: 0
    readonly property real u: Math.max(0.6, height / 1080)
    // Plasma closes this screen the moment the desktop is ready (stage 5 is the last one it ever shows; at 6 it quits before drawing),
    // so the ring is not a progress bar that waits for stage 6: it draws itself closed on its own in about two seconds, and the
    // stages only hurry it. When it closes: a short white flash round the ring, the red point goes out, and the ring opens onto the desktop.
    property real timed: 0        // the ring's own pace
    property real hurry: 0        // where the stages say it should be at least
    Behavior on hurry { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }
    property bool ringIn: false   // the white starts only once the red ring has closed in round the name
    readonly property real shown: ringIn ? Math.min(1, Math.max(timed, hurry)) : 0
    property bool closed: false
    onShownChanged: if (shown >= 0.999 && !closed) { closed = true; finish.start(); }
    onStageChanged: hurry = stage >= 5 ? 1 : [0, 0.1, 0.25, 0.45, 0.7][Math.max(0, stage)]
    SequentialAnimation {
        running: true
        PauseAnimation { duration: 650 }                                   // the red ring closes in first
        ScriptAction { script: root.ringIn = true }
        NumberAnimation { target: root; property: "timed"; from: 0; to: 1; duration: 1500; easing.type: Easing.InOutCubic }
    }
    Loader { id: who; source: "who.qml" }
    readonly property string name: who.item && who.item.name ? who.item.name : ""
    // the welcome sound: a soft swell and a glass note as the ring closes (who.qml says whether it is on)
    Loader { source: who.item && who.item.sound === true ? "Sound.qml" : "" }
    property var now: new Date()

    // the night behind, very dim, drifting closer
    Image {
        id: night; anchors.fill: parent; source: "images/night.jpg"; fillMode: Image.PreserveAspectCrop; opacity: 0
        scale: 1.08
        NumberAnimation on opacity { to: 0.32; duration: 2400; easing.type: Easing.OutCubic }
        NumberAnimation on scale { to: 1.0; duration: 9000; easing.type: Easing.OutCubic }
    }
    Rectangle { anchors.fill: parent; gradient: Gradient {
        GradientStop { position: 0; color: Qt.rgba(0, 0, 0, 0.2) } GradientStop { position: 0.5; color: Qt.rgba(0, 0, 0, 0.55) } GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.85) } } }

    // a few petals falling through
    Repeater {
        model: 18
        Item {
            id: pe
            property real ph: Math.random(); property real x0: Math.random() * 1.3; property real k: 1 + Math.random() * 2; property bool isRed: Math.random() < 0.3
            property real t: 0
            readonly property real f: (t + ph) % 1
            NumberAnimation on t { from: 0; to: 1; duration: 9000 + Math.random() * 6000; loops: Animation.Infinite }
            x: root.width * (x0 - 0.3 * f) + Math.sin(f * Math.PI * 2 * k) * 24 * root.u; y: -20 + f * (root.height + 40)
            opacity: 0.7 * Math.min(1, f * 8) * Math.min(1, (1 - f) * 8)
            Rectangle { width: 9 * root.u; height: 5.5 * root.u; radius: height / 2; color: pe.isRed ? "#e02a22" : "#f2f2f4"; rotation: pe.f * 400 }
        }
    }

    Item {
        id: mid
        anchors.centerIn: parent
        width: 220 * root.u; height: width
        // the red ring closes in from the edge of the screen (the login opened it there)
        Rectangle {
            id: red
            property real k: 0
            readonly property real r: Math.hypot(root.width, root.height) / 2 * (1 - k) + (108 + 1.5) * root.u * k
            anchors.centerIn: parent; width: 2 * r; height: 2 * r; radius: r; color: "transparent"
            border.width: 3 * root.u; border.color: "#ff3b30"
            NumberAnimation on k { from: 0; to: 1; duration: 900; easing.type: Easing.OutCubic }
            opacity: 1 - 0.8 * root.shown - 0.2 * glow.k
        }
        // and draws itself white as the desktop gets ready
        Canvas {
            id: arc; anchors.fill: parent
            property real f: root.shown
            onFChanged: requestPaint()
            onPaint: { var c = getContext("2d"); c.reset(); c.lineWidth = 3 * root.u; c.lineCap = "round"; c.strokeStyle = "white";
                var rr = width / 2 - 2 * root.u; c.beginPath(); c.arc(width / 2, height / 2, rr, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * Math.max(0.001, f)); c.stroke();
                if (f > 0.02 && f < 0.999) { var a = -Math.PI / 2 + Math.PI * 2 * f; c.fillStyle = "#ff3b30"; c.beginPath(); c.arc(width / 2 + rr * Math.cos(a), height / 2 + rr * Math.sin(a), 5 * root.u, 0, Math.PI * 2); c.fill(); } }
        }
        // the moment it closes: a soft white flash runs out from the ring
        Item {
            id: glow; anchors.fill: parent
            property real k: 0
            Repeater {
                model: 3
                Rectangle {
                    readonly property real r: (108 + 1.5) * root.u * (1 + glow.k * (0.06 + index * 0.07))
                    anchors.centerIn: parent; width: 2 * r; height: 2 * r; radius: r; color: "transparent"
                    border.width: (3 + index * 3) * root.u * (1 - 0.5 * glow.k); border.color: "white"
                    opacity: Math.sin(Math.PI * glow.k) * [0.9, 0.35, 0.15][index]
                }
            }
        }
        // the name of the OS, letter by letter
        Row {
            anchors.centerIn: parent; spacing: 6 * root.u
            Repeater {
                model: ["O", "R", "E", "Z"]
                Text {
                    id: letter
                    text: modelData; color: index === 3 ? "#ff3b30" : "white"; font.pixelSize: 40 * root.u; font.weight: Font.Light
                    opacity: 0; y: 10 * root.u
                    SequentialAnimation {
                        running: true
                        PauseAnimation { duration: 500 + index * 140 }
                        ParallelAnimation {
                            NumberAnimation { target: letter; property: "opacity"; to: 1; duration: 420 }
                            NumberAnimation { target: letter; property: "y"; to: 0; duration: 520; easing.type: Easing.OutBack }
                        }
                    }
                }
            }
        }
    }
    Column {
        anchors.horizontalCenter: parent.horizontalCenter; anchors.top: mid.bottom; anchors.topMargin: 44 * root.u; spacing: 10 * root.u
        opacity: 0
        SequentialAnimation on opacity { PauseAnimation { duration: 600 } NumberAnimation { to: 1; duration: 600 } }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.name !== "" ? "Welcome back, " + root.name : "Welcome home"
            color: "white"; font.pixelSize: 30 * root.u; font.weight: Font.Light
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: { var h = root.now.getHours(); return (h < 5 ? "Good night" : h < 12 ? "Good morning" : h < 17 ? "Good afternoon" : h < 21 ? "Good evening" : "Good night").toUpperCase(); }
            color: Qt.rgba(1, 1, 1, 0.7); font.pixelSize: 14 * root.u; font.letterSpacing: 7 * root.u
        }
    }

    // ready: the ring opens out white and the screen clears onto the desktop
    Rectangle { id: out; property real k: 0; readonly property real r: 110 * root.u * (1 - k) + Math.hypot(root.width, root.height) / 2 * k; anchors.centerIn: parent; width: 2 * r; height: 2 * r; radius: r; color: "transparent"; border.width: 2 * root.u; border.color: "white"; opacity: 0 }
    // closed: the flash, a breath, then the ring opens out (Plasma may cut in at any point of this; nothing is left half-done before it)
    SequentialAnimation {
        id: finish
        NumberAnimation { target: glow; property: "k"; from: 0; to: 1; duration: 650; easing.type: Easing.OutQuad }
        PauseAnimation { duration: 250 }
        ScriptAction { script: leave.start() }
    }
    ParallelAnimation {
        id: leave
        NumberAnimation { target: out; property: "k"; from: 0; to: 1; duration: 700; easing.type: Easing.InCubic }
        SequentialAnimation { NumberAnimation { target: out; property: "opacity"; to: 1; duration: 120 } NumberAnimation { target: out; property: "opacity"; to: 0; duration: 580 } }
    }
}
