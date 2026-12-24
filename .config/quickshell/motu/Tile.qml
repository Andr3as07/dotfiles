import QtQuick

// The icon is a switch, the rest opens a page
Rectangle {
    id: tile

    property string icon
    property string title
    property string subtitle
    property bool on: false
    property bool switchable: true
    property bool hasSwitch: true // else the icon opens the page too
    signal switched
    signal opened

    implicitHeight: 52
    radius: 17
    color: on ? open.containsMouse ? Theme.accentHover : Theme.accent : open.containsMouse ? Theme.hover : Theme.surface

    Behavior on color {
        ColorAnimation { duration: 120 }
    }

    MouseArea {
        id: open
        anchors.left: tile.hasSwitch ? toggle.right : parent.left
        anchors.right: parent.right
        height: parent.height
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: tile.opened()
    }

    // Larger than the circle, so a near miss doesn't open the page
    MouseArea {
        id: toggle
        visible: tile.hasSwitch
        width: 47
        height: parent.height
        enabled: tile.switchable
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: tile.switched()
    }

    Rectangle {
        id: circle
        x: 10
        anchors.verticalCenter: parent.verticalCenter
        width: 32
        height: 32
        radius: 16
        color: tile.on ? toggle.containsMouse ? Theme.accentDeepHover : Theme.accentDeep : toggle.containsMouse ? Theme.accentWashHover : Theme.accentWash

        Behavior on color {
            ColorAnimation { duration: 120 }
        }

        Text {
            anchors.centerIn: parent
            text: tile.icon
            color: tile.on ? Theme.ink : Theme.accent
            font.family: Config.fonts.icons
            font.pixelSize: 16
        }
    }

    Column {
        anchors.left: circle.right
        anchors.leftMargin: 10
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter

        Text {
            width: parent.width
            text: tile.title
            elide: Text.ElideRight
            color: tile.on ? Theme.ink : Theme.fg
            font.family: Config.fonts.text
            font.pixelSize: 13
            font.weight: Font.DemiBold
        }

        Text {
            width: parent.width
            text: tile.subtitle
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: tile.on ? Theme.ink : Theme.muted
            font.family: Config.fonts.text
            font.pixelSize: 11
        }
    }
}
