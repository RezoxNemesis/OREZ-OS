import QtQuick
import org.kde.plasma.private.mpris as Mpris

// Only a doorbell: says "something changed" the moment a player starts, stops or changes track,
// so the Island does not have to wait for its next look. The data itself still comes from orez-live.
Item {
    id: m
    signal changed()
    Mpris.Mpris2Model { id: model; onCurrentPlayerChanged: m.changed(); onRowsInserted: m.changed(); onRowsRemoved: m.changed() }
    Connections {
        target: model.currentPlayer; ignoreUnknownSignals: true
        function onPlaybackStatusChanged() { m.changed(); }
        function onTrackChanged() { m.changed(); }
    }
}
