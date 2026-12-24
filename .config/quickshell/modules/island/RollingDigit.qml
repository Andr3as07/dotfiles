import QtQuick
import QtQuick.Effects

// A digit on a drum of 0 to 9 that rolls onward to its new value, pulls back a little and
// springs into place. Motion and numbers from the "Spinning counter" of transitions.dev,
// as used by GlassCounter of liquidglass.onemorethink.dev.
Item {
    id: drum

    property int digit
    property int order: 0 // higher ones start a moment later
    property font font
    property color color

    readonly property real em: font.pixelSize
    readonly property real stepAngle: 50 * Math.PI / 180 // between two digits
    readonly property int stepTime: 130 // ms per digit
    readonly property int pullTime: 100
    readonly property int springTime: 740
    readonly property real gone: 1.8 // digits from the middle where nothing is left

    // The current frame
    property real pos: 0 // digit in the middle, with a fraction while rolling
    property real spread: 0 // 0 at rest, 1 while rolling: blur and neighbours
    property real middle: 1 // size of the digit in the middle
    property var landing: null // how the new digit arrives

    // The current roll
    property int from: 0
    property int total: 0
    property real landAt: -1
    property var landFrom: null

    implicitWidth: sizer.implicitWidth
    implicitHeight: sizer.implicitHeight

    property bool ready: false
    Component.onCompleted: {
        pos = digit;
        ready = true;
    }
    onDigitChanged: {
        if (!ready) return; // the first one is just there
        from = Math.round(pos) % 10;
        total = (digit - from + 10) % 10;
        landAt = -1;
        landFrom = null;
        landing = null;
        if (total && visible) frames.restart(); // the other view's clock saves the work
        else rest();
    }

    function rest() {
        frames.stop();
        landing = null;
        spread = 0;
        middle = 1;
        pos = digit;
    }
    function smooth(x) {
        x = Math.max(0, Math.min(1, x));
        return x * x * (3 - 2 * x);
    }
    // cubic-bezier(0.35, -0.02, 0.43, 1)
    function ease(x) {
        if (x <= 0) return 0;
        if (x >= 1) return 1;
        const at = (a, b, t) => 3 * a * t * (1 - t) * (1 - t) + 3 * b * t * t * (1 - t) + t * t * t;
        let low = 0, high = 1, t = x;
        for (let i = 0; i < 20; i++) {
            if (at(0.35, 0.43, t) < x) low = t;
            else high = t;
            t = (low + high) / 2;
        }
        return at(-0.02, 1, t);
    }
    // From 1 through 0 into the negative (the bounce, down to -0.24) and back to 0
    function wave(x) {
        return x >= 1 ? 0 : Math.exp(-3 * x) * Math.cos(3 * Math.PI * x) * (1 - x);
    }
    function look(distance) {
        const angle = Math.min(distance * stepAngle, Math.PI / 2);
        const face = (Math.cos(angle) - Math.cos(stepAngle)) / (1 - Math.cos(stepAngle));
        return {
            angle,
            scale: 0.7 + (middle - 0.7) * face,
            opacity: distance <= 1 ? 1 - 0.83 * distance : 0.17 * (1 - (distance - 1) / (gone - 1))
        };
    }

    function advance(time) {
        if (time <= 0) return;
        const left = total * (1 - ease(time / (total * stepTime)));
        const enter = Math.min(1, time / 120);
        pos = from + total - left;
        middle = 1 - 0.1 * enter;
        if (landAt < 0 && left < 0.6) landAt = time;
        if (landAt < 0) {
            spread = enter;
            return;
        }

        const since = time - landAt;
        if (since >= pullTime + springTime) return rest();
        if (!landFrom) landFrom = look(left); // from how it looks now, so nothing jumps
        const lift = 0.125 * em;
        const arrive = 1 - smooth(since / (pullTime + springTime * 0.29));
        if (since < pullTime) {
            const pull = smooth(since / pullTime);
            landing = {
                scale: landFrom.scale + (0.94 - landFrom.scale) * pull,
                lift: -lift * pull,
                opacity: landFrom.opacity + (1 - landFrom.opacity) * pull,
                arrive
            };
            spread = enter;
        } else {
            const x = (since - pullTime) / springTime;
            const swing = wave(x);
            landing = {
                scale: x < 1 / 6 ? 1 - 0.06 * swing : 1 - 0.03 * swing / 0.24,
                lift: -lift * swing,
                opacity: 1,
                arrive
            };
            spread = 1 - Math.min(1, (since - pullTime) / 200);
        }
    }

    // Where and how the drum shows one of its digits
    function pose(number) {
        let p = ((number - pos) % 10 + 10) % 10;
        if (p > 5) p -= 10;
        const distance = Math.abs(p);
        if (distance >= gone) return { y: 0, scale: 1, opacity: 0, blur: 0, z: 0 };
        const l = look(distance);
        const y = (p < 0 ? 1 : -1) * 0.52 * em / Math.sin(stepAngle) * Math.sin(l.angle); // upcoming ones are above
        const side = Math.max(0.067 * em, 0.171 * em - 2.1);
        const blur = (0.042 * em + (side - 0.042 * em) * Math.min(distance, 1)) * spread;
        if (landing && number === digit)
            return { y: y * landing.arrive + landing.lift, scale: landing.scale, opacity: landing.opacity, blur, z: 200 };
        const away = Math.max(0, Math.min(1, (distance - 0.3) / 0.5));
        return { y, scale: l.scale, opacity: l.opacity * (1 - (1 - spread) * away), blur, z: 100 - Math.round(distance * 10) };
    }

    FrameAnimation {
        id: frames
        onTriggered: drum.advance(elapsedTime * 1000 - drum.order * 90)
    }

    Text {
        id: sizer
        visible: !frames.running
        text: drum.digit
        color: drum.color
        font: drum.font
    }

    Repeater {
        model: frames.running ? 10 : 0

        Text {
            required property int index
            readonly property var pose: drum.pose(index)

            y: pose.y
            z: pose.z
            scale: pose.scale
            opacity: pose.opacity
            visible: opacity > 0
            text: index
            color: drum.color
            font: drum.font
            layer.enabled: pose.blur > 0.01
            layer.smooth: true
            layer.effect: MultiEffect {
                blurEnabled: true
                blurMax: 8
                blur: Math.min(1, pose.blur * 2 / 8) // CSS counts half as far
            }
        }
    }
}
