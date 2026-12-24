import QtQuick

// HH:mm, the digits that change roll to their new value
Row {
    id: clock

    property date time
    property font font
    property color color: Theme.fg
    readonly property string text: Qt.formatDateTime(time, "HHmm")

    component Digit: RollingDigit {
        digit: Number(clock.text[order])
        font: clock.font
        color: clock.color
    }

    Digit { order: 0 }
    Digit { order: 1 }
    Text {
        text: ":"
        color: clock.color
        font: clock.font
    }
    Digit { order: 2 }
    Digit { order: 3 }
}
