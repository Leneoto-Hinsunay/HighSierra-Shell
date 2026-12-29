pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland

// Which full-screen overlay is showing: Launchpad, Mission Control, the Application
// Switcher or Notification Center. At most one at a time, like on a Mac: opening one closes
// the others and any open menu. The overlay windows read these flags; nothing else opens or closes them.
Singleton {
    id: root

    property bool launchpadOpen: false
    property bool missionControlOpen: false
    property bool switcherOpen: false
    property bool notificationCenterOpen: false

    // The screen that has the keyboard while an overlay is open: the focused monitor
    // when it opened. (Launchpad and the switcher appear on that screen only; Mission
    // Control covers every screen but only this one reads the keyboard.)
    property string screenName: ""

    readonly property bool anyOpen: launchpadOpen || missionControlOpen || switcherOpen || notificationCenterOpen

    function focusedScreenName() {
        const monitor = Hyprland.focusedMonitor;
        return monitor ? monitor.name : "";
    }

    function prepare() {
        MenuController.close();
        root.screenName = root.focusedScreenName();
    }

    // ---- Launchpad -------------------------------------------------------------------------------
    function openLaunchpad() {
        root.missionControlOpen = false;
        root.switcherOpen = false;
        root.notificationCenterOpen = false;
        root.prepare();
        root.launchpadOpen = true;
    }

    function closeLaunchpad() {
        root.launchpadOpen = false;
    }

    function toggleLaunchpad() {
        if (root.launchpadOpen)
            root.closeLaunchpad();
        else
            root.openLaunchpad();
    }

    // ---- Mission Control ---------------------------------------------------------------------------
    function openMissionControl() {
        root.launchpadOpen = false;
        root.switcherOpen = false;
        root.notificationCenterOpen = false;
        root.prepare();
        // The windows' positions are only as fresh as the last time they were asked for.
        Hyprland.refreshToplevels();
        Hyprland.refreshWorkspaces();
        Hyprland.refreshMonitors();
        root.missionControlOpen = true;
    }

    function closeMissionControl() {
        root.missionControlOpen = false;
    }

    function toggleMissionControl() {
        if (root.missionControlOpen)
            root.closeMissionControl();
        else
            root.openMissionControl();
    }

    // ---- Application Switcher (the list and the selection are in AppSwitcher) ------------------------------
    function openSwitcher() {
        root.launchpadOpen = false;
        root.missionControlOpen = false;
        root.notificationCenterOpen = false;
        root.prepare();
        root.switcherOpen = true;
    }

    function closeSwitcher() {
        root.switcherOpen = false;
    }

    // ---- Notification Center (a panel at the right edge; it shares the "one at a time" rule) --------
    function openNotificationCenter() {
        root.launchpadOpen = false;
        root.missionControlOpen = false;
        root.switcherOpen = false;
        root.prepare();
        root.notificationCenterOpen = true;
    }

    function closeNotificationCenter() {
        root.notificationCenterOpen = false;
    }

    function toggleNotificationCenter() {
        if (root.notificationCenterOpen)
            root.closeNotificationCenter();
        else
            root.openNotificationCenter();
    }

    function closeAll() {
        root.launchpadOpen = false;
        root.missionControlOpen = false;
        root.switcherOpen = false;
        root.notificationCenterOpen = false;
    }
}
