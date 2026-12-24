import QtQuick
import Quickshell
import Quickshell.Widgets

Panel {
    id: launcher

    readonly property int rowHeight: 40

    signal opened(string page)

    // Motu's own pages, listed like apps
    readonly property var pages: [
        {
            page: "theme", name: "Theme", comment: "Change the colors of Motu, terminals and Sway",
            genericName: "", keywords: ["appearance"], icon: "preferences-desktop-theme"
        },
        {
            page: "wallpaper", name: "Wallpaper", comment: "Pick a desktop background",
            genericName: "", keywords: ["appearance"], icon: "preferences-desktop-wallpaper"
        }
    ]
    readonly property var apps: [...DesktopEntries.applications.values, ...pages].sort((a, b) => a.name.localeCompare(b.name))
    readonly property var matches: {
        const query = search.text.trim().toLowerCase();
        if (!query) return apps;
        return apps.map(app => ({ app, rank: rank(app, query) }))
            .filter(m => m.rank < 4)
            .sort((a, b) => a.rank - b.rank)
            .map(m => m.app);
    }

    // Lower is better, 4 is no match
    function rank(app, query) {
        const name = app.name.toLowerCase();
        if (name.startsWith(query)) return 0;
        if (name.includes(" " + query)) return 1;
        if (name.includes(query)) return 2;
        return [app.genericName, app.comment, ...app.keywords].join(" ").toLowerCase().includes(query) ? 3 : 4;
    }

    function launch(app) {
        if (!active || !app) return;
        if (app.page) return opened(app.page);
        Quickshell.execDetached({
            command: app.runInTerminal ? [...Config.terminal.split(" ").filter(word => word), ...app.command] : app.command,
            workingDirectory: app.workingDirectory
        });
        done();
    }

    // Shrinks to the matches, keeping one row for "No results"
    readonly property int maxRows: 7
    implicitHeight: list.y + Math.max(1, Math.min(maxRows, matches.length)) * rowHeight + 10

    onActiveChanged: {
        if (!active) return;
        search.clear();
        list.reset();
    }

    Text {
        x: 18
        anchors.verticalCenter: search.verticalCenter
        text: "\u{F0349}"
        color: Theme.soft
        font.family: Config.fonts.icons
        font.pixelSize: 17
    }

    TextInput {
        id: search
        x: 46
        width: parent.width - x - 18
        height: 52
        verticalAlignment: TextInput.AlignVCenter
        focus: true
        clip: true
        color: Theme.fg
        selectionColor: Theme.accent
        selectedTextColor: Theme.ink
        font.family: Config.fonts.text
        font.pixelSize: 14

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) launcher.done();
            else if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab) list.move(1);
            else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab) list.move(-1);
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) launcher.launch(launcher.matches[list.currentIndex]);
            else return;
            event.accepted = true;
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: !search.text
            text: "Search..."
            color: Theme.faint
            font: search.font
        }
    }

    Rectangle {
        x: 12
        y: 52
        width: parent.width - 24
        height: 1
        color: Theme.surface
    }

    ListView {
        id: list

        property point lastMouse
        property real scrollTarget: 0 // where contentY is heading
        readonly property int wheelRows: 3 // per wheel notch

        function reset() {
            currentIndex = 0;
            smooth.enabled = false;
            scrollTo(0);
            smooth.enabled = true;
        }
        function move(step) {
            if (!count) return;
            currentIndex = (currentIndex + step + count) % count;
            const top = currentIndex * launcher.rowHeight;
            scrollTo(Math.max(top + launcher.rowHeight - height, Math.min(top, scrollTarget)));
        }
        function scrollTo(y) {
            scrollTarget = Math.max(0, Math.min(count * launcher.rowHeight - height, y));
            contentY = scrollTarget;
        }

        x: 12
        y: 61
        width: parent.width - 24
        height: launcher.maxRows * launcher.rowHeight
        clip: true
        interactive: false // its own wheel scrolling is slow and throttled
        model: launcher.matches
        onModelChanged: reset()

        Behavior on contentY {
            id: smooth
            CriticalSpring { speed: 0.5 }
        }

        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            // Touchpads report pixels, wheels 120 units per notch
            onWheel: event => list.scrollTo(list.scrollTarget
                - (event.pixelDelta.y || event.angleDelta.y / 120 * list.wheelRows * launcher.rowHeight))
        }

        highlightFollowsCurrentItem: false
        highlight: Rectangle {
            id: marker
            width: list.width
            height: launcher.rowHeight
            y: Math.max(0, list.currentIndex) * launcher.rowHeight
            visible: list.count > 0
            radius: 9
            color: Theme.selection

            Behavior on y {
                id: moving
                BouncySpring { speed: 0.5; travel: Math.abs(moving.targetValue - marker.y) }
            }

            Rectangle {
                x: 1
                anchors.verticalCenter: parent.verticalCenter
                width: 2
                height: 20
                radius: 1
                color: Theme.accent
            }
        }

        delegate: Item {
            id: row

            required property var modelData
            required property int index
            readonly property string subtitle: modelData.comment || modelData.genericName

            width: list.width
            height: launcher.rowHeight

            Rectangle {
                id: iconBox
                x: 10
                anchors.verticalCenter: parent.verticalCenter
                width: 30
                height: 30
                radius: 8
                color: Theme.row

                IconImage {
                    id: icon
                    anchors.centerIn: parent
                    implicitSize: 20
                    source: Quickshell.iconPath(row.modelData.icon, true) // empty if missing
                }

                Text {
                    anchors.centerIn: parent
                    visible: icon.source == ""
                    text: "\u{F08C6}"
                    color: Theme.muted
                    font.family: Config.fonts.icons
                    font.pixelSize: 18
                }
            }

            Column {
                anchors.left: iconBox.right
                anchors.leftMargin: 11
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter

                Text {
                    width: parent.width
                    text: row.modelData.name
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: Theme.fg
                    font.family: Config.fonts.text
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                }

                Text {
                    width: parent.width
                    visible: text
                    text: row.subtitle
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: Theme.muted
                    font.family: Config.fonts.text
                    font.pixelSize: 11
                }
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                // Only follow real mouse movement, not rows scrolling or leaning under the pointer
                onPositionChanged: mouse => {
                    const pos = mapToItem(null, mouse.x, mouse.y);
                    if (Math.abs(pos.x - list.lastMouse.x) + Math.abs(pos.y - list.lastMouse.y) < 0.5) return;
                    list.lastMouse = pos;
                    list.currentIndex = row.index;
                }
                onClicked: launcher.launch(row.modelData)
            }
        }
    }

    Text {
        anchors.horizontalCenter: list.horizontalCenter
        y: list.y + (launcher.rowHeight - height) / 2
        visible: list.count === 0
        text: "No results"
        color: Theme.faint
        font.family: Config.fonts.text
        font.pixelSize: 13
    }
}
