import QtQuick

Page {
    id: page

    property string asking: "" // network that needs a password

    title: "Wi-Fi"
    switchable: Wifi.available
    checked: Wifi.on
    onSwitched: Wifi.toggle()
    onActiveChanged: {
        asking = "";
        if (active) Wifi.scan();
    }
    onAskingChanged: {
        password.clear();
        if (asking) password.forceActiveFocus();
        else if (active) forceActiveFocus();
    }

    Timer {
        running: page.active
        interval: 10000
        repeat: true
        onTriggered: Wifi.scan()
    }

    Column {
        width: parent.width
        spacing: 4

        Repeater {
            model: Wifi.on ? Wifi.networks.slice(0, 8) : []

            ListRow {
                required property var modelData
                readonly property bool joining: Wifi.connecting === modelData.ssid
                text: modelData.ssid
                value: modelData.signal + "%   " + (joining ? "Connecting..." : modelData.active ? "Disconnect"
                    : Wifi.failed === modelData.ssid ? "Failed, try again" : "Connect")
                valueColor: Wifi.failed === modelData.ssid ? Theme.red : Theme.accent
                clickable: page.active && !Wifi.connecting
                onClicked: {
                    if (modelData.active) Wifi.leave();
                    else if (Wifi.needsPassword(modelData)) page.asking = modelData.ssid;
                    else Wifi.join(modelData.ssid);
                }
            }
        }

        ListRow {
            visible: !Wifi.on || Wifi.networks.length === 0
            text: !Wifi.available ? "No Wi-Fi adapter" : !Wifi.on ? "Wi-Fi is off" : "No networks found"
        }
    }

    Rectangle {
        width: parent.width
        height: 36
        visible: page.asking !== ""
        radius: 10
        color: Theme.row
        border.color: Theme.accent

        TextInput {
            id: password
            anchors.fill: parent
            anchors.leftMargin: 11
            anchors.rightMargin: 11
            verticalAlignment: TextInput.AlignVCenter
            clip: true
            echoMode: TextInput.Password
            color: Theme.fg
            selectionColor: Theme.accent
            font.family: Config.fonts.text
            font.pixelSize: 12

            Keys.onEscapePressed: page.asking = ""
            onAccepted: {
                if (!text) return;
                Wifi.join(page.asking, text);
                page.asking = "";
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                visible: !password.text
                text: "Password for " + page.asking
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: Theme.faint
                font: password.font
            }
        }
    }
}
