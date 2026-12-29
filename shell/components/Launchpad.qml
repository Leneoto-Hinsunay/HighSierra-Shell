import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../lib/launchpad.js" as LaunchpadLogic
import "../../services"
import "../../styles"

// The Launchpad: a full-screen layer above everything, on the screen that was focused
// when it opened. One per screen (Variants); only that screen's shows. It takes the
// keyboard while open so typing searches at once.
Scope {
    id: root

    // Set by Variants.
    required property var modelData
    readonly property string screenName: modelData.name

    readonly property bool open: Overlays.launchpadOpen && Overlays.screenName === screenName
    // 0 = gone, 1 = fully shown; the window stays up while it fades out.
    property real progress: open ? 1 : 0
    Behavior on progress {
        NumberAnimation {
            duration: ShellConfig.reduceMotion ? 0 : LaunchpadTheme.openMs
            easing.type: Easing.OutCubic
        }
    }

    // Only worked out while showing: icon lookups for every installed application are not free.
    readonly property var apps: open || progress > 0
        ? LaunchpadLogic.buildApps(DesktopEntries.applications.values).map(app => Object.assign(app, { iconUrl: DockManager.iconUrl(app.icon) }))
        : []

    readonly property alias view: view

    onOpenChanged: {
        if (open)
            view.reset();
    }

    function launch(app) {
        DockManager.launch({ appId: app.id, entry: app.entry });
        Overlays.closeLaunchpad();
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
        WlrLayershell.namespace: "hs-launchpad"
        WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        // The compositor blurs what is behind this window; the tint darkens it.
        Rectangle {
            anchors.fill: parent
            color: LaunchpadTheme.backdropColor
            opacity: root.progress
        }

        LaunchpadView {
            id: view

            anchors.fill: parent
            focus: true
            apps: root.apps
            reduceMotion: ShellConfig.reduceMotion
            opacity: root.progress
            scale: LaunchpadTheme.openScale - (LaunchpadTheme.openScale - 1) * root.progress

            onLaunched: app => root.launch(app)
            onDismissed: Overlays.closeLaunchpad()
        }
    }
}
