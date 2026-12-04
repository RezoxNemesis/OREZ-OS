import QtQuick

// Pure QtQuick so it can be drawn and checked outside Plasma. main.qml feeds it.
Item {
    id: v
    property string userName: ""
    property var tiles: []            // [{name, icon, id}]
    property Component iconDelegate   // gets: iconName
    property date now: new Date()
    signal launch(string id)

    readonly property real u: Math.max(0.6, Math.min(width / 1120, height / 500))
    function greeting() {
        var h = now.getHours();
        var g = (h >= 5 && h < 12) ? "Good Morning" : (h >= 12 && h < 17) ? "Good Afternoon" : (h >= 17 && h < 21) ? "Good Evening" : "Good Night";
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

    Row {
        id: tileRow
        anchors.top: brand.bottom; anchors.topMargin: 48 * v.u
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
