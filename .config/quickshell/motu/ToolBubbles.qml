import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Io

// System load, screenshot, color picker and power, to the left of the hovered pill.
// Ends at the island's left edge, so the mouse can cross the gaps without leaving.
Item {
    id: tools

    property bool active: false
    property string monitor
    property bool canGrab: false // grim, slurp and wl-copy are installed
    readonly property int size: 35 // as high as the pill
    readonly property int gap: 7
    readonly property var kinds: ({
        load: { label: "", icon: "" }, // rings and numbers instead
        screenshot: { label: "Screenshot", icon: "\u{F0100}" },
        color: { label: "Pick a color", icon: "\u{F020A}" },
        power: { label: "Power", icon: "\u{F0425}" }
    })
    readonly property var list: Config.bubbles.left.filter(name =>
        name in kinds && (canGrab || name !== "screenshot" && name !== "color"))
    readonly property alias hovered: hover.hovered
    signal grabbing // the island should get out of the picture
    signal powerRequested

    function grab(what) {
        grabbing();
        Quickshell.execDetached(["sh", Quickshell.shellPath("grab.sh"), what, monitor, String(Theme.accent),
            Config.expand(Config.folders.screenshots)]);
    }
    function click(name, button) {
        if (name === "screenshot" && button === Qt.LeftButton) grab("area");
        else if (name === "screenshot" && button === Qt.RightButton) grab("screen");
        else if (name === "color") grab("color");
        else if (name === "power") powerRequested();
    }

    width: list.length * (size + gap)
    height: size

    HoverHandler {
        id: hover
        enabled: tools.active
    }

    Process {
        running: true
        command: ["sh", "-c", "command -v grim && command -v slurp && command -v wl-copy"]
        onExited: code => tools.canGrab = code === 0
    }

    // Usage is measured between two readings, so the second one follows soon
    Timer {
        running: tools.active && tools.list.includes("load")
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

    Repeater {
        model: tools.list

        Bubble {
            id: bubble

            required property string modelData
            required index

            active: tools.active
            leftSide: true
            clickable: modelData !== "load"
            label: modelData === "load" ? "CPU " + Math.round(Load.cpu * 100) + "%   Memory " + Math.round(Load.memory * 100) + "%"
                : tools.kinds[modelData].label
            onClicked: event => tools.click(modelData, event.button)

            Text {
                anchors.centerIn: parent
                text: tools.kinds[bubble.modelData].icon
                color: Theme.fg
                font.family: Config.fonts.icons
                font.pixelSize: 17
            }

            Loader {
                anchors.fill: parent
                active: bubble.modelData === "load"
                sourceComponent: Item {
                    Ring { radius: 11.5; value: Load.cpu; tint: Theme.accent }
                    Ring { radius: 6.5; value: Load.memory; tint: Theme.soft }
                }
            }
        }
    }
}
