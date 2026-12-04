import QtQuick

// OREZ line glyphs drawn in code: wifi, bt, vol, search, sliders. Pure QtQuick.
Canvas {
    id: g
    property string kind: "wifi"
    property real level: 1          // wifi: 0..1 signal; vol: 0..1
    property bool off: false
    property color ink: "white"
    onKindChanged: requestPaint(); onLevelChanged: requestPaint(); onOffChanged: requestPaint(); onWidthChanged: requestPaint()
    onPaint: {
        var c = getContext("2d"); c.reset();
        var w = width, h = height, s = Math.min(w, h), lw = Math.max(1.4, s * 0.075);
        c.lineWidth = lw; c.lineCap = "round"; c.lineJoin = "round"; c.strokeStyle = ink; c.fillStyle = ink;
        var dim = "rgba(255,255,255,0.28)";
        if (kind === "wifi") {
            var cx = w / 2, cy = h * 0.80;
            c.beginPath(); c.arc(cx, cy, s * 0.06, 0, Math.PI * 2); c.fillStyle = off ? dim : ink; c.fill();
            for (var i = 1; i <= 3; i++) {
                c.strokeStyle = (!off && level >= i / 3 - 0.15) ? ink : dim;
                c.beginPath(); c.arc(cx, cy, s * 0.22 * i, -Math.PI * 0.76, -Math.PI * 0.24); c.stroke();
            }
        } else if (kind === "bt") {
            c.strokeStyle = off ? dim : ink;
            var x = w / 2, t = h * 0.14, b = h * 0.86, m = h / 2, d = s * 0.20;
            c.beginPath(); c.moveTo(x - d, m - d); c.lineTo(x + d, m + d); c.lineTo(x, b); c.lineTo(x, t); c.lineTo(x + d, m - d); c.lineTo(x - d, m + d); c.stroke();
        } else if (kind === "vol") {
            c.strokeStyle = ink;
            var l = w * 0.16, mm = h / 2;
            c.beginPath(); c.moveTo(l, mm - s * 0.12); c.lineTo(l + s * 0.14, mm - s * 0.12); c.lineTo(l + s * 0.32, mm - s * 0.28); c.lineTo(l + s * 0.32, mm + s * 0.28); c.lineTo(l + s * 0.14, mm + s * 0.12); c.lineTo(l, mm + s * 0.12); c.closePath(); c.stroke();
            if (off) { c.beginPath(); c.moveTo(w * 0.62, mm - s * 0.13); c.lineTo(w * 0.86, mm + s * 0.13); c.moveTo(w * 0.86, mm - s * 0.13); c.lineTo(w * 0.62, mm + s * 0.13); c.stroke(); }
            else { for (var k = 1; k <= 2; k++) { c.strokeStyle = level >= (k === 1 ? 0.01 : 0.5) ? ink : dim; c.beginPath(); c.arc(l + s * 0.34, mm, s * 0.17 * k + s * 0.02, -Math.PI * 0.26, Math.PI * 0.26); c.stroke(); } }
        } else if (kind === "search") {
            c.beginPath(); c.arc(w * 0.44, h * 0.44, s * 0.25, 0, Math.PI * 2); c.stroke();
            c.beginPath(); c.moveTo(w * 0.63, h * 0.63); c.lineTo(w * 0.84, h * 0.84); c.stroke();
        } else if (kind === "sliders") {
            var ys = [0.28, 0.5, 0.72], ks = [0.64, 0.36, 0.60];
            for (var j = 0; j < 3; j++) {
                c.beginPath(); c.moveTo(w * 0.16, h * ys[j]); c.lineTo(w * 0.84, h * ys[j]); c.stroke();
                c.beginPath(); c.arc(w * ks[j], h * ys[j], s * 0.085, 0, Math.PI * 2); c.fillStyle = "black"; c.fill(); c.stroke();
            }
        }
    }
}
