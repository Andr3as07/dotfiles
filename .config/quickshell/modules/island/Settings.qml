pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Switches that survive a restart, kept in ~/.local/state/quickshell
Singleton {
    id: root

    property alias theme: saved.theme
    property alias wallpaper: saved.wallpaper
    property alias themeWallpapers: saved.themeWallpapers
    property alias bluetooth: saved.bluetooth
    property alias nightLight: saved.nightLight
    property alias nightTemperature: saved.nightTemperature
    readonly property bool peace: saved.peace // change with setPeace
    readonly property string peaceMode: saved.peaceMode
    readonly property string peaceStatus: !peace ? "Off" : saved.peaceUntil
        ? "Until " + Qt.formatDateTime(new Date(saved.peaceUntil), "HH:mm") : "On"

    // "hour", "morning" (the next 8:00) or "always"; "" switches it off
    function setPeace(mode) {
        let until = 0;
        if (mode === "hour") {
            until = Date.now() + 3600000;
        } else if (mode === "morning") {
            const morning = new Date();
            if (morning.getHours() >= 8) morning.setDate(morning.getDate() + 1);
            until = morning.setHours(8, 0, 0, 0);
        }
        saved.peaceUntil = until;
        saved.peaceMode = mode;
        saved.peace = mode !== "";
    }
    function checkPeace() {
        if (peace && saved.peaceUntil && Date.now() >= saved.peaceUntil) setPeace("");
    }

    // A long timer would stand still during suspend
    SystemClock {
        precision: SystemClock.Minutes
        onDateChanged: root.checkPeace()
    }
    Component.onCompleted: checkPeace()

    FileView {
        path: Quickshell.statePath("island.json")
        blockLoading: true
        printErrors: false // the file doesn't exist before the first change
        // Once for all changes made together, and without a pause: the file is read
        // back after each write, which would undo changes made in the meantime
        blockWrites: true
        onAdapterUpdated: Qt.callLater(writeAdapter)

        JsonAdapter {
            id: saved
            property string theme: "ariadne"
            property string wallpaper: ""
            property var themeWallpapers: ({}) // the last pick for each theme
            property bool bluetooth: true
            property bool peace: false
            property string peaceMode: ""
            property real peaceUntil: 0 // ms since 1970, 0 is no end
            property bool nightLight: false
            property int nightTemperature: 4000 // kelvin
        }
    }
}
