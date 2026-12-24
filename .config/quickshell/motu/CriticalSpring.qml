import QtQuick

// Fastest spring without overshoot; higher speed is quicker (0 to 1).
// Qt steps springs every 16 ms, which gives this formula for critical damping.
SpringAnimation {
    required property real speed
    damping: speed
    spring: Math.pow(1 - Math.sqrt(1 - speed), 2) / 0.016
}
