pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// While on, wlsunset tints the screens between sunset and sunrise
Singleton {
    id: root

    readonly property real latitude: Config.nightLight.latitude
    readonly property real longitude: Config.nightLight.longitude
    onLatitudeChanged: settled.restart()
    onLongitudeChanged: settled.restart()
    readonly property int coldest: 6000
    readonly property int warmest: 2500
    readonly property real warmth: (coldest - Settings.nightTemperature) / (coldest - warmest) // 0 to 1
    property bool installed: false
    property bool restarting: false

    function check() {
        find.running = true;
    }

    function setWarmth(value) {
        Settings.nightTemperature = Math.round((coldest - value * (coldest - warmest)) / 100) * 100;
        settled.restart();
    }

    // Sunrise and sunset as [Date, Date], good to a few minutes
    function sunTimes(date) {
        const rad = Math.PI / 180;
        const noon = Date.UTC(date.getFullYear(), date.getMonth(), date.getDate(), 12);
        const day = noon / 86400000 - 10957.5 - longitude / 360; // days since 2000, at solar noon
        const anomaly = (357.5291 + 0.98560028 * day) * rad;
        const ecliptic = anomaly + (1.9148 * Math.sin(anomaly) + 0.02 * Math.sin(2 * anomaly) + 282.9372) * rad;
        const transit = day + 0.0053 * Math.sin(anomaly) - 0.0069 * Math.sin(2 * ecliptic);
        const declination = Math.asin(Math.sin(ecliptic) * Math.sin(23.44 * rad));
        const hours = Math.acos((Math.sin(-0.833 * rad) - Math.sin(latitude * rad) * Math.sin(declination))
            / (Math.cos(latitude * rad) * Math.cos(declination)));
        return [-1, 1].map(side => new Date((transit + side * hours / (2 * Math.PI) + 10957.5) * 86400000));
    }

    // wlsunset only reads temperature and location when it starts
    Timer {
        id: settled
        interval: 400
        onTriggered: if (wlsunset.running) root.restarting = true
    }

    Process {
        id: find
        running: true
        command: ["sh", "-c", "command -v wlsunset"]
        onExited: code => root.installed = code === 0
    }

    Process {
        id: wlsunset
        running: Settings.nightLight && root.installed && !root.restarting
        command: ["wlsunset", "-l", String(root.latitude), "-L", String(root.longitude), "-t", String(Settings.nightTemperature)]
        onExited: root.restarting = false
    }
}
