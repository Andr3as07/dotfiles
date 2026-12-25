import QtQuick

// Takes the password. Never drawn, the lock screen's pill shows the dots.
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
    Component.onCompleted: text = Lock.password // typed while fading in

    Connections {
        target: Lock
        function onPasswordChanged() {
            if (input.text !== Lock.password) input.text = Lock.password;
        }
    }
}
