pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Wi-Fi through NetworkManager
Singleton {
    id: root

    readonly property var info: Net.devices.find(d => d["GENERAL.TYPE"] === "wifi") ?? null
    // NetworkManager device state: below 30 the radio is off, 100 is connected
    readonly property int state: parseInt(info?.["GENERAL.STATE"]) || 0
    readonly property bool available: info !== null
    readonly property bool on: state >= 30
    readonly property bool online: state === 100
    readonly property string status: !available ? "No adapter" : !on ? "Off" : online ? info["GENERAL.CONNECTION"]
        : state > 30 ? "Connecting..." : "Not connected"

    property var networks: [] // { ssid, signal, secure, active }, strongest first
    property var known: [] // names of saved connections
    property string connecting: ""
    property string failed: "" // the network that couldn't be joined

    function toggle() {
        if (!available) return;
        radio.command = ["nmcli", "radio", "wifi", on ? "off" : "on"];
        radio.running = true;
    }
    function scan() {
        if (!on) return;
        list.running = true;
        saved.running = true;
    }
    function needsPassword(network) {
        return network.secure && !known.includes(network.ssid);
    }
    function join(ssid, password) {
        if (join_.running) return;
        connecting = ssid;
        failed = "";
        join_.password = password ?? "";
        join_.command = ["nmcli", ...(password ? ["--ask"] : []), "device", "wifi", "connect", ssid];
        join_.running = true;
    }
    function leave() {
        radio.command = ["nmcli", "device", "disconnect", info["GENERAL.DEVICE"]];
        radio.running = true;
    }

    // Splits a line of nmcli -t, where colons in values are escaped
    function fields(line) {
        return line.replace(/\\:/g, "\0").split(":").map(f => f.replace(/\0/g, ":").replace(/\\\\/g, "\\"));
    }

    onStateChanged: scan()

    Process { id: radio }

    Process {
        id: join_
        property string password
        stdinEnabled: true
        // Through stdin, as other users can read command lines
        onStarted: {
            if (password) write(password + "\n");
            password = "";
        }
        onExited: code => {
            if (code !== 0) root.failed = root.connecting;
            root.connecting = "";
            root.scan();
        }
    }

    Process {
        id: list
        command: ["nmcli", "-t", "-f", "IN-USE,SSID,SIGNAL,SECURITY", "device", "wifi", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                // Several access points can share a name, keep the one in use or the strongest
                const all = text.split("\n").filter(l => l).map(root.fields)
                    .map(([use, ssid, signal, security]) => ({ ssid, signal: Number(signal), secure: security !== "", active: use === "*" }))
                    .filter(n => n.ssid)
                    .sort((a, b) => b.active - a.active || b.signal - a.signal);
                root.networks = all.filter((n, i) => all.findIndex(m => m.ssid === n.ssid) === i);
            }
        }
    }

    Process {
        id: saved
        command: ["nmcli", "-t", "-f", "NAME,TYPE", "connection", "show"]
        stdout: StdioCollector {
            onStreamFinished: root.known = text.split("\n").map(root.fields)
                .filter(([, type]) => type === "802-11-wireless").map(([name]) => name)
        }
    }
}
