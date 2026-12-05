import QtQuick

// The opened folder: big glass tiles, rename, add and remove. Pure QtQuick; the window around it is separate.
Item {
    id: p
    property string name: "Folder"
    property var apps: []
    property var allApps: []                 // filled when the picker opens
    property Component iconDelegate
    property bool picking: false
    signal launch(string id)
    signal closeMe()
    signal renamed(string text)
    signal changed(var list)
    signal wantAll()
    readonly property int perRow: 4
    readonly property real tile: 128
    implicitWidth: perRow * tile + 56
    implicitHeight: 96 + Math.min(3, Math.max(1, Math.ceil(((picking ? Math.max(8, shown().length) : apps.length + 1)) / perRow))) * (tile + 22) + (picking ? 52 : 14)

    function shown() {
        var q = search.text.toLowerCase(), out = [], have = {};
        for (var j = 0; j < apps.length; j++) { have[apps[j].id] = 1; }
        for (var i = 0; i < allApps.length; i++) { if (!have[allApps[i].id] && (q === "" || allApps[i].name.toLowerCase().indexOf(q) >= 0)) { out.push(allApps[i]); } }
        return out;
    }
    function edit(fn) { var l = apps.slice(); fn(l); p.changed(l); }
    // opening: the glass swells into place and the tiles arrive one after another, each with a small bounce
    transformOrigin: Item.Top
    scale: 0.9; opacity: 0
    Component.onCompleted: openA.start()
    ParallelAnimation { id: openA
        NumberAnimation { target: p; property: "scale"; to: 1; duration: 380; easing.type: Easing.OutBack; easing.overshoot: 1.3 }
        NumberAnimation { target: p; property: "opacity"; to: 1; duration: 240; easing.type: Easing.OutCubic } }

    TextInput {
        id: title
        x: 30; y: 22; width: parent.width - 150; clip: true
        text: p.name; color: "white"; font.pixelSize: 36; font.weight: Font.DemiBold; readOnly: !editing; selectByMouse: true
        property bool editing: false
        onAccepted: { editing = false; focus = false; if (text.trim().length) { p.renamed(text.trim()); } else { text = p.name; } }
    }
    Text { x: 30 + Math.min(title.contentWidth, title.width) + 14; y: 30; text: "✎"; color: Qt.rgba(1, 1, 1, title.editing ? 1 : 0.7); font.pixelSize: 24
        MouseArea { anchors.fill: parent; anchors.margins: -8; onClicked: { title.editing = true; title.forceActiveFocus(); title.selectAll(); } } }
    Rectangle {
        anchors.right: parent.right; anchors.rightMargin: 22; y: 22; width: 38; height: 38; radius: 19
        color: cm.containsMouse ? Qt.rgba(1, 1, 1, 0.18) : "transparent"; border.width: 1.5; border.color: "white"
        Text { anchors.centerIn: parent; text: "✕"; color: "white"; font.pixelSize: 16 }
        MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; onClicked: { if (p.picking) { p.picking = false; } else { p.closeMe(); } } }
    }

    Rectangle {
        id: sbox; visible: p.picking
        x: 30; y: 82; width: parent.width - 60; height: 38; radius: 19; color: Qt.rgba(1, 1, 1, 0.08); border.width: 1; border.color: Qt.rgba(1, 1, 1, search.activeFocus ? 0.6 : 0.25)
        Text { visible: search.text.length === 0; x: 18; anchors.verticalCenter: parent.verticalCenter; text: "Search your apps and games to add…"; color: Qt.rgba(1, 1, 1, 0.6); font.pixelSize: 15 }
        TextInput { id: search; anchors.fill: parent; anchors.leftMargin: 18; anchors.rightMargin: 18; verticalAlignment: TextInput.AlignVCenter; color: "white"; font.pixelSize: 15; clip: true; selectByMouse: true }
    }

    Flickable {
        id: fl
        x: 28; y: p.picking ? 132 : 88; width: parent.width - 56; height: parent.height - y - 14
        contentHeight: grid.height; clip: true; boundsBehavior: Flickable.StopAtBounds
        Grid {
            id: grid
            columns: p.perRow
            Repeater {
                model: p.picking ? p.shown() : p.apps.concat([{ add: true }])
                Item {
                    id: cellItem
                    width: p.tile; height: p.tile + 22
                    opacity: 0; property real lift: 14
                    transform: Translate { y: cellItem.lift }
                    SequentialAnimation { running: true
                        PauseAnimation { duration: 90 + Math.min(500, index * 35) }
                        ParallelAnimation {
                            NumberAnimation { target: cellItem; property: "opacity"; to: 1; duration: 260 }
                            NumberAnimation { target: cellItem; property: "lift"; to: 0; duration: 380; easing.type: Easing.OutBack; easing.overshoot: 1.8 } } }
                    property bool isAdd: modelData.add === true
                    Glass { visible: !cellItem.isAdd; x: 14; y: 4; width: p.tile - 28; height: width; radius: 24; strength: 0.5; hovered: tm.containsMouse }
                    Rectangle { visible: cellItem.isAdd; x: 14; y: 4; width: p.tile - 28; height: width; radius: 24; color: tm.containsMouse ? Qt.rgba(1, 1, 1, 0.10) : "transparent"; border.width: 1.5; border.color: Qt.rgba(1, 1, 1, 0.7)
                        Text { anchors.centerIn: parent; text: "+"; color: "white"; font.pixelSize: 40; font.weight: Font.Light } }
                    Loader { visible: !cellItem.isAdd; x: 14 + (p.tile - 28) * 0.2; y: 4 + (p.tile - 28) * 0.2; width: (p.tile - 28) * 0.6; height: width; sourceComponent: p.iconDelegate; onLoaded: if (!cellItem.isAdd) item.iconName = modelData.icon }
                    Text { x: 4; y: p.tile - 18; width: p.tile - 8; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: cellItem.isAdd ? "Add" : modelData.name; color: "white"; font.pixelSize: 17 }
                    MouseArea {
                        id: tm; anchors.fill: parent; hoverEnabled: true
                        onClicked: {
                            if (cellItem.isAdd) { search.text = ""; p.picking = true; p.wantAll(); search.forceActiveFocus(); }
                            else if (p.picking) { var e = { name: modelData.name, icon: modelData.icon, id: modelData.id }; p.edit(function (l) { l.push(e); }); }
                            else { p.launch(modelData.id); p.closeMe(); }
                        }
                    }
                    // remove and "make first" appear on hover, only for apps already in the folder
                    Row {
                        visible: !cellItem.isAdd && !p.picking && (tm.containsMouse || xm.containsMouse || um.containsMouse)
                        x: p.tile - 58; y: 0; spacing: 4
                        Rectangle { width: 24; height: 24; radius: 12; color: um.containsMouse ? "white" : Qt.rgba(0, 0, 0, 0.8); border.width: 1; border.color: "white"; visible: index > 0
                            Text { anchors.centerIn: parent; text: "↑"; color: um.containsMouse ? "black" : "white"; font.pixelSize: 13 }
                            MouseArea { id: um; anchors.fill: parent; hoverEnabled: true; onClicked: p.edit(function (l) { var e = l.splice(index, 1)[0]; l.unshift(e); }) } }
                        Rectangle { width: 24; height: 24; radius: 12; color: xm.containsMouse ? "white" : Qt.rgba(0, 0, 0, 0.8); border.width: 1; border.color: "white"
                            Text { anchors.centerIn: parent; text: "✕"; color: xm.containsMouse ? "black" : "white"; font.pixelSize: 11 }
                            MouseArea { id: xm; anchors.fill: parent; hoverEnabled: true; onClicked: p.edit(function (l) { l.splice(index, 1); }) } }
                    }
                }
            }
        }
    }
    Text { visible: p.picking && p.allApps.length === 0; anchors.centerIn: fl; text: "Looking for your apps…"; color: Qt.rgba(1, 1, 1, 0.7); font.pixelSize: 15 }
}
