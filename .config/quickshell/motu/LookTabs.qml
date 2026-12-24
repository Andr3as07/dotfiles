import QtQuick

// Switches between the theme and the wallpaper page
Row {
    id: tabs

    property string current
    signal opened(string page)

    spacing: 4

    Repeater {
        model: [["Theme", "theme"], ["Wallpaper", "wallpaper"]]

        Rectangle {
            id: tab

            required property var modelData
            readonly property bool selected: modelData[1] === tabs.current

            width: label.implicitWidth + 20
            height: 24
            radius: 12
            color: selected ? Theme.surface : area.containsMouse ? Theme.row : "transparent"

            Text {
                id: label
                anchors.centerIn: parent
                text: tab.modelData[0]
                color: tab.selected ? Theme.fg : Theme.muted
                font.family: Config.fonts.text
                font.pixelSize: 11
                font.weight: Font.Medium
            }

            MouseArea {
                id: area
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: if (!tab.selected) tabs.opened(tab.modelData[1])
            }
        }
    }
}
