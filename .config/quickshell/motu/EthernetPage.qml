import QtQuick

Page {
    id: page

    title: "Ethernet"
    switchable: Net.state >= 30
    checked: Net.online
    onSwitched: Net.toggle()
    onActiveChanged: if (active) Net.refreshTailscale()

    Column {
        width: parent.width
        spacing: 4

        ListRow {
            text: "Status"
            value: Net.status
        }

        Repeater {
            model: [
                ["Connection", "GENERAL.CONNECTION"],
                ["IP address", "IP4.ADDRESS[1]"],
                ["Gateway", "IP4.GATEWAY"],
                ["DNS", "IP4.DNS[1]"],
                ["Speed", "CAPABILITIES.SPEED"]
            ]

            ListRow {
                required property var modelData
                visible: Net.online
                text: modelData[0]
                value: Net.info[modelData[1]] || "None"
            }
        }

        ListRow {
            visible: Net.tailscale !== ""
            text: "Tailscale"
            value: Net.tailscale
        }
    }
}
