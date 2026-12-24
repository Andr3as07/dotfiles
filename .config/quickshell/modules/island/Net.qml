pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// The cable connection, through NetworkManager
Singleton {
    id: root

    property var devices: [] // fields of "nmcli device show" for each network card
    // Unmanaged cards (10) are virtual, for example from containers
    readonly property var info: devices.find(d => d["GENERAL.TYPE"] === "ethernet" && parseInt(d["GENERAL.STATE"]) > 10) ?? {}
    property string tailscale: ""
    // NetworkManager device state: 30 is disconnected, 100 is connected
    readonly property int state: parseInt(info["GENERAL.STATE"]) || 0
    readonly property bool online: state === 100
    readonly property bool busy: state > 30 && state !== 100
    readonly property bool switchable: state >= 30 && !busy // below 30 there is no cable
    readonly property string status: online ? "Connected" : busy ? "Switching..." : state === 30 ? "Off" : "No cable"

    function toggle() {
        if (!switchable) return;
        change.command = ["nmcli", "device", online ? "disconnect" : "connect", info["GENERAL.DEVICE"]];
        change.running = true;
    }
    function refreshTailscale() {
        tailscaleState.running = true;
    }

    Process { id: change }

    // Prints a line on every network change, then the state is read again
    Process {
        running: true
        command: ["nmcli", "monitor"]
        stdout: SplitParser {
            onRead: settled.restart()
        }
    }
    Timer {
        id: settled
        interval: 200
        onTriggered: show.running = true
    }

    Process {
        id: show
        running: true
        environment: ({ LC_ALL: "C" }) // nmcli translates its output
        command: ["nmcli", "-t", "-f", "GENERAL,CAPABILITIES,IP4", "device", "show"]
        stdout: StdioCollector {
            onStreamFinished: {
                // One block per device with "FIELD:value" lines, colons in values are escaped
                root.devices = text.trim().split(/\n\s*\n/).map(block => {
                    const fields = {};
                    for (const line of block.split("\n")) {
                        const colon = line.indexOf(":");
                        fields[line.slice(0, colon)] = line.slice(colon + 1).replace(/\\:/g, ":");
                    }
                    return fields;
                });
            }
        }
    }

    Process {
        id: tailscaleState
        command: ["tailscale", "status", "--json"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const status = JSON.parse(text);
                    root.tailscale = status.BackendState === "Running" ? status.Self.TailscaleIPs[0] : status.BackendState;
                } catch (e) {
                    root.tailscale = ""; // not running
                }
            }
        }
    }
}
