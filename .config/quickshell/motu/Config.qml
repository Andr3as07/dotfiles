pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// The user's settings from ~/.config/motu/config.jsonc, applied as soon as the file is saved.
// Anything missing there keeps its default from here. What Motu itself changes is in Settings.
Singleton {
    id: root

    readonly property var defaults: ({
        notch: {
            enabled: false,
            black: false,
            windowGap: 8,
            bubbles: { left: ["load", "screenshot", "color", "power"], right: ["tray"] }
        },
        launcher: { terminal: "alacritty -e" },
        screenCorners: 0,
        clock: { twelveHour: false, seconds: true },
        motion: { bounce: 1, pull: 1 },
        popups: { notification: 5, indicator: 1.5 },
        lockScreen: { font: "Inter", rounding: 1, glassBlur: 1, wallpaperBlur: 0 },
        fonts: { text: "Inter", clock: "GeistMono Nerd Font", icons: "GeistMono Nerd Font" },
        folders: { screenshots: "~/Pictures/Screenshots", wallpapers: "~/Pictures/Wallpapers" },
        nightLight: { latitude: 52.5, longitude: 13.4 }
    })
    property var values: defaults

    readonly property bool notch: values.notch.enabled
    readonly property bool black: values.notch.black
    readonly property int windowGap: values.notch.windowGap
    readonly property var bubbles: values.notch.bubbles
    readonly property string terminal: values.launcher.terminal
    readonly property int screenCorners: values.screenCorners
    readonly property var clock: values.clock
    readonly property var motion: values.motion
    readonly property var popups: values.popups
    readonly property var lockScreen: values.lockScreen
    readonly property var fonts: values.fonts
    readonly property var folders: values.folders
    readonly property var nightLight: values.nightLight

    // JSON with // and /* */ comments and trailing commas. Strings are matched first, so
    // nothing inside them is touched.
    function parse(text) {
        const keepStrings = (match, string) => string ?? "";
        return JSON.parse(text
            .replace(/("(?:\\.|[^"\\])*")|\/\/[^\n]*|\/\*[\s\S]*?\*\//g, keepStrings)
            .replace(/("(?:\\.|[^"\\])*")|,(?=\s*[}\]])/g, keepStrings));
    }

    // The defaults with what the user set, collecting what doesn't fit in "problems"
    function merge(base, user, path, problems) {
        const kind = value => Array.isArray(value) ? "list" : value === null ? "null" : typeof value;
        const result = Object.assign({}, base);
        for (const key in user) {
            const name = path + key;
            if (!(key in base)) problems.push(name + " is unknown");
            else if (kind(user[key]) !== kind(base[key])) problems.push(name + " should be " + ({ boolean: "true or false", object: "a { } block" }[kind(base[key])] ?? "a " + kind(base[key])));
            else if (kind(base[key]) === "object") result[key] = merge(base[key], user[key], name + ".", problems);
            else if (kind(base[key]) === "number" && user[key] < 0 && !name.startsWith("nightLight.")) problems.push(name + " can't be negative");
            else result[key] = user[key];
        }
        return result;
    }

    // A time of day like "15:04" or "3:04 PM"
    function time(date) {
        return !clock.twelveHour ? Qt.formatDateTime(date, "HH:mm")
            : (date.getHours() % 12 || 12) + Qt.formatDateTime(date, ":mm") + (date.getHours() < 12 ? " AM" : " PM");
    }

    function expand(folder) {
        return folder.replace(/^~(?=\/|$)/, Quickshell.env("HOME")).replace(/\/+$/, "");
    }

    function load(text) {
        const problems = [];
        try {
            const user = parse(text.trim() || "{}");
            if (typeof user !== "object" || user === null || Array.isArray(user)) throw new Error("it should be one { } block");
            const merged = merge(defaults, user, "", problems);
            const all = bubbles => [...bubbles.left, ...bubbles.right];
            const known = all(defaults.notch.bubbles);
            for (const name of all(merged.notch.bubbles))
                if (!known.includes(name)) problems.push("There is no bubble " + JSON.stringify(name));
            for (const key of ["rounding", "glassBlur", "wallpaperBlur"])
                if (merged.lockScreen[key] > 1) {
                    problems.push("lockScreen." + key + " goes from 0 to 1");
                    merged.lockScreen[key] = 1;
                }
            // Qt would silently use another one
            for (const name of new Set([merged.lockScreen.font, ...Object.values(merged.fonts)]))
                if (!Qt.fontFamilies().includes(name)) problems.push("The font " + JSON.stringify(name) + " isn't installed");
            values = merged;
        } catch (error) {
            problems.push("Not applied: " + error.message); // the last good values stay
        }
        if (!problems.length) return;
        console.warn("config.jsonc:", problems.join(", "));
        Quickshell.execDetached(["notify-send", "-a", "Motu", "Problem in config.jsonc", problems.join("\n")]);
    }

    FileView {
        id: file
        path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/motu/config.jsonc"
        blockLoading: true
        watchChanges: true
        printErrors: false // the file is optional
        onFileChanged: reload()
        onLoaded: root.load(text())
        onLoadFailed: root.values = root.defaults
    }
}
