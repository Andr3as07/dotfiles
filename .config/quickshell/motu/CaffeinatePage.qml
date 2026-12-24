import QtQuick

Page {
    id: page

    title: "Caffeinate"
    switchable: true
    checked: Settings.caffeinate
    onSwitched: Settings.setCaffeinate(Settings.caffeinate ? "" : "always")

    Column {
        width: parent.width
        spacing: 4

        Repeater {
            model: [
                ["For 1 hour", "hour"],
                ["For 2 hours", "2hours"],
                ["Until switched off", "always"]
            ]

            ListRow {
                required property var modelData
                text: modelData[0]
                selected: Settings.caffeinateMode === modelData[1]
                clickable: page.active
                onClicked: Settings.setCaffeinate(modelData[1])
            }
        }
    }

    Text {
        width: parent.width
        text: "The screen doesn't lock by itself when idle. It still locks before suspend."
        wrapMode: Text.Wrap
        color: Theme.muted
        font.family: Config.fonts.text
        font.pixelSize: 11
    }
}
