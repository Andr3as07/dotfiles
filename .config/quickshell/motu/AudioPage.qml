import QtQuick

// Output and input device with their volume
Page {
    id: page

    component Label: Text {
        color: Theme.muted
        font.family: Config.fonts.text
        font.pixelSize: 11
    }

    component Devices: Column {
        id: devices

        property var nodes
        property var current

        width: parent.width
        spacing: 4

        Repeater {
            model: devices.nodes

            ListRow {
                required property var modelData
                text: Sound.name(modelData)
                selected: modelData === devices.current
                clickable: page.active
                onClicked: Sound.select(modelData)
            }
        }
    }

    title: "Audio"

    Label { text: "Output device" }
    Devices {
        nodes: Sound.sinks
        current: Sound.sink
    }
    VolumeSlider {
        width: parent.width
        active: page.active
        node: Sound.sink
    }

    Rectangle {
        width: parent.width
        height: 1
        visible: Sound.sources.length > 0
        color: Theme.surface
    }

    Label {
        visible: Sound.sources.length > 0
        text: "Input device"
    }
    Devices {
        visible: Sound.sources.length > 0
        nodes: Sound.sources
        current: Sound.source
    }
    VolumeSlider {
        width: parent.width
        visible: Sound.sources.length > 0
        active: page.active
        node: Sound.source
        icon: dimmed ? "\u{F036D}" : "\u{F036C}"
    }
}
