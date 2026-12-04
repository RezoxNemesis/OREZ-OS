import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

PlasmoidItem {
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation
    Loader { id: runner; source: "Run.qml" }
    property var tabs: [
        { n: "Home", c: "orez-tab home" }, { n: "Orez AI", c: "orez-tab ai" }, { n: "Studio", c: "orez-tab studio" },
        { n: "Render", c: "orez-tab render" }, { n: "Projects", c: "orez-tab projects" }, { n: "Nexus", c: "orez-tab nexus" }
    ]
    fullRepresentation: Item {
        Layout.minimumWidth: row.implicitWidth + 12
        Layout.preferredWidth: row.implicitWidth + 12
        Layout.fillHeight: true
        Row {
            id: row
            anchors.centerIn: parent; spacing: 4
            Repeater {
                model: root.tabs
                Rectangle {
                    height: Math.max(22, root.height - 8); width: lbl.implicitWidth + 26; radius: height / 2
                    color: ma.containsMouse ? Qt.rgba(1, 1, 1, 0.14) : "transparent"
                    border.width: ma.containsMouse ? 1 : 0; border.color: Qt.rgba(1, 1, 1, 0.35)
                    Text { id: lbl; anchors.centerIn: parent; text: modelData.n; color: "white"; font.pixelSize: Math.max(11, Math.min(15, root.height * 0.42)) }
                    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: if (runner.item) runner.item.run(modelData.c) }
                }
            }
        }
    }
}
