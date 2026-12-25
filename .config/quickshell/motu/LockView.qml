import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.I3

// What the lock screen looks like: the wallpaper with a big clock of frosted glass,
// and a pill that takes the password
FocusScope {
    id: view

    readonly property bool ready: picture.status !== Image.Loading

    // From the lock screen (0) to the desktop (1): the picture disappears, the pill moves to
    // where Motu's pill is, and the time shrinks into it
    property real flight: 0
    property string monitor
    readonly property int pillTop: {
        // Workspaces start below the sway bar
        const space = I3.workspaces.values.find(w => w.active && w.monitor?.name === monitor)?.lastIpcObject?.rect;
        const screen = I3.monitors.values.find(m => m.name === monitor)?.lastIpcObject?.rect;
        return (space && screen ? space.y - screen.y : 0) + (Config.notch ? 0 : 8);
    }

    // The time lands a little before the end, then the pill's own clock takes over
    readonly property real approach: Math.min(1, flight / 0.85)
    readonly property real takeover: Math.max(0, (flight - 0.85) / 0.15)

    function between(from, to) {
        return from + (to - from) * flight;
    }

    Item {
        anchors.fill: parent
        opacity: Math.max(0, 1 - flight * 1.25)
        layer.enabled: opacity < 1 // fades as one picture

        Item {
            id: wall
            anchors.fill: parent

            Rectangle {
                anchors.fill: parent
                color: Theme.bg
            }
            LockWallpaper {
                id: picture
                anchors.fill: parent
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
    }

    SystemClock {
        id: time
        precision: Config.clock.seconds ? SystemClock.Seconds : SystemClock.Minutes
    }
    TextMetrics {
        id: sample
        text: "00:00" + (Config.clock.seconds ? ":00" : "") + (Config.clock.twelveHour ? " AM" : "")
        font.family: Config.lockScreen.font
        font.pixelSize: 100
        font.weight: Font.Black
    }

    Item {
        id: clock

        // Smaller if the time is too long for the screen
        readonly property real em: Math.round(Math.min(view.height * 0.235, view.width * 90 / sample.advanceWidth))
        readonly property int room: em * 0.3 // for the shadow and the rolling digits

        x: (parent.width - width) / 2
        y: (parent.height - height) / 2
        width: digits.implicitWidth + 2 * room
        height: digits.implicitHeight + 2 * room
        // Down to the size of the pill's clock, which takes over at the end
        z: 1 // above the pill
        scale: Math.pow(small.font.pixelSize / em, view.approach)
        opacity: 1 - view.takeover
        transform: Translate { y: (view.pillTop + 17.5 - view.height / 2) * view.approach }

        // The digits: blurred, and cut off again where they are half gone. That rounds all corners.
        Item {
            id: sharp
            anchors.fill: parent

            RollingClock {
                id: digits
                x: clock.room
                y: clock.room
                time: time.date
                color: "white"
                font.family: Config.lockScreen.font
                font.pixelSize: Math.max(1, clock.em)
                font.weight: Font.Black
                font.features: ({ tnum: 1 })
            }
        }
        // Hides the digits. With visible: false they would neither roll nor follow the settings.
        ShaderEffectSource {
            id: drawn
            anchors.fill: parent
            visible: false
            sourceItem: sharp
            hideSource: true
        }
        MultiEffect {
            id: soft
            anchors.fill: parent
            source: drawn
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

        property real wanted: note ? label.implicitWidth + 36 : dots.count ? Math.max(52, dots.wanted + 36) : 52
        property color tint: Lock.accepted ? Theme.green : Lock.rejected ? Theme.redWash : Theme.bg

        // During the flight it becomes Motu's pill
        x: Math.round((parent.width - width) / 2 + offset)
        y: Math.round(view.between(view.height * 0.06, view.pillTop))
        width: view.between(wanted, Math.max(132, small.implicitWidth + 30))
        height: view.between(34, 35)
        radius: height / 2
        topLeftRadius: Config.notch ? view.between(radius, 0) : radius
        topRightRadius: topLeftRadius
        color: Theme.mix(tint, Theme.bg, Math.min(1, view.flight * 1.6))
        clip: true

        Behavior on wanted {
            id: widening
            BouncySpring { speed: 0.35; travel: Math.abs(widening.targetValue - pill.wanted) }
        }
        Behavior on tint {
            ColorAnimation { duration: 150 }
        }

        RollingClock {
            id: small
            anchors.centerIn: parent
            opacity: view.takeover
            visible: opacity > 0
            time: time.date
            font.family: Config.fonts.clock
            font.pixelSize: 14
            font.weight: Font.Medium
        }

        Text {
            // Makes room for the dots and notes
            anchors.centerIn: parent
            scale: Math.max(0, 1 - view.flight * 3)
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

    LockInput { id: input }

    MouseArea {
        anchors.fill: parent
        onPressed: input.forceActiveFocus()
    }
}
