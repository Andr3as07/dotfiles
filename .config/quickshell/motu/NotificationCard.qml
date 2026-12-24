import QtQuick
import Quickshell
import Quickshell.Widgets

Rectangle {
    id: card

    property string app
    property string title
    property string body
    property string icon // url, empty shows a bell
    property bool urgent: false
    property color base: Theme.row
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
    color: urgent ? Theme.mix(Theme.bg, Theme.red, 0.17) : base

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
        color: !card.urgent ? Theme.surface : card.icon ? Theme.mix(Theme.bg, Theme.red, 0.35) : Theme.red

        IconImage {
            anchors.centerIn: parent
            implicitSize: 20
            source: card.icon
        }

        Text {
            anchors.centerIn: parent
            visible: !card.icon
            text: card.urgent ? "\u{F0026}" : "\u{F009A}" // alert, bell
            color: card.urgent ? Theme.pickInk(Theme.red, Theme.bg, Theme.fg) : Theme.accent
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
            text: (card.urgent ? ["Urgent", card.app] : [card.app]).filter(part => part).join(" \u00B7 ")
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: card.urgent ? Theme.mix(Theme.red, Theme.fg, 0.35) : Theme.muted // some reds are too dark
            font.family: Config.fonts.text
            font.pixelSize: 11
            font.weight: card.urgent ? Font.DemiBold : Font.Normal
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
            color: card.urgent ? Theme.soft : Theme.muted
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
