import QtQuick

// OREZ login. Main.qml is kept tiny on purpose: the real screen is Login.qml, and if it ever fails to load,
// a plain password field still lets you in (SDDM never leaves you without a way to sign in).
Rectangle {
    id: root
    width: 1920; height: 1080
    color: "black"
    Loader { id: full; anchors.fill: parent; source: "Login.qml"; focus: true }
    Loader { anchors.fill: parent; active: full.status === Loader.Error; sourceComponent: plain; focus: active }
    Component {
        id: plain
        Rectangle {
            color: "#101012"
            property int ui: (typeof userModel !== "undefined" && userModel.lastIndex >= 0) ? userModel.lastIndex : 0
            Column {
                anchors.centerIn: parent; spacing: 14
                Text { text: "OREZ OS"; color: "white"; font.pixelSize: 28; font.letterSpacing: 8; anchors.horizontalCenter: parent.horizontalCenter }
                Rectangle {
                    width: 360; height: 44; radius: 22; color: "#22ffffff"; border.color: "#66ffffff"
                    TextInput { id: un; anchors.fill: parent; anchors.leftMargin: 18; verticalAlignment: TextInput.AlignVCenter; color: "white"; font.pixelSize: 16; text: userModel.lastUser; KeyNavigation.tab: pw }
                }
                Rectangle {
                    width: 360; height: 44; radius: 22; color: "#22ffffff"; border.color: "#66ffffff"
                    TextInput { id: pw; anchors.fill: parent; anchors.leftMargin: 18; verticalAlignment: TextInput.AlignVCenter; color: "white"; font.pixelSize: 16; echoMode: TextInput.Password; focus: true
                        onAccepted: sddm.login(un.text, pw.text, sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0) }
                }
                Text { text: "Type your password and press Enter"; color: "#aaffffff"; font.pixelSize: 13; anchors.horizontalCenter: parent.horizontalCenter }
            }
            Connections { target: sddm; function onLoginFailed() { pw.text = ""; pw.forceActiveFocus(); } }
        }
    }
}
