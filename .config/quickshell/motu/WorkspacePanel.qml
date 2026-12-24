import QtQuick

Panel {
    id: panel

    property alias monitor: row.monitor // only its workspaces are listed
    readonly property alias urgent: row.urgent

    implicitWidth: Math.max(100, row.restingWidth + 14)
    implicitHeight: 35

    WorkspaceRow {
        id: row
        anchors.centerIn: parent
        active: panel.active
    }
}
