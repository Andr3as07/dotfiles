import QtQuick
import Quickshell

// Asks for the password when a program wants admin rights (polkit)
Panel {
    id: page

    property var flow: null // the current request
    // Copied, so the text stays while the page fades out after the request is gone
    property string message
    property string action
    property string account // whose password is needed, when it isn't yours
    readonly property bool waiting: flow !== null && !flow.isResponseRequired // for the password check
    // Not flow.failed: choosing the account counts as a failure there
    property bool submitted: false
    property bool rejected: false

    function submit() {
        if (!active || !flow?.isResponseRequired) return;
        submitted = true;
        rejected = false;
        flow.submit(password.text);
        password.clear();
    }

    Connections {
        target: page.flow
        function onAuthenticationFailed() {
            page.rejected = page.submitted;
            page.submitted = false;
        }
    }

    implicitWidth: 380
    implicitHeight: column.implicitHeight + 24
    onDone: flow?.cancelAuthenticationRequest()
    Keys.onEscapePressed: done()
    onActiveChanged: password.clear()
    onFlowChanged: {
        password.clear();
        submitted = false;
        rejected = false;
        if (!flow) return;
        message = flow.message;
        action = flow.actionId;
        // Any admin may confirm, and the first one is preselected. Prefer the current user.
        const me = flow.identities.find(i => !i.isGroup && i.string === Quickshell.env("USER"));
        account = me ? "" : flow.selectedIdentity?.string ?? "";
        if (me && flow.selectedIdentity !== me) flow.selectedIdentity = me;
    }

    component Button: Rectangle {
        id: button

        property alias text: label.text
        property bool primary: false
        signal clicked

        width: label.implicitWidth + 24
        height: 30
        radius: 11
        color: primary ? (area.containsMouse ? Theme.accentHover : Theme.accent) : area.containsMouse ? Theme.surface : Theme.raised

        Text {
            id: label
            anchors.centerIn: parent
            color: button.primary ? Theme.ink : Theme.fg
            font.family: "Inter"
            font.pixelSize: 12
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
        x: 14
        y: 12
        width: parent.width - 28
        spacing: 9

        Row {
            spacing: 9

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "\u{F0341}"
                color: Theme.accent
                font.family: "GeistMono Nerd Font"
                font.pixelSize: 17
            }

            Text {
                text: "Authentication Required"
                color: Theme.fg
                font.family: "Inter"
                font.pixelSize: 17
                font.weight: Font.Medium
            }
        }

        Text {
            width: parent.width
            text: page.message
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            maximumLineCount: 6
            elide: Text.ElideRight
            color: Theme.fg
            font.family: "Inter"
            font.pixelSize: 12
            font.weight: Font.Medium
        }

        Text {
            width: parent.width
            text: page.action
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: Theme.muted
            font.family: "Inter"
            font.pixelSize: 11
        }

        Rectangle {
            width: parent.width
            height: 36
            radius: 12
            color: Theme.row
            border.color: page.rejected ? Theme.red : password.text ? Theme.accent : Theme.surface

            TextInput {
                id: password
                anchors.fill: parent
                anchors.leftMargin: 11
                anchors.rightMargin: 11
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                focus: true
                readOnly: page.waiting
                echoMode: page.flow?.responseVisible ? TextInput.Normal : TextInput.Password
                color: Theme.fg
                selectionColor: Theme.accent
                font.family: "Inter"
                font.pixelSize: 12
                onAccepted: page.submit()

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !password.text
                    text: page.waiting ? (page.submitted ? "Checking..." : "") : (page.account ? page.account + ": " : "") + (page.flow?.inputPrompt || "Password:")
                    textFormat: Text.PlainText
                    color: Theme.faint
                    font: password.font
                }
            }
        }

        Item {
            width: parent.width
            height: 30

            Text {
                anchors.left: parent.left
                anchors.right: buttons.left
                anchors.rightMargin: 9
                anchors.verticalCenter: parent.verticalCenter
                // PAM's own message, for example about a fingerprint reader or a locked account
                text: page.flow?.supplementaryMessage || (page.rejected ? "That didn't work, try again" : "")
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: page.rejected || page.flow?.supplementaryIsError ? Theme.red : Theme.muted
                font.family: "Inter"
                font.pixelSize: 11
            }

            Row {
                id: buttons
                anchors.right: parent.right
                spacing: 6

                Button {
                    text: "Cancel"
                    onClicked: page.done()
                }
                Button {
                    text: "Authenticate"
                    primary: true
                    onClicked: page.submit()
                }
            }
        }
    }
}
