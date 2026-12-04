import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

Kirigami.FormLayout {
    property int cfg_Scene: 1
    QQC2.ComboBox {
        Kirigami.FormData.label: "Scene:"
        model: ["Sleeping Under the Tree", "Moon Tree", "Moon River", "Village, Night", "Ring at Dusk"]
        currentIndex: Math.max(0, cfg_Scene - 1)
        onActivated: (i) => { cfg_Scene = i + 1; }
    }
}
