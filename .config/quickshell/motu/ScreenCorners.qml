import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland

// Rounds the outermost corners of every monitor in black, above everything else.
// Small windows of their own, so nothing has to cover the whole screen.
Variants {
    model: Quickshell.screens

    Scope {
        id: monitor

        required property var modelData

        Variants {
            model: [0, 1, 2, 3] // clockwise from the top left

            PanelWindow {
                id: corner

                required property int modelData

                screen: monitor.modelData
                visible: Config.screenCorners > 0
                anchors {
                    top: modelData < 2
                    bottom: modelData > 1
                    left: modelData === 0 || modelData === 3
                    right: modelData === 1 || modelData === 2
                }
                implicitWidth: Math.max(1, Config.screenCorners)
                implicitHeight: implicitWidth
                exclusionMode: ExclusionMode.Ignore // not below the space kept free for the pill
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.namespace: "motu-corner"
                color: "transparent"
                mask: Region {} // clicks go through

                Shape {
                    anchors.fill: parent
                    rotation: corner.modelData * 90
                    preferredRendererType: Shape.CurveRenderer

                    ShapePath {
                        strokeWidth: -1
                        fillColor: "black"
                        PathLine { x: corner.width; y: 0 }
                        PathArc {
                            x: 0
                            y: corner.width
                            radiusX: corner.width
                            radiusY: corner.width
                            direction: PathArc.Counterclockwise
                        }
                    }
                }
            }
        }
    }
}
