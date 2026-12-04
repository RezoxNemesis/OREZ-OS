import QtQuick
import QtQuick.Window
import org.kde.plasma.core as PlasmaCore

// The Island floats at the top centre of the screen, above windows, and never takes the keyboard.
PlasmaCore.Dialog {
    id: dlg
    property alias view: content
    property bool wanted: true
    location: PlasmaCore.Types.Floating
    type: PlasmaCore.Dialog.OnScreenDisplay
    flags: Qt.WindowStaysOnTopHint | Qt.WindowDoesNotAcceptFocus
    backgroundHints: PlasmaCore.Types.NoBackground
    hideOnWindowDeactivate: false
    visible: wanted && content.active
    x: Math.round((Screen.width - width) / 2)
    y: content.shape === "sliver" ? 0 : 8
    mainItem: IslandView { id: content; width: implicitWidth; height: implicitHeight }
    onWidthChanged: x = Math.round((Screen.width - width) / 2)
}
