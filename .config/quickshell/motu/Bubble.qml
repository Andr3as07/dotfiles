import QtQuick
import QtQuick.Effects

// A round button that slides out from behind the island. The parent is a Bubbles.
Item {
    id: bubble

    property bool active: false
    property int index: 0 // 0 is next to the island
    property bool leftSide: false
    property bool highlighted: false
    property bool clickable: true
    property string label // shown below while the mouse is on it
    property bool labelled: true
    default property alias content: circle.data
    readonly property int size: parent?.size ?? 35
    readonly property int gap: parent?.gap ?? 7
    // Distance from the island to its near side, negative is behind it
    property real distance: active ? gap + index * (size + gap) : -size - 20
    signal clicked(var event)
    signal scrolled(int delta)

    readonly property real restX: leftSide ? parent.width - distance - size : distance
    readonly property Lean lean: Lean {
        active: area.containsMouse
        cursor: bubble.parent?.cursor ?? Qt.point(0, 0)
        centerX: bubble.restX + bubble.size / 2
        centerY: bubble.size / 2
        reachX: bubble.size / 2
        reachY: bubble.size / 2
    }

    x: restX + lean.x
    y: lean.y
    width: size
    height: size
    visible: distance > -size - 19
    scale: area.pressed && clickable ? 0.92 : area.containsMouse ? 1.08 : 1

    Behavior on distance {
        id: sliding
        // The first ones are quicker, so they come out one after the other
        BouncySpring { speed: Math.max(0.2, 0.36 - bubble.index * 0.04); travel: Math.abs(sliding.targetValue - bubble.distance) }
    }
    Behavior on scale {
        BouncySpring { speed: 0.5; overshoot: 0.2 }
    }

    RectangularShadow {
        anchors.fill: parent
        // Only as far as it is out, or they add up below the island
        opacity: Math.max(0, Math.min(1, 1 + bubble.distance / bubble.size))
        radius: width / 2
        offset.y: 4
        blur: 20
        color: "#66000000"
    }

    Rectangle {
        id: circle
        anchors.fill: parent
        radius: width / 2
        color: area.containsMouse || bubble.highlighted ? Theme.surface : Theme.bg

        Behavior on color {
            ColorAnimation { duration: 120 }
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        enabled: bubble.active
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: bubble.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: event => bubble.clicked(event)
        onWheel: event => bubble.scrolled(event.angleDelta.y)
    }

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: bubble.size + 7
        width: name.implicitWidth + 18
        height: 24
        radius: 12
        color: Theme.bg
        opacity: area.containsMouse && bubble.label && bubble.labelled ? 1 : 0
        visible: opacity > 0

        Behavior on opacity {
            NumberAnimation { duration: 120 }
        }

        Text {
            id: name
            anchors.centerIn: parent
            text: bubble.label
            textFormat: Text.PlainText
            color: Theme.soft
            font.family: Config.fonts.text
            font.pixelSize: 11
            font.weight: Font.Medium
        }
    }
}
