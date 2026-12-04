import QtQuick

// One glass surface: dark see-through body, light top edge, soft sweep of light.
Item {
    id: g
    property real radius: 22
    property real strength: 0.60
    property bool hovered: false
    Rectangle {
        anchors.fill: parent
        radius: g.radius
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(0.20, 0.20, 0.21, g.strength + (g.hovered ? 0.16 : 0.0)) }
            GradientStop { position: 1.0; color: Qt.rgba(0.03, 0.03, 0.035, g.strength + 0.12) }
        }
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, g.hovered ? 0.55 : 0.26)
    }
    Rectangle {
        anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: g.radius; rightMargin: g.radius }
        height: 1
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.0) }
            GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, 0.55) }
            GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.0) }
        }
    }
}
