import QtQuick
import org.kde.plasma.plasmoid

WallpaperItem {
    id: root
    LiveScene {
        anchors.fill: parent
        scene: root.configuration.Scene || 1
    }
}
