import QtQuick

// Like CriticalSpring, but goes slightly too far and comes back.
SpringAnimation {
    id: bouncy

    required property real speed // higher is quicker (0 to 1)
    property real travel: 0 // pixels to go, limits the overshoot on long ways
    property real overshoot: 0.05 // share of the way
    property real maxOvershoot: 8 // pixels

    // The usual spring formulas, with Qt's steps of 16 ms as in CriticalSpring.
    // Without any overshoot (log of 0) they give the same as CriticalSpring.
    readonly property real log: Math.log(Math.min(0.9, Config.motion.bounce * (travel > 0 ? Math.min(overshoot, maxOvershoot / travel) : overshoot)))
    readonly property real decay: Math.sqrt(1 - speed)
    readonly property real angle: Math.log(decay) * Math.PI / log

    damping: speed
    spring: (1 + decay * decay - 2 * decay * Math.cos(angle)) / 0.016
}
