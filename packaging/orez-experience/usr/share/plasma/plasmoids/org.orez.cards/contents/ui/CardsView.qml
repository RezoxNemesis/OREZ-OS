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

    function setTasks(l) { v.tasks = l; v.tasksEdited(l); }

    Column {
        anchors.fill: parent; spacing: 16 * v.u

        Glass {
            width: parent.width; height: 188 * v.u; radius: 24 * v.u; hovered: sm.containsMouse
            MouseArea { id: sm; anchors.fill: parent; hoverEnabled: true; onClicked: v.openSystem() }
            Text { x: 22 * v.u; y: 16 * v.u; text: "System"; color: "white"; font.pixelSize: 19 * v.u; font.weight: Font.DemiBold }
            Text { anchors.right: parent.right; anchors.rightMargin: 20 * v.u; y: 12 * v.u; text: "›"; color: "white"; font.pixelSize: 26 * v.u }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter; y: 58 * v.u; spacing: 22 * v.u
                Repeater {
                    model: [{ n: "CPU", p: v.cpu }, { n: "RAM", p: v.ram }, { n: "GPU", p: v.gpu }]
                    Item {
                        width: 88 * v.u; height: width
                        property real pct: Math.max(0, Math.min(100, modelData.p))
                        onPctChanged: ring.requestPaint()
                        Canvas {
                            id: ring; anchors.fill: parent
                            onPaint: {
                                var c = getContext("2d"); c.reset();
                                var r = width / 2 - 5 * v.u, cx = width / 2, cy = height / 2;
                                c.lineWidth = 3 * v.u; c.strokeStyle = "rgba(255,255,255,0.22)";
                                c.beginPath(); c.arc(cx, cy, r, 0, Math.PI * 2); c.stroke();
                                c.lineWidth = 5 * v.u; c.lineCap = "round";
                                c.strokeStyle = parent.pct >= 90 ? "#ff6b6b" : parent.pct >= 75 ? "#e8c27a" : "#ffffff";
                                c.beginPath(); c.arc(cx, cy, r, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * parent.pct / 100); c.stroke();
                            }
                        }
                        Column {
                            anchors.centerIn: parent
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.n; color: "white"; font.pixelSize: 15 * v.u }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: Math.round(parent.parent.pct) + "%"; color: "white"; font.pixelSize: 17 * v.u; font.weight: Font.DemiBold }
                        }
                    }
                }
            }
        }

        Glass {
            id: tcard
            width: parent.width; radius: 24 * v.u
            height: (66 + (v.notices.length + Math.max(1, v.tasks.length)) * 32 + 62) * v.u
            Text { x: 22 * v.u; y: 16 * v.u; text: "Today"; color: "white"; font.pixelSize: 19 * v.u; font.weight: Font.DemiBold }
            Column {
                x: 24 * v.u; y: 54 * v.u; width: parent.width - 44 * v.u; spacing: 8 * v.u
                Repeater {
                    model: v.notices
                    Item {
                        width: parent.width; height: 24 * v.u
                        Rectangle { id: dot; width: 9 * v.u; height: width; radius: width / 2; color: "white"; anchors.verticalCenter: parent.verticalCenter; x: 5 * v.u }
                        Text { anchors.left: dot.right; anchors.leftMargin: 20 * v.u; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight; text: modelData.t + (modelData.c ? "  ›" : ""); color: "white"; font.pixelSize: 16 * v.u; font.weight: Font.DemiBold }
                        MouseArea { anchors.fill: parent; enabled: !!modelData.c; cursorShape: Qt.PointingHandCursor; onClicked: v.act(modelData.c) }
                    }
                }
                Text { visible: v.tasks.length === 0; text: v.notices.length ? "No tasks of your own yet." : "All clear. Add a task below."; color: Qt.rgba(1, 1, 1, 0.6); font.pixelSize: 15 * v.u; height: 24 * v.u }
                Repeater {
                    model: v.tasks
                    Item {
                        width: parent.width; height: 24 * v.u
                        Rectangle {
                            id: box; width: 20 * v.u; height: width; radius: 5 * v.u; anchors.verticalCenter: parent.verticalCenter
                            color: modelData.d ? "white" : "transparent"; border.width: Math.max(1, 1.5 * v.u); border.color: "white"
                            Text { anchors.centerIn: parent; visible: modelData.d; text: "✓"; color: "black"; font.pixelSize: 14 * v.u; font.bold: true }
                        }
                        Text { anchors.left: box.right; anchors.leftMargin: 14 * v.u; anchors.right: del.left; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight; text: modelData.t; color: modelData.d ? Qt.rgba(1, 1, 1, 0.55) : "white"; font.pixelSize: 16 * v.u; font.strikeout: modelData.d }
                        MouseArea { anchors.fill: parent; anchors.rightMargin: 26 * v.u; onClicked: { var l = v.tasks.slice(); l[index] = { t: l[index].t, d: !l[index].d }; v.setTasks(l); } }
                        Text { id: del; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: "×"; color: Qt.rgba(1, 1, 1, 0.6); font.pixelSize: 20 * v.u; width: 22 * v.u; horizontalAlignment: Text.AlignRight
                            MouseArea { anchors.fill: parent; onClicked: { var l = v.tasks.slice(); l.splice(index, 1); v.setTasks(l); } } }
                    }
                }
            }
            Rectangle {
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 14 * v.u }
                height: 34 * v.u; radius: height / 2; color: Qt.rgba(1, 1, 1, 0.07); border.width: 1; border.color: Qt.rgba(1, 1, 1, add.activeFocus ? 0.6 : 0.2)
                Text { visible: add.text.length === 0; x: 16 * v.u; anchors.verticalCenter: parent.verticalCenter; text: "+  Add a task"; color: Qt.rgba(1, 1, 1, 0.6); font.pixelSize: 15 * v.u }
                TextInput { id: add; anchors.fill: parent; anchors.leftMargin: 16 * v.u; anchors.rightMargin: 16 * v.u; verticalAlignment: TextInput.AlignVCenter; color: "white"; font.pixelSize: 15 * v.u; clip: true; selectByMouse: true
                    onAccepted: { if (text.trim().length) { var l = v.tasks.slice(); l.push({ t: text.trim(), d: false }); v.setTasks(l); text = ""; } } }
            }
        }
    }
}
