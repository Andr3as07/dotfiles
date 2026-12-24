import QtQuick

PillSlider {
    property var node
    property bool active: false

    value: node?.audio?.volume ?? 0
    dimmed: node?.audio?.muted ?? true
    icon: dimmed ? "\u{F0581}" : "\u{F057E}"
    onMoved: v => {
        if (!active || !node?.audio) return;
        node.audio.volume = v;
        node.audio.muted = false;
    }
    onIconClicked: if (active) Sound.toggleMute(node)
}
