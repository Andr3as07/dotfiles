import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets

// The system tray, to the right of the hovered pill.
// Starts at the island's right edge, so the mouse can cross the gaps without leaving.
Item {
    id: tray

    property bool active: false
    readonly property int size: 35 // as high as the pill
    readonly property int gap: 7
    readonly property var list: Config.bubbles.tray ? SystemTray.items.values.filter(item => item.status !== Status.Passive) : []
    readonly property alias hovered: hover.hovered
    property var opened: null // the one whose menu is open
    signal menuRequested(var item)
    signal activated

    function centerOf(item) {
        return gap + Math.max(0, list.indexOf(item)) * (size + gap) + size / 2;
    }

    width: list.length * (size + gap)
    height: size

    HoverHandler {
        id: hover
        enabled: tray.active
    }

    Repeater {
        model: ScriptModel { values: tray.list }

        Bubble {
            id: bubble

            required property var modelData
            required index

            active: tray.active
            highlighted: tray.opened === modelData
            label: modelData?.tooltipTitle || modelData?.title || ""
            labelled: tray.opened === null // the menu hangs there
            onClicked: event => {
                if (event.button === Qt.MiddleButton) {
                    modelData.secondaryActivate();
                } else if (modelData.hasMenu && (event.button === Qt.RightButton || modelData.onlyMenu)) {
                    tray.menuRequested(modelData);
                } else if (event.button === Qt.LeftButton) {
                    modelData.activate();
                    tray.activated();
                }
            }
            onScrolled: delta => modelData.scroll(delta, false)

            IconImage {
                anchors.centerIn: parent
                implicitSize: 18
                source: bubble.modelData?.icon ?? ""
            }

            Rectangle {
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 2
                visible: bubble.modelData?.status === Status.NeedsAttention
                width: 8
                height: 8
                radius: 4
                color: Theme.red
            }
        }
    }
}
