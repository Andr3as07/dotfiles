import QtQuick
import QtQuick.Effects
import Quickshell.Widgets

ClippingRectangle {
    id: card

    property bool active: false
    readonly property var player: Media.player
    readonly property real progress: player?.length > 0 ? Math.min(1, player.position / player.length) : 0

    component Glyph: Text {
        id: glyph
        property bool usable: true
        signal clicked
        color: "#ffffff"
        opacity: usable ? 1 : 0.35
        font.family: Config.fonts.icons
        font.pixelSize: 18

        MouseArea {
            anchors.fill: parent
            anchors.margins: -7
            enabled: glyph.usable && card.active
            cursorShape: Qt.PointingHandCursor
            onClicked: glyph.clicked()
        }
    }

    implicitHeight: 120
    radius: 17
    color: "#1e2622" // dark in every theme, the text on it and on covers is white

    // Players don't announce their position while playing
    Timer {
        running: card.active && (card.player?.isPlaying ?? false)
        interval: 1000
        repeat: true
        triggeredOnStart: true
        onTriggered: card.player.positionChanged()
    }

    Image {
        id: art
        anchors.fill: parent
        visible: false
        source: card.player?.trackArtUrl ?? ""
        sourceSize.width: 216 // blurred anyway
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }

    MultiEffect {
        anchors.fill: parent
        visible: art.status === Image.Ready
        source: art
        autoPaddingEnabled: false
        blurEnabled: true
        blur: 1
        blurMax: 24
        brightness: -0.3
    }

    Row {
        x: 14
        y: 10
        width: parent.width - 28
        spacing: 7

        Text {
            id: speaker
            anchors.verticalCenter: parent.verticalCenter
            text: "\u{F057E}"
            color: "#e0ffffff"
            font.family: Config.fonts.icons
            font.pixelSize: 13
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - speaker.width - 7
            text: Sound.name(Sound.sink)
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: "#e0ffffff"
            font.family: Config.fonts.text
            font.pixelSize: 11
        }
    }

    Column {
        x: 14
        y: 39
        width: play.x - x - 12
        spacing: 1

        Text {
            width: parent.width
            text: card.player?.trackTitle ?? ""
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: "#ffffff"
            font.family: Config.fonts.text
            font.pixelSize: 17
            font.weight: Font.Medium
        }

        Text {
            width: parent.width
            text: card.player?.trackArtist ?? ""
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: "#d0ffffff"
            font.family: Config.fonts.text
            font.pixelSize: 12
        }
    }

    Rectangle {
        id: play
        anchors.right: parent.right
        anchors.rightMargin: 13
        y: 34
        width: 46
        height: 46
        radius: 23
        color: "#f0ebe6"

        Text {
            anchors.centerIn: parent
            text: card.player?.isPlaying ? "\u{F03E4}" : "\u{F040A}"
            color: "#04100e"
            font.family: Config.fonts.icons
            font.pixelSize: 22
        }

        MouseArea {
            anchors.fill: parent
            enabled: card.active && (card.player?.canTogglePlaying ?? false)
            cursorShape: Qt.PointingHandCursor
            onClicked: card.player.togglePlaying()
        }
    }

    Glyph {
        x: 13
        anchors.verticalCenter: track.verticalCenter
        text: "\u{F04AE}"
        usable: card.player?.canGoPrevious ?? false
        onClicked: card.player.previous()
    }

    Rectangle {
        id: track
        x: 47
        y: 97
        width: parent.width - 2 * x
        height: 5
        radius: 2.5
        color: "#50ffffff"

        Rectangle {
            width: parent.width * card.progress
            height: parent.height
            radius: parent.radius
            color: "#ffffff"

            Behavior on width {
                CriticalSpring { speed: 0.4 }
            }
        }

        MouseArea {
            anchors.fill: parent
            anchors.topMargin: -8
            anchors.bottomMargin: -8
            enabled: card.active && card.player?.length > 0 && card.player.canSeek
            cursorShape: Qt.PointingHandCursor
            onClicked: mouse => card.player.position = mouse.x / width * card.player.length
        }
    }

    Glyph {
        anchors.right: parent.right
        anchors.rightMargin: 13
        anchors.verticalCenter: track.verticalCenter
        text: "\u{F04AD}"
        usable: card.player?.canGoNext ?? false
        onClicked: card.player.next()
    }
}
