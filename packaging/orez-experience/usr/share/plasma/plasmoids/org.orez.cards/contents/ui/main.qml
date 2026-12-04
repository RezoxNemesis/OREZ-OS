import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

PlasmoidItem {
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    Loader { id: sens; source: "Sens.qml" }
    Loader { id: runner; source: "Run.qml" }
    function parsed() { try { var l = JSON.parse(Plasmoid.configuration.tasks || "[]"); return Array.isArray(l) ? l : []; } catch (e) { return []; } }

    fullRepresentation: CardsView {
        implicitWidth: 360; implicitHeight: 480
        cpu: sens.item ? sens.item.cpu : 0
        ram: sens.item ? sens.item.ram : 0
        gpu: sens.item ? sens.item.gpu : 0
        tasks: root.parsed()
        onTasksEdited: (list) => { Plasmoid.configuration.tasks = JSON.stringify(list); }
        onOpenSystem: { if (runner.item) runner.item.run("orez-pulse --show"); }
    }
}
