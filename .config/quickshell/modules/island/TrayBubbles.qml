import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets

// The system tray as round bubbles that slide out from behind the island.
// Starts at the island's right edge, so the mouse can cross the gaps without leaving.
Item {
    id: tray

    property bool active: false
    readonly property int size: 35 // as high as the pill
    readonly property int gap: 7
    readonly property var list: SystemTray.items.values.filter(item => item.status !== Status.Passive)
    readonly property alias hovered: hover.hovered
    property var opened: null // the one whose menu is open
    signal menuRequested(var item)
    signal activated

    function centerOf(item) {
        return gap + Math.max(0, list.indexOf(item)) * (size + gap) + size / 2;
    }

    width: active ? list.length * (size + gap) : 0
    height: size

    HoverHandler {
        id: hover
        enabled: tray.active
    }

    Repeater {
        model: ScriptModel { values: tray.list }

        Item {
            id: bubble

            required property var modelData
            required property int index
            readonly property int hidden: -tray.size - 20 // behind the island, with its shadow
            // The first ones are quicker, so they come out one after the other
            readonly property real speed: Math.max(0.2, 0.36 - index * 0.04)

            x: tray.active ? tray.gap + index * (tray.size + tray.gap) : hidden
            width: tray.size
            height: tray.size
            visible: x > hidden + 1
            scale: area.pressed ? 0.92 : area.containsMouse ? 1.08 : 1

            Behavior on x {
                id: sliding
                BouncySpring { speed: bubble.speed; travel: Math.abs(sliding.targetValue - bubble.x) }
            }
            Behavior on scale {
                BouncySpring { speed: 0.5; overshoot: 0.2 }
            }

            RectangularShadow {
                anchors.fill: parent
                // Only as far as it is out, or they add up below the island
                opacity: Math.max(0, Math.min(1, 1 + bubble.x / tray.size))
                radius: width / 2
                offset.y: 4
                blur: 20
                color: "#66000000"
            }

            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: area.containsMouse || tray.opened === bubble.modelData ? Theme.surface : Theme.bg

                Behavior on color {
                    ColorAnimation { duration: 120 }
                }
            }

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

            MouseArea {
                id: area
                anchors.fill: parent
                enabled: tray.active
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                cursorShape: Qt.PointingHandCursor
                onClicked: event => {
                    const item = bubble.modelData;
                    if (event.button === Qt.MiddleButton) {
                        item.secondaryActivate();
                    } else if (item.hasMenu && (event.button === Qt.RightButton || item.onlyMenu)) {
                        tray.menuRequested(item);
                    } else if (event.button === Qt.LeftButton) {
                        item.activate();
                        tray.activated();
                    }
                }
                onWheel: event => bubble.modelData.scroll(event.angleDelta.y, false)
            }
        }
    }
}
