import QtQuick

// A line on a page: a choice, a device with an action, or a label with its value
Rectangle {
    id: row

    property string text
    property string value // on the right
    property color valueColor: Theme.muted
    property bool selected: false // shows a check mark instead of the value
    property bool clickable: false
    readonly property color ink: selected ? Theme.ink : Theme.fg
    signal clicked

    width: parent?.width ?? 0
    height: 32
    radius: 10
    color: selected ? Theme.accent : area.containsMouse && clickable ? Theme.surface : Theme.row

    Behavior on color {
        ColorAnimation { duration: 120 }
    }

    Text {
        anchors.left: parent.left
        anchors.leftMargin: 11
        anchors.right: end.left
        anchors.rightMargin: 11
        anchors.verticalCenter: parent.verticalCenter
        text: row.text
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: row.ink
        font.family: Config.fonts.text
        font.pixelSize: 12
        font.weight: Font.Medium
    }

    Text {
        id: end
        anchors.right: parent.right
        anchors.rightMargin: 11
        anchors.verticalCenter: parent.verticalCenter
        text: row.selected ? "\u{F012C}" : row.value
        textFormat: Text.PlainText
        color: row.selected ? row.ink : row.valueColor
        font.family: row.selected ? Config.fonts.icons : Config.fonts.text
        font.pixelSize: row.selected ? 15 : 11
        font.weight: Font.Medium
    }

    MouseArea {
        id: area
        anchors.fill: parent
        enabled: row.clickable
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: row.clicked()
    }
}
