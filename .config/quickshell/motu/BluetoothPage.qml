import QtQuick
import Quickshell
import Quickshell.Bluetooth

Page {
    id: page

    title: "Bluetooth"
    switchable: Bt.present
    checked: Bt.on
    onSwitched: Bt.toggle()

    Column {
        width: parent.width
        spacing: 4

        Repeater {
            model: ScriptModel { values: Bt.devices }

            ListRow {
                required property var modelData
                readonly property bool changing: [BluetoothDeviceState.Connecting, BluetoothDeviceState.Disconnecting].includes(modelData?.state)
                readonly property string action: changing ? "..." : modelData?.connected ? "Disconnect" : "Connect"

                text: modelData?.name ?? ""
                value: (modelData?.batteryAvailable ? Math.round(modelData.battery * 100) + "%   " : "") + (Bt.on ? action : "")
                valueColor: Theme.accent
                clickable: page.active && Bt.on && !changing
                onClicked: modelData.connected ? modelData.disconnect() : modelData.connect()
            }
        }

        ListRow {
            visible: Bt.devices.length === 0
            text: Bt.adapter ? "No paired devices" : Bt.present ? "Switching..." : "No Bluetooth adapter"
        }
    }
}
