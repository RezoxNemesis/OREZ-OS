import QtQuick
import org.kde.plasma.core as PlasmaCore

// The opened folder as a Plasma dialog: floating, centred, drawn with the glass theme (blur behind).
PlasmaCore.Dialog {
    id: dlg
    property alias panel: content
    location: PlasmaCore.Types.Floating
    flags: Qt.WindowStaysOnTopHint
    hideOnWindowDeactivate: true
    mainItem: FolderPanel {
        id: content
        width: implicitWidth; height: implicitHeight
        Keys.onEscapePressed: dlg.visible = false
    }
    onVisibleChanged: if (visible) { requestActivate(); content.forceActiveFocus(); } else { content.picking = false; }
}
