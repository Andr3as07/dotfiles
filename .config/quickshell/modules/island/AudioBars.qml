import QtQuick

// Slides in and out, including the gap to whatever follows it in a Row
Item {
    id: bars

    property var levels: [0, 0, 0, 0]
    property bool playing: false
    property int gap: 9
    readonly property int fullWidth: 11 + gap

    width: playing ? fullWidth : 0
    height: 10 // ascii_max_range in cava.conf
    opacity: width / fullWidth
    clip: true

    Behavior on width {
        CriticalSpring { speed: 0.3 }
    }

    Row {
        height: parent.height
        spacing: 1

        Repeater {
            model: 4

            Rectangle {
                required property int index
                anchors.bottom: parent.bottom
                width: 2
                height: Math.max(2, bars.levels[index] || 0)
                color: Theme.accent
                antialiasing: true

                Behavior on height {
                    CriticalSpring { speed: 0.6 }
                }
            }
        }
    }
}
