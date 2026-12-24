pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// How busy processor and memory are, 0 to 1. Only read when asked with sample().
Singleton {
    id: root

    property real cpu: 0 // between the last two readings
    property real memory: 0
    property bool measured: false // cpu is known
    property var last: null

    function sample() {
        stat.reload();
        // user nice system idle iowait irq softirq steal
        const times = stat.text().split("\n")[0].trim().split(/\s+/).slice(1, 9).map(Number);
        const now = { at: Date.now(), idle: times[3] + times[4], total: times.reduce((a, b) => a + b, 0) };
        // After a pause the old reading would give an average over the whole pause
        measured = last !== null && now.total > last.total && now.at - last.at < 5000;
        if (measured) cpu = 1 - (now.idle - last.idle) / (now.total - last.total);
        last = now;

        meminfo.reload();
        const text = meminfo.text();
        const kb = name => Number(text.match(new RegExp(name + ":\\s+(\\d+)"))?.[1] ?? 0);
        memory = 1 - kb("MemAvailable") / Math.max(1, kb("MemTotal"));
    }

    FileView {
        id: stat
        path: "/proc/stat"
        blockAllReads: true
    }
    FileView {
        id: meminfo
        path: "/proc/meminfo"
        blockAllReads: true
    }
}
