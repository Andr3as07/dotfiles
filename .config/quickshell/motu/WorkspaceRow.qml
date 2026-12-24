import QtQuick
import Quickshell

// The workspaces of one monitor, click one to go there
Row {
    id: row

    property string monitor
    property bool active: false
    property bool showTarget: true // ring around the one a window was just moved to
    property int small: 21
    property int wide: 38 // the visible one
    readonly property var list: Spaces.list.filter(w => w.monitor?.name === monitor)
    readonly property bool urgent: list.some(w => w.urgent)
    // Once all of them have finished resizing
    readonly property int restingWidth: Math.max(0, list.length * (small + spacing) - spacing + wide - small)

    spacing: 5

    Repeater {
        model: ScriptModel { values: row.list }

        Rectangle {
            id: space

            required property var modelData
            // Sway's states: urgent wants attention, focused is where you are, shown is
            // on this monitor while you are on the other one, and the rest is hidden
            readonly property bool urgent: modelData?.urgent ?? false
            readonly property bool focused: modelData?.focused ?? false
            readonly property bool shown: modelData?.active ?? false
            readonly property bool target: row.showTarget && modelData?.name === Spaces.target

            width: shown ? row.wide : row.small
            height: row.small
            radius: height / 2
            color: urgent ? Theme.red : focused ? Theme.accent : shown ? Theme.accentWashHover : Theme.surface
            border.width: target ? 2 : 0
            border.color: focused || urgent ? Theme.fg : Theme.accent

            Behavior on width {
                BouncySpring { speed: 0.4; overshoot: 0.1 }
            }
            Behavior on color {
                ColorAnimation { duration: 120 }
            }

            Text {
                anchors.centerIn: parent
                text: !space.modelData ? "" : space.modelData.number >= 0 ? space.modelData.number : space.modelData.name.charAt(0)
                color: space.urgent || space.focused ? Theme.ink : space.target || space.shown ? Theme.fg : Theme.muted
                font.family: Config.fonts.text
                font.pixelSize: 11
                font.weight: Font.DemiBold
            }

            MouseArea {
                anchors.fill: parent
                // Without gaps, a near miss would click the pill instead
                anchors.margins: -8
                anchors.leftMargin: -row.spacing / 2
                anchors.rightMargin: -row.spacing / 2
                enabled: row.active
                cursorShape: Qt.PointingHandCursor
                onClicked: space.modelData.activate()
            }
        }
    }
}
