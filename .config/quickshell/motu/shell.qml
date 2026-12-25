//@ pragma ShellId motu
//@ pragma StateDir $BASE/motu
//@ pragma IconTheme breeze-dark
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.I3
import Quickshell.Io
import Quickshell.Services.Polkit
import Quickshell.Wayland
import Quickshell.Widgets

// Motu, named after the small islets on the rim of an atoll.
// Settings are in ~/.config/motu/config.jsonc, see Config.qml.
ShellRoot {
    id: root

    property var levels: [0, 0, 0, 0]

    property string mode: "" // a name from "panels" below, or "" when closed
    property string openScreen: ""
    property string themeBack: "" // where the theme and wallpaper pages return to

    function toggle(newMode, screenName) {
        if (polkit.isActive) return; // only answered or cancelled on its page
        if (mode === newMode) return close();
        openScreen = screenName ?? I3.focusedMonitor?.name ?? Quickshell.screens[0].name;
        themeBack = "";
        mode = newMode;
    }
    function close() {
        if (!polkit.isActive) mode = "";
    }

    // Programs that want admin rights
    PolkitAgent {
        id: polkit
        onIsActiveChanged: {
            if (isActive) {
                root.authorized = false;
                success.stop();
                root.openScreen = I3.focusedMonitor?.name ?? Quickshell.screens[0].name;
                root.mode = "auth";
            } else {
                Qt.callLater(root.finishAuth); // success is only reported after this
            }
        }
        // Not with Connections, which let go of the request before it reports success
        onFlowChanged: flow?.authenticationSucceeded.connect(() => root.authorized = true)
    }
    function finishAuth() {
        if (polkit.isActive || mode !== "auth") return;
        if (authorized) success.restart();
        else mode = "";
    }

    // Shows the open lock for a moment, without holding up the keyboard or mouse
    property bool authorized: false
    readonly property bool confirming: mode === "auth" && authorized
    Timer {
        id: success
        interval: 1100
        onTriggered: if (root.confirming) root.mode = ""
    }

    // quickshell -c motu ipc call motu launcher
    IpcHandler {
        target: "motu"
        function launcher(): void { root.toggle("launcher"); }
        function power(): void { root.toggle("power"); }
        function control(): void { root.toggle("control"); }
        function theme(): void { root.toggle("theme"); }
        function wallpaper(): void { root.toggle("wallpaper"); }
        function close(): void { root.close(); }
        // For the volume and brightness keys
        function osd(kind: string): void { Osd.show(kind); }
        function brightness(percent: int): void {
            Brightness.step(percent);
            Osd.show("brightness");
        }
        // Use lock.sh instead, it waits and has a fallback
        function lock(): void { Lock.lock(); }
        function isLocked(): bool { return Lock.secure; }
    }

    LockScreen {}

    onLevelsChanged: if (levels.some(l => l > 0)) audible.restart()

    // Runs while there is sound, plus 2 s so short gaps don't flicker the bars
    Timer {
        id: audible
        interval: 2000
    }

    SystemClock {
        id: clock
        precision: Config.clock.seconds ? SystemClock.Seconds : SystemClock.Minutes
    }

    Process {
        running: true
        command: ["cava", "-p", Quickshell.shellPath("cava.conf")]
        stdout: SplitParser {
            onRead: line => root.levels = line.split(";").slice(0, 4).map(Number)
        }
    }

    // Catches clicks outside the open island
    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData
            screen: modelData
            visible: root.mode !== "" && !root.confirming
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
                onPressed: root.close()
            }
        }
    }

    ScreenCorners {}

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: window

            required property var modelData
            readonly property string mode: root.openScreen === modelData.name ? root.mode : ""
            readonly property bool popping: Notifs.popup !== null && Notifs.popupScreen === modelData.name
            property bool hovered: false
            property bool expanded: false // clicked, until the mouse leaves
            // What the island shows right now, null is the plain pill
            readonly property bool adjusting: Osd.shown && Osd.screen === modelData.name
            readonly property Panel panel: panels[mode] ?? (adjusting ? Osd.kind === "workspaces" ? workspaces : osd : popping ? popup : expanded ? details : hovered ? peek : null)
            readonly property bool pill: panel === null || panel === peek // its clock is showing
            readonly property var panels: ({
                auth: auth,
                launcher: launcher,
                power: power,
                control: control,
                ethernet: ethernet,
                wifi: wifi,
                bluetooth: bluetooth,
                audio: audio,
                peace: peace,
                caffeinate: caffeinate,
                night: night,
                theme: theme,
                wallpaper: wallpaper,
                tray: peek // the menu hangs below its bubble
            })

            screen: modelData
            anchors.top: true
            exclusiveZone: top + 35 + Config.windowGap // windows start below the island
            color: "transparent"
            // Fixed at the largest size plus the shadow, only the island inside it is animated
            readonly property int maxHeight: 820
            readonly property int shadowRoom: 32
            readonly property int top: Config.notch ? 0 : Config.windowGap // distance of the island from the edge
            readonly property int bubbleTop: Config.notch ? 4 : top
            implicitWidth: Math.max(theme.implicitWidth + 2 * shadowRoom, 1100) // room for the bubbles
            implicitHeight: top + maxHeight + shadowRoom

            // Clicks next to the island go through
            mask: Region {
                item: island
                Region { item: leftBubbles.active ? leftBubbles : null }
                Region { item: rightBubbles.active ? rightBubbles : null }
                Region { item: window.mode === "tray" ? dropdown : null }
            }
            // Overlay is above fullscreen windows and the click catcher
            WlrLayershell.layer: mode || popping || adjusting ? WlrLayer.Overlay : WlrLayer.Top
            WlrLayershell.keyboardFocus: mode && !root.confirming ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            onPanelChanged: if (mode && mode !== "tray") panel.forceActiveFocus()

            // Holds off swayidle's lock (see the Sway config), but not the one before suspend
            IdleInhibitor {
                window: window
                enabled: Settings.caffeinate
            }

            Binding {
                target: Osd
                property: "hovered"
                value: hover.hovered
                when: window.adjusting
            }

            Binding {
                target: Notifs
                property: "popupHeld"
                value: window.hovered
                when: window.popping
            }

            Binding {
                target: Spaces
                property: "peekedOn"
                value: window.modelData.name
                when: window.panel === peek
            }

            RectangularShadow {
                anchors.fill: dropdown
                visible: dropdown.visible
                opacity: dropdown.opacity
                radius: dropdown.radius
                offset.y: 4
                blur: 20
                color: "#66000000"
            }

            // The menu of a tray icon, grows out from behind its bubble and hangs centered below it
            ClippingRectangle {
                id: dropdown

                readonly property bool open: window.mode === "tray"
                property Bubbles side: rightBubbles // where the icon is
                property real center: side.x + side.centerOf(trayMenu.item)
                readonly property real restX: Math.max(window.shadowRoom, Math.min(center - width / 2, window.width - width - window.shadowRoom))
                property real restY: window.bubbleTop + (open ? side.size + side.gap : 0)
                readonly property Lean lean: Lean {
                    active: dropHover.hovered
                    cursor: dropHover.point.scenePosition
                    centerX: dropdown.restX + dropdown.width / 2
                    centerY: dropdown.restY + dropdown.height / 2
                    reachX: dropdown.width / 2
                    reachY: dropdown.height / 2
                    pullX: 7
                }

                x: restX + lean.x
                y: restY + lean.y
                width: open ? trayMenu.implicitWidth : side.size
                height: open ? Math.min(trayMenu.implicitHeight, window.maxHeight - side.size - side.gap) : side.size
                radius: Math.min(height / 2, 26)
                color: Theme.bg
                opacity: open ? 1 : 0
                visible: opacity > 0

                // Slides over when another icon's menu is opened
                Behavior on center {
                    enabled: dropdown.open
                    CriticalSpring { speed: 0.4 }
                }
                Behavior on restY {
                    CriticalSpring { speed: 0.4 }
                }
                Behavior on width {
                    id: dropWidening
                    BouncySpring { speed: 0.35; travel: Math.abs(dropWidening.targetValue - dropdown.width) }
                }
                Behavior on height {
                    id: dropHeightening
                    BouncySpring { speed: 0.35; travel: Math.abs(dropHeightening.targetValue - dropdown.height) }
                }
                Behavior on opacity {
                    CriticalSpring { speed: 0.5 }
                }

                HoverHandler {
                    id: dropHover
                    enabled: dropdown.open
                }

                // Clicks between the entries don't close it
                MouseArea {
                    anchors.fill: parent
                }

                TrayPage {
                    id: trayMenu
                    active: dropdown.open
                    onActiveChanged: if (active) forceActiveFocus()
                    onClosed: root.close()
                }
            }

            // Below the island, the bubbles come out from behind it
            component SideBubbles: Bubbles {
                id: bubbles
                y: window.bubbleTop + island.lean.y
                active: window.panel === peek
                monitor: window.modelData.name
                opened: dropdown.open && dropdown.side === bubbles ? trayMenu.item : null
                onHoveredChanged: hoverSettled.restart()
                onGrabbing: {
                    root.close();
                    window.hovered = false;
                }
                onPowerRequested: root.toggle("power", window.modelData.name)
                onMenuRequested: item => {
                    const other = dropdown.open && (trayMenu.item !== item || dropdown.side !== bubbles);
                    dropdown.side = bubbles;
                    trayMenu.item = item;
                    if (!other) root.toggle("tray", window.modelData.name);
                }
                onActivated: if (dropdown.open) root.close()
                // Its program has quit
                onListChanged: if (opened && !list.includes(opened)) root.close()
            }

            SideBubbles {
                id: leftBubbles
                leftSide: true
                x: island.x - width
                names: Config.bubbles.left
            }
            SideBubbles {
                id: rightBubbles
                x: island.x + island.width
                names: Config.bubbles.right
            }

            RectangularShadow {
                anchors.fill: island
                visible: !Lock.flying
                radius: island.radius
                offset.y: 4
                blur: 20
                color: "#66000000"
            }

            Ear {
                visible: Config.notch && !Lock.flying
                x: island.x - size
            }
            Ear {
                visible: Config.notch && !Lock.flying
                rightSide: true
                x: island.x + island.width - 1
            }

            // Unlike clip: true, this also clips to the rounded corners
            ClippingRectangle {
                id: island

                opacity: Lock.flying ? 0 : 1 // LockView is moving another one here

                readonly property Lean lean: Lean {
                    active: hover.hovered
                    cursor: hover.point.scenePosition
                    centerX: window.width / 2
                    centerY: window.top + island.height / 2
                    reachX: island.width / 2
                    reachY: island.height / 2
                    pullX: 7
                    pullY: Math.min(4, window.top) // stays on the screen, and a notch on its edge
                }

                x: (parent.width - width) / 2 + lean.x
                y: window.top + lean.y
                width: window.panel?.implicitWidth ?? Math.max(132, pillRow.width + 30)
                height: Math.min(window.panel?.implicitHeight ?? 35, window.maxHeight)
                radius: Math.min(height / 2, 26)
                topLeftRadius: Config.notch ? 0 : radius
                topRightRadius: Config.notch ? 0 : radius
                color: Theme.bg

                Behavior on width {
                    id: widening
                    BouncySpring { speed: 0.35; travel: Math.abs(widening.targetValue - island.width) }
                }
                Behavior on height {
                    id: heightening
                    BouncySpring { speed: 0.35; travel: Math.abs(heightening.targetValue - island.height) }
                }

                HoverHandler {
                    id: hover
                    onHoveredChanged: hoverSettled.restart()
                }

                // Ignores the pointer just passing over the pill
                Timer {
                    id: hoverSettled
                    interval: 120
                    onTriggered: {
                        window.hovered = hover.hovered || leftBubbles.hovered || rightBubbles.hovered;
                        if (!window.hovered) window.expanded = false;
                    }
                }

                // Expands the pill. Also catches clicks between the buttons, so they don't close the island
                MouseArea {
                    anchors.fill: parent
                    cursorShape: window.pill ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: {
                        if (window.mode === "tray") root.close();
                        else if (window.pill) window.expanded = true;
                    }
                }

                Row {
                    id: pillRow
                    // Not centerIn: that rounds to whole pixels, so the slide would step
                    x: (parent.width - width) / 2
                    y: Math.round((35 - height) / 2)
                    opacity: window.pill ? 1 : 0
                    visible: opacity > 0

                    Behavior on opacity {
                        CriticalSpring { speed: 0.5 }
                    }

                    AudioBars {
                        id: pillBars
                        anchors.verticalCenter: parent.verticalCenter
                        levels: root.levels
                        playing: audible.running
                    }

                    RollingClock {
                        id: pillClock

                        // Grows into the clock of the details, which does the reverse
                        scale: 1 + (details.clockSize / font.pixelSize - 1) * details.opacity
                        transform: Translate {
                            x: -details.pillClockX * details.opacity
                            y: (details.clockY - details.pillClockY) * details.opacity
                        }

                        anchors.verticalCenter: parent.verticalCenter
                        width: 2 * Math.ceil(implicitWidth / 2) // even, so it rests on whole pixels
                        time: clock.date
                        font.family: Config.fonts.clock
                        font.pixelSize: 14
                        font.weight: Font.Medium
                    }

                    // A workspace of this monitor wants attention, until it was visited
                    Item {
                        id: pillDot
                        anchors.verticalCenter: parent.verticalCenter
                        width: workspaces.urgent ? 14 : 0
                        height: 6
                        opacity: width / 14

                        Behavior on width {
                            CriticalSpring { speed: 0.3 }
                        }

                        Rectangle {
                            anchors.right: parent.right
                            width: 6
                            height: 6
                            radius: 3
                            color: Theme.red
                        }
                    }
                }

                Peek {
                    id: peek
                    active: window.panel === peek
                    monitor: window.modelData.name
                    middle: pillRow.width
                }

                Details {
                    id: details
                    active: window.panel === details
                    levels: root.levels
                    playing: audible.running
                    now: clock.date
                    pillClockX: (pillBars.width - pillDot.width) / 2
                    pillClockY: 17.5
                    pillClockSize: pillClock.font.pixelSize
                    onLauncherRequested: root.toggle("launcher", window.modelData.name)
                    onControlRequested: root.toggle("control", window.modelData.name)
                }

                WorkspacePanel {
                    id: workspaces
                    monitor: window.modelData.name
                    active: window.panel === workspaces
                }

                OsdPanel {
                    id: osd
                    active: window.panel === osd
                }

                NotificationPopup {
                    id: popup
                    active: window.panel === popup
                }

                AuthPage {
                    id: auth
                    active: window.mode === "auth"
                    flow: polkit.flow
                    accepted: root.authorized
                }

                ControlCenter {
                    id: control
                    active: window.mode === "control"
                    onOpened: page => {
                        root.themeBack = "control";
                        root.mode = page;
                    }
                    onDone: root.close()
                }

                ThemePage {
                    id: theme
                    active: window.mode === "theme"
                    onOpened: page => root.mode = page
                    onDone: root.mode = root.themeBack
                }

                WallpaperPage {
                    id: wallpaper
                    active: window.mode === "wallpaper"
                    onOpened: page => root.mode = page
                    onDone: root.mode = root.themeBack
                }

                EthernetPage {
                    id: ethernet
                    active: window.mode === "ethernet"
                    onDone: root.mode = "control"
                }

                WifiPage {
                    id: wifi
                    active: window.mode === "wifi"
                    onDone: root.mode = "control"
                }

                BluetoothPage {
                    id: bluetooth
                    active: window.mode === "bluetooth"
                    onDone: root.mode = "control"
                }

                AudioPage {
                    id: audio
                    active: window.mode === "audio"
                    onDone: root.mode = "control"
                }

                PeacePage {
                    id: peace
                    active: window.mode === "peace"
                    onDone: root.mode = "control"
                }

                CaffeinatePage {
                    id: caffeinate
                    active: window.mode === "caffeinate"
                    onDone: root.mode = "control"
                }

                NightLightPage {
                    id: night
                    active: window.mode === "night"
                    onDone: root.mode = "control"
                }

                PowerMenu {
                    id: power
                    active: window.mode === "power"
                    onDone: root.close()
                }

                Launcher {
                    id: launcher
                    active: window.mode === "launcher"
                    onOpened: page => root.mode = page
                    onDone: root.close()
                }
            }
        }
    }
}
