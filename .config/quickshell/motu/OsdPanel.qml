import QtQuick

Panel {
    id: osd

    readonly property var audio: (Osd.kind === "mic" ? Sound.source : Sound.sink)?.audio ?? null
    readonly property bool sound: Osd.kind === "volume" || Osd.kind === "mic"
    readonly property bool muted: sound && (audio?.muted ?? true)
    readonly property real value: Osd.kind === "keyboard" ? Osd.keyboardLevel
        : Osd.kind === "brightness" ? Brightness.level : audio?.volume ?? 0

    implicitWidth: 234
    implicitHeight: 35

    function set(v) {
        if (Osd.kind === "brightness") {
            if (Brightness.known) Brightness.set(v);
        } else if (audio) {
            audio.volume = v;
            audio.muted = false;
        }
    }

    Text {
        x: 13
        anchors.verticalCenter: parent.verticalCenter
        text: Osd.kind === "keyboard" ? "\u{F030C}"
            : Osd.kind === "brightness" ? "\u{F05A8}"
            : Osd.kind === "mic" ? osd.muted ? "\u{F036D}" : "\u{F036C}"
            : osd.muted ? "\u{F0581}" : "\u{F057E}"
        color: Theme.fg
        font.family: Config.fonts.icons
        font.pixelSize: 15
    }

    Rectangle {
        id: track
        x: 37
        anchors.verticalCenter: parent.verticalCenter
        width: 143
        height: 6
        radius: 3
        color: Theme.surface

        Rectangle {
            width: parent.width * Math.max(0, Math.min(1, osd.value))
            height: parent.height
            radius: parent.radius
            color: osd.muted ? Theme.dimmed : Theme.second

            Behavior on width {
                CriticalSpring { speed: 0.6 }
            }
        }
    }

    Text {
        anchors.right: parent.right
        anchors.rightMargin: 13
        anchors.verticalCenter: parent.verticalCenter
        text: osd.muted ? "Muted" : Math.round(osd.value * 100) + "%"
        color: Theme.muted
        font.family: Config.fonts.text
        font.pixelSize: 11
    }

    // The whole height, the bar itself is too thin to hit
    MouseArea {
        id: area

        function drag(x) {
            osd.set(Math.max(0, Math.min(1, (x + area.x - track.x) / track.width)));
        }

        x: track.x - 8
        width: track.width + 16
        height: parent.height
        // The K800 only reports its level, it can't be set
        enabled: osd.active && Osd.kind !== "keyboard"
        cursorShape: Qt.PointingHandCursor
        onPressed: mouse => drag(mouse.x)
        onPositionChanged: mouse => drag(mouse.x)
        onPressedChanged: Osd.held = pressed
    }
}
