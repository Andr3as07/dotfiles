import QtQuick
import Quickshell.Widgets

// A click applies a wallpaper and stays open, Enter applies and closes
Panel {
    id: page

    signal opened(string page)

    implicitWidth: 580
    implicitHeight: 452

    onActiveChanged: if (active) {
        Wallpapers.refresh();
        grid.select(Wallpapers.start);
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape) page.done();
        else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) page.opened("theme");
        else if (event.key === Qt.Key_Right) grid.select(grid.currentIndex + 1);
        else if (event.key === Qt.Key_Left) grid.select(grid.currentIndex - 1);
        else if (event.key === Qt.Key_Down) grid.select(grid.currentIndex + 3);
        else if (event.key === Qt.Key_Up) grid.select(grid.currentIndex - 3);
        else if (event.key === Qt.Key_PageDown) grid.select(grid.currentIndex + 9);
        else if (event.key === Qt.Key_PageUp) grid.select(grid.currentIndex - 9);
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            const file = Wallpapers.list[grid.currentIndex];
            if (!page.active || !file) return;
            Wallpapers.apply(file);
            page.done();
        } else return;
        event.accepted = true;
    }

    Text {
        x: 18
        y: 12
        text: "Wallpaper"
        color: Theme.fg
        font.family: Config.fonts.text
        font.pixelSize: 17
        font.weight: Font.Medium
    }

    Text {
        anchors.right: parent.right
        anchors.rightMargin: 18
        y: 16
        text: Settings.theme
        color: Theme.muted
        font.family: Config.fonts.text
        font.pixelSize: 12
    }

    GridView {
        id: grid

        property real scrollTarget: 0

        // Stops at the ends, and scrolls the row into view
        function select(index) {
            currentIndex = Math.max(0, Math.min(count - 1, index));
            const top = Math.floor(currentIndex / 3) * cellHeight;
            scrollTo(Math.max(top + cellHeight - height, Math.min(top, scrollTarget)));
        }
        function scrollTo(y) {
            scrollTarget = Math.max(0, Math.min(Math.ceil(count / 3) * cellHeight - height, y));
            contentY = scrollTarget;
        }

        x: 12
        y: 46
        width: 3 * cellWidth
        height: 364
        cellWidth: 188
        cellHeight: 116
        cacheBuffer: 2 * cellHeight
        clip: true
        interactive: false // same wheel handling as the launcher
        model: Wallpapers.list
        onModelChanged: Qt.callLater(() => select(Wallpapers.start))

        Behavior on contentY {
            CriticalSpring { speed: 0.5 }
        }

        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: event => grid.scrollTo(grid.scrollTarget - (event.pixelDelta.y || event.angleDelta.y / 120 * grid.cellHeight))
        }

        delegate: Item {
            id: cell

            required property string modelData
            required property int index
            readonly property bool selected: index === grid.currentIndex

            width: grid.cellWidth
            height: grid.cellHeight

            ClippingRectangle {
                width: 180
                height: 108
                radius: 12
                color: Theme.row
                border.width: cell.selected ? 2 : 0
                border.color: Theme.accent

                Image {
                    anchors.fill: parent
                    source: page.visible ? "file://" + (Wallpapers.folder + cell.modelData).split("/").map(encodeURIComponent).join("/") : ""
                    sourceSize: Qt.size(360, 216)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    opacity: status === Image.Ready ? 1 : 0

                    Behavior on opacity {
                        NumberAnimation { duration: 150 }
                    }
                }

                // Marks the wallpaper in use
                Rectangle {
                    anchors.right: parent.right
                    anchors.rightMargin: 9
                    y: 9
                    visible: cell.modelData === Wallpapers.current
                    width: 18
                    height: 18
                    radius: 9
                    color: Theme.accent

                    Text {
                        anchors.centerIn: parent
                        text: "\u{F012C}"
                        color: Theme.ink
                        font.family: Config.fonts.icons
                        font.pixelSize: 12
                    }
                }
            }

            MouseArea {
                width: 180
                height: 108
                enabled: page.active
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    grid.currentIndex = cell.index;
                    Wallpapers.apply(cell.modelData);
                }
            }
        }
    }

    Text {
        anchors.centerIn: grid
        visible: Wallpapers.list.length === 0
        text: "No pictures in ~/Pictures/Wallpapers"
        color: Theme.faint
        font.family: Config.fonts.text
        font.pixelSize: 13
    }

    LookTabs {
        id: tabs
        x: 12
        y: page.implicitHeight - 34
        current: "wallpaper"
        onOpened: name => { if (page.active) page.opened(name); }
    }

    Text {
        anchors.left: tabs.right
        anchors.leftMargin: 20
        anchors.right: parent.right
        anchors.rightMargin: 18
        anchors.verticalCenter: tabs.verticalCenter
        horizontalAlignment: Text.AlignRight
        text: Wallpapers.list[grid.currentIndex] ?? ""
        textFormat: Text.PlainText
        elide: Text.ElideMiddle
        color: Theme.muted
        font.family: Config.fonts.text
        font.pixelSize: 11
    }
}
