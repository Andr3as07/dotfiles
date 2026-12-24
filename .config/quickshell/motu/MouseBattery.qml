import QtQuick
import Quickshell.Services.UPower

// Rounded body with the charge as fill, and a small tip. Hidden without a mouse that reports it.
Row {
    id: battery

    // UPower calls every Logitech receiver device a keyboard, so go by the name
    readonly property var mouse: UPower.devices.values.find(d => /mouse/i.test(d.model)) ?? null
    readonly property real charge: mouse?.percentage ?? 0

    visible: mouse !== null
    spacing: 1

    Rectangle {
        width: 28
        height: 15
        radius: 5
        color: "transparent"
        border.color: Theme.muted

        Rectangle {
            x: 2
            y: 2
            width: (parent.width - 4) * battery.charge
            height: parent.height - 4
            radius: 3
            color: battery.charge > 0.2 ? Theme.accent : Theme.red
        }

        Text {
            anchors.centerIn: parent
            text: Math.round(battery.charge * 100)
            color: battery.charge > 0.6 ? Theme.ink : Theme.fg
            font.family: Config.fonts.text
            font.pixelSize: 10
            font.weight: Font.Bold
        }
    }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: 2
        height: 5
        radius: 1
        color: Theme.muted
    }
}
