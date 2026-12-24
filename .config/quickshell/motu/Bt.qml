pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Bluetooth

// Some USB dongles crash when switched off: they vanish for a few seconds and
// come back as a new adapter, which BlueZ switches on unless AutoEnable=false.
Singleton {
    id: root

    readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter
    readonly property bool present: adapter !== null || vanished.running
    readonly property bool powered: adapter?.enabled ?? false
    readonly property bool on: settling.running ? Settings.bluetooth : powered
    // "enabled" changes right away, "state" once BlueZ is done. Only trusted while
    // settling, as it can get stuck when the dongle crashes.
    readonly property bool switching: [BluetoothAdapterState.Enabling, BluetoothAdapterState.Disabling].includes(adapter?.state)
    readonly property bool busy: adapter === null || settling.running && (switching || powered !== Settings.bluetooth)
    readonly property bool switchable: adapter !== null && !busy
    property bool failed: false // it came back switched on

    readonly property var devices: Bluetooth.devices.values.filter(d => d.paired)
        .sort((a, b) => b.connected - a.connected || a.name.localeCompare(b.name))
    readonly property string status: busy ? "Switching..." : !on ? "Off" : failed ? "Can't switch off"
        : devices.find(d => d.connected)?.name ?? "On"

    function toggle() {
        if (!switchable) return;
        failed = false;
        Settings.bluetooth = !powered;
        settling.restart();
        adapter.enabled = Settings.bluetooth;
    }

    onAdapterChanged: {
        if (settling.running) settling.restart();
        if (adapter) appeared.restart();
        else vanished.restart();
    }

    // The result of a switch counts once nothing changed for a while
    Timer {
        id: settling
        interval: 5000
        onTriggered: root.failed = root.powered && !Settings.bluetooth
    }
    // Longer than a crashed dongle needs, after that it was unplugged
    Timer {
        id: vanished
        interval: 15000
    }
    // With AutoEnable=false, switching it on after a boot is up to us
    Timer {
        id: appeared
        interval: 1000
        onTriggered: if (root.adapter && Settings.bluetooth && !root.powered) root.adapter.enabled = true
    }
}
