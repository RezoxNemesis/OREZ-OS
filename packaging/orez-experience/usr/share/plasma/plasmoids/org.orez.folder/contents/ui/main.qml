import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

PlasmoidItem {
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation
    property var allApps: []

    function apps() { try { var l = JSON.parse(Plasmoid.configuration.apps || "[]"); return Array.isArray(l) ? l : []; } catch (e) { return []; } }
    function save(list) { Plasmoid.configuration.apps = JSON.stringify(list); }
    function sh(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'"; }
    function run(cmd) { if (runner.item) { runner.item.run(cmd); } }
    // Opening an app: the widget asks orez-open. If no answer comes back, the desktop is asked to open an orez: link instead (a second, separate way).
    property string pending: ""
    function launch(id) { if (!id) { return; } root.pending = id; root.run("orez-open " + root.sh(id)); second.restart(); }
    Timer { id: second; interval: 1800; onTriggered: { if (root.pending !== "") { Qt.openUrlExternally("orez:open?p=" + encodeURIComponent(root.pending)); root.pending = ""; } } }
    function got(cmd, out) {
        if (cmd.indexOf("orez-open ") === 0) { if (String(out).indexOf("ok") >= 0 || String(out).indexOf("fail") >= 0) { root.pending = ""; second.stop(); } return; }
        if (cmd === "orez-home-data --all") { try { root.allApps = JSON.parse(out); } catch (e) { } return; }
        if (cmd.indexOf("orez-home-data --one ") === 0) {
            try {
                var e = JSON.parse(out); if (!e || !e.id) { return; }
                var l = root.apps(); for (var i = 0; i < l.length; i++) { if (l[i].id === e.id) { return; } }
                l.push({ name: e.name, icon: e.icon, id: e.id }); root.save(l);
            } catch (err) { }
        }
    }
    function openWin() {
        if (!win.item) { return; }
        var p = win.item.panel;
        p.name = Qt.binding(function () { return Plasmoid.configuration.name; });
        p.apps = Qt.binding(function () { return root.apps(); });
        p.allApps = Qt.binding(function () { return root.allApps; });
        win.item.visible = true;
    }

    Loader { id: runner; source: "Run.qml"; onLoaded: item.done.connect(root.got) }
    Component { id: iconComp; Loader { property string iconName; source: "AppIcon.qml"; onLoaded: item.iconName = Qt.binding(function () { return iconName; }) } }
    Loader {
        id: win
        source: "FolderDialog.qml"
        onStatusChanged: if (status === Loader.Error && String(source).indexOf("Plain") < 0) { source = "FolderWindowPlain.qml"; }
        onLoaded: {
            var p = item.panel;
            p.iconDelegate = iconComp;
            p.launch.connect(function (id) { root.launch(id); });
            p.closeMe.connect(function () { win.item.visible = false; });
            p.renamed.connect(function (t) { Plasmoid.configuration.name = t; });
            p.changed.connect(function (l) { root.save(l); });
            p.wantAll.connect(function () { root.run("orez-home-data --all"); });
        }
    }

    Plasmoid.contextualActions: [
        PlasmaCore.Action { text: "Open folder"; icon.name: "folder-open"; onTriggered: root.openWin() },
        PlasmaCore.Action { text: "Shape: square"; icon.name: "draw-rectangle"; onTriggered: Plasmoid.configuration.shape = "square" },
        PlasmaCore.Action { text: "Shape: rectangle"; icon.name: "draw-rectangle"; onTriggered: Plasmoid.configuration.shape = "rectangle" },
        PlasmaCore.Action { text: "Shape: circle"; icon.name: "draw-circle"; onTriggered: Plasmoid.configuration.shape = "circle" },
        PlasmaCore.Action { text: "Shape: free size"; icon.name: "transform-scale"; onTriggered: Plasmoid.configuration.shape = "free" },
        PlasmaCore.Action { text: "New glass folder"; icon.name: "folder-new"; onTriggered: root.run("orez-folder new") },
        PlasmaCore.Action { text: "New quick note"; icon.name: "note"; onTriggered: root.run("orez-folder note") }
    ]

    fullRepresentation: FolderView {
        Layout.minimumWidth: 110; Layout.minimumHeight: 130
        implicitWidth: 214; implicitHeight: 254
        name: Plasmoid.configuration.name
        shape: Plasmoid.configuration.shape
        apps: root.apps()
        iconDelegate: iconComp
        onLaunch: (id) => root.launch(id)
        onOpen: root.openWin()
        onDropped: (url) => root.run("orez-home-data --one " + root.sh(url))
    }
}
