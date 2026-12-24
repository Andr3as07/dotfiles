import QtQuick

// A panel with a header and its content below each other
Panel {
    id: page

    property alias title: header.title
    property alias switchable: header.switchable
    property alias checked: header.checked
    default property alias content: column.data
    readonly property real contentWidth: width - 24
    signal switched

    implicitHeight: column.implicitHeight + 24
    Keys.onEscapePressed: done()

    Column {
        id: column
        x: 12
        y: 12
        width: page.contentWidth
        spacing: 10

        PanelHeader {
            id: header
            width: parent.width
            onBack: if (page.active) page.done()
            onSwitched: if (page.active) page.switched()
        }
    }
}
