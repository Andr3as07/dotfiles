import QtQuick

// On hover: workspaces and mouse battery on either side of the pill's own clock
Panel {
    id: peek

    property alias monitor: spaces.monitor
    property real middle // width of what the pill shows
    readonly property int margin: 9
    // The same on both sides, so the clock stays where it is
    readonly property real side: Math.max(spaces.restingWidth, battery.mouse ? battery.width : 0)

    implicitWidth: middle + 2 * (side + 12 + margin)
    implicitHeight: 35

    WorkspaceRow {
        id: spaces
        x: peek.margin
        anchors.verticalCenter: parent.verticalCenter
        active: peek.active
        showTarget: false
        small: 18
        wide: 28
        spacing: 4
    }

    MouseBattery {
        id: battery
        anchors.right: parent.right
        anchors.rightMargin: peek.margin + 2
        anchors.verticalCenter: parent.verticalCenter
    }
}
