import QtQuick
import org.kde.ksysguard.sensors as Sensors

Item {
    property real cpu: Number(c.value) || 0
    property real ram: Number(m.value) || 0
    property real gpu: Number(g.value) || 0
    Sensors.Sensor { id: c; sensorId: "cpu/all/usage"; updateRateLimit: 2000 }
    Sensors.Sensor { id: m; sensorId: "memory/physical/usedPercent"; updateRateLimit: 2000 }
    Sensors.Sensor { id: g; sensorId: "gpu/gpu1/usage"; updateRateLimit: 2000 }
}
