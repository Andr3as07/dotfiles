import QtQuick

// HH:mm:ss, the digits that change roll to their new value
Row {
    id: clock

    property date time
    property font font
    property color color: Theme.fg
    readonly property string text: Qt.formatDateTime(time, "HHmmss")

    component Digit: RollingDigit {
        required property int index
        digit: Number(clock.text[index])
        order: 5 - index // from the right, so the seconds are never late
        font: clock.font
        color: clock.color
    }
    component Colon: Text {
        text: ":"
        color: clock.color
        font: clock.font
    }

    Digit { index: 0 }
    Digit { index: 1 }
    Colon {}
    Digit { index: 2 }
    Digit { index: 3 }
    Colon {}
    Digit { index: 4 }
    Digit { index: 5 }
}
