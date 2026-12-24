pragma Singleton

import QtQuick
import Quickshell
import Quickshell.I3
import Quickshell.Services.Notifications

// The session's notification service
Singleton {
    id: root

    readonly property var list: [...server.trackedNotifications.values].reverse() // newest first
    property var popup: null // shown by the island right now
    property string popupScreen: ""
    property bool popupHeld: false // the mouse is on it

    // Closes the popup, the notification stays in the list
    function hidePopup() {
        const old = popup;
        popup = null;
        if (old?.transient) old.expire(); // asked not to be kept
    }
    function clear() {
        for (const n of list) n.dismiss();
    }
    function open(n) {
        const action = n.actions.find(a => a.identifier === "default");
        if (action) action.invoke(); // also dismisses it, unless it is resident
        else if (n === popup) hidePopup();
    }

    NotificationServer {
        id: server
        keepOnReload: true
        actionsSupported: true
        imageSupported: true

        onNotification: n => {
            n.tracked = true;
            n.closed.connect(() => {
                if (root.popup === n) root.popup = null;
            });
            if (n.lastGeneration) return; // kept from before a reload
            if (Settings.peace && n.urgency !== NotificationUrgency.Critical) {
                if (n.transient) n.expire();
                return;
            }
            if (root.popup) root.hidePopup();
            root.popupScreen = I3.focusedMonitor?.name ?? Quickshell.screens[0].name;
            root.popup = n;
            hide.restart();
        }
    }

    Timer {
        id: hide
        interval: Config.popups.notification * 1000
        onTriggered: if (!root.popupHeld) root.hidePopup()
    }
    onPopupHeldChanged: if (popup && !popupHeld) hide.restart()
}
