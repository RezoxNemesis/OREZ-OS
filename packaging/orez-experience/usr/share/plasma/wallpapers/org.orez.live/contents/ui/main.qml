import QtQuick
import org.kde.plasma.plasmoid

// OREZ live wallpaper. Scenes 1-5 are drawn in code (LiveScene). Scene 6 plays a film file in a loop (FilmScene);
// FilmScene is loaded by name so that a PC without QtMultimedia, or a missing film, falls back to scene 1 instead of a black desktop.
WallpaperItem {
    id: root
    readonly property int scene: root.configuration.Scene || 1
    readonly property string film: root.configuration.Film || ""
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
        onLoaded: { item.film = Qt.binding(function() { return root.film }); item.failed.connect(function() { root.filmFailed = true }) }
    }
}
