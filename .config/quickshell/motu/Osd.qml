pragma Singleton

import QtQuick
import Quickshell
import Quickshell.I3
import Quickshell.Io

// What a key just changed (volume, brightness, workspace), shown briefly by the island
Singleton {
    id: root

    property string kind: "volume" // "volume", "mic", "brightness", "keyboard" or "workspaces"
    property string screen: ""
    property real keyboardLevel: 0 // 0 to 1, known after the first change
    property bool held: false // the mouse is dragging the bar
    property bool hovered: false
    readonly property bool shown: hide.running || held || hovered

    onHeldChanged: hide.restart()
    onHoveredChanged: hide.restart() // the usual time after the mouse has left

    function show(newKind, newScreen) {
        kind = newKind;
        screen = newScreen ?? I3.focusedMonitor?.name ?? Quickshell.screens[0].name;
        hide.restart();
    }

    Timer {
        id: hide
        interval: Config.popups.indicator * 1000
    }

    // Hears about the backlight keys of the K800.
    // Ends right away on a PC without one.
    Process {
        running: true
        command: ["python3", "-I", Quickshell.shellPath("k800-backlight.py")]
        stdout: SplitParser {
            onRead: line => {
                root.keyboardLevel = Math.max(0, Number(line) - 1) / 4; // 1 is off, 5 is the brightest
                root.show("keyboard");
            }
        }
    }
}
