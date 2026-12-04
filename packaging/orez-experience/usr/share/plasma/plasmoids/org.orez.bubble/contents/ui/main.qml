import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

PlasmoidItem {
    id: root
    readonly property string mode: Plasmoid.configuration.mode || "vol"
    property var st: ({})
    preferredRepresentation: compactRepresentation
    toolTipMainText: mode === "wifi" ? "Wi-Fi" : mode === "bt" ? "Bluetooth" : "Volume"

    Loader { id: runner; source: "Run.qml"; onLoaded: { item.done.connect(root.got); item.run("orez-status all"); } }
    function got(cmd, out) { if (cmd.indexOf("orez-status") !== 0) { return; } try { root.st = JSON.parse(out); } catch (e) { } }
    function ask(args) { if (runner.item) { runner.item.run("orez-status " + args); } }
    Timer { interval: root.expanded ? 2500 : 20000; running: true; repeat: true; onTriggered: root.ask("all") }
    onExpandedChanged: (isOpen) => { if (isOpen) { root.ask("all"); } }

    compactRepresentation: MouseArea {
        Layout.minimumWidth: height * 0.9; Layout.preferredWidth: height * 0.9
        hoverEnabled: true
        onClicked: root.expanded = !root.expanded
        onWheel: (w) => {
            if (root.mode !== "vol" || !root.st.vol) { return; }
            var n = Math.max(0, Math.min(100, (root.st.vol.level || 0) + (w.angleDelta.y > 0 ? 4 : -4)));
            var s = root.st; s.vol.level = n; root.st = s; root.ask("setvol " + n);
        }
        Rectangle { anchors.centerIn: parent; width: Math.min(parent.width, parent.height) * 0.86; height: width; radius: width / 2; color: Qt.rgba(1, 1, 1, parent.containsMouse || root.expanded ? 0.16 : 0.0) }
        Glyph {
            anchors.centerIn: parent; width: Math.min(parent.width, parent.height) * 0.56; height: width
            kind: root.mode
            level: root.mode === "wifi" ? ((root.st.wifi || {}).signal || 0) / 100 : ((root.st.vol || {}).level || 0) / 100
            off: root.mode === "wifi" ? !((root.st.wifi || {}).on && ((root.st.wifi || {}).ssid || (root.st.wifi || {}).wired))
               : root.mode === "bt" ? !(root.st.bt || {}).on : ((root.st.vol || {}).muted === true)
        }
    }
    fullRepresentation: BubbleFull {
        Layout.minimumWidth: 230; Layout.minimumHeight: 268; Layout.preferredWidth: 230; Layout.preferredHeight: 268; Layout.maximumWidth: 230; Layout.maximumHeight: 268
        mode: root.mode
        st: root.st
        onSetVolume: (n) => root.ask("setvol " + n)
        onToggle: {
            if (root.mode === "vol") { root.ask("mute"); }
            else if (root.mode === "wifi") { root.ask("wifi " + ((root.st.wifi || {}).on ? "off" : "on")); }
            else { root.ask("bt " + ((root.st.bt || {}).on ? "off" : "on")); }
        }
    }
}
