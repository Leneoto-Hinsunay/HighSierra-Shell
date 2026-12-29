import QtQuick
import "../../services"
import "../../styles"

// The Notification Center button, at the far right of the menu bar: a list icon (dimmed
// while Do Not Disturb is on). Opens and closes the panel.
MenuBarButton {
    id: root

    toggleOnClick: false
    horizontalPadding: MenuTheme.barIndicatorPadding + 2
    active: Overlays.notificationCenterOpen && Overlays.screenName === screenName

    onClicked: mouse => {
        if (mouse.button === Qt.LeftButton) {
            Overlays.toggleNotificationCenter();
        }
    }

    Glyph {
        kind: "notifications"
        color: root.textColor
        muted: Notifications.doNotDisturb
    }
}
