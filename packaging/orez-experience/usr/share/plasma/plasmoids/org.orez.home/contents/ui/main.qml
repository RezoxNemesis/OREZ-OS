import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

PlasmoidItem {
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation
    property var info: ({ name: "", tiles: [] })

    Loader {
        id: runner
        source: "Run.qml"
        onLoaded: { item.done.connect(root.got); item.run("orez-home-data"); }
    }
    function got(cmd, out) {
        if (cmd !== "orez-home-data") { return; }
        try { root.info = JSON.parse(out); } catch (e) { }
    }
    function sh(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'"; }
    Timer { interval: 600000; running: true; repeat: true; onTriggered: if (runner.item) runner.item.run("orez-home-data") }

    fullRepresentation: HomeView {
        implicitWidth: 1120; implicitHeight: 600
        userName: root.info.name || ""
        tiles: root.info.tiles || []
        iconDelegate: Component { Loader { property string iconName; source: "AppIcon.qml"; onLoaded: item.iconName = Qt.binding(function () { return iconName; }) } }
        onLaunch: (id) => { if (runner.item) runner.item.run("orez-open " + root.sh(id)); }
        onAsk: (text) => { if (runner.item) runner.item.run("orez-ask " + root.sh(text)); }
    }
}
