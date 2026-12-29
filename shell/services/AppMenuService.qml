pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "../lib/menus.js" as Menus

// Global menu: runs the hs-appmenu daemon (the registrar applications publish their
// menu bars to) and exposes the menu of the focused window.
//
// Limit: only applications that register a menu have one (mostly Qt/KDE applications,
// and GTK applications with the appmenu module). For all others `menus` stays empty
// and the menu bar shows its own fallback menus.
//
// The daemon only runs when ~/.config/highsierra/global-menu exists (ShellConfig.globalMenu):
// owning the registrar name makes applications hide their own menu bar, and the ones that cannot
// publish to hs-appmenu (LibreOffice with the GTK3 backend on Wayland) would have no menu at all.
Singleton {
    id: root

    // The daemon is running and owns the registrar name.
    property bool ready: false
    // The daemon cannot work here (another registrar runs, or python-gobject is missing).
    property bool unavailable: false
    property string reason: ""

    // Window address the current `menus` belong to; "" when there is none.
    property string menuAddress: ""
    // [{ title, id, enabled, items }] as built by menus.js daemonMenus().
    property var menus: []

    // The last focus report, replayed when the daemon (re)starts.
    property var lastFocus: null
    property int restarts: 0

    // Start or stop the daemon to follow the global-menu flag.
    function applyFlag() {
        if (ShellConfig.globalMenu) {
            root.unavailable = false;
            root.restarts = 0;
            daemon.running = true;
        } else {
            restartTimer.stop();
            daemon.running = false;
            root.ready = false;
            root.menuAddress = "";
            root.menus = [];
        }
    }

    Component.onCompleted: root.applyFlag()

    Connections {
        target: ShellConfig

        function onGlobalMenuChanged() {
            root.applyFlag();
        }
    }

    function send(command) {
        if (daemon.running)
            daemon.write(JSON.stringify(command) + "\n");
    }

    // The focused window changed. `pid` may be -1 when it is not known yet.
    function focus(pid, address) {
        root.lastFocus = { cmd: "focus", pid: pid > 0 ? pid : null, address: address };
        root.send(root.lastFocus);
    }

    function activate(id) {
        root.send({ cmd: "activate", id: id });
    }

    // Some applications fill a menu in only when it is about to be shown.
    function aboutToShow(id) {
        root.send({ cmd: "about_to_show", id: id });
    }

    function handle(line) {
        let message;
        try {
            message = JSON.parse(line);
        } catch (e) {
            console.warn("hs-appmenu: unreadable line:", line);
            return;
        }

        switch (message.event) {
        case "ready":
            root.ready = true;
            root.restarts = 0;
            if (root.lastFocus)
                root.send(root.lastFocus);
            break;
        case "unavailable":
            root.unavailable = true;
            root.reason = message.reason || "";
            root.ready = false;
            root.menus = [];
            console.info("hs-appmenu unavailable:", root.reason);
            break;
        case "menu":
            root.menuAddress = message.address;
            root.menus = message.available ? Menus.daemonMenus(message.items, id => root.activate(id)) : [];
            break;
        case "error":
            console.warn("hs-appmenu:", message.message);
            break;
        default:
            break;
        }
    }

    // The daemon process (exposed so tests can see what was sent to it).
    readonly property alias daemonProcess: daemon

    Process {
        id: daemon

        command: ["python3", ShellConfig.dataRoot + "/bin/hs-appmenu"]
        running: false
        stdinEnabled: true

        stdout: SplitParser {
            onRead: data => root.handle(data)
        }

        onExited: (exitCode, exitStatus) => {
            root.ready = false;
            root.menus = [];
            // Start a daemon that ended again, ever more slowly while it keeps failing (3 s, 6 s,
            // 12 s ... 60 s), so a crash loop costs nothing and a daemon that failed once
            // (the session bus restarted, say) is back without anyone asking. "unavailable" is
            // final: nothing would change by trying again.
            if (ShellConfig.globalMenu && !root.unavailable) {
                root.restarts += 1;
                restartTimer.interval = Math.min(3000 * Math.pow(2, Math.min(root.restarts - 1, 5)), 60000);
                restartTimer.start();
            }
        }
    }

    Timer {
        id: restartTimer
        interval: 3000
        onTriggered: daemon.running = ShellConfig.globalMenu
    }
}
