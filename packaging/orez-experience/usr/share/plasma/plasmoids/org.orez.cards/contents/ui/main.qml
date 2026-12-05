import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

PlasmoidItem {
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    Loader { id: sens; source: "Sens.qml" }
    property var live: ({ media: {}, players: [], timer: {}, phone: {}, toggles: {}, notices: [], game: {}, opts: {} })
    property int busyFor: 0
    Loader { id: runner; source: "Run.qml"; onLoaded: { item.done.connect(root.got); item.run("orez-live all"); } }
    function got(cmd, out) {
        if (cmd.indexOf("orez-game") === 0) {           // Game Mode switched: look again now, and show the session that ended
            try { var gj = JSON.parse(out); if (gj.summary && island.item && gj.summary.minutes >= 1) { island.item.view.showSummary(gj.summary); } } catch (e) { }
            soon.restart(); return;
        }
        if (cmd === "orez-live brief") {
            try { var b = JSON.parse(out); Plasmoid.configuration.lastBrief = b.day; if (island.item) { island.item.view.showBrief(b); } } catch (e) { }
            return;
        }
        if (cmd.indexOf("orez-focus") === 0) { soon.restart(); return; }
        if (cmd.indexOf("orez-live") !== 0) { return; }
        try {
            var j = JSON.parse(out);
            if (j.media !== undefined && j.toggles !== undefined) { root.live = j; return; }
            var l = { media: root.live.media, players: root.live.players, timer: root.live.timer, phone: root.live.phone, toggles: root.live.toggles, notices: root.live.notices, game: root.live.game, opts: root.live.opts };
            if (j.players !== undefined) { l.players = j.players; root.live = l; return; }
            if (j.timer !== undefined) { l.timer = j.timer; root.live = l; return; }
            if (j.title !== undefined) { l.media = j; } else if (j.night !== undefined) { l.toggles = j; } else if (j.battery !== undefined) { l.phone = j; }
            root.live = l;
        } catch (e) { }
    }
    function run(cmd) { if (runner.item) { runner.item.run(cmd); } }
    function sh(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'"; }
    // The Island's eyes: what the front window is doing, and a doorbell for players. Both are optional; without them it still works, only slower.
    Loader { id: wins; source: "Wins.qml" }
    Loader { id: bell; source: "Mpris.qml"; onLoaded: item.changed.connect(function () { soon.restart(); }) }
    Timer { id: soon; interval: 250; onTriggered: root.run("orez-live all") }
    // a look every 2 s while the panel is open, 4 s while something plays, else 6 s; counts how long the GPU has been busy
    Timer {
        interval: (island.item && island.item.view.expanded) ? 2000 : ((root.live.media && root.live.media.playing) || (root.live.timer && root.live.timer.active)) ? 4000 : 6000; running: true; repeat: true
        onTriggered: { root.run("orez-live all"); var g = sens.item ? sens.item.gpu : 0; root.busyFor = g >= 85 ? root.busyFor + interval / 1000 : 0; }
    }
    // ---- Auto Game Mode. A game is a window whose app is a Steam/Proton/Wine/emulator one, in front and full screen or maximised.
    // 3 s of that switches Game Mode on; when no game window is open for 10 s it switches off again (only if it switched it on).
    property int gameSeen: 0
    property int gameGone: 0
    property bool autoGame: false
    property int starting: 0
    property string declined: ""                 // a game you ended Game Mode for yourself: not started again while it stays open
    readonly property var gameRe: /steam_app|steam_proton|gamescope|proton|wine|\.exe\b|lutris|heroic|retroarch|minecraft|dolphin-emu|pcsx2|rpcs3|ryujinx|yuzu|cemu|ppsspp|duckstation|itch|bottles/i
    function isGame(app) { return gameRe.test(String(app)); }
    property bool gameOn: root.live.game !== undefined && root.live.game.on === true
    onGameOnChanged: {
        if (!gameOn && autoGame) { autoGame = false; }
        if (!gameOn && gameSeen > 0 && wins.item) { declined = wins.item.frontApp; }     // ended by hand while the game is still in front
        if (gameOn) { starting = 0; }
    }
    Timer {
        interval: 1000; running: true; repeat: true
        onTriggered: {
            var o = root.live.opts || {}, w = wins.item;
            if (!w) { return; }
            if (root.starting > 0) { root.starting -= 1; }
            var front = root.isGame(w.frontApp) && (w.fullscreen || w.maximized);
            root.gameSeen = front ? root.gameSeen + 1 : 0;
            if (root.declined !== "" && w.frontApp !== root.declined) {
                var still = false; for (var k = 0; k < w.open.length; k++) { if (w.open[k].app === root.declined) { still = true; } }
                if (!still) { root.declined = ""; }
            }
            if (o.gameAuto !== false && root.gameSeen >= 3 && !root.gameOn && root.starting === 0 && w.frontApp !== root.declined) {
                root.autoGame = true; root.starting = 15; root.run("orez-game on " + root.sh(w.frontTitle));
            }
            if (root.autoGame && root.gameOn) {
                var any = false; for (var j = 0; j < w.open.length; j++) { if (root.isGame(w.open[j].app)) { any = true; } }
                root.gameGone = any ? 0 : root.gameGone + 1;
                if (root.gameGone >= 10) { root.gameGone = 0; root.autoGame = false; root.run("orez-game off"); }
            }
            // the morning brief: once a day, the first time the desktop is free
            var d = new Date(), day = Qt.formatDate(d, "yyyy-MM-dd");
            if (o.brief !== false && d.getHours() >= 5 && Plasmoid.configuration.lastBrief !== day && !w.fullscreen && !root.gameOn && island.item) {
                Plasmoid.configuration.lastBrief = day; root.run("orez-live brief");
            }
        }
    }
    Loader {
        id: island
        source: Plasmoid.configuration.island ? "IslandDialog.qml" : ""
        onLoaded: {
            item.view.playerAct.connect(function (id, what, arg) { root.run("orez-live player " + root.sh(id) + " " + what + (arg !== "" ? " " + root.sh(arg) : "")); soon.restart(); });
            item.view.timerAct.connect(function (what, arg) { root.run("orez-live timer " + what + (arg !== "" ? " " + root.sh(arg) : "")); });
            item.view.act.connect(function (c) { root.run(c); });
        }
    }
    Binding { target: island.item ? island.item.view : null; property: "players"; value: root.live.players || []; when: island.item !== null }
    Binding { target: island.item ? island.item.view : null; property: "timer"; value: root.live.timer || ({}); when: island.item !== null }
    Binding { target: island.item ? island.item.view : null; property: "toggles"; value: root.live.toggles || ({}); when: island.item !== null }
    Binding { target: island.item ? island.item.view : null; property: "notices"; value: root.live.notices || []; when: island.item !== null }
    Binding { target: island.item ? island.item.view : null; property: "gpu"; value: sens.item ? sens.item.gpu : 0; when: island.item !== null }
    Binding { target: island.item ? island.item.view : null; property: "fullscreen"; value: wins.item ? wins.item.fullscreen : false; when: island.item !== null }
    Binding { target: island.item ? island.item.view : null; property: "frontTitle"; value: wins.item ? wins.item.frontTitle : ""; when: island.item !== null }
    Binding { target: island.item ? island.item.view : null; property: "frontApp"; value: wins.item ? wins.item.frontApp : ""; when: island.item !== null }
    Binding { target: island.item ? island.item.view : null; property: "openWins"; value: wins.item ? wins.item.open : []; when: island.item !== null }
    Binding { target: island.item ? island.item.view : null; property: "maximized"; value: wins.item ? wins.item.maximized : false; when: island.item !== null }
    Binding { target: island.item ? island.item.view : null; property: "covered"; value: wins.item ? wins.item.covered : false; when: island.item !== null }
    Binding { target: island.item ? island.item.view : null; property: "edgeNear"; value: wins.item ? wins.item.edgeNear : false; when: island.item !== null }
    Binding { target: island.item ? island.item.view : null; property: "game"; value: root.live.game || ({}); when: island.item !== null }
    Binding { target: island.item ? island.item.view : null; property: "opts"; value: root.live.opts || ({}); when: island.item !== null }
    Binding { target: island.item ? island.item.view : null; property: "busyFor"; value: root.busyFor; when: island.item !== null }
    Plasmoid.contextualActions: [
        PlasmaCore.Action { text: "New glass folder"; icon.name: "folder-new"; onTriggered: root.run("orez-folder new") },
        PlasmaCore.Action { text: root.gameOn ? "End Game Mode" : "Game Mode now"; icon.name: "applications-games"; onTriggered: root.run("orez-game toggle") },
        PlasmaCore.Action { text: "Focus for 25 minutes"; icon.name: "chronometer"; onTriggered: root.run("orez-focus 25") },
        PlasmaCore.Action { text: "OREZ Studio"; icon.name: "preferences-desktop-theme"; onTriggered: root.run("orez-studio") },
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
