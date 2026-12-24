import QtQuick
import Quickshell.Services.Notifications

Panel {
    id: popup

    implicitHeight: card.implicitHeight + 12

    // Copied, so the text stays while the popup fades out after the notification is gone
    Connections {
        target: Notifs
        function onPopupChanged() {
            const n = Notifs.popup;
            if (!n) return;
            card.app = n.appName;
            card.title = n.summary;
            card.body = n.body;
            card.icon = card.iconOf(n);
            card.urgent = n.urgency === NotificationUrgency.Critical;
        }
    }

    NotificationCard {
        id: card
        x: 6
        y: 6
        width: parent.width - 12
        radius: 20
        base: "transparent"
        onClicked: if (popup.active) Notifs.open(Notifs.popup)
        onDismissed: if (popup.active) Notifs.popup.dismiss()
    }
}
