pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam

// Whether the screen is locked, and the password check that unlocks it.
// LockScreen draws it. The compositor keeps everything hidden, even if Motu crashes.
Singleton {
    id: root

    // Remembered outside of Motu, so it is still locked after a reload or a restart
    property bool locked: marker.text().trim() === "1"
    property bool secure: false // the compositor confirmed that nothing else is visible
    property string password // typed so far, the same on all monitors
    property bool checking: false
    property bool rejected: false
    property bool accepted: false // about to unlock
    signal shake

    function lock() {
        if (locked) return;
        password = "";
        checking = rejected = accepted = false;
        marker.setText("1");
        locked = true;
    }
    function submit() {
        if (!locked || !password || checking || accepted) return;
        rejected = false;
        checking = true;
        if (!pam.start()) fail();
    }
    function fail() {
        password = "";
        checking = false;
        rejected = true;
        shake();
    }

    onPasswordChanged: if (password) rejected = false
    onLockedChanged: Quickshell.watchFiles = !locked // no reloads in between
    Component.onCompleted: Quickshell.watchFiles = !locked

    PamContext {
        id: pam
        config: "login"
        onPamMessage: {
            if (!responseRequired) return;
            respond(root.password);
            root.password = "";
        }
        // This is the only way out
        onCompleted: result => {
            if (result !== PamResult.Success) return root.fail();
            root.password = "";
            root.checking = false;
            root.accepted = true;
            leave.start();
        }
    }

    // Shows the open lock for a moment
    Timer {
        id: leave
        interval: 650
        onTriggered: {
            marker.setText("0");
            root.locked = false;
            root.accepted = false;
        }
    }

    FileView {
        id: marker
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/motu-locked"
        blockLoading: true
        blockWrites: true
        printErrors: false // doesn't exist before the first time
    }
}
