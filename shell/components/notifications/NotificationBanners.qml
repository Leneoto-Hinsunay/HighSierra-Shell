import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import "../../services"
import "../../styles"

// Banners: the notifications that just arrived, stacked at the top right under the menu
// bar. One window per screen; only the focused screen shows them, and only while there is
// something to show (the window is the size of the stack, so it never covers anything else).
PanelWindow {
    id: root

    // Set by Variants.
    required property var modelData
    readonly property string screenName: modelData.name

    readonly property bool onFocusedScreen: Hyprland.focusedMonitor
        ? Hyprland.focusedMonitor.name === screenName
        : (Quickshell.screens.length > 0 && Quickshell.screens[0].name === screenName)

    screen: modelData
    color: "transparent"
    visible: Notifications.banners.length > 0 && onFocusedScreen && !Overlays.notificationCenterOpen

    anchors {
        top: true
        right: true
    }
    margins {
        top: MenuTheme.barHeight + NotificationTheme.bannerTopGap
        right: NotificationTheme.bannerEdgeMargin
    }
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: NotificationTheme.bannerWidth
    implicitHeight: Math.max(1, stack.height)

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "hs-notification-banner"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    readonly property alias stack: stack

    Column {
        id: stack

        width: NotificationTheme.bannerWidth
        spacing: NotificationTheme.bannerSpacing

        Repeater {
            model: Notifications.banners

            Item {
                id: slot

                required property var modelData

                width: NotificationTheme.bannerWidth
                height: card.height
                // A banner that has just arrived slides in; the others (re-created when
                // the stack changes) are already in place.
                readonly property bool fresh: Date.now() - modelData.time < 400 && !ShellConfig.reduceMotion

                NotificationCard {
                    id: card

                    record: slot.modelData
                    x: slot.fresh && !arrived ? NotificationTheme.bannerWidth + NotificationTheme.bannerEdgeMargin : 0
                    opacity: slot.fresh && !arrived ? 0 : 1
                    property bool arrived: false

                    Behavior on x {
                        enabled: slot.fresh
                        NumberAnimation {
                            duration: NotificationTheme.bannerInMs
                            easing.type: Easing.OutCubic
                        }
                    }
                    Behavior on opacity {
                        enabled: slot.fresh
                        NumberAnimation {
                            duration: NotificationTheme.bannerInMs
                        }
                    }

                    Component.onCompleted: arrived = true

                    onHoveredChanged: Notifications.holdBanner(record.id, hovered)
                    onActivated: Notifications.activate(record.id)
                    onCloseRequested: Notifications.hideBanner(record.id)
                    onActionTriggered: identifier => Notifications.invokeAction(record.id, identifier)
                }
            }
        }
    }
}
