import QtQuick
import Quickshell
import Quickshell.Wayland

// The lock itself, and windows for fading. The compositor blanks the screen for a moment when
// it locks, so the desktop fades to black first, and the lock screen fades in from there.
// When unlocking, a window with the same picture stays behind and fades out above the desktop.
Scope {
    WlSessionLock {
        locked: Lock.locked
        onSecureStateChanged: Lock.secure = secure

        WlSessionLockSurface {
            color: "black"

            LockView {
                id: view

                // The first frames take long, and the fade would be over before they are visible.
                // So draw everything (almost) invisibly, and start after that.
                property bool started: false
                property int drawn: 0

                Component.onCompleted: forceActiveFocus()

                FrameAnimation {
                    running: !view.started
                    onTriggered: if (view.ready && ++view.drawn > 3) view.started = true
                }
                Timer {
                    running: true
                    interval: 1000
                    onTriggered: view.started = true // whatever happened
                }

                anchors.fill: parent
                opacity: started ? 1 : 0.004
                layer.enabled: opacity < 1 // fades as one picture

                Behavior on opacity {
                    NumberAnimation { duration: Lock.fadeTime; easing.type: Easing.OutQuad }
                }
            }
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: cover

            required property var modelData

            screen: modelData
            visible: Lock.entering || Lock.leaving
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "motu-lock-fade"
            WlrLayershell.keyboardFocus: Lock.entering ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            // Out of the way as soon as it is unlocked
            mask: Lock.entering ? null : nothing

            Region { id: nothing }

            Loader {
                anchors.fill: parent
                active: cover.visible
                focus: true
                sourceComponent: Lock.entering ? blackout : farewell
            }

            Component {
                id: blackout

                FocusScope {
                    focus: true

                    LockInput {}
                    LockWallpaper { visible: false } // so it is there when the lock screen needs it

                    Rectangle {
                        anchors.fill: parent
                        color: "black"

                        NumberAnimation on opacity {
                            from: 0
                            to: 1
                            duration: Lock.fadeTime
                            easing.type: Easing.InQuad
                            onFinished: Lock.covered()
                        }
                    }
                }
            }

            Component {
                id: farewell

                LockView {
                    monitor: cover.modelData.name
                    flight: Lock.locked ? 0 : 1
                    // On top of the same pill by now, so this hides the last differences
                    opacity: Lock.flying ? 1 : 0

                    Behavior on flight {
                        NumberAnimation { duration: Lock.flightTime; easing.type: Easing.InOutCubic }
                    }
                    Behavior on opacity {
                        NumberAnimation { duration: 150 }
                    }
                }
            }
        }
    }
}
