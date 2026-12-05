import QtQuick
import QtQml

// OREZ Glass login screen.
// The night of the live wallpaper (the moon turns red in the first five minutes of every hour, like the desktop), petals drifting in the wind,
// the OREZ clock with the hour in red, and a glass pill for the password: every letter lands as a petal, a wrong password shakes them off,
// the right one opens a red ring that fills the screen (the welcome screen after it starts from that ring).
// Pure QtQuick, nothing else: what the login screen needs must always load.
Item {
    id: v
    focus: true
    readonly property real u: Math.max(0.6, height / 1080)
    property var now: new Date()
    readonly property bool redHour: now.getMinutes() < 5
    property bool waiting: false
    property bool opening: false
    property string message: ""

    // ---------------------------------------------------------------- users and sessions, read from SDDM's lists
    property var users: []
    property int ui: 0
    property var sessions: []
    property int si: 0
    Instantiator {
        model: userModel
        delegate: QtObject { property string n: model.name; property string r: model.realName || ""; property string ic: model.icon || "" }
        onObjectAdded: function (index, o) { var l = v.users.slice(); l[index] = { name: o.n, real: o.r, icon: o.ic }; v.users = l; v.pickUser(); }
    }
    Instantiator {
        model: sessionModel
        delegate: QtObject { property string n: model.name }
        onObjectAdded: function (index, o) { var l = v.sessions.slice(); l[index] = o.n; v.sessions = l; }
    }
    property bool picked: false
    function pickUser() {
        if (picked) { return; }
        for (var k = 0; k < users.length; k++) { if (users[k] && users[k].name === userModel.lastUser) { ui = k; picked = true; return; } }
        ui = Math.max(0, Math.min(users.length - 1, userModel.lastIndex));
    }
    Component.onCompleted: { si = Math.max(0, sessionModel.lastIndex); pickUser(); pw.forceActiveFocus(); }
    readonly property var user: (users.length > 0 && users[ui]) ? users[ui] : null
    readonly property bool askName: users.length === 0
    readonly property string shownName: user ? (user.real !== "" ? user.real.split(",")[0] : user.name) : ""
    readonly property string firstName: shownName.split(" ")[0]

    function submit() {
        if (waiting || opening) { return; }
        var name = askName ? un.text.trim() : (user ? user.name : "");
        if (name === "" || pw.text === "") { shake.restart(); return; }
        waiting = true; message = "";
        sddm.login(name, pw.text, si);
    }
    Connections {
        target: sddm
        function onLoginFailed() { v.waiting = false; v.message = "Not quite. Try again."; drop.restart(); shake.restart(); }
        function onLoginSucceeded() { v.waiting = false; v.opening = true; open.restart(); }
    }

    Timer { interval: 1000; running: true; repeat: true; onTriggered: v.now = new Date() }
    Keys.onPressed: function (e) {
        if (e.key === Qt.Key_Escape) { pw.text = ""; v.message = ""; e.accepted = true; }
        else if (!pw.activeFocus && !(askName && un.activeFocus)) { pw.forceActiveFocus(); }
    }

    // ---------------------------------------------------------------- the night
    Item {
        id: night
        anchors.fill: parent
        transformOrigin: Item.Center
        SequentialAnimation on scale {             // the picture breathes: a slow push in and out
            loops: Animation.Infinite
            NumberAnimation { from: 1.0; to: 1.045; duration: 32000; easing.type: Easing.InOutSine }
            NumberAnimation { from: 1.045; to: 1.0; duration: 32000; easing.type: Easing.InOutSine }
        }
        Image { id: bgW; anchors.fill: parent; source: config.stringValue("Background") || "bg.jpg"; fillMode: Image.PreserveAspectCrop; asynchronous: false; cache: true }
        Image {
            anchors.fill: parent; source: config.stringValue("BackgroundRed") || "bg-red.jpg"; fillMode: Image.PreserveAspectCrop
            opacity: v.redHour ? 1 : 0; visible: opacity > 0.01 && status === Image.Ready
            Behavior on opacity { NumberAnimation { duration: 4000; easing.type: Easing.InOutSine } }
        }
        // the moon breathes light; where the moon is depends on how the 16:9 picture is cropped to this screen
        Canvas {
            id: glow
            readonly property real sc: Math.max(v.width / 2560, v.height / 1440)
            readonly property real mx: (v.width - 2560 * sc) / 2 + 0.301 * 2560 * sc
            readonly property real my: (v.height - 1440 * sc) / 2 + 0.321 * 1440 * sc
            readonly property real rr: 520 * sc
            x: mx - rr; y: my - rr; width: 2 * rr; height: 2 * rr
            property color tint: v.redHour ? "#ff2a1a" : "#ffffff"
            onTintChanged: requestPaint()
            onPaint: { var c = getContext("2d"); c.reset(); var g = c.createRadialGradient(rr, rr, 0, rr, rr, rr);
                var t = String(tint), rgb = v.redHour ? "255,42,26" : "255,255,255";
                g.addColorStop(0, "rgba(" + rgb + ",0.22)"); g.addColorStop(0.3, "rgba(" + rgb + ",0.08)"); g.addColorStop(1, "rgba(" + rgb + ",0)");
                c.fillStyle = g; c.fillRect(0, 0, width, height); }
            SequentialAnimation on opacity {
                loops: Animation.Infinite
                NumberAnimation { from: 0.55; to: 1; duration: 4200; easing.type: Easing.InOutSine }
                NumberAnimation { from: 1; to: 0.55; duration: 4200; easing.type: Easing.InOutSine }
            }
        }
    }
    // shade so the words read: from the left for the clock, from below for the password
    Rectangle { anchors.fill: parent; gradient: Gradient { orientation: Gradient.Horizontal
        GradientStop { position: 0; color: Qt.rgba(0, 0, 0, 0.55) } GradientStop { position: 0.45; color: Qt.rgba(0, 0, 0, 0.0) } } }
    Rectangle { anchors.fill: parent; gradient: Gradient {
        GradientStop { position: 0.45; color: Qt.rgba(0, 0, 0, 0.0) } GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.72) } } }

    // petals in the wind, a fifth of them red, like the wallpaper
    Repeater {
        model: 46
        Item {
            id: pe
            property real ph: Math.random()
            property real x0: Math.random() * 1.35
            property real sz: (5 + Math.random() * 7) * v.u
            property real k: 1 + Math.random() * 2.5
            property real spin: (Math.random() < 0.5 ? -1 : 1) * (0.5 + Math.random() * 1.5)
            property bool isRed: Math.random() < 0.22
            property real t: 0
            readonly property real f: (t + ph) % 1
            NumberAnimation on t { from: 0; to: 1; duration: 11000 + Math.random() * 9000; loops: Animation.Infinite }
            x: v.width * (x0 - 0.38 * f) + Math.sin(f * Math.PI * 2 * k) * 30 * v.u
            y: -30 + f * (v.height + 60)
            opacity: 0.85 * Math.min(1, f * 8) * Math.min(1, (1 - f) * 8)
            Rectangle {
                width: pe.sz; height: pe.sz * 0.62; radius: height / 2
                color: pe.isRed ? "#e02a22" : "#f2f2f4"
                rotation: pe.f * 360 * pe.spin
                transform: Scale { yScale: 0.4 + 0.6 * Math.abs(Math.cos(pe.f * Math.PI * 2 * pe.k)) }
            }
        }
    }

    // ---------------------------------------------------------------- the clock, as on the desktop
    Column {
        x: 90 * v.u; y: 80 * v.u; spacing: 2 * v.u
        opacity: v.opening ? 0 : 1; Behavior on opacity { NumberAnimation { duration: 500 } }
        Row {
            Text {
                id: hr; transformOrigin: Item.Bottom
                text: { var h = v.now.getHours() % 12; return String(h === 0 ? 12 : h); }
                color: v.redHour ? "#ff3b30" : "white"; Behavior on color { ColorAnimation { duration: 1200 } }
                font.pixelSize: 132 * v.u; font.weight: Font.Light
            }
            Text { text: ":"; color: "white"; font.pixelSize: 132 * v.u; font.weight: Font.Light; opacity: v.now.getSeconds() % 2 === 0 ? 1 : 0.35; Behavior on opacity { NumberAnimation { duration: 450 } } }
            Text { text: (v.now.getMinutes() < 10 ? "0" : "") + v.now.getMinutes(); color: "white"; font.pixelSize: 132 * v.u; font.weight: Font.Light }
            Text { text: v.now.getHours() < 12 ? " AM" : " PM"; color: "white"; font.pixelSize: 30 * v.u; anchors.baseline: hr.baseline }
        }
        Text { text: Qt.formatDate(v.now, "dddd").toUpperCase(); color: Qt.rgba(1, 1, 1, 0.85); font.pixelSize: 20 * v.u; font.letterSpacing: 9 * v.u }
        Text { text: Qt.formatDate(v.now, "d MMMM yyyy"); color: "white"; font.pixelSize: 26 * v.u }
        Rectangle { width: 46 * v.u; height: 2; color: "white"; opacity: 0.8 }
        Text {
            topPadding: 10 * v.u
            text: { var h = v.now.getHours(); var g = h < 5 ? "Good night" : h < 12 ? "Good morning" : h < 17 ? "Good afternoon" : h < 21 ? "Good evening" : "Good night"; return g + (v.firstName !== "" ? ",\n" + v.firstName : ""); }
            color: "white"; font.pixelSize: 44 * v.u; lineHeight: 1.05
        }
    }

    // ---------------------------------------------------------------- who, and the password
    Item {
        id: card
        width: 460 * v.u; height: 330 * v.u
        anchors.horizontalCenter: parent.horizontalCenter
        y: v.height - height - 120 * v.u
        opacity: v.opening ? 0 : 1; Behavior on opacity { NumberAnimation { duration: 400 } }

        // the face, in a ring; the ring spins red while it checks
        Item {
            id: face
            width: 124 * v.u; height: width; anchors.horizontalCenter: parent.horizontalCenter
            Rectangle { anchors.fill: parent; radius: width / 2; color: Qt.rgba(1, 1, 1, 0.12); border.width: 1.5; border.color: Qt.rgba(1, 1, 1, 0.55) }
            Canvas {
                id: av; anchors.fill: parent; anchors.margins: 6 * v.u
                property string src: v.user && v.user.icon !== "" ? (String(v.user.icon).indexOf("/") === 0 ? "file://" + v.user.icon : v.user.icon) : ""
                property bool ok: false
                onSrcChanged: { ok = false; if (src !== "") { loadImage(src); } requestPaint(); }
                onImageLoaded: { ok = isImageLoaded(src); requestPaint(); }
                onPaint: { var c = getContext("2d"); c.reset(); if (!ok) { return; }
                    c.save(); c.beginPath(); c.arc(width / 2, height / 2, width / 2, 0, Math.PI * 2); c.closePath(); c.clip(); c.drawImage(src, 0, 0, width, height); c.restore(); }
            }
            Text { anchors.centerIn: parent; visible: !av.ok; text: v.shownName !== "" ? v.shownName.charAt(0).toUpperCase() : "?"; color: "white"; font.pixelSize: 54 * v.u; font.weight: Font.Light }
            Canvas {
                id: spin; anchors.fill: parent; anchors.margins: -9 * v.u
                property real a: 0
                visible: v.waiting
                NumberAnimation on a { from: 0; to: Math.PI * 2; duration: 900; loops: Animation.Infinite; running: v.waiting }
                onAChanged: requestPaint()
                onPaint: { var c = getContext("2d"); c.reset(); c.lineWidth = 3 * v.u; c.lineCap = "round"; c.strokeStyle = "#ff3b30";
                    c.beginPath(); c.arc(width / 2, height / 2, width / 2 - 3 * v.u, a, a + Math.PI * 0.6); c.stroke(); }
            }
        }
        // the name; with more than one person on this PC, arrows switch
        Row {
            id: who
            anchors.horizontalCenter: parent.horizontalCenter; y: face.height + 16 * v.u; spacing: 14 * v.u
            Text { visible: v.users.length > 1; text: "‹"; color: "white"; font.pixelSize: 30 * v.u; anchors.verticalCenter: parent.verticalCenter
                MouseArea { anchors.fill: parent; anchors.margins: -10; onClicked: { v.ui = (v.ui + v.users.length - 1) % v.users.length; pw.text = ""; pw.forceActiveFocus(); } } }
            Text { text: v.askName ? "Who is signing in?" : v.shownName; color: "white"; font.pixelSize: 30 * v.u; anchors.verticalCenter: parent.verticalCenter }
            Text { visible: v.users.length > 1; text: "›"; color: "white"; font.pixelSize: 30 * v.u; anchors.verticalCenter: parent.verticalCenter
                MouseArea { anchors.fill: parent; anchors.margins: -10; onClicked: { v.ui = (v.ui + 1) % v.users.length; pw.text = ""; pw.forceActiveFocus(); } } }
        }
        // a name field only when SDDM lists nobody
        Rectangle {
            id: unBox; visible: v.askName
            width: 380 * v.u; height: 48 * v.u; radius: height / 2; anchors.horizontalCenter: parent.horizontalCenter; y: who.y + who.height + 12 * v.u
            color: Qt.rgba(1, 1, 1, 0.12); border.width: 1; border.color: Qt.rgba(1, 1, 1, un.activeFocus ? 0.8 : 0.4)
            TextInput { id: un; anchors.fill: parent; anchors.leftMargin: 22 * v.u; verticalAlignment: TextInput.AlignVCenter; color: "white"; font.pixelSize: 18 * v.u; KeyNavigation.tab: pw; onAccepted: pw.forceActiveFocus() }
            Text { visible: un.text === ""; anchors.verticalCenter: parent.verticalCenter; x: 22 * v.u; text: "user name"; color: Qt.rgba(1, 1, 1, 0.5); font.pixelSize: 18 * v.u }
        }
        // the glass pill: each letter lands as a petal, the newest one red
        Item {
            id: pill
            width: 380 * v.u; height: 56 * v.u
            anchors.horizontalCenter: parent.horizontalCenter
            y: (v.askName ? unBox.y + unBox.height : who.y + who.height) + 16 * v.u
            property real sx: 0
            transform: Translate { x: pill.sx }
            Rectangle {
                anchors.fill: parent; radius: height / 2
                color: Qt.rgba(1, 1, 1, pw.activeFocus ? 0.16 : 0.10)
                border.width: 1.5; border.color: v.message !== "" ? "#ff3b30" : Qt.rgba(1, 1, 1, pw.activeFocus ? 0.85 : 0.45)
                Behavior on color { ColorAnimation { duration: 200 } }
            }
            TextInput {
                id: pw; anchors.fill: parent; opacity: 0; echoMode: TextInput.Password; focus: true
                inputMethodHints: Qt.ImhHiddenText | Qt.ImhNoPredictiveText | Qt.ImhSensitiveData
                enabled: !v.waiting && !v.opening
                onTextChanged: if (text !== "") { v.message = ""; }
                onAccepted: v.submit()
                Keys.onEscapePressed: { text = ""; v.message = ""; }
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: pw.forceActiveFocus() }
            Text {
                visible: pw.text === ""; anchors.verticalCenter: parent.verticalCenter; x: 26 * v.u
                text: v.message !== "" ? v.message : "Password"; color: v.message !== "" ? "#ff6b60" : Qt.rgba(1, 1, 1, 0.55); font.pixelSize: 18 * v.u
            }
            Row {
                id: dots
                anchors.verticalCenter: parent.verticalCenter; x: 26 * v.u
                spacing: Math.max(3, Math.min(9 * v.u, (pill.width - 90 * v.u - pw.text.length * 11 * v.u) / Math.max(1, pw.text.length)))
                property real fall: 0
                Repeater {
                    model: pw.text.length
                    Rectangle {
                        id: dot
                        width: 11 * v.u; height: width; radius: width / 2
                        readonly property bool last: index === pw.text.length - 1
                        color: last ? "#ff3b30" : "white"
                        Behavior on color { ColorAnimation { duration: 500 } }
                        scale: 0
                        Component.onCompleted: popIn.start()
                        NumberAnimation { id: popIn; target: dot; property: "scale"; from: 0; to: 1; duration: 260; easing.type: Easing.OutBack; easing.overshoot: 2.2 }
                        transform: Translate { y: dots.fall * (14 + (index % 3) * 9) * v.u }
                        opacity: 1 - dots.fall
                    }
                }
            }
            // enter
            Rectangle {
                width: 40 * v.u; height: width; radius: width / 2; anchors.right: parent.right; anchors.rightMargin: 8 * v.u; anchors.verticalCenter: parent.verticalCenter
                color: pw.text !== "" ? "white" : Qt.rgba(1, 1, 1, 0.18); Behavior on color { ColorAnimation { duration: 200 } }
                Text { anchors.centerIn: parent; text: "→"; font.pixelSize: 20 * v.u; color: pw.text !== "" ? "black" : "white" }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: v.submit() }
            }
            SequentialAnimation {
                id: shake
                NumberAnimation { target: pill; property: "sx"; to: -16 * v.u; duration: 50 }
                NumberAnimation { target: pill; property: "sx"; to: 14 * v.u; duration: 70 }
                NumberAnimation { target: pill; property: "sx"; to: -10 * v.u; duration: 70 }
                NumberAnimation { target: pill; property: "sx"; to: 6 * v.u; duration: 70 }
                NumberAnimation { target: pill; property: "sx"; to: 0; duration: 90; easing.type: Easing.OutCubic }
            }
            SequentialAnimation {   // the petals fall off, then the field is empty again
                id: drop
                NumberAnimation { target: dots; property: "fall"; from: 0; to: 1; duration: 520; easing.type: Easing.InCubic }
                ScriptAction { script: { pw.text = ""; dots.fall = 0; pw.forceActiveFocus(); } }
            }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter; y: pill.y + pill.height + 12 * v.u
            visible: keyboard.capsLock; text: "Caps Lock is on"; color: "#ffb0aa"; font.pixelSize: 14 * v.u
        }
    }

    // ---------------------------------------------------------------- bottom: the name of the OS, the session, the power
    Text {
        x: 90 * v.u; anchors.bottom: parent.bottom; anchors.bottomMargin: 44 * v.u
        text: "O R E Z   O S"; color: "white"; font.pixelSize: 16 * v.u; font.letterSpacing: 3 * v.u; opacity: 0.85
    }
    Row {
        anchors.right: parent.right; anchors.rightMargin: 60 * v.u; anchors.bottom: parent.bottom; anchors.bottomMargin: 36 * v.u
        spacing: 14 * v.u
        opacity: v.opening ? 0 : 1
        Rectangle {
            height: 40 * v.u; width: sn.implicitWidth + 34 * v.u; radius: height / 2; color: Qt.rgba(1, 1, 1, sm.containsMouse ? 0.22 : 0.10); border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.35)
            visible: v.sessions.length > 0
            Text { id: sn; anchors.centerIn: parent; text: v.sessions.length > 0 ? v.sessions[Math.min(v.si, v.sessions.length - 1)] : ""; color: "white"; font.pixelSize: 15 * v.u }
            MouseArea { id: sm; anchors.fill: parent; hoverEnabled: true; onClicked: { v.si = (v.si + 1) % Math.max(1, v.sessions.length); pw.forceActiveFocus(); } }
        }
        Repeater {
            model: [ { k: "sleep", ok: sddm.canSuspend, label: "Sleep" }, { k: "restart", ok: sddm.canReboot, label: "Restart" }, { k: "off", ok: sddm.canPowerOff, label: "Shut down" } ]
            Rectangle {
                id: pb
                visible: modelData.ok
                property bool armed: false
                height: 40 * v.u; width: armed ? lab.implicitWidth + 34 * v.u : height; radius: height / 2
                Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                color: armed ? "#ff3b30" : Qt.rgba(1, 1, 1, pm.containsMouse ? 0.22 : 0.10); border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.35)
                Text { id: lab; anchors.centerIn: parent; visible: pb.armed; text: "Again to " + modelData.label.toLowerCase(); color: "white"; font.pixelSize: 14 * v.u }
                Canvas {
                    anchors.centerIn: parent; width: 20 * v.u; height: width; visible: !pb.armed
                    onPaint: { var c = getContext("2d"); c.reset(); c.strokeStyle = "white"; c.fillStyle = "white"; c.lineWidth = 1.8 * v.u; c.lineCap = "round"; var w = width, h = height, r = w * 0.4;
                        if (modelData.k === "off") { c.beginPath(); c.arc(w / 2, h / 2 + 1, r, -Math.PI / 2 + 0.6, -Math.PI / 2 - 0.6 + Math.PI * 2); c.stroke(); c.beginPath(); c.moveTo(w / 2, 1); c.lineTo(w / 2, h / 2); c.stroke(); }
                        else if (modelData.k === "restart") { c.beginPath(); c.arc(w / 2, h / 2, r, -Math.PI / 2 + 0.5, -Math.PI / 2 + Math.PI * 1.9); c.stroke(); c.beginPath(); c.moveTo(w / 2 + 1, 0.5); c.lineTo(w / 2 + 5 * v.u, h / 2 - r - 0.5 + 3.5 * v.u); c.lineTo(w / 2 - 1, h / 2 - r + 5 * v.u); c.closePath(); c.fill(); }
                        else { c.beginPath(); c.arc(w / 2, h / 2, r, 0, Math.PI * 2); c.fill(); c.globalCompositeOperation = "destination-out"; c.beginPath(); c.arc(w / 2 + r * 0.55, h / 2 - r * 0.35, r * 0.85, 0, Math.PI * 2); c.fill(); } }
                }
                Timer { id: disarm; interval: 3000; onTriggered: pb.armed = false }
                MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true
                    onClicked: { if (!pb.armed) { pb.armed = true; disarm.restart(); return; }
                        if (modelData.k === "off") { sddm.powerOff(); } else if (modelData.k === "restart") { sddm.reboot(); } else { pb.armed = false; sddm.suspend(); } } }
            }
        }
    }

    // ---------------------------------------------------------------- the way in: a red ring opens from the face and the screen goes dark
    Rectangle {
        id: ring
        property real r: 0
        width: 2 * r; height: 2 * r; radius: r
        x: v.width / 2 - r; y: card.y + face.height / 2 - r
        color: "transparent"; border.width: 3 * v.u; border.color: "#ff3b30"
        visible: v.opening
    }
    Rectangle { id: black; anchors.fill: parent; color: "black"; opacity: 0 }
    ParallelAnimation {
        id: open
        NumberAnimation { target: ring; property: "r"; from: 62 * v.u; to: Math.hypot(v.width, v.height); duration: 1100; easing.type: Easing.InCubic }
        SequentialAnimation { PauseAnimation { duration: 350 } NumberAnimation { target: black; property: "opacity"; to: 1; duration: 750; easing.type: Easing.InQuad } }
    }
}
