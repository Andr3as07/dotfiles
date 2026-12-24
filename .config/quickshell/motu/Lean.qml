import QtQuick

// How far something leans towards the cursor, like a magnetic button.
// The center is where it rests, or it would chase its own movement.
QtObject {
    id: lean

    property bool active: false // the mouse is on it
    property point cursor
    property real centerX
    property real centerY
    property real reachX // from the center to the edge
    property real reachY
    property real pullX: 4 // pixels at the very edge
    property real pullY: 4

    // Whole pixels, so it comes to rest sharp
    property real x: active ? Math.round(share(cursor.x - centerX, reachX) * pullX * Config.motion.pull) : 0
    property real y: active ? Math.round(share(cursor.y - centerY, reachY) * pullY * Config.motion.pull) : 0

    function share(distance, reach) {
        return Math.max(-1, Math.min(1, distance / reach));
    }

    Behavior on x {
        BouncySpring { speed: 0.25; overshoot: 0.15 }
    }
    Behavior on y {
        BouncySpring { speed: 0.25; overshoot: 0.15 }
    }
}
