import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

PlasmoidItem {
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation
    fullRepresentation: NoteView {
        Layout.minimumWidth: 140; Layout.minimumHeight: 100
        implicitWidth: 260; implicitHeight: 180
        text: Plasmoid.configuration.text
        onEdited: (t) => { Plasmoid.configuration.text = t; }
    }
}
