import QtQuick

Item {
    id: header

    property string title
    property bool switchable: false // shows a switch on the right
    property bool checked: false
    signal back
    signal switched

    implicitHeight: 32

    Rectangle {
        id: button
        width: 32
        height: 32
        radius: 16
        color: area.containsMouse ? Theme.surface : Theme.raised

        Text {
            anchors.centerIn: parent
            text: "\u{F004D}"
            color: Theme.fg
            font.family: Config.fonts.icons
            font.pixelSize: 16
        }

        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: header.back()
        }
    }

    Text {
        anchors.left: button.right
        anchors.leftMargin: 11
        anchors.verticalCenter: button.verticalCenter
        text: header.title
        color: Theme.fg
        font.family: Config.fonts.text
        font.pixelSize: 17
        font.weight: Font.Medium
    }

    Rectangle {
        anchors.right: parent.right
        anchors.verticalCenter: button.verticalCenter
        visible: header.switchable
        width: 36
        height: 20
        radius: 10
        color: header.checked ? Theme.accent : Theme.surface

        Behavior on color {
            ColorAnimation { duration: 120 }
        }

        Rectangle {
            x: header.checked ? 18 : 2
            y: 2
            width: 16
            height: 16
            radius: 8
            color: header.checked ? Theme.ink : Theme.muted

            Behavior on x {
                BouncySpring { speed: 0.5 }
            }
        }

        MouseArea {
            anchors.fill: parent
            anchors.margins: -6
            cursorShape: Qt.PointingHandCursor
            onClicked: header.switched()
        }
    }
}
