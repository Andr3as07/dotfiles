import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Services.SystemTray
import Quickshell.Widgets

// The bubbles on one side of the hovered pill, as listed in the config. "tray" stands for
// one bubble per tray icon. Touches the island, so the mouse can cross the gaps without leaving.
Item {
    id: side

    property bool active: false
    property bool leftSide: false
    property var names: []
    property string monitor
    property var opened: null // the tray icon whose menu is open
    property bool canGrab: false // grim, slurp and wl-copy are installed
    readonly property int size: 35 // as high as the pill
    readonly property int gap: 7
    readonly property var kinds: ({
        load: { label: "", icon: "" }, // rings and numbers instead
        screenshot: { label: "Screenshot", icon: "\u{F0100}" },
        color: { label: "Pick a color", icon: "\u{F020A}" },
        power: { label: "Power", icon: "\u{F0425}" }
    })
    readonly property var trayItems: SystemTray.items.values.filter(item => item.status !== Status.Passive)
    // Names of the bubbles above and tray icons, from the island outwards
    readonly property var list: [].concat(...[...new Set(names)].map(name => name === "tray" ? trayItems
        : name in kinds && (canGrab || name !== "screenshot" && name !== "color") ? [name] : []))
    readonly property alias hovered: hover.hovered
    readonly property alias cursor: hover.point.position
    signal grabbing // the island should get out of the picture
    signal powerRequested
    signal menuRequested(var item)
    signal activated // a tray icon

    function grab(what) {
        grabbing();
        Quickshell.execDetached(["sh", Quickshell.shellPath("grab.sh"), what, monitor, String(Theme.accent),
            Config.expand(Config.folders.screenshots)]);
    }
    function click(entry, button) {
        if (entry === "screenshot") {
            if (button === Qt.LeftButton) grab("area");
            else if (button === Qt.RightButton) grab("screen");
        } else if (entry === "color") {
            grab("color");
        } else if (entry === "power") {
            powerRequested();
        } else if (typeof entry === "string") {
            return;
        } else if (button === Qt.MiddleButton) {
            entry.secondaryActivate();
        } else if (entry.hasMenu && (button === Qt.RightButton || entry.onlyMenu)) {
            menuRequested(entry);
        } else if (button === Qt.LeftButton) {
            entry.activate();
            activated();
        }
    }
    // Middle of a bubble, from the left
    function centerOf(entry) {
        const distance = gap + Math.max(0, list.indexOf(entry)) * (size + gap) + size / 2;
        return leftSide ? width - distance : distance;
    }

    width: list.length * (size + gap)
    height: size

    HoverHandler {
        id: hover
        enabled: side.active
    }

    Process {
        running: true
        command: ["sh", "-c", "command -v grim && command -v slurp && command -v wl-copy"]
        onExited: code => side.canGrab = code === 0
    }

    // Usage is measured between two readings, so the second one follows soon
    Timer {
        running: side.active && side.list.includes("load")
        interval: Load.measured ? 1500 : 300
        repeat: true
        triggeredOnStart: true
        onTriggered: Load.sample()
    }

    component Ring: Shape {
        id: ring

        property real value // 0 to 1
        property color tint
        property real radius
        readonly property bool high: value > 0.85

        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        Behavior on value {
            CriticalSpring { speed: 0.3; epsilon: 0.001 }
        }

        ShapePath {
            strokeColor: Theme.hover
            strokeWidth: 3
            fillColor: "transparent"
            PathAngleArc { centerX: 17.5; centerY: 17.5; radiusX: ring.radius; radiusY: ring.radius; sweepAngle: 360 }
        }
        ShapePath {
            strokeColor: ring.high ? Theme.red : ring.tint
            strokeWidth: 3
            capStyle: ShapePath.RoundCap
            fillColor: "transparent"
            PathAngleArc { centerX: 17.5; centerY: 17.5; radiusX: ring.radius; radiusY: ring.radius; startAngle: -90; sweepAngle: 360 * Math.max(0.01, ring.value) }
        }
    }

    component LoadRings: Item {
        Ring { radius: 11.5; value: Load.cpu; tint: Theme.accent }
        Ring { radius: 6.5; value: Load.memory; tint: Theme.second }
    }

    component TrayIcon: Item {
        property var item

        IconImage {
            anchors.centerIn: parent
            implicitSize: 18
            source: parent.item?.icon ?? ""
        }
        Rectangle {
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 2
            visible: parent.item?.status === Status.NeedsAttention
            width: 8
            height: 8
            radius: 4
            color: Theme.red
        }
    }

    Repeater {
        model: ScriptModel { values: side.list }

        Bubble {
            id: bubble

            required property var modelData
            required index
            readonly property var kind: typeof modelData === "string" ? side.kinds[modelData] : null

            active: side.active
            leftSide: side.leftSide
            clickable: modelData !== "load"
            highlighted: side.opened !== null && side.opened === modelData
            labelled: side.opened === null // the menu hangs there
            label: modelData === "load" ? "CPU " + Math.round(Load.cpu * 100) + "%   Memory " + Math.round(Load.memory * 100) + "%"
                : kind ? kind.label : modelData?.tooltipTitle || modelData?.title || ""
            onClicked: event => side.click(modelData, event.button)
            onScrolled: delta => { if (!kind) modelData.scroll(delta, false); }

            Text {
                anchors.centerIn: parent
                text: bubble.kind?.icon ?? ""
                color: Theme.fg
                font.family: Config.fonts.icons
                font.pixelSize: 17
            }
            Loader {
                anchors.fill: parent
                active: bubble.modelData === "load"
                sourceComponent: LoadRings {}
            }
            Loader {
                anchors.fill: parent
                active: !bubble.kind
                sourceComponent: TrayIcon { item: bubble.modelData }
            }
        }
    }
}
