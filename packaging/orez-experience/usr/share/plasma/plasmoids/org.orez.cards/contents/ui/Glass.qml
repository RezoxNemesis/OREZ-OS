import QtQuick

// One glass surface, painted to the standard of the OREZ reference pictures:
// dark see-through body, a bright thin edge that is strongest at the top, a soft sheen from the
// top-left corner and a sweep of light through the lower right.
Item {
    id: g
    property real radius: 22
    property real strength: 0.52
    property bool hovered: false
    onHoveredChanged: cv.requestPaint(); onRadiusChanged: cv.requestPaint(); onStrengthChanged: cv.requestPaint()
    Canvas {
        id: cv
        anchors.fill: parent
        onWidthChanged: requestPaint(); onHeightChanged: requestPaint()
        onPaint: {
            var c = getContext("2d"); c.reset();
            var w = width, h = height; if (w < 4 || h < 4) { return; }
            var r = Math.min(g.radius, w / 2, h / 2), i = 0.75;
            function path(inset) {
                var x = inset, y = inset, ww = w - 2 * inset, hh = h - 2 * inset, rr = Math.max(0.5, r - inset);
                c.beginPath(); c.moveTo(x + rr, y); c.lineTo(x + ww - rr, y); c.arcTo(x + ww, y, x + ww, y + rr, rr);
                c.lineTo(x + ww, y + hh - rr); c.arcTo(x + ww, y + hh, x + ww - rr, y + hh, rr);
                c.lineTo(x + rr, y + hh); c.arcTo(x, y + hh, x, y + hh - rr, rr); c.lineTo(x, y + rr); c.arcTo(x, y, x + rr, y, rr); c.closePath();
            }
            var a = g.strength + (g.hovered ? 0.10 : 0);
            var body = c.createLinearGradient(0, 0, 0, h);
            body.addColorStop(0, "rgba(150,150,156," + Math.min(0.9, a * 0.62) + ")");
            body.addColorStop(0.5, "rgba(58,58,62," + Math.min(0.92, a * 0.92) + ")");
            body.addColorStop(1, "rgba(14,14,16," + Math.min(0.95, a * 1.12) + ")");
            path(i); c.fillStyle = body; c.fill();
            c.save(); path(i); c.clip();
            // sheen from the top-left
            var sh = c.createLinearGradient(0, 0, w * 0.75, h * 0.75);
            sh.addColorStop(0, "rgba(255,255,255," + (g.hovered ? 0.26 : 0.17) + ")"); sh.addColorStop(0.5, "rgba(255,255,255,0.02)"); sh.addColorStop(1, "rgba(255,255,255,0)");
            c.fillStyle = sh; c.fillRect(0, 0, w, h);
            // sweep of light through the lower right
            c.beginPath(); c.moveTo(w, h * 0.42);
            c.bezierCurveTo(w * 0.80, h * 0.80, w * 0.52, h * 0.96, w * 0.22, h);
            c.lineTo(w, h); c.closePath();
            var sw = c.createLinearGradient(w * 0.25, h, w, h * 0.45);
            sw.addColorStop(0, "rgba(255,255,255,0)"); sw.addColorStop(0.7, "rgba(255,255,255,0.07)"); sw.addColorStop(1, "rgba(255,255,255,0.20)");
            c.fillStyle = sw; c.fill();
            c.restore();
            // edge: brightest on top, faint on the sides, a little light again at the bottom
            var e = c.createLinearGradient(0, 0, 0, h);
            e.addColorStop(0, "rgba(255,255,255," + (g.hovered ? 0.95 : 0.78) + ")"); e.addColorStop(0.35, "rgba(255,255,255,0.26)"); e.addColorStop(0.8, "rgba(255,255,255,0.20)"); e.addColorStop(1, "rgba(255,255,255,0.42)");
            path(i); c.lineWidth = 1.5; c.strokeStyle = e; c.stroke();
        }
    }
}
