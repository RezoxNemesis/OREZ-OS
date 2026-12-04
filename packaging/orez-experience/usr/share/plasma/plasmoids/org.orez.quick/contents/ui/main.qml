import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

PlasmoidItem {
    id: root
    readonly property string mode: Plasmoid.configuration.mode || "search"
    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    toolTipMainText: mode === "control" ? "Control Centre" : "Search"
    Loader { id: runner; source: "Run.qml" }
    fullRepresentation: MouseArea {
        Layout.minimumWidth: height * 0.9; Layout.preferredWidth: height * 0.9
        hoverEnabled: true
        onClicked: {
            if (!runner.item) { return; }
            runner.item.run(root.mode === "control" ? "orez-control" : "qdbus6 org.kde.krunner /App org.kde.krunner.App.display");
        }
        Rectangle { anchors.centerIn: parent; width: Math.min(parent.width, parent.height) * 0.86; height: width; radius: width / 2; color: Qt.rgba(1, 1, 1, parent.containsMouse ? 0.16 : 0.0) }
        Glyph { anchors.centerIn: parent; width: Math.min(parent.width, parent.height) * 0.56; height: width; kind: root.mode === "control" ? "sliders" : "search" }
    }
}
