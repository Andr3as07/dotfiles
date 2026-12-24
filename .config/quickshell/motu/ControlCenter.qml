import QtQuick
import Quickshell
import Quickshell.Services.Notifications

Page {
    id: center

    signal opened(string page)

    // Its tiles share the width; the ones for missing hardware or programs are left out
    component TileRow: Row {
        readonly property int count: children.filter(tile => tile.present).length
        width: center.contentWidth
        visible: count > 0
        spacing: 9
    }
    component PageTile: Tile {
        property string page
        property bool present: true
        width: (parent.width - parent.spacing * (parent.count - 1)) / Math.max(1, parent.count)
        visible: present
        onOpened: if (center.active) center.opened(page) // not while fading out
    }

    title: "Control Center"
    onActiveChanged: if (active) {
        Brightness.refresh();
        NightLight.check();
        list.scrollTo(0);
    }

    TileRow {
        PageTile {
            present: Net.info["GENERAL.DEVICE"] !== undefined
            page: "ethernet"
            icon: Net.online ? "\u{F0200}" : "\u{F0202}"
            title: "Ethernet"
            subtitle: Net.status
            on: Net.online
            switchable: center.active && Net.switchable
            onSwitched: Net.toggle()
        }
        PageTile {
            present: Wifi.available
            page: "wifi"
            icon: Wifi.on ? "\u{F05A9}" : "\u{F05AA}"
            title: "Wi-Fi"
            subtitle: Wifi.status
            on: Wifi.on
            switchable: center.active && Wifi.available
            onSwitched: Wifi.toggle()
        }
        PageTile {
            present: Bt.present
            page: "bluetooth"
            icon: Bt.on ? "\u{F00AF}" : "\u{F00B2}"
            title: "Bluetooth"
            subtitle: Bt.status
            on: Bt.on
            switchable: center.active && Bt.switchable
            onSwitched: Bt.toggle()
        }
    }

    TileRow {
        PageTile {
            present: Sound.sink !== null
            page: "audio"
            icon: on ? "\u{F057E}" : "\u{F0581}"
            title: "Audio Output"
            subtitle: Sound.name(Sound.sink)
            on: Sound.sink?.audio?.muted === false
            switchable: center.active && Sound.sink !== null
            onSwitched: Sound.toggleMute(Sound.sink)
        }
        PageTile {
            present: Sound.source !== null
            page: "audio"
            icon: on ? "\u{F036C}" : "\u{F036D}"
            title: "Audio Input"
            subtitle: Sound.name(Sound.source)
            on: Sound.source?.audio?.muted === false
            switchable: center.active && Sound.source !== null
            onSwitched: Sound.toggleMute(Sound.source)
        }
    }

    TileRow {
        PageTile {
            page: "peace"
            icon: "\u{F0377}"
            title: "Peace"
            subtitle: Settings.peaceStatus
            on: Settings.peace
            switchable: center.active
            onSwitched: Settings.setPeace(Settings.peace ? "" : "always")
        }
        PageTile {
            page: "caffeinate"
            icon: "\u{F0176}"
            title: "Caffeinate"
            subtitle: Settings.caffeinateStatus
            on: Settings.caffeinate
            switchable: center.active
            onSwitched: Settings.setCaffeinate(Settings.caffeinate ? "" : "always")
        }
    }

    TileRow {
        PageTile {
            page: "theme"
            icon: "\u{F03D8}"
            title: "Theme"
            subtitle: Settings.theme
            hasSwitch: false
        }
        PageTile {
            present: NightLight.installed
            page: "night"
            icon: "\u{F186}"
            title: "Night Light"
            subtitle: on ? "Automatic" : "Off"
            on: Settings.nightLight
            switchable: center.active
            onSwitched: Settings.nightLight = !Settings.nightLight
        }
    }

    VolumeSlider {
        width: parent.width
        visible: Sound.sink !== null
        active: center.active
        node: Sound.sink
    }

    PillSlider {
        width: parent.width
        visible: Brightness.buses.length > 0
        icon: "\u{F05A8}"
        value: Brightness.level
        onMoved: v => { if (center.active) Brightness.set(v); }
    }

    MediaCard {
        width: parent.width
        visible: player !== null
        active: center.active
    }

    Rectangle {
        width: parent.width
        height: 1
        color: Theme.surface
    }

    Item {
        width: parent.width
        height: 16

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Notifs.list.length ? "Notifications" : "No notifications"
            color: Theme.muted
            font.family: Config.fonts.text
            font.pixelSize: 11
        }

        Text {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            visible: Notifs.list.length > 0
            text: "Clear all"
            color: Theme.accent
            font.family: Config.fonts.text
            font.pixelSize: 11
            font.weight: Font.Medium

            MouseArea {
                anchors.fill: parent
                anchors.margins: -6
                enabled: center.active
                cursorShape: Qt.PointingHandCursor
                onClicked: Notifs.clear()
            }
        }
    }

    Flickable {
        id: list

        property real scrollTarget: 0

        function scrollTo(y) {
            scrollTarget = Math.max(0, Math.min(contentHeight - height, y));
            contentY = scrollTarget;
        }

        width: parent.width
        height: Math.min(contentHeight, 190)
        visible: Notifs.list.length > 0
        contentHeight: cards.implicitHeight
        onContentHeightChanged: scrollTo(scrollTarget)
        clip: true
        interactive: false // same wheel handling as the launcher

        Behavior on contentY {
            CriticalSpring { speed: 0.5 }
        }

        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: event => list.scrollTo(list.scrollTarget - (event.pixelDelta.y || event.angleDelta.y))
        }

        Column {
            id: cards
            width: parent.width
            spacing: 5

            move: Transition {
                BouncySpring { property: "y"; speed: 0.4 }
            }

            Repeater {
                // Keeps the other cards when one goes, so they can slide
                model: ScriptModel { values: Notifs.list }

                NotificationCard {
                    required property var modelData
                    width: cards.width
                    app: modelData?.appName ?? ""
                    title: modelData?.summary ?? ""
                    body: modelData?.body ?? ""
                    icon: modelData ? iconOf(modelData) : ""
                    urgent: modelData?.urgency === NotificationUrgency.Critical
                    onClicked: if (center.active) Notifs.open(modelData)
                    onDismissed: if (center.active) modelData.dismiss()
                }
            }
        }
    }
}
