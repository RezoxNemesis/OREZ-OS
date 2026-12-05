import QtQuick

// OREZ live wallpaper: one of the ink paintings with slow movement drawn over it in code
// (drifting petals, twinkling stars, mist, fireflies, a breathing glow, a shooting star) and a very slow zoom.
// Pure QtQuick, a few dozen light items, no video file.
Item {
    id: s
    property int scene: 1
    property bool running: true
    // the hour's red moon: a red painting of the same scene spreads out from the moon (same wave as the film), five minutes, then back
    property bool redMoon: true
    property real redUntil: 0
    property real p: 0
    property bool redOn: false
    Timer { interval: 1000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: { var d = new Date(); s.redOn = s.redMoon && picR.status === Image.Ready && (d.getMinutes() < 5 || Date.now() < s.redUntil); } }
    onRedOnChanged: { fade.to = redOn ? 1 : 0; fade.duration = redOn ? 9000 : 7000; fade.restart(); }
    NumberAnimation { id: fade; target: s; property: "p"; easing.type: Easing.InOutSine }
    readonly property var scenes: [
        { name: "Sleeping Under the Tree", img: "OREZ-Ink-SleepingUnderTheTree", stars: 46, sky: [0.0, 0.0, 0.62, 0.55], petals: 16, wind: 0.10, mist: 2, mistY: 0.74, flies: 0, glows: [[0.256, 0.172, 0.13]], shoot: true },
        { name: "Moon Tree", img: "OREZ-Ink-MoonTree", stars: 18, sky: [0.0, 0.0, 0.40, 0.30], petals: 20, wind: -0.16, mist: 3, mistY: 0.62, flies: 0, glows: [[0.50, 0.19, 0.16]], shoot: false },
        { name: "Moon River", img: "OREZ-Ink-MoonRiver", stars: 40, sky: [0.25, 0.0, 0.80, 0.42], petals: 8, wind: 0.08, mist: 1, mistY: 0.80, flies: 14, glows: [[0.872, 0.086, 0.09], [0.505, 0.865, 0.07]], shoot: true },
        { name: "Village, Night", img: "OREZ-Ink-VillageNight", stars: 20, sky: [0.35, 0.0, 0.85, 0.22], petals: 12, wind: 0.12, mist: 2, mistY: 0.55, flies: 10, glows: [[0.93, 0.26, 0.06], [0.125, 0.165, 0.05], [0.365, 0.262, 0.04]], shoot: false },
        { name: "Ring at Dusk", img: "OREZ-Ink-RingDusk", stars: 44, sky: [0.25, 0.0, 0.98, 0.38], petals: 0, wind: 0.2, mist: 3, mistY: 0.66, flies: 0, glows: [[0.725, 0.585, 0.08]], shoot: true }
    ]
    readonly property var sc: scenes[Math.max(1, Math.min(scenes.length, scene)) - 1]
    clip: true

    Item {
        id: pic
        width: parent.width; height: parent.height
        transformOrigin: Item.Center
        Image { id: picW; anchors.fill: parent; source: "file:///usr/share/wallpapers/" + s.sc.img + "/contents/images/1920x1080.jpg"; fillMode: Image.PreserveAspectCrop; asynchronous: true; smooth: true }
        Image { id: picR; anchors.fill: parent; source: "file:///usr/share/orez/livewall/red/" + s.sc.img + ".jpg"; fillMode: Image.PreserveAspectCrop; asynchronous: true; smooth: true
            visible: s.p > 0.001; opacity: wave.ok ? 1 : s.p }
        SequentialAnimation on scale { running: s.running; loops: Animation.Infinite
            NumberAnimation { from: 1.0; to: 1.045; duration: 38000; easing.type: Easing.InOutSine }
            NumberAnimation { from: 1.045; to: 1.0; duration: 38000; easing.type: Easing.InOutSine } }
        SequentialAnimation on x { running: s.running; loops: Animation.Infinite
            NumberAnimation { from: 0; to: -s.width * 0.008; duration: 52000; easing.type: Easing.InOutSine }
            NumberAnimation { from: -s.width * 0.008; to: 0; duration: 52000; easing.type: Easing.InOutSine } }
    }
    ShaderEffect {
        id: wave
        anchors.fill: pic
        scale: pic.scale; x: pic.x; transformOrigin: Item.Center
        readonly property bool ok: status !== ShaderEffect.Error && GraphicsInfo.api !== GraphicsInfo.Software
        visible: ok && s.p > 0.001 && s.p < 0.999
        property real progress: s.p
        property real aspect: width / Math.max(1, height)
        property point center: Qt.point(s.sc.glows[0][0], s.sc.glows[0][1])
        property var white: ShaderEffectSource { sourceItem: picW; hideSource: wave.visible }
        property var red: ShaderEffectSource { sourceItem: picR; hideSource: wave.visible }
        fragmentShader: "redmoon.frag.qsb"
    }

    // a soft breathing glow on the moon and on lamps
    Repeater {
        model: s.sc.glows
        Canvas {
            property real r: modelData[2] * s.width
            x: modelData[0] * s.width - r; y: modelData[1] * s.height - r; width: 2 * r; height: 2 * r
            property bool red: s.p > 0.5
            onRedChanged: requestPaint()
            onWidthChanged: requestPaint()
            onPaint: { var c = getContext("2d"); c.reset(); var g = c.createRadialGradient(r, r, r * 0.25, r, r, r), k = red ? "255,50,35" : "255,255,255";
                g.addColorStop(0, "rgba(" + k + ",0.34)"); g.addColorStop(0.5, "rgba(" + k + ",0.10)"); g.addColorStop(1, "rgba(" + k + ",0)"); c.fillStyle = g; c.fillRect(0, 0, width, height); }
            SequentialAnimation on opacity { running: s.running; loops: Animation.Infinite
                NumberAnimation { from: 0.35; to: 1.0; duration: 3600 + index * 900; easing.type: Easing.InOutSine }
                NumberAnimation { from: 1.0; to: 0.35; duration: 4200 + index * 700; easing.type: Easing.InOutSine } }
        }
    }

    // stars that twinkle, only in the sky part of the picture
    Repeater {
        model: s.sc.stars
        Rectangle {
            property real r1: Math.random(); property real r2: Math.random(); property real r3: Math.random()
            x: (s.sc.sky[0] + r1 * (s.sc.sky[2] - s.sc.sky[0])) * s.width; y: (s.sc.sky[1] + r2 * (s.sc.sky[3] - s.sc.sky[1])) * s.height
            width: 1.5 + r3 * 2.2; height: width; radius: width / 2; color: "white"
            SequentialAnimation on opacity { running: s.running; loops: Animation.Infinite
                PauseAnimation { duration: r1 * 5000 }
                NumberAnimation { from: 0.10; to: 0.95; duration: 900 + r2 * 2600; easing.type: Easing.InOutSine }
                NumberAnimation { from: 0.95; to: 0.10; duration: 1200 + r3 * 3200; easing.type: Easing.InOutSine } }
        }
    }

    // slow mist
    Repeater {
        model: s.sc.mist
        Canvas {
            property real r1: Math.random()
            width: s.width * (0.7 + r1 * 0.5); height: s.height * (0.16 + r1 * 0.10); y: s.height * (s.sc.mistY + index * 0.07) - height / 2; opacity: 0.20
            onWidthChanged: requestPaint(); onHeightChanged: requestPaint()
            onPaint: { var c = getContext("2d"); c.reset(); if (width < 4 || height < 4) { return; } c.save(); c.translate(width / 2, height / 2); c.scale(1, height / width);
                var g = c.createRadialGradient(0, 0, 0, 0, 0, width / 2); g.addColorStop(0, "rgba(255,255,255,0.9)"); g.addColorStop(0.6, "rgba(255,255,255,0.25)"); g.addColorStop(1, "rgba(255,255,255,0)");
                c.fillStyle = g; c.beginPath(); c.arc(0, 0, width / 2, 0, Math.PI * 2); c.fill(); c.restore(); }
            NumberAnimation on x { running: s.running; loops: Animation.Infinite; from: index % 2 ? s.width : -width; to: index % 2 ? -width : s.width; duration: 70000 + r1 * 50000 + index * 9000 }
        }
    }

    // petals carried by the wind
    Repeater {
        model: s.sc.petals
        Rectangle {
            id: petal
            property real r1: Math.random(); property real r2: Math.random(); property real r3: Math.random()
            property real t: 0
            width: 9 + r3 * 9; height: width * 0.55; radius: height / 2; color: (s.p > 0.5 && r3 < 0.5) ? "#ff4a3a" : "white"; Behavior on color { ColorAnimation { duration: 2000 } } opacity: 0.55 + r2 * 0.4; antialiasing: true
            x: (r1 * 1.2 - 0.1) * s.width + s.sc.wind * t * s.width + Math.sin(t * 6.283 * (1.5 + r2 * 2)) * (24 + r3 * 40)
            y: -30 + t * (s.height + 60)
            rotation: t * 360 * (r2 > 0.5 ? 2.2 : -1.7) + r1 * 180
            SequentialAnimation on t { running: s.running; loops: Animation.Infinite
                PauseAnimation { duration: 1 }
                NumberAnimation { from: petal.r1; to: 1; duration: (1 - petal.r1) * (15000 + petal.r2 * 11000) }
                NumberAnimation { from: 0; to: petal.r1; duration: petal.r1 * (15000 + petal.r2 * 11000) } }
        }
    }

    // fireflies near the ground
    Repeater {
        model: s.sc.flies
        Rectangle {
            id: fly
            property real r1: Math.random(); property real r2: Math.random(); property real r3: Math.random()
            property real t: 0
            width: 4 + r3 * 3; height: width; radius: width / 2; color: "white"
            x: (0.05 + r1 * 0.9) * s.width + Math.sin(t * 6.283 + r2 * 6) * 60 + Math.sin(t * 6.283 * 3 + r1 * 9) * 18
            y: (0.52 + r2 * 0.42) * s.height + Math.cos(t * 6.283 * 2 + r3 * 5) * 34
            NumberAnimation on t { running: s.running; loops: Animation.Infinite; from: 0; to: 1; duration: 16000 + fly.r1 * 14000 }
            SequentialAnimation on opacity { running: s.running; loops: Animation.Infinite
                NumberAnimation { from: 0.0; to: 0.95; duration: 700 + fly.r2 * 900 }
                PauseAnimation { duration: 500 + fly.r3 * 1400 }
                NumberAnimation { from: 0.95; to: 0.0; duration: 900 + fly.r1 * 1200 }
                PauseAnimation { duration: 600 + fly.r2 * 2600 } }
        }
    }

    // now and then, a shooting star
    Rectangle {
        id: shoot
        visible: s.sc.shoot
        property real t: 0
        width: s.width * 0.085; height: 2; antialiasing: true; rotation: 24; opacity: t <= 0 || t >= 1 ? 0 : Math.sin(t * 3.1416)
        x: s.width * (s.sc.sky[0] + 0.10) + t * s.width * 0.26; y: s.height * 0.06 + t * s.height * 0.12
        gradient: Gradient { orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0) } GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 1) } }
        SequentialAnimation on t { running: s.running && s.sc.shoot; loops: Animation.Infinite
            PauseAnimation { duration: 9000 }
            NumberAnimation { from: 0; to: 1; duration: 900; easing.type: Easing.OutQuad }
            PropertyAction { value: 0 }
            PauseAnimation { duration: 21000 } }
    }
}
