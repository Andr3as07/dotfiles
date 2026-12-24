pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Sets all monitors to the same brightness over DDC/CI (ddcutil)
Singleton {
    id: root

    property var buses: [] // I2C bus numbers of the monitors
    property real level: 0 // 0 to 1
    property bool known: false // the monitor was asked
    property int wanted: -1 // percent, -1 until the user changes it

    function set(value) {
        level = Math.max(0, Math.min(1, value));
        wanted = Math.round(level * 100);
    }
    // For keys, in percent. Not before the level is known, that would start from 0.
    function step(percent) {
        if (known) set(level + percent / 100);
    }
    // The buttons on the monitor change it too
    function refresh() {
        if (buses.length) read.running = true;
    }

    Process {
        running: true
        command: ["ddcutil", "detect", "--brief"]
        stdout: StdioCollector {
            onStreamFinished: {
                // Skips "Invalid display" blocks, those can't be controlled
                root.buses = text.split(/\n\s*\n/).filter(b => b.startsWith("Display"))
                    .map(b => b.match(/i2c-(\d+)/)?.[1]).filter(b => b);
                root.refresh();
            }
        }
    }

    Process {
        id: read
        command: ["ddcutil", "--bus", root.buses[0] ?? "", "--brief", "getvcp", "10"]
        stdout: SplitParser {
            // "VCP 10 C 70 100": current and maximum
            onRead: line => {
                const [, , , now, max] = line.split(" ");
                if (!(max > 0)) return;
                root.level = now / max;
                root.known = true;
            }
        }
    }

    Variants {
        model: root.buses

        Process {
            required property string modelData
            property int sent: -1
            readonly property int wanted: root.wanted

            // A change takes about 0.3 s. While dragging, skip to the latest value.
            function send() {
                if (running || wanted === sent) return;
                sent = wanted;
                command = ["ddcutil", "--bus", modelData, "--noverify", "setvcp", "10", String(wanted)];
                running = true;
            }

            onWantedChanged: send()
            onExited: send()
        }
    }
}
