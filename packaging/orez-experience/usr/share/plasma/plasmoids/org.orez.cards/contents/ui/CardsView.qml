import QtQuick

Item {
    id: v
    property real cpu: 0
    property real ram: 0
    property real gpu: 0
    property var tasks: []            // [{t: "text", d: false}]
    property var notices: []          // [{t: "text", c: "command"}] real things on this PC that need attention
    signal act(string cmd)
    signal tasksEdited(var list)
    signal openSystem()
    readonly property real u: Math.max(0.6, width / 360)
    property var hist: []
    onCpuChanged: { var h = hist.slice(-47); h.push(Math.max(0, Math.min(100, cpu))); hist = h; }

    function setTasks(l) { v.tasks = l; v.tasksEdited(l); }

    Column {
        anchors.fill: parent; spacing: 16 * v.u

        Glass {
            width: parent.width; height: 236 * v.u; radius: 26 * v.u; strength: 0.80; hovered: sm.containsMouse
            MouseArea { id: sm; anchors.fill: parent; hoverEnabled: true; onClicked: v.openSystem() }
            Canvas {
                id: spark
                x: 22 * v.u; width: parent.width - 44 * v.u; height: 40 * v.u; anchors.bottom: parent.bottom; anchors.bottomMargin: 14 * v.u
                property var h: v.hist
                onHChanged: requestPaint(); onWidthChanged: requestPaint()
                onPaint: {
                    var c = getContext("2d"); c.reset(); var n = h.length; if (n < 2) { return; }
                    var step = width / 47, x0 = width - (n - 1) * step;
                    function yy(i) { return height - 3 - (height - 8) * (0.12 + 0.88 * h[i] / 100); }
                    c.beginPath(); c.moveTo(x0, yy(0));
                    for (var i = 1; i < n; i++) { var xm = x0 + (i - 0.5) * step; c.bezierCurveTo(xm, yy(i - 1), xm, yy(i), x0 + i * step, yy(i)); }
                    c.lineWidth = 1.6 * v.u; c.strokeStyle = "rgba(255,255,255,0.85)"; c.stroke();
                    c.lineTo(width, height); c.lineTo(x0, height); c.closePath();
                    var g = c.createLinearGradient(0, 0, 0, height); g.addColorStop(0, "rgba(255,255,255,0.22)"); g.addColorStop(1, "rgba(255,255,255,0)"); c.fillStyle = g; c.fill();
                }
            }
            Text { x: 22 * v.u; y: 16 * v.u; text: "System"; color: "white"; font.pixelSize: 25 * v.u; font.weight: Font.DemiBold }
            Text { anchors.right: parent.right; anchors.rightMargin: 20 * v.u; y: 12 * v.u; text: "›"; color: "white"; font.pixelSize: 26 * v.u }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter; y: 64 * v.u; spacing: 20 * v.u
                Repeater {
                    model: [{ n: "CPU", p: v.cpu }, { n: "RAM", p: v.ram }, { n: "GPU", p: v.gpu }]
                    Item {
                        width: 96 * v.u; height: width
                        property real pct: Math.max(0, Math.min(100, modelData.p))
                        onPctChanged: ring.requestPaint()
                        Canvas {
                            id: ring; anchors.fill: parent
                            onPaint: {
                                var c = getContext("2d"); c.reset();
                                var r = width / 2 - 5 * v.u, cx = width / 2, cy = height / 2;
                                c.lineWidth = 2.5 * v.u; c.strokeStyle = "rgba(255,255,255,0.45)";
                                c.beginPath(); c.arc(cx, cy, r, 0, Math.PI * 2); c.stroke();
                                c.lineWidth = 6.5 * v.u; c.lineCap = "round";
                                c.strokeStyle = parent.pct >= 90 ? "#ff6b6b" : parent.pct >= 75 ? "#e8c27a" : "#ffffff";
                                c.beginPath(); c.arc(cx, cy, r, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * parent.pct / 100); c.stroke();
                            }
                        }
                        Column {
                            anchors.centerIn: parent
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.n; color: "white"; font.pixelSize: 16 * v.u }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: Math.round(parent.parent.pct) + "%"; color: "white"; font.pixelSize: 20 * v.u; font.weight: Font.Medium }
                        }
                    }
                }
            }
        }

        Glass {
            id: tcard
            width: parent.width; radius: 26 * v.u; strength: 0.80
            height: (78 + (v.notices.length + Math.max(1, v.tasks.length)) * 36 + (v.notices.length ? 14 : 0) + 70) * v.u
            Text { x: 22 * v.u; y: 16 * v.u; text: "Today"; color: "white"; font.pixelSize: 25 * v.u; font.weight: Font.DemiBold }
            Column {
                x: 24 * v.u; y: 62 * v.u; width: parent.width - 44 * v.u; spacing: 8 * v.u
                Repeater {
                    model: v.notices
                    Item {
                        width: parent.width; height: 28 * v.u
                        Rectangle { id: dot; width: 9 * v.u; height: width; radius: width / 2; color: "white"; anchors.verticalCenter: parent.verticalCenter; x: 5 * v.u }
                        Text { anchors.left: dot.right; anchors.leftMargin: 20 * v.u; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight; text: modelData.t + (modelData.c ? "  ›" : ""); color: "white"; font.pixelSize: 18 * v.u }
                        MouseArea { anchors.fill: parent; enabled: !!modelData.c; cursorShape: Qt.PointingHandCursor; onClicked: v.act(modelData.c) }
                    }
                }
                Item { visible: v.notices.length > 0; width: parent.width; height: 6 * v.u; Rectangle { width: parent.width; height: 1; color: Qt.rgba(1, 1, 1, 0.35); anchors.verticalCenter: parent.verticalCenter } }
                Text { visible: v.tasks.length === 0; text: v.notices.length ? "No tasks of your own yet." : "All clear. Add a task below."; color: Qt.rgba(1, 1, 1, 0.6); font.pixelSize: 15 * v.u; height: 24 * v.u }
                Repeater {
                    model: v.tasks
                    Item {
                        width: parent.width; height: 28 * v.u
                        Rectangle {
                            id: box; width: 22 * v.u; height: width; radius: 5 * v.u; anchors.verticalCenter: parent.verticalCenter
                            color: modelData.d ? "white" : "transparent"; border.width: Math.max(1, 1.5 * v.u); border.color: "white"
                            Text { anchors.centerIn: parent; visible: modelData.d; text: "✓"; color: "black"; font.pixelSize: 14 * v.u; font.bold: true }
                        }
                        Text { anchors.left: box.right; anchors.leftMargin: 14 * v.u; anchors.right: del.left; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight; text: modelData.t; color: modelData.d ? Qt.rgba(1, 1, 1, 0.7) : "white"; font.pixelSize: 18 * v.u }
                        MouseArea { anchors.fill: parent; anchors.rightMargin: 26 * v.u; onClicked: { var l = v.tasks.slice(); l[index] = { t: l[index].t, d: !l[index].d }; v.setTasks(l); } }
                        Text { id: del; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: "×"; color: Qt.rgba(1, 1, 1, 0.6); font.pixelSize: 20 * v.u; width: 22 * v.u; horizontalAlignment: Text.AlignRight
                            MouseArea { anchors.fill: parent; onClicked: { var l = v.tasks.slice(); l.splice(index, 1); v.setTasks(l); } } }
                    }
                }
            }
            Rectangle {
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 14 * v.u }
                height: 42 * v.u; radius: height / 2; color: Qt.rgba(1, 1, 1, 0.06); border.width: 1.2; border.color: Qt.rgba(1, 1, 1, add.activeFocus ? 0.9 : 0.55)
                Text { visible: add.text.length === 0; x: 16 * v.u; anchors.verticalCenter: parent.verticalCenter; text: "+  Add a task"; color: Qt.rgba(1, 1, 1, 0.9); font.pixelSize: 17 * v.u }
                TextInput { id: add; anchors.fill: parent; anchors.leftMargin: 16 * v.u; anchors.rightMargin: 16 * v.u; verticalAlignment: TextInput.AlignVCenter; color: "white"; font.pixelSize: 17 * v.u; clip: true; selectByMouse: true
                    onAccepted: { if (text.trim().length) { var l = v.tasks.slice(); l.push({ t: text.trim(), d: false }); v.setTasks(l); text = ""; } } }
            }
        }
    }
}
