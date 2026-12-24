import QtQuick

Page {
    id: page

    property var sun: NightLight.sunTimes(new Date())

    title: "Night Light"
    switchable: true
    checked: Settings.nightLight
    onSwitched: Settings.nightLight = !Settings.nightLight
    onActiveChanged: if (active) sun = NightLight.sunTimes(new Date())

    PillSlider {
        width: parent.width
        icon: "\u{F050F}"
        value: NightLight.warmth
        dimmed: !Settings.nightLight
        onMoved: v => { if (page.active) NightLight.setWarmth(v); }
    }

    Column {
        width: parent.width
        spacing: 4

        ListRow {
            text: "Color temperature"
            value: Settings.nightTemperature + " K"
        }
        ListRow {
            text: "Sunset"
            value: Qt.formatDateTime(page.sun[1], "HH:mm")
        }
        ListRow {
            text: "Sunrise"
            value: Qt.formatDateTime(page.sun[0], "HH:mm")
        }
    }
}
