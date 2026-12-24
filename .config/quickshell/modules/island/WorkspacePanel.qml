import QtQuick
import Quickshell

Panel {
    id: panel

    property string monitor // only its workspaces are listed
    readonly property var list: Spaces.list.filter(w => w.monitor?.name === monitor)
    readonly property bool urgent: list.some(w => w.urgent)
    readonly property int small: 21
    readonly property int wide: 38 // the visible one

    implicitWidth: Math.max(100, list.length * (small + row.spacing) - row.spacing + wide - small + 14)
    implicitHeight: 35

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 5

        Repeater {
            model: ScriptModel { values: panel.list }

            Rectangle {
                id: space

                required property var modelData
                // Sway's states: urgent wants attention, focused is where you are, shown is
                // on this monitor while you are on the other one, and the rest is hidden
                readonly property bool urgent: modelData?.urgent ?? false
                readonly property bool focused: modelData?.focused ?? false
                readonly property bool shown: modelData?.active ?? false
                readonly property bool target: modelData?.name === Spaces.target

                width: shown ? panel.wide : panel.small
                height: panel.small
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
                    font.family: "Inter"
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: panel.active
                    cursorShape: Qt.PointingHandCursor
                    onClicked: space.modelData.activate()
                }
            }
        }
    }
}
