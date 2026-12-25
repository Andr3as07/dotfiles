pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// The colors of the island, all derived from the current entry of themes.json
Singleton {
    id: root

    readonly property var themes: JSON.parse(file.text())
    property string preview: "" // shown on the island only, while browsing
    readonly property var current: find(preview) ?? find(Settings.theme) ?? find("ariadne")

    readonly property var shown: Config.black ? onBlack(current) : current

    property color bg: shown.background
    property color fg: shown.foreground
    property color accent: shown.accent
    property color red: shown.colors[1] // warnings
    readonly property color redWash: mix(bg, red, 0.17) // behind urgent things
    readonly property color redText: mix(red, fg, 0.35) // some reds are too dark to read
    property color green: shown.colors[2] // success
    readonly property color greenInk: pickInk(green, bg, fg)
    property color ink: inkOf(shown) // text on the accent color
    // For levels, so sliders and bars stand apart from what is switched on or selected
    property color second: secondOf(shown)
    readonly property color secondInk: pickInk(second, bg, fg)

    // Surfaces and text, from the background towards the foreground
    readonly property color row: mix(bg, fg, 0.06)
    readonly property color raised: mix(bg, fg, 0.085)
    readonly property color surface: mix(bg, fg, 0.115)
    readonly property color selection: mix(bg, fg, 0.135)
    readonly property color hover: mix(bg, fg, 0.16)
    readonly property color dimmed: mix(bg, fg, 0.3)
    readonly property color faint: mix(bg, fg, 0.43)
    readonly property color muted: mix(bg, fg, 0.58)
    readonly property color soft: mix(bg, fg, 0.78)

    readonly property color accentHover: mix(accent, fg, 0.15)
    readonly property color accentDeep: mix(accent, bg, 0.22)
    readonly property color accentDeepHover: mix(accent, bg, 0.35)
    readonly property color accentWash: mix(surface, accent, 0.13)
    readonly property color accentWashHover: mix(surface, accent, 0.25)

    Behavior on bg { ColorAnimation { duration: 200 } }
    Behavior on fg { ColorAnimation { duration: 200 } }
    Behavior on accent { ColorAnimation { duration: 200 } }
    Behavior on second { ColorAnimation { duration: 200 } }
    Behavior on red { ColorAnimation { duration: 200 } }
    Behavior on green { ColorAnimation { duration: 200 } }
    Behavior on ink { ColorAnimation { duration: 200 } }

    function find(name) {
        return themes.find(t => t.name === name) ?? null;
    }
    function mix(a, b, amount) {
        return Qt.rgba(a.r + (b.r - a.r) * amount, a.g + (b.g - a.g) * amount, a.b + (b.b - a.b) * amount, 1);
    }
    // Light themes swap their text for the light background color and get brighter accents
    function onBlack(theme) {
        if (luminance(theme.foreground) > 0.5) return Object.assign({}, theme, { background: "#000000" });
        const brighten = color => mix(Qt.color(color), Qt.color(theme.background), 0.45);
        return Object.assign({}, theme, {
            background: "#000000",
            foreground: theme.background,
            accent: brighten(theme.accent),
            colors: theme.colors.map(brighten)
        });
    }
    function luminance(color) {
        const c = Qt.color(color);
        return 0.299 * c.r + 0.587 * c.g + 0.114 * c.b;
    }
    // Background or foreground, whichever stands out more
    function pickInk(on, background, foreground) {
        const light = luminance(on);
        return Math.abs(luminance(background) - light) > Math.abs(luminance(foreground) - light) ? background : foreground;
    }
    function inkOf(theme) {
        return pickInk(theme.accent, theme.background, theme.foreground);
    }
    // The theme's magenta, or its cyan where the accent is almost the same
    function secondOf(theme) {
        const a = Qt.color(theme.accent), b = Qt.color(theme.colors[5]);
        return Math.hypot(a.r - b.r, a.g - b.g, a.b - b.b) > 0.25 ? theme.colors[5] : theme.colors[6];
    }

    // Everywhere: the island, Sway's borders and bar, and through pywal the terminals
    function apply(name) {
        const theme = find(name);
        if (!theme) return;
        // Also when it wasn't picked for the old theme but came from the one before
        if (Settings.wallpaper) Wallpapers.remember(Settings.wallpaper);
        Settings.theme = name;
        preview = "";

        const surface = mix(Qt.color(theme.background), Qt.color(theme.foreground), 0.115);
        swayFile.setText([
            "# Written by Motu's theme switcher: " + name,
            "set $bg " + theme.background,
            "set $fg " + theme.foreground,
            "set $accent " + theme.accent,
            "set $ink " + inkOf(theme),
            "set $surface " + surface,
            "set $urgent " + theme.colors[1],
            ""
        ].join("\n"));

        const colors = {};
        theme.colors.forEach((color, i) => colors["color" + i] = color);
        walFile.setText(JSON.stringify({
            special: { background: theme.background, foreground: theme.foreground, cursor: theme.accent },
            colors
        }, null, 2));

        // Back to the wallpaper last used with this theme, the reload shows it
        const wallpaper = Settings.themeWallpapers[name] ?? "";
        if (wallpaper) Settings.wallpaper = wallpaper;

        // wal: -n leaves the wallpaper alone. pip puts it in ~/.local/bin, which Sway's PATH lacks.
        Quickshell.execDetached(["sh", "-c", `
            PATH="$PATH:$HOME/.local/bin"
            [ -f "$2" ] && ln -sfn "$2" "$3"
            command -v wal >/dev/null && wal -q -n -f "$1"
            swaymsg reload`,
            "sh", walFile.path, wallpaper ? Wallpapers.folder + wallpaper : "", Wallpapers.link]);
    }

    FileView {
        id: file
        path: Quickshell.shellPath("themes.json")
        blockLoading: true
    }
    FileView {
        id: swayFile
        path: Quickshell.statePath("sway-theme")
        blockWrites: true
        printErrors: false // doesn't exist before the first change
    }
    FileView {
        id: walFile
        path: Quickshell.statePath("wal-theme.json")
        blockWrites: true
        printErrors: false
    }
}
