import QtQuick
import Quickshell.Services.UPower
import Quickshell.Widgets

// What the pill shows on hover: song, clock with date, network and mouse battery
Panel {
    id: details

    property var levels
    property bool playing: false
    property date now
    // Where the pill's clock is relative to this one, so they move as one while fading
    property real pillClockX: 0
    property real pillClockY: 0
    property real pillClockSize: 14
    readonly property real clockY: clockColumn.y + bigClock.height / 2
    readonly property real clockSize: bigClock.font.pixelSize
    signal launcherRequested
    signal controlRequested

    readonly property var player: Media.player
    // UPower calls every Logitech receiver device a keyboard, so go by the name
    readonly property var mouse: UPower.devices.values.find(d => /mouse/i.test(d.model)) ?? null

    implicitHeight: 74

    Item {
        id: song
        x: 14
        width: 168
        height: parent.height

        ClippingRectangle {
            id: cover
            anchors.verticalCenter: parent.verticalCenter
            width: 42
            height: 42
            radius: 10
            color: Theme.surface

            Text {
                anchors.centerIn: parent
                visible: art.status !== Image.Ready
                text: "\u{F075A}"
                color: Theme.muted
                font.family: "GeistMono Nerd Font"
                font.pixelSize: 20
            }

            Image {
                id: art
                anchors.fill: parent
                source: details.player?.trackArtUrl ?? ""
                sourceSize: Qt.size(84, 84)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
        }

        Column {
            anchors.left: cover.right
            anchors.leftMargin: 11
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Row {
                id: titleRow
                width: parent.width

                AudioBars {
                    id: bars
                    anchors.verticalCenter: parent.verticalCenter
                    levels: details.levels
                    playing: details.playing
                    gap: 6
                }

                Text {
                    width: titleRow.width - bars.width
                    text: details.player?.trackTitle ?? "Nothing playing"
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: details.player ? Theme.fg : Theme.muted
                    font.family: "Inter"
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                }
            }

            Text {
                width: parent.width
                visible: text
                text: details.player?.trackArtist ?? ""
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: Theme.muted
                font.family: "Inter"
                font.pixelSize: 11
            }
        }

        MouseArea {
            anchors.fill: parent
            enabled: details.active && (details.player?.canTogglePlaying ?? false)
            cursorShape: Qt.PointingHandCursor
            onClicked: details.player.togglePlaying()
        }
    }

    Item {
        anchors.horizontalCenter: parent.horizontalCenter
        width: 90
        height: parent.height

        Column {
            id: clockColumn
            anchors.centerIn: parent

            Text {
                id: bigClock
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatDateTime(details.now, "HH:mm")
                color: Theme.fg
                font.family: "GeistMono Nerd Font"
                font.pixelSize: 22
                font.weight: Font.Medium
                scale: details.pillClockSize / details.clockSize * (1 - details.opacity) + details.opacity
                transform: Translate {
                    x: details.pillClockX * (1 - details.opacity)
                    y: (details.pillClockY - details.clockY) * (1 - details.opacity)
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: details.now.toLocaleDateString(Qt.locale("en_US"), "ddd, MMM d")
                color: Theme.muted
                font.family: "Inter"
                font.pixelSize: 11
            }
        }

        MouseArea {
            anchors.fill: parent
            enabled: details.active
            cursorShape: Qt.PointingHandCursor
            onClicked: details.launcherRequested()
        }
    }

    Rectangle {
        anchors.right: parent.right
        anchors.rightMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        width: status.width + 20
        height: 32
        radius: 12
        color: Theme.raised

        Row {
            id: status
            anchors.centerIn: parent
            spacing: 8

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Net.online ? "\u{F0200}" : Wifi.online ? "\u{F05A9}" : "\u{F0202}" // ethernet, wifi, ethernet-off
                color: Net.online || Wifi.online ? Theme.accent : Theme.red
                font.family: "GeistMono Nerd Font"
                font.pixelSize: 17
            }

            // Battery: rounded body with the charge as fill, and a small tip
            Row {
                id: battery

                readonly property real charge: details.mouse?.percentage ?? 0

                visible: details.mouse !== null
                anchors.verticalCenter: parent.verticalCenter
                spacing: 1

                Rectangle {
                    width: 28
                    height: 15
                    radius: 5
                    color: "transparent"
                    border.color: Theme.muted

                    Rectangle {
                        x: 2
                        y: 2
                        width: (parent.width - 4) * battery.charge
                        height: parent.height - 4
                        radius: 3
                        color: battery.charge > 0.2 ? Theme.accent : Theme.red
                    }

                    Text {
                        anchors.centerIn: parent
                        text: Math.round(battery.charge * 100)
                        color: battery.charge > 0.6 ? Theme.ink : Theme.fg
                        font.family: "Inter"
                        font.pixelSize: 10
                        font.weight: Font.Bold
                    }
                }

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 2
                    height: 5
                    radius: 1
                    color: Theme.muted
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            enabled: details.active
            cursorShape: Qt.PointingHandCursor
            onClicked: details.controlRequested()
        }
    }
}
