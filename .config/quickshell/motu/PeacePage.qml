import QtQuick

Page {
    id: page

    title: "Peace"
    switchable: true
    checked: Settings.peace
    onSwitched: Settings.setPeace(Settings.peace ? "" : "always")

    Column {
        width: parent.width
        spacing: 4

        Repeater {
            model: [
                ["For 1 hour", "hour"],
                ["Until 8:00 in the morning", "morning"],
                ["Until switched off", "always"]
            ]

            ListRow {
                required property var modelData
                text: modelData[0]
                selected: Settings.peace && Settings.peaceMode === modelData[1]
                clickable: page.active
                onClicked: Settings.setPeace(modelData[1])
            }
        }
    }

    Text {
        width: parent.width
        text: "Notifications are only listed in the control center. Critical ones still pop up."
        wrapMode: Text.Wrap
        color: Theme.muted
        font.family: Config.fonts.text
        font.pixelSize: 11
    }
}
