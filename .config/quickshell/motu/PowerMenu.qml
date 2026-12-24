import QtQuick
import Quickshell

Panel {
    id: menu

    property int current: 0
    property point lastMouse
    readonly property int holdTime: 1000 // ms to hold the destructive buttons

    implicitHeight: 96

    onActiveChanged: if (active) current = 0

    Keys.onPressed: event => {
        event.accepted = true;
        if (event.key === Qt.Key_Escape) {
            menu.done();
        } else if (event.key === Qt.Key_Left || event.key === Qt.Key_Backtab) {
            current = (current + buttons.count - 1) % buttons.count;
        } else if (event.key === Qt.Key_Right || event.key === Qt.Key_Tab) {
            current = (current + 1) % buttons.count;
        } else if ([Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(event.key) && !event.isAutoRepeat) {
            buttons.itemAt(current).press();
        }
    }
    Keys.onReleased: event => {
        if (!event.isAutoRepeat) buttons.itemAt(current).release();
    }

    Row {
        anchors.centerIn: parent
        spacing: 8

        Repeater {
            id: buttons

            model: [
                { icon: "\u{F0341}", label: "Lock", command: ["sh", Quickshell.shellPath("lock.sh")], hold: false },
                { icon: "\u{F186}", label: "Suspend", command: ["sh", "-c", 'sh "$0" && systemctl suspend', Quickshell.shellPath("lock.sh")], hold: false },
                { icon: "\u{F0343}", label: "Log Out", command: ["swaymsg", "exit"], hold: true },
                { icon: "\u{F0450}", label: "Reboot", command: ["systemctl", "reboot"], hold: true },
                { icon: "\u{F0425}", label: "Power Off", command: ["systemctl", "poweroff"], hold: true }
            ]

            Rectangle {
                id: button

                required property var modelData
                required property int index
                readonly property bool selected: index === menu.current
                readonly property color ink: selected ? Theme.ink : Theme.fg
                property real progress: 0

                function press() {
                    if (!menu.active) return;
                    if (!modelData.hold) return run();
                    drain.stop();
                    fill.start();
                }
                function release() {
                    if (!fill.running) return;
                    fill.stop();
                    drain.start();
                }
                function run() {
                    Quickshell.execDetached(modelData.command);
                    menu.done();
                }

                width: 80
                height: 72
                radius: 19
                color: selected ? Theme.accent : Theme.surface

                Behavior on color {
                    ColorAnimation { duration: 120 }
                }

                onSelectedChanged: if (!selected) release()

                Connections {
                    target: menu
                    function onActiveChanged() {
                        if (menu.active) button.progress = 0;
                        else button.release();
                    }
                }

                NumberAnimation {
                    id: fill
                    target: button
                    property: "progress"
                    to: 1
                    duration: menu.holdTime
                    onFinished: button.run() // not emitted when stopped early
                }

                CriticalSpring {
                    id: drain
                    speed: 0.3
                    target: button
                    property: "progress"
                    to: 0
                }

                // Clips a full-size copy, so the fill keeps the rounded corners
                Item {
                    width: parent.width * button.progress
                    height: parent.height
                    clip: true

                    Rectangle {
                        width: button.width
                        height: button.height
                        radius: button.radius
                        color: Theme.red
                    }
                }

                Column {
                    anchors.centerIn: parent
                    spacing: 4

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: button.modelData.icon
                        color: button.ink
                        font.family: Config.fonts.icons
                        font.pixelSize: 20
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: button.modelData.label
                        color: button.ink
                        font.family: Config.fonts.text
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    onPositionChanged: mouse => {
                        if (!contains(Qt.point(mouse.x, mouse.y))) return button.release(); // dragged off while holding
                        // Not when the button only moved under a resting mouse
                        const pos = mapToItem(null, mouse.x, mouse.y);
                        if (Math.abs(pos.x - menu.lastMouse.x) + Math.abs(pos.y - menu.lastMouse.y) < 0.5) return;
                        menu.lastMouse = pos;
                        menu.current = button.index;
                    }
                    onPressed: {
                        menu.current = button.index;
                        button.press();
                    }
                    onReleased: button.release()
                    onExited: button.release()
                    onCanceled: button.release()
                }
            }
        }
    }
}
