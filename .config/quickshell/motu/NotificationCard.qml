import QtQuick
import Quickshell
import Quickshell.Widgets

Rectangle {
    id: card

    property string app
    property string title
    property string body
    property string icon // url, empty shows a bell
    signal clicked
    signal dismissed

    // Notifications carry an image, an icon name, a path or only their app
    function iconOf(n) {
        const themed = "image://icon/"; // may name an icon that isn't installed
        if (n.image.startsWith(themed)) return Quickshell.iconPath(n.image.slice(themed.length), true);
        if (n.image) return n.image;
        if (n.appIcon.startsWith("/")) return "file://" + n.appIcon;
        if (n.appIcon.includes("://")) return n.appIcon;
        return Quickshell.iconPath(n.appIcon, true)
            || Quickshell.iconPath(DesktopEntries.heuristicLookup(n.desktopEntry || n.appName)?.icon ?? "", true);
    }

    implicitHeight: content.implicitHeight + 22
    radius: 17
    color: Theme.row

    MouseArea {
        anchors.fill: parent
        onClicked: card.clicked()
    }

    Rectangle {
        id: circle
        x: 10
        y: 11
        width: 32
        height: 32
        radius: 16
        color: Theme.surface

        IconImage {
            anchors.centerIn: parent
            implicitSize: 20
            source: card.icon
        }

        Text {
            anchors.centerIn: parent
            visible: !card.icon
            text: "\u{F009A}"
            color: Theme.accent
            font.family: Config.fonts.icons
            font.pixelSize: 16
        }
    }

    Column {
        id: content
        anchors.left: circle.right
        anchors.leftMargin: 11
        anchors.right: parent.right
        anchors.rightMargin: 36
        y: 11
        spacing: 1

        Text {
            width: parent.width
            visible: text
            text: card.app
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: Theme.muted
            font.family: Config.fonts.text
            font.pixelSize: 11
        }

        Text {
            width: parent.width
            text: card.title
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: Theme.fg
            font.family: Config.fonts.text
            font.pixelSize: 13
            font.weight: Font.DemiBold
        }

        Text {
            width: parent.width
            visible: text
            text: card.body
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            maximumLineCount: 5
            elide: Text.ElideRight
            color: Theme.muted
            font.family: Config.fonts.text
            font.pixelSize: 11
        }
    }

    Text {
        anchors.centerIn: close
        text: "\u{F0156}"
        color: close.containsMouse ? Theme.fg : Theme.faint
        font.family: Config.fonts.icons
        font.pixelSize: 14
    }

    MouseArea {
        id: close
        anchors.right: parent.right
        anchors.rightMargin: 4
        y: 4
        width: 28
        height: 28
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: card.dismissed()
    }
}
