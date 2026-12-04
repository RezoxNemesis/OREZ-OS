import QtQuick
import org.kde.plasma.plasma5support as P5Support

// Runs a command for the widget and hands back what it printed.
P5Support.DataSource {
    id: src
    engine: "executable"
    connectedSources: []
    signal done(string cmd, string out)
    onNewData: (name, data) => { var o = data["stdout"] || ""; disconnectSource(name); done(name, o); }
    function run(cmd) { connectSource(cmd); }
}
