import QtQuick
import Quickshell.Widgets

ClippingRectangle {
    id: slider

    property real value: 0 // 0 to 1, more is shown as full
    property string icon
    property bool dimmed: false
    signal moved(real value)
    signal iconClicked

    implicitHeight: 36
    radius: height / 2
    color: Theme.surface

    Rectangle {
        // At 0 there is still a round end behind the icon
        width: slider.height + (slider.width - slider.height) * Math.max(0, Math.min(1, slider.value))
        height: slider.height
        radius: slider.radius
        color: slider.dimmed ? Theme.dimmed : Theme.second

        Behavior on width {
            CriticalSpring { speed: 0.7 }
        }
    }

    Text {
        x: 13
        anchors.verticalCenter: parent.verticalCenter
        text: slider.icon
        color: slider.dimmed ? Theme.fg : Theme.secondInk
        font.family: Config.fonts.icons
        font.pixelSize: 16
    }

    MouseArea {
        property bool dragging: false
        property real startX: 0

        function drag(x) {
            slider.moved(Math.max(0, Math.min(1, (x - height / 2) / (width - height))));
        }

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        // A click on the icon is a button, everything else moves the slider
        onPressed: mouse => {
            startX = mouse.x;
            dragging = mouse.x > height;
            if (dragging) drag(mouse.x);
        }
        onPositionChanged: mouse => {
            if (Math.abs(mouse.x - startX) > 4) dragging = true;
            if (dragging) drag(mouse.x);
        }
        onClicked: if (!dragging) slider.iconClicked()
    }
}
