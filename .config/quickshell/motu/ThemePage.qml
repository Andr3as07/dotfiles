import QtQuick
import Quickshell

// Browsing previews a theme on the island, Enter applies it everywhere
Panel {
    id: page

    readonly property int cardWidth: 138
    readonly property int gap: 8
    property int index: 0
    signal opened(string page)
    readonly property var matches: {
        const query = search.text.trim().toLowerCase();
        return Theme.themes.filter(t => t.name.includes(query));
    }

    function show(i) {
        if (!matches.length) return;
        index = (i + matches.length) % matches.length;
        Theme.preview = matches[index].name;
    }
    function apply() {
        if (!active || !matches[index]) return;
        Theme.apply(matches[index].name);
        done();
    }

    implicitWidth: 580
    implicitHeight: 176

    onActiveChanged: {
        if (active) {
            search.clear();
            index = Math.max(0, matches.findIndex(t => t.name === Settings.theme));
        } else {
            Theme.preview = "";
        }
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
        width: parent.width - x - 80
        height: 52
        verticalAlignment: TextInput.AlignVCenter
        focus: true
        clip: true
        color: Theme.fg
        selectionColor: Theme.accent
        selectedTextColor: Theme.ink
        font.family: Config.fonts.text
        font.pixelSize: 14

        onTextEdited: page.show(0)
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) page.done();
            else if ([Qt.Key_Tab, Qt.Key_Backtab].includes(event.key)) page.opened("wallpaper");
            else if ([Qt.Key_Right, Qt.Key_Down].includes(event.key)) page.show(page.index + 1);
            else if ([Qt.Key_Left, Qt.Key_Up].includes(event.key)) page.show(page.index - 1);
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) page.apply();
            else return;
            event.accepted = true;
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: !search.text
            text: "Search themes..."
            color: Theme.faint
            font: search.font
        }
    }

    Text {
        anchors.right: parent.right
        anchors.rightMargin: 18
        anchors.verticalCenter: search.verticalCenter
        text: page.matches.length ? (page.index + 1) + "/" + page.matches.length : "0"
        color: Theme.muted
        font.family: Config.fonts.text
        font.pixelSize: 11
    }

    Item {
        id: view
        x: 12
        y: 50
        width: parent.width - 24
        height: 90
        clip: true

        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            property real turned: 0
            onWheel: event => {
                turned += event.angleDelta.y || event.angleDelta.x;
                if (Math.abs(turned) < 120) return;
                page.show(page.index - Math.sign(turned));
                turned = 0;
            }
        }

        Row {
            id: strip
            // The selected card is always in the middle
            x: (view.width - page.cardWidth) / 2 - page.index * (page.cardWidth + page.gap)
            y: 8
            spacing: page.gap

            Behavior on x {
                id: sliding
                BouncySpring { speed: 0.4; travel: Math.abs(sliding.targetValue - strip.x) }
            }

            Repeater {
                model: ScriptModel { values: page.matches }

                Rectangle {
                    id: card

                    required property var modelData
                    required property int index
                    readonly property bool selected: index === page.index

                    y: selected ? -6 : 0
                    width: page.cardWidth
                    height: 76
                    radius: 12
                    color: modelData.background
                    border.width: selected ? 2 : 1
                    border.color: selected ? modelData.accent : Theme.mix(Qt.color(modelData.background), Qt.color(modelData.foreground), 0.1)
                    opacity: selected ? 1 : Math.abs(index - page.index) === 1 ? 0.75 : 0.5

                    Behavior on y {
                        BouncySpring { speed: 0.4; overshoot: 0.15 } // only 6 pixels to go
                    }
                    Behavior on opacity {
                        CriticalSpring { speed: 0.4 }
                    }

                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 24
                        spacing: 4

                        Repeater {
                            model: card.modelData.colors.slice(1, 7)

                            Rectangle {
                                required property string modelData
                                width: 12
                                height: 12
                                radius: 6
                                color: modelData
                            }
                        }
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 49
                        text: card.modelData.name
                        color: card.modelData.foreground
                        font.family: Config.fonts.text
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                    }

                    // Marks the theme in use
                    Rectangle {
                        anchors.right: parent.right
                        anchors.rightMargin: 9
                        y: 9
                        visible: card.modelData.name === Settings.theme
                        width: 6
                        height: 6
                        radius: 3
                        color: card.modelData.foreground
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: page.active
                        cursorShape: Qt.PointingHandCursor
                        onClicked: card.selected ? page.apply() : page.show(card.index)
                    }
                }
            }
        }

        Text {
            anchors.centerIn: parent
            visible: page.matches.length === 0
            text: "No results"
            color: Theme.faint
            font.family: Config.fonts.text
            font.pixelSize: 13
        }
    }

    LookTabs {
        id: tabs
        x: 12
        y: page.implicitHeight - 34
        current: "theme"
        onOpened: name => { if (page.active) page.opened(name); }
    }

    Text {
        anchors.right: parent.right
        anchors.rightMargin: 18
        anchors.verticalCenter: tabs.verticalCenter
        text: "Enter to apply"
        color: Theme.muted
        font.family: Config.fonts.text
        font.pixelSize: 11
    }
}
