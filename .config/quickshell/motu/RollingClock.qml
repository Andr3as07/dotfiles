import QtQuick

// The time as set in the config: 24 or 12 hours, with or without seconds.
// The digits that change roll to their new value.
Row {
    id: clock

    property date time
    property font font
    property color color: Theme.fg
    readonly property bool seconds: Config.clock.seconds
    readonly property bool half: Config.clock.twelveHour
    readonly property int hour: half ? time.getHours() % 12 || 12 : time.getHours()
    readonly property string text: String(hour).padStart(2, "0") + Qt.formatDateTime(time, "mmss")

    component Digit: RollingDigit {
        required property int index
        digit: Number(clock.text[index])
        order: (clock.seconds ? 5 : 3) - index // from the right, so the seconds are never late
        font: clock.font
        color: clock.color
    }
    component Colon: Text {
        text: ":"
        color: clock.color
        font: clock.font
    }

    Digit { index: 0; visible: !clock.half || clock.hour > 9 }
    Digit { index: 1 }
    Colon { id: colon }
    Digit { index: 2 }
    Digit { index: 3 }
    Colon { visible: clock.seconds }
    Digit { index: 4; visible: clock.seconds }
    Digit { index: 5; visible: clock.seconds }
    Text {
        anchors.baseline: colon.baseline
        visible: clock.half
        leftPadding: clock.font.pixelSize / 4
        text: clock.time.getHours() < 12 ? "AM" : "PM"
        color: Theme.muted
        font.family: Config.fonts.text
        font.pixelSize: Math.round(clock.font.pixelSize * 0.62)
        font.weight: Font.DemiBold
    }
}
