import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

PlasmoidItem {
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation
    property string who: ""
    property var home: ({ opts: {}, weather: {} })
    function run(cmd) { if (runner.item) { runner.item.run(cmd); } }
    Plasmoid.contextualActions: [
        PlasmaCore.Action { text: "New glass folder"; icon.name: "folder-new"; onTriggered: root.run("orez-folder new") },
        PlasmaCore.Action { text: "New quick note"; icon.name: "note"; onTriggered: root.run("orez-folder note") },
        PlasmaCore.Action { text: "Live wallpaper…"; icon.name: "preferences-desktop-wallpaper"; onTriggered: root.run("orez-livewall") },
        PlasmaCore.Action { text: (root.home.opts && root.home.opts.weather) ? "Hide weather" : "Show weather (uses the internet)"; icon.name: "weather-clear"; onTriggered: root.run("orez-live set weather " + ((root.home.opts && root.home.opts.weather) ? "off" : "on")) },
        PlasmaCore.Action { text: (root.home.opts && root.home.opts.daywall) ? "Stop changing the wallpaper by time" : "Wallpaper follows the time of day"; icon.name: "preferences-desktop-wallpaper"; onTriggered: root.run("orez-live set daywall " + ((root.home.opts && root.home.opts.daywall) ? "off" : "on")) }
    ]
    Timer { interval: 600000; running: true; repeat: true; onTriggered: root.run("orez-live home") }
    Loader {
        id: runner
        source: "Run.qml"
        onLoaded: { item.done.connect(root.got); item.run("orez-home-data"); item.run("orez-live home"); }
    }
    function got(cmd, out) {
        try {
            if (cmd === "orez-home-data") { root.who = JSON.parse(out).name || ""; }
            else if (cmd === "orez-live home") { root.home = JSON.parse(out); }
            else if (cmd.indexOf("orez-live set") === 0) { root.run("orez-live home"); }
        } catch (e) { }
    }
    fullRepresentation: HomeView {
        implicitWidth: 640; implicitHeight: 300
        userName: root.who
        weather: (root.home.weather && root.home.weather.ok) ? root.home.weather.text : ""
    }
}
