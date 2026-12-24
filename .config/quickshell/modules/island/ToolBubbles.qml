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
    readonly property alias hovered: hover.hovered
    signal grabbing // the island should get out of the picture
    signal powerRequested

    function grab(what) {
        grabbing();
        Quickshell.execDetached(["sh", Quickshell.shellPath("grab.sh"), what, monitor, String(Theme.accent)]);
    }

    width: (canGrab ? 4 : 2) * (size + gap)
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
        running: tools.active
        interval: Load.measured ? 1500 : 300
        repeat: true
        triggeredOnStart: true
        onTriggered: Load.sample()
    }

    component Icon: Text {
        anchors.centerIn: parent
        color: Theme.fg
        font.family: "GeistMono Nerd Font"
        font.pixelSize: 17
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

    Bubble {
        active: tools.active
        leftSide: true
        clickable: false
        label: "CPU " + Math.round(Load.cpu * 100) + "%   Memory " + Math.round(Load.memory * 100) + "%"

        Ring { radius: 11.5; value: Load.cpu; tint: Theme.accent }
        Ring { radius: 6.5; value: Load.memory; tint: Theme.soft }
    }

    Bubble {
        active: tools.active && tools.canGrab
        leftSide: true
        index: 1
        label: "Screenshot"
        onClicked: event => {
            if (event.button === Qt.LeftButton) tools.grab("area");
            else if (event.button === Qt.RightButton) tools.grab("screen");
        }

        Icon { text: "\u{F0100}" }
    }

    Bubble {
        active: tools.active && tools.canGrab
        leftSide: true
        index: 2
        label: "Pick a color"
        onClicked: tools.grab("color")

        Icon { text: "\u{F020A}" }
    }

    Bubble {
        active: tools.active
        leftSide: true
        index: tools.canGrab ? 3 : 1
        label: "Power"
        onClicked: tools.powerRequested()

        Icon { text: "\u{F0425}" }
    }
}
