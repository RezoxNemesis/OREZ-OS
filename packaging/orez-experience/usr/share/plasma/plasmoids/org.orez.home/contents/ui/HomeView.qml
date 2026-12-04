import QtQuick

// Pure QtQuick so it can be drawn and checked outside Plasma. main.qml feeds it.
Item {
    id: v
    property string userName: ""
    property var tiles: []            // [{name, icon, id}]
    property Component iconDelegate   // gets: iconName
    property date now: new Date()
    signal launch(string id)
    signal ask(string text)

    readonly property real u: Math.max(0.6, Math.min(width / 1120, height / 600))
    function greeting() {
        var h = now.getHours();
        var g = h < 5 ? "Good Night" : h < 12 ? "Good Morning" : h < 17 ? "Good Afternoon" : h < 22 ? "Good Evening" : "Good Night";
        return userName.length ? g + ", " + userName : g;
    }
    Timer { interval: 15000; running: true; repeat: true; onTriggered: v.now = new Date() }

    Row {
        id: clock
        x: 34 * v.u; y: 8 * v.u; spacing: 10 * v.u
        Text { id: hm; text: Qt.formatTime(v.now, "h:mm AP").replace(/\s*[AaPp]\.?[Mm]\.?$/, ""); color: "white"; font.pixelSize: 92 * v.u; font.weight: Font.ExtraLight; style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.5) }
        Text { text: v.now.getHours() < 12 ? "AM" : "PM"; color: "white"; font.pixelSize: 30 * v.u; font.weight: Font.Light; anchors.baseline: hm.baseline }
    }
    Text { id: date; x: 40 * v.u; anchors.top: clock.bottom; text: Qt.formatDate(v.now, "ddd, MMM d, yyyy"); color: Qt.rgba(1, 1, 1, 0.86); font.pixelSize: 24 * v.u; font.weight: Font.Light }
    Rectangle { id: bar; x: 40 * v.u; anchors.top: date.bottom; anchors.topMargin: 22 * v.u; width: 54 * v.u; height: Math.max(2, 4 * v.u); radius: 2; color: "white" }
    Text { id: greet; x: 38 * v.u; anchors.top: bar.bottom; anchors.topMargin: 14 * v.u; text: v.greeting(); color: "white"; font.pixelSize: 46 * v.u; font.weight: Font.Normal; style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.5) }
    Row {
        id: brand
        x: 40 * v.u; anchors.top: greet.bottom; anchors.topMargin: 10 * v.u; spacing: 16 * v.u
        Text { text: "O R E Z   O S"; color: Qt.rgba(1, 1, 1, 0.8); font.pixelSize: 17 * v.u; font.letterSpacing: 5 * v.u; font.weight: Font.DemiBold }
        Rectangle { width: 100 * v.u; height: 1; color: Qt.rgba(1, 1, 1, 0.6); anchors.verticalCenter: parent.verticalCenter }
    }

    Glass {
        id: askBox
        x: 0; anchors.top: brand.bottom; anchors.topMargin: 34 * v.u
        width: Math.min(v.width, 780 * v.u); height: 76 * v.u; radius: height / 2
        hovered: askMouse.containsMouse || input.activeFocus
        MouseArea { id: askMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.IBeamCursor; onClicked: input.forceActiveFocus() }
        Canvas {
            id: spark
            x: 34 * v.u; width: 44 * v.u; height: 44 * v.u; anchors.verticalCenter: parent.verticalCenter
            onPaint: {
                var c = getContext("2d"); c.reset(); c.fillStyle = "white";
                function star(cx, cy, r) { c.beginPath(); c.moveTo(cx, cy - r); c.quadraticCurveTo(cx, cy, cx + r, cy); c.quadraticCurveTo(cx, cy, cx, cy + r); c.quadraticCurveTo(cx, cy, cx - r, cy); c.quadraticCurveTo(cx, cy, cx, cy - r); c.fill(); }
                star(width * 0.42, height * 0.52, width * 0.40); star(width * 0.84, height * 0.20, width * 0.15); star(width * 0.82, height * 0.84, width * 0.11);
            }
        }
        Text { visible: input.text.length === 0; anchors.left: spark.right; anchors.leftMargin: 22 * v.u; anchors.verticalCenter: parent.verticalCenter; text: "Ask Orez anything, create, edit, render, automate…"; color: Qt.rgba(1, 1, 1, 0.72); font.pixelSize: 20 * v.u }
        TextInput {
            id: input
            anchors { left: spark.right; leftMargin: 22 * v.u; right: go.left; rightMargin: 16 * v.u; verticalCenter: parent.verticalCenter }
            color: "white"; font.pixelSize: 20 * v.u; clip: true; selectByMouse: true; selectionColor: "white"; selectedTextColor: "black"
            onAccepted: { if (text.trim().length) { v.ask(text.trim()); text = ""; } }
        }
        Rectangle {
            id: go
            anchors { right: parent.right; rightMargin: 14 * v.u; verticalCenter: parent.verticalCenter }
            width: 52 * v.u; height: width; radius: width / 2; color: goMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : "transparent"; border.width: Math.max(1, 2 * v.u); border.color: "white"
            Text { anchors.centerIn: parent; text: "→"; color: "white"; font.pixelSize: 26 * v.u }
            MouseArea { id: goMouse; anchors.fill: parent; hoverEnabled: true; onClicked: { v.ask(input.text.trim()); input.text = ""; } }
        }
    }

    Row {
        id: tileRow
        anchors.top: askBox.bottom; anchors.topMargin: 44 * v.u
        x: 12 * v.u; spacing: 18 * v.u
        Repeater {
            model: v.tiles.slice(0, 6)
            Glass {
                id: tile
                width: 168 * v.u; height: 150 * v.u; radius: 26 * v.u
                hovered: tm.containsMouse
                scale: tm.pressed ? 0.96 : 1.0
                Behavior on scale { NumberAnimation { duration: 90 } }
                Loader { id: ic; width: 66 * v.u; height: 66 * v.u; anchors.horizontalCenter: parent.horizontalCenter; y: 26 * v.u; sourceComponent: v.iconDelegate; onLoaded: item.iconName = modelData.icon }
                Text { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 22 * v.u; width: parent.width - 16 * v.u; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: modelData.name; color: "white"; font.pixelSize: 18 * v.u }
                MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; onClicked: v.launch(modelData.id) }
            }
        }
    }
}
