pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Session actions behind the system menu: sleep, restart, shut down, lock, log out and
// force quit. Destructive ones ask for confirmation first (see ConfirmDialog.qml).
Singleton {
    id: root

    readonly property string userName: Quickshell.env("USER") ? Quickshell.env("USER") : ""

    // What this machine can do, found at start-up.
    property bool canSystemctl: false
    property bool canLock: false
    // System Preferences is installed (its launcher exists).
    property bool canPreferences: false

    // "About This Computer" is showing.
    property bool aboutOpen: false

    // The confirmation shown to the user, or null:
    // { title, message, confirmText, action: function }
    property var pending: null

    function confirm(title, message, confirmText, action) {
        root.pending = { title: title, message: message, confirmText: confirmText, action: action };
    }

    function accept() {
        const request = root.pending;
        root.pending = null;
        if (request)
            request.action();
    }

    function cancel() {
        root.pending = null;
    }

    // Open System Preferences, at a pane when `pane` names one (lib/prefs.js: normalizePane).
    function openPreferences(pane) {
        if (!root.canPreferences)
            return;
        const argv = [ShellConfig.preferencesLauncher];
        if (pane)
            argv.push(pane);
        Quickshell.execDetached(argv);
    }

    function sleep() {
        if (root.canSystemctl)
            Quickshell.execDetached(["systemctl", "suspend"]);
    }

    function requestRestart() {
        root.confirm("Are you sure you want to restart your computer now?",
                     "Applications will be closed and unsaved changes may be lost.", "Restart",
                     () => Quickshell.execDetached(["systemctl", "reboot"]));
    }

    function requestShutdown() {
        root.confirm("Are you sure you want to shut down your computer now?",
                     "Applications will be closed and unsaved changes may be lost.", "Shut Down",
                     () => Quickshell.execDetached(["systemctl", "poweroff"]));
    }

    function requestLogout() {
        root.confirm("Are you sure you want to quit all applications and log out now?",
                     "Unsaved changes may be lost.", "Log Out",
                     () => Quickshell.execDetached(["sh", "-c",
                         "command -v hyprshutdown >/dev/null 2>&1 && exec hyprshutdown; exec hyprctl dispatch 'hl.dsp.exit()'"]));
    }

    function lock() {
        // One lock screen only: a second press (or a repeated key) must not start another.
        if (root.canLock)
            Quickshell.execDetached(["sh", "-c", "pgrep -x hyprlock >/dev/null 2>&1 || exec hyprlock"]);
    }

    // pid of an application, from the first window Hyprland reports for it (0 if unknown).
    function pidOf(app) {
        if (!app || !app.windows || app.windows.length === 0)
            return 0;
        const info = app.windows[0].lastIpcObject;
        return info && Number.isInteger(info.pid) ? info.pid : 0;
    }

    function requestForceQuit(app) {
        const pid = root.pidOf(app);
        if (pid <= 1)
            return;
        root.confirm("Do you want to force " + app.name + " to quit?",
                     "You will lose any unsaved changes.", "Force Quit",
                     () => Quickshell.execDetached(["kill", "-KILL", String(pid)]));
    }

    // For tests.
    readonly property alias detector: detector

    Process {
        id: detector

        command: ["sh", "-c", "command -v systemctl >/dev/null 2>&1 && echo systemctl; command -v hyprlock >/dev/null 2>&1 && echo hyprlock; [ -x \"$1\" ] && echo preferences; true", "sh", ShellConfig.preferencesLauncher]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const found = text.split("\n");
                root.canSystemctl = found.indexOf("systemctl") >= 0;
                root.canLock = found.indexOf("hyprlock") >= 0;
                root.canPreferences = found.indexOf("preferences") >= 0;
            }
        }
    }
}
