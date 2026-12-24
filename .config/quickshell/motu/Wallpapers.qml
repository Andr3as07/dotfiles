pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Pictures below the wallpaper folder. A folder named after a theme belongs to that theme.
Singleton {
    id: root

    readonly property string folder: Config.expand(Config.folders.wallpapers) + "/"
    onFolderChanged: refresh()
    // Sway shows this link, so its config never has to change
    readonly property string link: Quickshell.statePath("wallpaper")
    property var files: [] // relative to the folder

    // The theme's own ones first, then the rest without other themes' folders
    readonly property var own: files.filter(f => owner(f) === Settings.theme)
    readonly property var list: [...own, ...files.filter(f => owner(f) === "")]
    readonly property string current: Settings.wallpaper
    // The current one, unless that would hide the theme's own ones further up
    readonly property int start: own.length && !own.includes(current) ? 0 : Math.max(0, list.indexOf(current))

    function owner(file) {
        const top = file.includes("/") ? file.split("/")[0].toLowerCase() : "";
        return Theme.find(top) ? top : "";
    }

    function refresh() {
        find.running = true;
    }
    function apply(file) {
        remember(file);
        Quickshell.execDetached(["sh", "-c", 'ln -sfn "$1" "$2" && swaymsg "output * bg $2 fill"', "sh", folder + file, link]);
    }
    function remember(file) {
        Settings.wallpaper = file;
        // A new object, a change inside the old one wouldn't be saved
        Settings.themeWallpapers = Object.assign({}, Settings.themeWallpapers, { [Settings.theme]: file });
    }

    Process {
        id: find
        running: true
        command: ["find", root.folder, "-type", "f", "(", "-iname", "*.png", "-o", "-iname", "*.jpg", "-o", "-iname", "*.jpeg",
            "-o", "-iname", "*.webp", ")", "-printf", "%P\\n"]
        stdout: StdioCollector {
            onStreamFinished: root.files = text.split("\n").filter(f => f).sort((a, b) => a.localeCompare(b))
        }
    }
}
