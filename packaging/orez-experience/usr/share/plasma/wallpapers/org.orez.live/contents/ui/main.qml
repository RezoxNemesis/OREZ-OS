import QtQuick
import org.kde.plasma.plasmoid

// OREZ live wallpaper. Scenes 1-5 are drawn in code (LiveScene). Scene 6 plays a film file in a loop (FilmScene), and with FilmRed set
// the moon turns red on the stroke of every hour. FilmScene is loaded by name so that a PC without QtMultimedia, or a missing film,
// falls back to scene 1 instead of a black desktop.
WallpaperItem {
    id: root
    readonly property int scene: root.configuration.Scene || 1
    readonly property string film: root.configuration.Film || ""
    readonly property string filmRed: root.configuration.FilmRed || ""
    readonly property real redTest: Number(root.configuration.RedTest || 0)
    property bool filmFailed: false
    onFilmChanged: filmFailed = false
    onSceneChanged: filmFailed = false

    LiveScene {
        anchors.fill: parent
        visible: !filmLoader.active || filmLoader.status !== Loader.Ready
        scene: (root.scene >= 1 && root.scene <= 5) ? root.scene : 1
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
            item.redUntil = Qt.binding(function() { return root.redTest > 0 ? root.redTest + 45000 : 0 });   // "orez-livewall red": 45 s of red moon to see it
            item.failed.connect(function() { root.filmFailed = true });
        }
    }
}
