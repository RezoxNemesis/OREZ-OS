import QtQuick
import QtMultimedia

// A film file played as the desktop picture: silent, looping without a gap, cropped to fill the screen.
Rectangle {
    id: scene
    color: "black"
    property string film: ""
    signal failed()

    MediaPlayer {
        id: player
        source: scene.film
        loops: MediaPlayer.Infinite
        videoOutput: out
        onErrorOccurred: function(error, text) { console.warn("OREZ live film:", text); scene.failed() }
        onSourceChanged: if (source != "") play()
        Component.onCompleted: if (source != "") play()
    }
    VideoOutput {
        id: out
        anchors.fill: parent
        fillMode: VideoOutput.PreserveAspectCrop
    }
}
