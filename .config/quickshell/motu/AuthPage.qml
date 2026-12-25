import QtQuick
import Quickshell

// Asks for the password when a program wants admin rights (polkit)
Panel {
    id: page

    property var flow: null // the current request
    // Copied, so the text stays while the page fades out after the request is gone
    property string message
    property string action
    property string account // whose password is needed
    readonly property bool waiting: flow !== null && !flow.isResponseRequired // for the password check
    // Not flow.failed: choosing the account counts as a failure there
    property bool submitted: false
    property bool rejected: false
    property bool accepted: false // shrinks to an open lock
    property bool revealed: false

    function submit() {
        if (!active || !flow?.isResponseRequired) return;
        submitted = true;
        rejected = false;
        revealed = false;
        flow.submit(password.text);
        password.clear();
    }

    Connections {
        target: page.flow
        function onAuthenticationFailed() {
            page.rejected = page.submitted;
            page.submitted = false;
            if (page.rejected) shake.restart();
        }
    }

    implicitWidth: accepted ? 200 : 380
    implicitHeight: column.implicitHeight + 34
    onDone: flow?.cancelAuthenticationRequest()
    Keys.onEscapePressed: done()
    onActiveChanged: password.clear()
    onFlowChanged: {
        password.clear();
        submitted = false;
        rejected = false;
        revealed = false;
        if (!flow) return;
        message = flow.message;
        action = flow.actionId;
        // Any admin may confirm, and the first one is preselected. Prefer the current user.
        const me = flow.identities.find(i => !i.isGroup && i.string === Quickshell.env("USER"));
        const who = me ?? flow.selectedIdentity;
        account = who?.displayName || who?.string || "";
        if (me && flow.selectedIdentity !== me) flow.selectedIdentity = me;
    }

    component Icon: Text {
        font.family: Config.fonts.icons
        font.pixelSize: 16
    }

    component Button: Rectangle {
        id: button

        property alias text: label.text
        property bool primary: false
        signal clicked

        height: 38
        radius: 14
        color: primary ? (area.containsMouse ? Theme.accentHover : Theme.accent) : area.containsMouse ? Theme.hover : Theme.surface
        scale: area.pressed ? 0.97 : 1

        Behavior on color {
            ColorAnimation { duration: 120 }
        }
        Behavior on scale {
            CriticalSpring { speed: 0.6 }
        }

        Text {
            id: label
            anchors.centerIn: parent
            color: button.primary ? Theme.ink : Theme.fg
            font.family: Config.fonts.text
            font.pixelSize: 13
            font.weight: Font.DemiBold
        }

        MouseArea {
            id: area
            anchors.fill: parent
            enabled: page.active
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: button.clicked()
        }
    }

    Column {
        id: column
        x: 16
        y: 18
        width: parent.width - 32
        spacing: 12

        // Lock: turns while checking, red when rejected, open when accepted
        Rectangle {
            id: badge

            readonly property bool checking: page.submitted && !page.accepted
            readonly property color tint: page.rejected ? Theme.red : Theme.accent

            anchors.horizontalCenter: parent.horizontalCenter
            width: 54
            height: 54
            radius: 27
            color: page.accepted ? Theme.green : Theme.mix(Theme.surface, tint, 0.13)
            scale: page.accepted ? 1.1 : 1

            Behavior on scale {
                BouncySpring { speed: 0.4; overshoot: 0.6 }
            }

            Behavior on color {
                ColorAnimation { duration: 150 }
            }

            Icon {
                anchors.centerIn: parent
                text: page.accepted ? "\u{F033F}" : "\u{F033E}" // lock-open, lock
                color: page.accepted ? Theme.greenInk : badge.tint
                font.pixelSize: 25
            }

            // A dot running around the badge
            Item {
                anchors.fill: parent
                anchors.margins: -5
                opacity: badge.checking ? 1 : 0

                Behavior on opacity {
                    NumberAnimation { duration: 150 }
                }
                RotationAnimation on rotation {
                    running: badge.checking
                    from: 0
                    to: 360
                    duration: 900
                    loops: Animation.Infinite
                }

                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: "transparent"
                    border.width: 2
                    border.color: Theme.accentWash
                }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: -2
                    width: 6
                    height: 6
                    radius: 3
                    color: Theme.accent
                }
            }
        }

        Column {
            width: parent.width
            spacing: 5

            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: page.accepted ? "Authenticated" : "Authentication Required"
                color: Theme.fg
                font.family: Config.fonts.text
                font.pixelSize: 17
                font.weight: Font.DemiBold
            }

            Text {
                width: parent.width
                visible: !page.accepted
                horizontalAlignment: Text.AlignHCenter
                text: page.message
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                maximumLineCount: 6
                elide: Text.ElideRight
                lineHeight: 1.15
                color: Theme.soft
                font.family: Config.fonts.text
                font.pixelSize: 12
            }
        }

        // Whose password it is
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: page.account !== "" && !page.accepted
            width: who.width + 22
            height: 26
            radius: 13
            color: Theme.raised

            Row {
                id: who
                anchors.centerIn: parent
                spacing: 6

                Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "\u{F0004}"
                    color: Theme.accent
                    font.pixelSize: 14
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, 240)
                    text: page.account
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: Theme.fg
                    font.family: Config.fonts.text
                    font.pixelSize: 12
                    font.weight: Font.Medium
                }
            }
        }

        Rectangle {
            id: field
            visible: !page.accepted
            width: parent.width
            height: 44
            radius: 15
            color: Theme.row
            border.width: 1.5
            border.color: page.rejected ? Theme.red : page.waiting ? Theme.surface : Theme.accent
            transform: Translate { id: offset }

            Behavior on border.color {
                ColorAnimation { duration: 150 }
            }

            SequentialAnimation {
                id: shake
                NumberAnimation { target: offset; property: "x"; to: -8; duration: 50 }
                NumberAnimation { target: offset; property: "x"; to: 7; duration: 80 }
                NumberAnimation { target: offset; property: "x"; to: -4; duration: 70 }
                NumberAnimation { target: offset; property: "x"; to: 0; duration: 60 }
            }

            Icon {
                id: key
                x: 14
                anchors.verticalCenter: parent.verticalCenter
                text: "\u{F0306}"
                color: page.rejected ? Theme.red : Theme.muted
            }

            TextInput {
                id: password

                readonly property bool secret: !page.flow?.responseVisible

                anchors.fill: parent
                anchors.leftMargin: 40
                anchors.rightMargin: secret ? 44 : 14
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                focus: true
                readOnly: page.waiting
                echoMode: secret && !page.revealed ? TextInput.Password : TextInput.Normal
                color: Theme.fg
                selectionColor: Theme.accent
                font.family: Config.fonts.text
                font.pixelSize: 13
                font.letterSpacing: echoMode === TextInput.Password && text ? 2 : 0
                onAccepted: page.submit()

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !password.text
                    text: page.waiting ? (page.submitted ? "Checking..." : "") : (page.flow?.inputPrompt ?? "").replace(/:\s*$/, "") || "Password"
                    textFormat: Text.PlainText
                    color: Theme.faint
                    font: password.font
                }
            }

            Icon {
                anchors.right: parent.right
                anchors.rightMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                visible: password.secret && password.text !== ""
                text: page.revealed ? "\u{F0209}" : "\u{F0208}" // eye-off, eye
                color: eye.containsMouse ? Theme.fg : Theme.muted

                MouseArea {
                    id: eye
                    anchors.fill: parent
                    anchors.margins: -10
                    enabled: page.active
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: page.revealed = !page.revealed
                }
            }
        }

        // What is asked for, or what went wrong
        Text {
            // PAM's own message, for example about a fingerprint reader
            readonly property string info: page.flow?.supplementaryMessage || (page.rejected ? "That didn't work, try again" : "")

            visible: !page.accepted
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: info || page.action
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: page.rejected || info && page.flow.supplementaryIsError ? Theme.redText : info ? Theme.soft : Theme.faint
            font.family: Config.fonts.text
            font.pixelSize: 11
        }

        Row {
            visible: !page.accepted
            width: parent.width
            spacing: 8

            Button {
                width: (parent.width - parent.spacing) / 2
                text: "Cancel"
                onClicked: page.done()
            }
            Button {
                width: (parent.width - parent.spacing) / 2
                text: "Authenticate"
                primary: true
                opacity: page.waiting ? 0.5 : 1
                onClicked: page.submit()

                Behavior on opacity {
                    NumberAnimation { duration: 150 }
                }
            }
        }
    }
}
