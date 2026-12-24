import QtQuick
import QtQuick.Shapes

// The inward curve where the notch meets the edge above it, for its left side
Shape {
    id: ear

    property bool rightSide: false
    readonly property int size: 10

    width: size + 1 // reaches into the notch, so no gap shows between them
    height: size
    preferredRendererType: Shape.CurveRenderer
    transform: Scale {
        origin.x: ear.width / 2
        xScale: ear.rightSide ? -1 : 1
    }

    ShapePath {
        strokeWidth: -1
        fillColor: Theme.bg
        PathLine { x: ear.width; y: 0 }
        PathLine { x: ear.width; y: ear.size }
        PathLine { x: ear.size; y: ear.size }
        PathArc { x: 0; y: 0; radiusX: ear.size; radiusY: ear.size; direction: PathArc.Counterclockwise }
    }
}
