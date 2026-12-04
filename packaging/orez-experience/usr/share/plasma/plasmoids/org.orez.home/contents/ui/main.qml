import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

PlasmoidItem {
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation
    property string who: ""
    Plasmoid.contextualActions: [
        PlasmaCore.Action { text: "New glass folder"; icon.name: "folder-new"; onTriggered: { if (runner.item) { runner.item.run("orez-folder new"); } } }
    ]
    Loader {
        id: runner
        source: "Run.qml"
        onLoaded: { item.done.connect(root.got); item.run("orez-home-data"); }
    }
    function got(cmd, out) { if (cmd !== "orez-home-data") { return; } try { root.who = JSON.parse(out).name || ""; } catch (e) { } }
    fullRepresentation: HomeView {
        implicitWidth: 640; implicitHeight: 300
        userName: root.who
    }
}
