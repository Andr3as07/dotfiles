import QtQuick
import Quickshell

// Loaded only once while several of these are around
Image {
    source: Settings.wallpaper ? "file://" + Wallpapers.folder + Settings.wallpaper : ""
    sourceSize: Qt.size(Screen.width, Screen.height)
    fillMode: Image.PreserveAspectCrop
    asynchronous: true
}
