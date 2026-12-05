import QtQuick
import QtMultimedia

// The welcome sound, loaded only when it is on (OREZ Studio > Sign-in). Without QtMultimedia this file just fails to load, silently.
SoundEffect {
    source: "file:///usr/share/orez/sounds/welcome.wav"
    volume: 0.6
    Component.onCompleted: play()
}
