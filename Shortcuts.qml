import QtQuick
import Quickshell
import Quickshell.Hyprland
import "services"

// The shortcuts Hyprland hands to the shell (hl.dsp.global("highsierra:<name>") in
// hypr/modules/binds.lua). The names here and there must match: tests/test_contract.py checks it.
Scope {
    GlobalShortcut {
        appid: "highsierra"
        name: "launchpad"
        description: "Show or hide the Launchpad"
        onPressed: Overlays.toggleLaunchpad()
    }

    GlobalShortcut {
        appid: "highsierra"
        name: "mission_control"
        description: "Show or hide Mission Control"
        onPressed: Overlays.toggleMissionControl()
    }

    GlobalShortcut {
        appid: "highsierra"
        name: "notification_center"
        description: "Show or hide Notification Center"
        onPressed: Overlays.toggleNotificationCenter()
    }

    GlobalShortcut {
        appid: "highsierra"
        name: "app_switcher_next"
        description: "Application Switcher: next application"
        onPressed: AppSwitcher.next()
    }

    GlobalShortcut {
        appid: "highsierra"
        name: "app_switcher_previous"
        description: "Application Switcher: previous application"
        onPressed: AppSwitcher.previous()
    }
}
