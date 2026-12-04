import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

PlasmoidItem {
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    Loader { id: sens; source: "Sens.qml" }
    property var notices: []
    Plasmoid.contextualActions: [
        PlasmaCore.Action { text: "New glass folder"; icon.name: "folder-new"; onTriggered: { if (runner.item) { runner.item.run("orez-folder new"); } } }
    ]
    Loader { id: runner; source: "Run.qml"; onLoaded: { item.done.connect(root.got); item.run("orez-today"); } }
    function got(cmd, out) { if (cmd !== "orez-today") { return; } try { root.notices = JSON.parse(out); } catch (e) { } }
    Timer { interval: 180000; running: true; repeat: true; onTriggered: if (runner.item) runner.item.run("orez-today") }
    function parsed() { try { var l = JSON.parse(Plasmoid.configuration.tasks || "[]"); return Array.isArray(l) ? l : []; } catch (e) { return []; } }

    fullRepresentation: CardsView {
        implicitWidth: 360; implicitHeight: 480
        cpu: sens.item ? sens.item.cpu : 0
        ram: sens.item ? sens.item.ram : 0
        gpu: sens.item ? sens.item.gpu : 0
        tasks: root.parsed()
        notices: root.notices
        onAct: (cmd) => { if (runner.item) runner.item.run(cmd); }
        onTasksEdited: (list) => { Plasmoid.configuration.tasks = JSON.stringify(list); }
        onOpenSystem: { if (runner.item) runner.item.run("orez-pulse --show"); }
    }
}
