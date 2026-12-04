import QtQuick

// What opens above a bar icon: a round glass bubble in the style of the ring clock. Pure QtQuick.
Item {
    id: b
    property string mode: "vol"          // wifi | bt | vol
    property var st: ({})                // from orez-status
    signal setVolume(int n)
    signal toggle()                      // wifi/bt on-off, volume mute
    implicitWidth: 230; implicitHeight: 268
    readonly property var wifi: st.wifi || ({}); readonly property var bt: st.bt || ({}); readonly property var vol: st.vol || ({})
    property int showVol: vol.level || 0
    onVolChanged: if (!drag.pressed) { showVol = vol.level || 0; }

    Rectangle {
        id: disc
        width: 206; height: 206; radius: 103; anchors.horizontalCenter: parent.horizontalCenter; y: 6
        gradient: Gradient { GradientStop { position: 0; color: Qt.rgba(0.22, 0.22, 0.23, 0.62) } GradientStop { position: 1; color: Qt.rgba(0.03, 0.03, 0.035, 0.74) } }
        border.width: 1.5; border.color: Qt.rgba(1, 1, 1, 0.5)
    }

    // ---- volume: ring dial
    Canvas {
        id: dial; visible: b.mode === "vol"; anchors.fill: disc
        property real f: b.showVol / 100
        onFChanged: requestPaint(); onVisibleChanged: requestPaint()
        onPaint: {
            var c = getContext("2d"); c.reset(); var cx = width / 2, cy = height / 2, r = width / 2 - 26;
            var a0 = Math.PI * 0.75, span = Math.PI * 1.5, a1 = a0 + span * f;
            c.lineCap = "round"; c.lineWidth = 3; c.strokeStyle = "rgba(255,255,255,0.28)"; c.beginPath(); c.arc(cx, cy, r, a0, a0 + span); c.stroke();
            if (f > 0.005) {
                c.lineWidth = 16; c.strokeStyle = "rgba(255,255,255,0.14)"; c.beginPath(); c.arc(cx, cy, r, a0, a1); c.stroke();
                c.lineWidth = 8; c.strokeStyle = b.vol.muted ? "rgba(255,255,255,0.45)" : "#ffffff"; c.beginPath(); c.arc(cx, cy, r, a0, a1); c.stroke();
            }
            var kx = cx + r * Math.cos(a1), ky = cy + r * Math.sin(a1);
            c.fillStyle = "rgba(255,255,255,0.3)"; c.beginPath(); c.arc(kx, ky, 14, 0, Math.PI * 2); c.fill();
            c.fillStyle = "#ffffff"; c.beginPath(); c.arc(kx, ky, 8, 0, Math.PI * 2); c.fill();
        }
    }
    MouseArea {
        id: drag; visible: b.mode === "vol"; anchors.fill: disc
        function at(mx, my) {
            var dx = mx - width / 2, dy = my - height / 2;
            if (Math.sqrt(dx * dx + dy * dy) < width * 0.22) { return -1; }
            var a = Math.atan2(dy, dx); if (a < Math.PI * 0.5) { a += Math.PI * 2; }
            return Math.round(Math.max(0, Math.min(1, (a - Math.PI * 0.75) / (Math.PI * 1.5))) * 100);
        }
        onPressed: (m) => { var n = at(m.x, m.y); if (n < 0) { b.toggle(); } else { b.showVol = n; b.setVolume(n); } }
        onPositionChanged: (m) => { if (pressed) { var n = at(m.x, m.y); if (n >= 0 && n !== b.showVol) { b.showVol = n; send.restart(); } } }
        onWheel: (w) => { var n = Math.max(0, Math.min(100, b.showVol + (w.angleDelta.y > 0 ? 4 : -4))); b.showVol = n; send.restart(); }
        Timer { id: send; interval: 60; onTriggered: b.setVolume(b.showVol) }
    }
    Column {
        visible: b.mode === "vol"; anchors.centerIn: disc; spacing: -2
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: b.vol.ok === false ? "–" : b.showVol; color: "white"; font.pixelSize: 54; font.weight: Font.ExtraLight }
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: b.vol.muted ? "muted" : "tap to mute"; color: Qt.rgba(1, 1, 1, 0.6); font.pixelSize: 11 }
    }

    // ---- wifi: signal as glowing arcs
    Canvas {
        id: arcs; visible: b.mode === "wifi"; anchors.fill: disc
        property real sig: (b.wifi.signal || 0) / 100
        property real pulse: 0
        NumberAnimation on pulse { from: 0; to: 1; duration: 2200; loops: Animation.Infinite; running: arcs.visible && b.wifi.on === true }
        onPulseChanged: requestPaint(); onSigChanged: requestPaint(); onVisibleChanged: requestPaint()
        onPaint: {
            var c = getContext("2d"); c.reset(); var cx = width / 2, cy = height * 0.66; c.lineCap = "round";
            c.fillStyle = b.wifi.on ? "#fff" : "rgba(255,255,255,0.3)"; c.beginPath(); c.arc(cx, cy, 6, 0, Math.PI * 2); c.fill();
            for (var i = 1; i <= 4; i++) {
                var lit = b.wifi.on && b.wifi.ssid && sig >= (i - 0.5) / 4;
                var wave = lit ? 0.55 + 0.45 * Math.max(0, 1 - Math.abs(pulse * 5 - i)) : 0.22;
                c.lineWidth = lit ? 6 : 3; c.strokeStyle = "rgba(255,255,255," + wave + ")";
                c.beginPath(); c.arc(cx, cy, 21 * i, -Math.PI * 0.76, -Math.PI * 0.24); c.stroke();
            }
        }
    }
    MouseArea { visible: b.mode === "wifi" || b.mode === "bt"; anchors.fill: disc; onClicked: b.toggle() }

    // ---- bluetooth: devices in orbit
    Item {
        id: orbit; visible: b.mode === "bt"; anchors.fill: disc
        property real turn: 0
        NumberAnimation on turn { from: 0; to: Math.PI * 2; duration: 14000; loops: Animation.Infinite; running: orbit.visible && (b.bt.devices || []).length > 0 }
        Rectangle { anchors.centerIn: parent; width: 122; height: 122; radius: 61; color: "transparent"; border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.3) }
        Glyph { anchors.centerIn: parent; width: 44; height: 44; kind: "bt"; off: b.bt.on !== true }
        Repeater {
            model: (b.bt.devices || []).slice(0, 5)
            Rectangle {
                property real a: orbit.turn + index * 2 * Math.PI / Math.max(1, Math.min(5, (b.bt.devices || []).length))
                x: orbit.width / 2 + 61 * Math.cos(a) - width / 2; y: orbit.height / 2 + 61 * Math.sin(a) - height / 2
                width: 30; height: 30; radius: 15; color: "white"
                Text { anchors.centerIn: parent; text: String(modelData).substring(0, 1).toUpperCase(); color: "black"; font.pixelSize: 15; font.bold: true }
            }
        }
    }

    Column {
        anchors.horizontalCenter: parent.horizontalCenter; y: 216; spacing: 0
        Text {
            anchors.horizontalCenter: parent.horizontalCenter; color: "white"; font.pixelSize: 15; font.weight: Font.DemiBold; elide: Text.ElideRight; width: Math.min(implicitWidth, 210); horizontalAlignment: Text.AlignHCenter
            text: b.mode === "vol" ? "Volume"
                : b.mode === "wifi" ? (b.wifi.ok === false ? "No Wi-Fi tool" : !b.wifi.on ? "Wi-Fi is off" : b.wifi.ssid ? b.wifi.ssid : (b.wifi.wired ? "Wired network" : "Not connected"))
                : (b.bt.ok === false ? "No Bluetooth" : !b.bt.on ? "Bluetooth is off" : (b.bt.devices || []).length === 0 ? "No devices" : (b.bt.devices.length === 1 ? b.bt.devices[0] : b.bt.devices.length + " devices"))
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter; color: Qt.rgba(1, 1, 1, 0.65); font.pixelSize: 12
            text: b.mode === "vol" ? "drag the ring or scroll"
                : b.mode === "wifi" ? (b.wifi.on && b.wifi.ssid ? (b.wifi.signal + "%  ·  " + b.wifi.rate) : "tap the circle to switch " + (b.wifi.on ? "off" : "on"))
                : "tap the circle to switch " + (b.bt.on ? "off" : "on")
        }
    }
}
