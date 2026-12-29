import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../services"
import "../../styles"

// Notification Center: a panel that slides in from the right edge, under the menu bar, on
// the screen that was focused when it opened. One per screen (Variants); only that
// screen's shows. The window covers the screen (transparent) so that a click anywhere
// outside the panel closes it, like on a Mac; the panel is the only visible part.
Scope {
    id: root

    // Set by Variants.
    required property var modelData
    readonly property string screenName: modelData.name

    readonly property bool open: Overlays.notificationCenterOpen && Overlays.screenName === screenName
    // 0 = gone, 1 = fully shown; the window stays up while it slides out.
    property real progress: open ? 1 : 0
    Behavior on progress {
        NumberAnimation {
            duration: ShellConfig.reduceMotion ? 0 : NotificationTheme.slideMs
            easing.type: Easing.OutCubic
        }
    }

    readonly property alias view: view

    onOpenChanged: {
        if (open) {
            view.reset();
            view.now = Date.now();
            view.today = new Date();
            view.forceActiveFocus();
        }
    }

    // The "5m ago" labels follow the clock while the panel is open.
    Timer {
        interval: 30000
        repeat: true
        running: root.open
        onTriggered: {
            view.now = Date.now();
            view.today = new Date();
        }
    }

    PanelWindow {
        screen: root.modelData
        color: "transparent"
        visible: root.open || root.progress > 0

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        exclusionMode: ExclusionMode.Ignore

        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "hs-notification-center"
        WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        // Outside the panel (this also covers the menu bar: clicking the menu bar button
        // while the panel is open closes it).
        MouseArea {
            anchors.fill: parent
            onClicked: Overlays.closeNotificationCenter()
        }

        Item {
            id: panel

            width: NotificationTheme.panelWidth
            y: MenuTheme.barHeight
            height: parent.height - y
            x: parent.width - width + (1 - root.progress) * width

            NotificationCenterView {
                id: view

                anchors.fill: parent
                focus: true
                groups: Notifications.groups
                doNotDisturb: Notifications.doNotDisturb
                reduceMotion: ShellConfig.reduceMotion

                onDoNotDisturbToggled: ShellConfig.setDoNotDisturb(!Notifications.doNotDisturb)
                onDismissItem: id => Notifications.dismiss(id)
                onDismissGroup: key => Notifications.dismissApp(key)
                onActivateItem: id => {
                    Notifications.activate(id);
                    Overlays.closeNotificationCenter();
                }
                onActionTriggered: (id, identifier) => Notifications.invokeAction(id, identifier)
                onCloseRequested: Overlays.closeNotificationCenter()
            }
        }
    }
}
