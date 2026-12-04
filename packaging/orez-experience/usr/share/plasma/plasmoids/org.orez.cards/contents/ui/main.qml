import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

PlasmoidItem {
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    Loader { id: sens; source: "Sens.qml" }
    property var live: ({ media: {}, players: [], timer: {}, phone: {}, toggles: {}, notices: [] })
    property int busyFor: 0
    Loader { id: runner; source: "Run.qml"; onLoaded: { item.done.connect(root.got); item.run("orez-live all"); } }
    function got(cmd, out) {
        if (cmd.indexOf("orez-live") !== 0) { return; }
        try {
            var j = JSON.parse(out);
            if (j.media !== undefined && j.toggles !== undefined) { root.live = j; return; }
            var l = { media: root.live.media, players: root.live.players, timer: root.live.timer, phone: root.live.phone, toggles: root.live.toggles, notices: root.live.notices };
            if (j.players !== undefined) { l.players = j.players; root.live = l; return; }
            if (j.timer !== undefined) { l.timer = j.timer; root.live = l; return; }
            if (j.title !== undefined) { l.media = j; } else if (j.night !== undefined) { l.toggles = j; } else if (j.battery !== undefined) { l.phone = j; }
            root.live = l;
        } catch (e) { }
    }
    function run(cmd) { if (runner.item) { runner.item.run(cmd); } }
    function sh(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'"; }
    // every 4 s while music plays, else every 12 s; counts how long the GPU has been busy for the Island
    Timer {
        interval: (island.item && island.item.view.expanded) ? 2000 : ((root.live.media && root.live.media.playing) || (root.live.timer && root.live.timer.active)) ? 4000 : 12000; running: true; repeat: true
        onTriggered: { root.run("orez-live all"); var g = sens.item ? sens.item.gpu : 0; root.busyFor = g >= 85 ? root.busyFor + interval / 1000 : 0; }
    }
    Loader {
        id: island
        source: Plasmoid.configuration.island ? "IslandDialog.qml" : ""
        onLoaded: {
            item.view.playerAct.connect(function (id, what, arg) { root.run("orez-live player " + root.sh(id) + " " + what + (arg !== "" ? " " + root.sh(arg) : "")); });
            item.view.timerAct.connect(function (what, arg) { root.run("orez-live timer " + what + (arg !== "" ? " " + root.sh(arg) : "")); });
            item.view.act.connect(function (c) { root.run(c); });
        }
    }
    Binding { target: island.item ? island.item.view : null; property: "players"; value: root.live.players || []; when: island.item !== null }
    Binding { target: island.item ? island.item.view : null; property: "timer"; value: root.live.timer || ({}); when: island.item !== null }
    Binding { target: island.item ? island.item.view : null; property: "toggles"; value: root.live.toggles || ({}); when: island.item !== null }
    Binding { target: island.item ? island.item.view : null; property: "notices"; value: root.live.notices || []; when: island.item !== null }
    Binding { target: island.item ? island.item.view : null; property: "gpu"; value: sens.item ? sens.item.gpu : 0; when: island.item !== null }
    Binding { target: island.item ? island.item.view : null; property: "busyFor"; value: root.busyFor; when: island.item !== null }
    Plasmoid.contextualActions: [
        PlasmaCore.Action { text: "New glass folder"; icon.name: "folder-new"; onTriggered: root.run("orez-folder new") },
        PlasmaCore.Action { text: "New quick note"; icon.name: "note"; onTriggered: root.run("orez-folder note") },
        PlasmaCore.Action { text: Plasmoid.configuration.island ? "Hide OREZ Island" : "Show OREZ Island"; icon.name: "view-visible"; onTriggered: Plasmoid.configuration.island = !Plasmoid.configuration.island }
    ]
    function parsed() { try { var l = JSON.parse(Plasmoid.configuration.tasks || "[]"); return Array.isArray(l) ? l : []; } catch (e) { return []; } }

    fullRepresentation: CardsView {
        implicitWidth: 380; implicitHeight: 900
        cpu: sens.item ? sens.item.cpu : 0
        ram: sens.item ? sens.item.ram : 0
        gpu: sens.item ? sens.item.gpu : 0
        tasks: root.parsed()
        notices: root.live.notices || []
        media: root.live.media || ({})
        phone: root.live.phone || ({})
        toggles: root.live.toggles || ({})
        onAct: (cmd) => root.run(cmd)
        onMediaAct: (w) => root.run("orez-live media " + w)
        onPhoneAct: (w) => root.run("orez-live phone " + w)
        onToggleAct: (w) => root.run("orez-live toggle " + w)
        onTasksEdited: (list) => { Plasmoid.configuration.tasks = JSON.stringify(list); }
        onOpenSystem: root.run("orez-pulse --show")
    }
}
