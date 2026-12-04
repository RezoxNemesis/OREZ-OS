import QtQuick
import QtQuick.Window

// Used only if the Plasma dialog cannot be created: the same panel in an ordinary frameless window.
Window {
    id: win
    property alias panel: content
    flags: Qt.FramelessWindowHint | Qt.Dialog | Qt.WindowStaysOnTopHint
    color: "transparent"
    width: content.implicitWidth; height: content.implicitHeight
    Glass { anchors.fill: parent; radius: 28; strength: 0.88 }
    FolderPanel { id: content; anchors.fill: parent; Keys.onEscapePressed: win.visible = false }
    onActiveChanged: if (!active) { visible = false; content.picking = false; }
    onVisibleChanged: if (visible) { requestActivate(); }
}
