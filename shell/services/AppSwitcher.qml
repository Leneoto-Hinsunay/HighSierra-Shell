pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../lib/switcher.js" as SwitcherLogic

// The Application Switcher (Cmd+Tab): which application is selected, and what happens
// when the shortcut's modifier is let go.
//
//   next / previous   first call opens the switcher with the previous (or least recent)
//                     application selected; further calls move the selection
//   commit            bring the selected application forward and close
//   cancel            close without switching
//
// The order is most recently used first, tracked here from the focus changes the shell
// sees. Applications that were already running when the shell started follow, by name.
Singleton {
    id: root

    // Application ids, most recently used first.
    property var mru: []

    // The switcher's list while it is open (frozen, so it does not shuffle under the
    // pointer), and the selected entry.
    property var entries: []
    property int index: -1

    readonly property bool open: Overlays.switcherOpen

    // Running applications in switcher order: [{ appId, name, iconUrl, hidden }].
    readonly property var running: SwitcherLogic.order(ApplicationManager.applications, root.mru).map(app => ({
        appId: app.appId,
        name: app.name,
        iconUrl: DockManager.iconUrl(app.icon),
        hidden: !!app.hidden
    }))

    function noteActive() {
        const toplevel = Hyprland.activeToplevel;
        if (toplevel)
            root.mru = SwitcherLogic.touch(root.mru, ApplicationManager.appIdOf(toplevel));
    }

    Connections {
        target: Hyprland

        function onActiveToplevelChanged() {
            root.noteActive();
        }
    }

    Component.onCompleted: root.noteActive()

    // With fewer than two applications there is nothing to switch to, and the switcher
    // (which takes the keyboard while it is open) is better not shown at all.
    function begin(reverse) {
        const list = root.running;
        if (list.length < 2)
            return;
        root.entries = list;
        root.index = SwitcherLogic.startIndex(list.length, reverse);
        Overlays.openSwitcher();
    }

    function next() {
        if (root.open)
            root.index = SwitcherLogic.step(root.index, root.entries.length, 1);
        else
            root.begin(false);
    }

    function previous() {
        if (root.open)
            root.index = SwitcherLogic.step(root.index, root.entries.length, -1);
        else
            root.begin(true);
    }

    function select(index) {
        if (root.open && index >= 0 && index < root.entries.length)
            root.index = index;
    }

    function commit() {
        if (!root.open)
            return;
        const entry = root.entries[root.index];
        Overlays.closeSwitcher();
        // An application that quit while the switcher was open must not be started again.
        if (entry && ApplicationManager.find(entry.appId))
            ApplicationManager.activate(entry.appId);
    }

    function cancel() {
        Overlays.closeSwitcher();
    }

    onOpenChanged: {
        if (!open) {
            root.entries = [];
            root.index = -1;
        }
    }
}
