import QtQuick

// The OREZ ring is the clock: the bright arc fills as the minutes of the hour pass.
// Pure QtQuick so it can be drawn and checked outside Plasma.
Item {
    id: v
    property string userName: ""
    property string weather: ""          // one short line, empty when weather is off
    property date now: new Date()
    property bool h24: false             // 24-hour clock (OREZ Studio > Clock)
    property bool seconds: false         // small seconds beside the minutes
    readonly property real u: Math.max(0.5, Math.min(width / 640, height / 300))
    function greeting() {
        var h = now.getHours();
        var g = (h >= 5 && h < 12) ? "Good Morning" : (h >= 12 && h < 17) ? "Good Afternoon" : (h >= 17 && h < 21) ? "Good Evening" : "Good Night";
        return userName.length ? g + ",\n" + userName : g;
    }
    Timer { interval: 1000; running: true; repeat: true; onTriggered: { v.now = new Date(); if (v.now.getSeconds() % 5 === 0) { ring.requestPaint(); } } }

    Item {
        id: dial
        x: 6 * v.u; y: 6 * v.u; width: 262 * v.u; height: width
        Canvas {
            id: ring
            anchors.fill: parent
            onPaint: {
                var c = getContext("2d"); c.reset();
                var cx = width / 2, cy = height / 2, r = width / 2 - 22 * v.u;
                var f = (v.now.getMinutes() + v.now.getSeconds() / 60) / 60;
                var a0 = -Math.PI / 2, a1 = a0 + Math.PI * 2 * Math.max(0.004, f);
                // outer thin ring: how much of the day has passed, with the sun or the moon riding on it
                var ro = width / 2 - 3 * v.u, df = (v.now.getHours() * 60 + v.now.getMinutes()) / 1440, da = -Math.PI / 2 + Math.PI * 2 * df;
                c.lineWidth = 1.2 * v.u; c.strokeStyle = "rgba(255,255,255,0.22)"; c.beginPath(); c.arc(cx, cy, ro, 0, Math.PI * 2); c.stroke();
                c.lineWidth = 2.2 * v.u; c.strokeStyle = "rgba(255,255,255,0.75)"; c.beginPath(); c.arc(cx, cy, ro, -Math.PI / 2, da); c.stroke();
                var sx = cx + ro * Math.cos(da), sy = cy + ro * Math.sin(da), night = v.now.getHours() < 6 || v.now.getHours() >= 19;
                c.fillStyle = "#ffffff"; c.beginPath(); c.arc(sx, sy, 6.5 * v.u, 0, Math.PI * 2); c.fill();
                if (night) { c.fillStyle = "#101012"; c.beginPath(); c.arc(sx + 3 * v.u, sy - 2 * v.u, 5.4 * v.u, 0, Math.PI * 2); c.fill(); }
                c.fillStyle = "rgba(0,0,0,0.28)"; c.beginPath(); c.arc(cx, cy, r, 0, Math.PI * 2); c.fill();
                c.lineWidth = 3 * v.u; c.strokeStyle = "rgba(255,255,255,0.50)"; c.beginPath(); c.arc(cx, cy, r, 0, Math.PI * 2); c.stroke();
                c.lineCap = "round";
                c.lineWidth = 24 * v.u; c.strokeStyle = "rgba(255,255,255,0.08)"; c.beginPath(); c.arc(cx, cy, r, a0, a1); c.stroke();
                c.lineWidth = 15 * v.u; c.strokeStyle = "rgba(255,255,255,0.16)"; c.beginPath(); c.arc(cx, cy, r, a0, a1); c.stroke();   // glow
                c.lineWidth = 8 * v.u; c.strokeStyle = "#ffffff"; c.beginPath(); c.arc(cx, cy, r, a0, a1); c.stroke();
                var kx = cx + r * Math.cos(a1), ky = cy + r * Math.sin(a1);
                c.fillStyle = "rgba(255,255,255,0.25)"; c.beginPath(); c.arc(kx, ky, 15 * v.u, 0, Math.PI * 2); c.fill();
                c.fillStyle = "#ffffff"; c.beginPath(); c.arc(kx, ky, 8 * v.u, 0, Math.PI * 2); c.fill();
            }
            onWidthChanged: requestPaint()
        }
        Column {
            anchors.centerIn: parent; spacing: -4 * v.u
            // the time, figure by figure: on the stroke of every hour the hour turns red, swells once and cools back to white over five minutes;
            // in the last five minutes before the hour the minutes warm towards red; the colon breathes with the seconds
            Row {
                id: hm; anchors.horizontalCenter: parent.horizontalCenter; spacing: 0
                readonly property int mn: v.now.getMinutes()
                readonly property real hotH: mn === 0 ? 1 : mn <= 4 ? 1 - mn / 5 : 0
                readonly property real hotM: mn >= 55 ? (mn - 54) / 6 : 0
                onMnChanged: if (mn === 0) { strike.restart(); }
                Text {
                    id: hTxt; transformOrigin: Item.Bottom
                    text: { if (v.h24) { var g = v.now.getHours(); return (g < 10 ? "0" : "") + g; } var h = v.now.getHours() % 12; return String(h === 0 ? 12 : h); }
                    color: Qt.rgba(1, 1 - 0.8 * hm.hotH, 1 - 0.83 * hm.hotH, 1); font.pixelSize: 66 * v.u; font.weight: hm.hotH > 0.5 ? Font.Normal : Font.Light
                    Behavior on color { ColorAnimation { duration: 900 } }
                    SequentialAnimation {
                        id: strike
                        NumberAnimation { target: hTxt; property: "scale"; to: 1.16; duration: 260; easing.type: Easing.OutCubic }
                        NumberAnimation { target: hTxt; property: "scale"; to: 1; duration: 620; easing.type: Easing.OutBack }
                    }
                }
                Text { text: ":"; color: "white"; font.pixelSize: 66 * v.u; font.weight: Font.Light; opacity: (v.now.getSeconds() % 2 === 0) ? 1 : 0.35; Behavior on opacity { NumberAnimation { duration: 450 } } }
                Text { text: (hm.mn < 10 ? "0" : "") + hm.mn; color: Qt.rgba(1, 1 - 0.45 * hm.hotM, 1 - 0.5 * hm.hotM, 1); font.pixelSize: 66 * v.u; font.weight: Font.Light; Behavior on color { ColorAnimation { duration: 900 } } }
                Text { visible: v.seconds; anchors.bottom: parent.bottom; anchors.bottomMargin: 12 * v.u; leftPadding: 6 * v.u; text: (v.now.getSeconds() < 10 ? "0" : "") + v.now.getSeconds(); color: Qt.rgba(1, 1, 1, 0.6); font.pixelSize: 22 * v.u; font.weight: Font.Light }
            }
            Text { visible: !v.h24; anchors.horizontalCenter: parent.horizontalCenter; text: v.now.getHours() < 12 ? "AM" : "PM"; color: "white"; font.pixelSize: 24 * v.u; font.weight: Font.Normal }
            Item { width: 1; height: 8 * v.u; visible: v.weather.length > 0 }
            Text { visible: v.weather.length > 0; anchors.horizontalCenter: parent.horizontalCenter; text: v.weather; color: Qt.rgba(1, 1, 1, 0.9); font.pixelSize: 14 * v.u; width: Math.min(implicitWidth, 170 * v.u); elide: Text.ElideRight }
        }
    }
    Column {
        anchors.left: dial.right; anchors.leftMargin: 30 * v.u; y: 40 * v.u; spacing: 6 * v.u
        Text { text: Qt.formatDate(v.now, "dddd").toUpperCase(); color: Qt.rgba(1, 1, 1, 0.85); font.pixelSize: 19 * v.u; font.letterSpacing: 8 * v.u }
        Text { text: Qt.formatDate(v.now, "d MMMM yyyy"); color: "white"; font.pixelSize: 28 * v.u; font.weight: Font.Normal }
        // tonight's real moon, and when the red moon comes (the first five minutes of every hour)
        Row {
            spacing: 10 * v.u
            readonly property real phase: { var syn = 29.530588853, ref = Date.UTC(2000, 0, 6, 18, 14); var d = (v.now.getTime() - ref) / 86400000 / syn; return d - Math.floor(d); }
            readonly property bool red: v.now.getMinutes() < 5
            Canvas {
                id: mo; width: 22 * v.u; height: width; anchors.verticalCenter: parent.verticalCenter
                property real p: parent.phase
                property bool red: parent.red
                onPChanged: requestPaint(); onRedChanged: requestPaint()
                onPaint: { var c = getContext("2d"); c.reset(); var r = width / 2 - 1, cx = width / 2, cy = height / 2, lit = red ? "#ff3b30" : "#f2f2f4";
                    c.fillStyle = "rgba(255,255,255,0.14)"; c.beginPath(); c.arc(cx, cy, r, 0, Math.PI * 2); c.fill();
                    var waxing = p < 0.5, e = Math.cos(p * Math.PI * 2) * r;          // e: half-width of the line between light and dark
                    c.fillStyle = lit; c.beginPath();
                    if (waxing) { c.arc(cx, cy, r, -Math.PI / 2, Math.PI / 2, false); } else { c.arc(cx, cy, r, Math.PI / 2, -Math.PI / 2, false); }
                    c.closePath(); c.fill();
                    c.fillStyle = (Math.abs(p - 0.5) < 0.25) ? lit : "rgba(20,20,22,1)";
                    if (Math.abs(p - 0.5) >= 0.25) { c.fillStyle = "rgba(255,255,255,0.14)"; c.globalCompositeOperation = "destination-out"; c.beginPath(); c.ellipse(cx - Math.abs(e), cy - r, 2 * Math.abs(e), 2 * r); c.fill(); c.globalCompositeOperation = "source-over"; c.fillStyle = "rgba(255,255,255,0.14)"; c.beginPath(); c.ellipse(cx - Math.abs(e), cy - r, 2 * Math.abs(e), 2 * r); c.fill(); }
                    else { c.beginPath(); c.ellipse(cx - Math.abs(e), cy - r, 2 * Math.abs(e), 2 * r); c.fill(); } }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: { var p = parent.phase, n = p < 0.03 || p > 0.97 ? "New moon" : p < 0.22 ? "Waxing crescent" : p < 0.28 ? "First quarter" : p < 0.47 ? "Waxing gibbous" : p < 0.53 ? "Full moon" : p < 0.72 ? "Waning gibbous" : p < 0.78 ? "Last quarter" : "Waning crescent";
                    var m = 60 - v.now.getMinutes(); return n + "  ·  " + (parent.red ? "red moon now" : "red moon in " + m + " min"); }
                color: parent.red ? "#ff6b60" : Qt.rgba(1, 1, 1, 0.8); font.pixelSize: 15 * v.u
                Behavior on color { ColorAnimation { duration: 900 } }
            }
        }
        Item { width: 1; height: 8 * v.u }
        Rectangle { width: 46 * v.u; height: Math.max(2, 3 * v.u); radius: 2; color: "white" }
        Item { width: 1; height: 8 * v.u }
        Text { text: v.greeting(); color: "white"; font.pixelSize: 44 * v.u; lineHeight: 1.05; style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.5) }
    }
    Row {
        x: 26 * v.u; anchors.top: dial.bottom; anchors.topMargin: 14 * v.u; spacing: 14 * v.u
        Text { text: "O R E Z   O S"; color: Qt.rgba(1, 1, 1, 0.8); font.pixelSize: 15 * v.u; font.letterSpacing: 5 * v.u; font.weight: Font.DemiBold }
        Rectangle { width: 110 * v.u; height: 1; color: Qt.rgba(1, 1, 1, 0.55); anchors.verticalCenter: parent.verticalCenter }
    }
}
