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

    // LockScreen fades to black before locking, and from the lock screen to the desktop after unlocking
    readonly property int fadeTime: 300
    property bool entering: false
    property bool leaving: false
    property int coveredScreens: 0

    function lock() {
        if (entering || locked && !accepted) return;
        leave.stop();
        gone.stop();
        password = "";
        checking = rejected = accepted = leaving = false;
        marker.setText("1");
        if (locked) return; // was about to unlock
        coveredScreens = 0;
        entering = true;
        latest.restart();
    }
    function covered() {
        if (++coveredScreens >= Quickshell.screens.length) finishLocking();
    }
    function finishLocking() {
        latest.stop();
        locked = true;
    }
    onSecureChanged: if (secure) entering = false

    // Locks at the latest now, whatever became of the fading
    Timer {
        id: latest
        interval: 800
        onTriggered: root.finishLocking()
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
    // No reloads in between
    readonly property bool busy: locked || entering || leaving
    onBusyChanged: Quickshell.watchFiles = !busy
    Component.onCompleted: {
        locked = locked; // from now on only set here, not by writing the marker
        Quickshell.watchFiles = !busy;
    }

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
            root.leaving = true; // drawn behind the lock already, so nothing flashes in between
            leave.start();
        }
    }

    // Shows the open lock for a moment
    Timer {
        id: leave
        interval: 550
        onTriggered: {
            marker.setText("0");
            root.locked = false;
            gone.start();
        }
    }
    // Faded out
    Timer {
        id: gone
        interval: root.fadeTime + 50
        onTriggered: {
            root.leaving = false;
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
