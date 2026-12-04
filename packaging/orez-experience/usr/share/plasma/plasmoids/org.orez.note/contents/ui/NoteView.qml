import QtQuick

// A glass sticky note. Pure QtQuick.
Item {
    id: n
    property string text: ""
    signal edited(string t)
    Glass { anchors.fill: parent; radius: 24; strength: 0.74; hovered: ed.activeFocus }
    Text { x: parent.width - 34; y: 8; text: "📌"; font.pixelSize: 18; rotation: 20; opacity: 0.9 }
    Text { visible: ed.text.length === 0 && !ed.activeFocus; anchors.centerIn: parent; text: "Click to write a note"; color: Qt.rgba(1, 1, 1, 0.6); font.pixelSize: 16; font.italic: true }
    Flickable {
        anchors.fill: parent; anchors.margins: 20; anchors.topMargin: 26; contentHeight: ed.contentHeight; clip: true
        TextEdit {
            id: ed
            width: parent.width; wrapMode: TextEdit.Wrap; color: "white"; selectByMouse: true; selectionColor: "white"; selectedTextColor: "black"
            font.pixelSize: Math.max(17, Math.min(28, n.width / 10)); font.italic: true
            text: n.text
            onTextChanged: if (activeFocus) { save.restart(); }
            Timer { id: save; interval: 700; onTriggered: n.edited(ed.text) }
        }
    }
}
