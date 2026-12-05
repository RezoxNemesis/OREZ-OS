import QtQuick
import org.kde.plasma.plasmoid

// OREZ live wallpaper. Scenes 1-5 are drawn in code (LiveScene). Scene 6 plays a film file in a loop (FilmScene).
// Both turn the moon red in the first five minutes of every hour (RedMoon), rest while a maximised or full-screen window
// covers the screen (Cover.qml), lean a little towards the mouse, and scatter petals where you click on the empty desktop (Touch).
// FilmScene and Cover are loaded by name, so a PC without QtMultimedia or the task manager module still gets a working wallpaper.
WallpaperItem {
    id: root
    readonly property int scene: root.configuration.Scene || 1
    readonly property string film: root.configuration.Film || ""
    readonly property bool redMoon: root.configuration.RedMoon !== false
    readonly property string filmRed: redMoon ? (root.configuration.FilmRed || "") : ""
    readonly property real redTest: Number(root.configuration.RedTest || 0)
    readonly property bool touch: root.configuration.Touch !== false
    readonly property bool asleep: cover.item ? cover.item.covered : false
    property bool filmFailed: false
    onFilmChanged: filmFailed = false
    onSceneChanged: filmFailed = false
    Loader { id: cover; source: "Cover.qml" }

    // the picture leans a little away from the mouse, as if it had depth
    property real mx: 0.5
    property real my: 0.5
    HoverHandler { id: hov; enabled: root.touch; onPointChanged: { root.mx = point.position.x / Math.max(1, root.width); root.my = point.position.y / Math.max(1, root.height); } }
    Item {
        id: world
        width: root.width; height: root.height
        scale: root.touch ? 1.03 : 1
        x: root.touch ? (0.5 - root.mx) * root.width * 0.014 : 0
        y: root.touch ? (0.5 - root.my) * root.height * 0.012 : 0
        Behavior on x { SmoothedAnimation { velocity: 40 } }
        Behavior on y { SmoothedAnimation { velocity: 40 } }

        LiveScene {
            anchors.fill: parent
            visible: !filmLoader.active || filmLoader.status !== Loader.Ready
            running: visible && !root.asleep
            scene: (root.scene >= 1 && root.scene <= 5) ? root.scene : 1
            redMoon: root.redMoon
            redUntil: root.redTest > 0 ? root.redTest + 45000 : 0
        }
        Loader {
            id: filmLoader
            anchors.fill: parent
            active: root.scene === 6 && root.film !== "" && !root.filmFailed
            source: active ? Qt.resolvedUrl("FilmScene.qml") : ""
            onStatusChanged: if (status === Loader.Error) root.filmFailed = true
            onLoaded: {
                item.film = Qt.binding(function() { return root.film });
                item.filmRed = Qt.binding(function() { return root.filmRed });
                item.redUntil = Qt.binding(function() { return root.redTest > 0 ? root.redTest + 45000 : 0 });   // "orez-livewall red": 45 s of red moon
                item.asleep = Qt.binding(function() { return root.asleep });
                item.failed.connect(function() { root.filmFailed = true });
            }
        }
    }

    // a click on the empty desktop: a little burst of petals from the point
    TapHandler {
        enabled: root.touch
        acceptedButtons: Qt.LeftButton
        gesturePolicy: TapHandler.DragThreshold
        grabPermissions: PointerHandler.TakeOverForbidden
        onTapped: function (ev) { burst.createObject(root, { cx: ev.position.x, cy: ev.position.y }); }
    }
    Component {
        id: burst
        Item {
            id: b
            property real cx: 0
            property real cy: 0
            property real t: 0
            NumberAnimation on t { from: 0; to: 1; duration: 1700; easing.type: Easing.OutCubic; onFinished: b.destroy() }
            Repeater {
                model: 14
                Rectangle {
                    property real a: index / 14 * Math.PI * 2 + Math.random() * 0.4
                    property real sp: 50 + Math.random() * 90
                    property real fallS: 40 + Math.random() * 70
                    width: 7 + Math.random() * 6; height: width * 0.6; radius: height / 2
                    color: index % 4 === 0 ? "#ff3b30" : "#f4f4f6"
                    x: b.cx + Math.cos(a) * sp * b.t - width / 2
                    y: b.cy + Math.sin(a) * sp * b.t + fallS * b.t * b.t - height / 2
                    rotation: (index % 2 ? 1 : -1) * 300 * b.t
                    opacity: 1 - b.t
                }
            }
        }
    }
}
