import QtQuick
import QtMultimedia

// A film file played as the desktop picture: silent, looping without a gap, cropped to fill the screen.
// The blood moon: when filmRed is set, on the stroke of every hour the red film (the same loop, drawn with a red moon) spreads out from the moon
// over the white one, holds for five minutes, then the moon draws its red light back in. Only one film plays outside the two changes.
Rectangle {
    id: scene
    color: "black"
    property string film: ""
    property string filmRed: ""
    property real redUntil: 0                      // ms since 1970: a preview asks for the red moon until then
    property real moonU: 0.301                     // where the moon is in the film, 0..1
    property real moonV: 0.321
    property real p: 0                             // 0 = white film, 1 = red film
    property bool redOn: false
    property bool asleep: false                    // a window covers the whole screen: the film pauses where it is and goes on later
    onAsleepChanged: { if (asleep) { white.pause(); red.pause(); } else { if (scene.p < 0.999) { white.play(); } if (red.source != "") { red.play(); } } }
    signal failed()

    function wantRed() { var d = new Date(); return scene.filmRed !== "" && (d.getMinutes() < 5 || Date.now() < scene.redUntil); }
    Timer { interval: 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: scene.redOn = scene.wantRed() }
    onRedOnChanged: redOn ? toRed() : toWhite()

    // ---- white film
    MediaPlayer {
        id: white
        source: scene.film
        loops: MediaPlayer.Infinite
        videoOutput: outW
        onErrorOccurred: function(error, text) { console.warn("OREZ live film:", text); scene.failed() }
        onSourceChanged: if (source != "" && scene.p < 0.5 && !scene.asleep) play()
        Component.onCompleted: if (source != "" && !scene.asleep) play()
    }
    // ---- red film: loaded only for the hour; it starts where the white one is, so the cat and the petals do not jump
    MediaPlayer {
        id: red
        loops: MediaPlayer.Infinite
        videoOutput: outR
        property bool synced: false
        onErrorOccurred: function(error, text) { console.warn("OREZ red moon:", text); red.source = ""; fade.stop(); scene.p = 0; }
        onPlaybackStateChanged: if (playbackState === MediaPlayer.PlayingState && !synced) { synced = true; red.position = (white.position + 120) % Math.max(1, white.duration); begin.restart(); }
    }
    Timer { id: begin; interval: 350; onTriggered: { fade.to = 1; fade.duration = 9000; fade.restart(); } }
    function toRed() {
        if (scene.filmRed === "" || scene.p > 0.5) { return; }
        red.synced = false; red.source = scene.filmRed; if (!scene.asleep) { red.play(); }
    }
    function toWhite() {
        if (red.source == "" ) { scene.p = 0; return; }
        begin.stop();
        white.position = (red.position + 120) % Math.max(1, red.duration); white.play();
        fade.to = 0; fade.duration = 7000; fade.restart();
    }
    NumberAnimation {
        id: fade; target: scene; property: "p"; easing.type: Easing.InOutSine
        onFinished: { if (scene.p >= 0.999) { white.pause(); } else if (scene.p <= 0.001) { red.stop(); red.source = ""; } }
    }

    VideoOutput { id: outW; anchors.fill: parent; fillMode: VideoOutput.PreserveAspectCrop }
    VideoOutput { id: outR; anchors.fill: parent; fillMode: VideoOutput.PreserveAspectCrop; visible: scene.p > 0.001; opacity: wave.ok ? 1 : scene.p }

    // the change itself: a red wave from the moon (shader); if the shader cannot load, a plain cross-fade
    ShaderEffect {
        id: wave
        anchors.fill: parent
        readonly property bool ok: status !== ShaderEffect.Error && GraphicsInfo.api !== GraphicsInfo.Software
        visible: ok && scene.p > 0.001 && scene.p < 0.999
        property real progress: scene.p
        property real aspect: width / Math.max(1, height)
        property point center: {
            var r = outW.contentRect;
            if (!r || r.width <= 0) { return Qt.point(scene.moonU, scene.moonV); }
            return Qt.point((r.x + scene.moonU * r.width) / Math.max(1, width), (r.y + scene.moonV * r.height) / Math.max(1, height));
        }
        property var white: ShaderEffectSource { sourceItem: outW; hideSource: wave.visible }
        property var red: ShaderEffectSource { sourceItem: outR; hideSource: wave.visible }
        fragmentShader: "redmoon.frag.qsb"
    }
}
