import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland

// The wallpaper with a big clock of frosted glass, and a pill that takes the password
WlSessionLock {
    id: session

    locked: Lock.locked
    onSecureStateChanged: Lock.secure = secure

    WlSessionLockSurface {
        id: surface

        color: "black"

        Item {
            id: screen

            property bool shown: false

            anchors.fill: parent
            opacity: shown && !Lock.accepted ? 1 : Lock.accepted ? 0.999 : 0
            Component.onCompleted: {
                shown = true;
                input.forceActiveFocus();
            }

            Behavior on opacity {
                NumberAnimation { duration: 300 }
            }

            Item {
                id: wall
                anchors.fill: parent

                Rectangle {
                    anchors.fill: parent
                    color: Theme.bg
                }
                Image {
                    anchors.fill: parent
                    source: Settings.wallpaper ? "file://" + Wallpapers.folder + Settings.wallpaper : ""
                    sourceSize: Qt.size(surface.width, surface.height)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    opacity: status === Image.Ready ? 1 : 0

                    Behavior on opacity {
                        NumberAnimation { duration: 300 }
                    }
                }
            }

            MultiEffect {
                anchors.fill: parent
                visible: Config.lockScreen.wallpaperBlur > 0
                source: wall
                autoPaddingEnabled: false
                blurEnabled: true
                blurMax: 64
                blur: Config.lockScreen.wallpaperBlur
            }

            // Darker, most of all at the top and bottom
            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    GradientStop { position: 0; color: "#8c000000" }
                    GradientStop { position: 0.35; color: "#4d000000" }
                    GradientStop { position: 0.7; color: "#4d000000" }
                    GradientStop { position: 1; color: "#8c000000" }
                }
            }

            SystemClock {
                id: time
                precision: SystemClock.Minutes
            }

            Item {
                id: clock

                readonly property real em: Math.round(surface.height * 0.235)
                readonly property int room: em * 0.3 // for the shadow and the rolling digits

                anchors.centerIn: parent
                width: digits.implicitWidth + 2 * room
                height: digits.implicitHeight + 2 * room

                // The digits: blurred, and cut off again where they are half gone. That rounds all corners.
                Item {
                    id: sharp
                    anchors.fill: parent
                    visible: false
                    layer.enabled: true

                    RollingClock {
                        id: digits
                        x: clock.room
                        y: clock.room
                        time: time.date
                        seconds: false
                        color: "white"
                        font.family: Config.lockScreen.font
                        font.pixelSize: clock.em
                        font.weight: Font.Black
                        font.features: ({ tnum: 1 })
                    }
                }
                MultiEffect {
                    id: soft
                    anchors.fill: parent
                    source: sharp
                    visible: false
                    layer.enabled: true
                    autoPaddingEnabled: false
                    blurEnabled: true
                    blurMax: 64
                    blur: Math.min(1, clock.em / 640) * Config.lockScreen.rounding
                }

                MultiEffect {
                    anchors.fill: parent
                    anchors.topMargin: clock.em * 0.02
                    source: soft
                    autoPaddingEnabled: false
                    blurEnabled: true
                    blurMax: 48
                    blur: 0.7
                    colorization: 1
                    colorizationColor: "black"
                    brightness: -1
                    opacity: 0.55
                }

                // What is behind the digits: out of focus, brighter and in the accent color
                ShaderEffectSource {
                    id: behind
                    anchors.fill: parent
                    visible: false
                    sourceItem: wall
                    sourceRect: Qt.rect(clock.x, clock.y, clock.width, clock.height)
                }
                MultiEffect {
                    anchors.fill: parent
                    source: behind
                    autoPaddingEnabled: false
                    blurEnabled: true
                    blurMax: 64
                    blur: Config.lockScreen.glassBlur
                    contrast: -0.55 // dark places become readable too
                    brightness: 0.4
                    colorization: 0.65
                    colorizationColor: Theme.mix(Theme.accent, Qt.color("white"), 0.2)
                    maskEnabled: true
                    maskSource: soft
                    maskThresholdMin: 0.45
                    maskSpreadAtMin: 0.08
                }
            }

            RectangularShadow {
                anchors.fill: pill
                radius: pill.radius
                offset.y: 4
                blur: 20
                color: "#66000000"
            }

            Rectangle {
                id: pill

                property real offset: 0
                readonly property string note: Lock.rejected ? "Wrong password" : Lock.checking ? "Checking..." : ""

                x: Math.round((parent.width - width) / 2 + offset)
                y: Math.round(surface.height * 0.036)
                width: note ? label.implicitWidth + 36 : dots.count ? Math.max(52, dots.wanted + 36) : 52
                height: 34
                radius: height / 2
                color: Lock.accepted ? Theme.green : Lock.rejected ? Theme.redWash : Theme.bg
                clip: true

                Behavior on width {
                    id: widening
                    BouncySpring { speed: 0.35; travel: Math.abs(widening.targetValue - pill.width) }
                }
                Behavior on color {
                    ColorAnimation { duration: 150 }
                }

                Text {
                    // Makes room for the dots and notes
                    anchors.centerIn: parent
                    opacity: pill.note || dots.count ? 0 : 1
                    text: Lock.accepted ? "\u{F033F}" : "\u{F033E}" // lock-open, lock
                    color: Lock.accepted ? Theme.greenInk : Theme.fg
                    font.family: Config.fonts.icons
                    font.pixelSize: 16

                    Behavior on opacity {
                        NumberAnimation { duration: 120 }
                    }
                }

                Text {
                    id: label
                    anchors.centerIn: parent
                    text: pill.note
                    color: Lock.rejected ? Theme.redText : Theme.muted
                    font.family: Config.fonts.text
                    font.pixelSize: 12
                    font.weight: Font.Medium
                }

                Row {
                    id: dots
                    readonly property int most: 24
                    readonly property int count: pill.note || Lock.accepted ? 0 : Math.min(most, Lock.password.length)
                    readonly property int wanted: Math.max(0, count * (7 + spacing) - spacing)
                    property real taken: wanted // slides, so the others don't jump when one is added

                    x: (pill.width - taken) / 2
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4

                    Behavior on taken {
                        CriticalSpring { speed: 0.4 }
                    }

                    // Always all of them: changing their number would draw every dot anew
                    Repeater {
                        model: dots.most

                        Rectangle {
                            required property int index

                            width: 7
                            height: 7
                            radius: 3.5
                            color: Theme.fg
                            opacity: index < dots.count ? 1 : 0
                            scale: opacity

                            Behavior on opacity {
                                NumberAnimation { duration: 120 }
                            }
                        }
                    }
                }

                Connections {
                    target: Lock
                    function onShake() {
                        shaking.restart();
                    }
                }
                SequentialAnimation {
                    id: shaking
                    NumberAnimation { target: pill; property: "offset"; to: -9; duration: 50 }
                    NumberAnimation { target: pill; property: "offset"; to: 8; duration: 80 }
                    NumberAnimation { target: pill; property: "offset"; to: -4; duration: 70 }
                    NumberAnimation { target: pill; property: "offset"; to: 0; duration: 60 }
                }
            }

            // Never drawn, the pill shows the dots
            TextInput {
                id: input
                width: 1
                height: 1
                opacity: 0
                focus: true
                echoMode: TextInput.Password
                readOnly: Lock.checking || Lock.accepted
                onTextEdited: Lock.password = text
                onAccepted: Lock.submit()
                Keys.onEscapePressed: if (!readOnly) Lock.password = ""

                Connections {
                    target: Lock
                    function onPasswordChanged() {
                        if (input.text !== Lock.password) input.text = Lock.password;
                    }
                }
            }

            MouseArea {
                anchors.fill: parent
                onPressed: input.forceActiveFocus()
            }
        }
    }
}
