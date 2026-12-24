import QtQuick

// Something the island can show: fades in place while the island resizes around it
FocusScope {
    property bool active: false
    signal done

    x: parent ? (parent.width - width) / 2 : 0
    width: implicitWidth
    height: implicitHeight
    implicitWidth: 456
    opacity: active ? 1 : 0
    visible: opacity > 0

    Behavior on opacity {
        CriticalSpring { speed: 0.4 }
    }
}
