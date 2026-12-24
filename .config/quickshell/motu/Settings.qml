pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Switches that survive a restart, kept in ~/.local/state/motu.
// What the user sets by hand is in Config.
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
    readonly property string peaceStatus: statusOf(peace, saved.peaceUntil)
    readonly property bool caffeinate: saved.caffeinateMode !== "" // change with setCaffeinate
    readonly property string caffeinateMode: saved.caffeinateMode
    readonly property string caffeinateStatus: statusOf(caffeinate, saved.caffeinateUntil)

    function statusOf(on, until) {
        return !on ? "Off" : until ? "Until " + Qt.formatDateTime(new Date(until), "HH:mm") : "On";
    }
    // "hour", "2hours", "morning" (the next 8:00) or "always", which has no end
    function endOf(mode) {
        if (mode === "hour") return Date.now() + 3600000;
        if (mode === "2hours") return Date.now() + 7200000;
        if (mode !== "morning") return 0;
        const morning = new Date();
        if (morning.getHours() >= 8) morning.setDate(morning.getDate() + 1);
        return morning.setHours(8, 0, 0, 0);
    }
    // A mode from above; "" switches it off
    function setPeace(mode) {
        saved.peaceUntil = endOf(mode);
        saved.peaceMode = mode;
        saved.peace = mode !== "";
    }
    function setCaffeinate(mode) {
        saved.caffeinateUntil = endOf(mode);
        saved.caffeinateMode = mode;
    }
    function checkEnds() {
        if (peace && saved.peaceUntil && Date.now() >= saved.peaceUntil) setPeace("");
        if (caffeinate && saved.caffeinateUntil && Date.now() >= saved.caffeinateUntil) setCaffeinate("");
    }

    // A long timer would stand still during suspend
    SystemClock {
        precision: SystemClock.Minutes
        onDateChanged: root.checkEnds()
    }
    Component.onCompleted: checkEnds()

    FileView {
        path: Quickshell.statePath("settings.json")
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
            property string caffeinateMode: ""
            property real caffeinateUntil: 0
            property bool nightLight: false
            property int nightTemperature: 4000 // kelvin
        }
    }
}
