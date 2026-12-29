pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "../lib/notifications.js" as Logic

// The applications that have sent a notification since the shell was first used, so that
// System Preferences > Notifications can list them (it can only configure what it has seen).
// The shell writes the list; System Preferences, a separate process, only reads it.
// Stored in ~/.local/state/highsierra/notification-apps.json.
Singleton {
    id: root

    readonly property string stateDir: {
        const xdg = Quickshell.env("XDG_STATE_HOME");
        return (xdg ? xdg : Quickshell.env("HOME") + "/.local/state") + "/highsierra";
    }

    // { "<app key>": { name, icon } }
    property var apps: ({})
    readonly property var list: Logic.appList(root.apps)

    // Remember an application. Writes the file only when something changed.
    function note(key, name, icon) {
        const known = root.apps[key];
        if (known && known.name === name && (known.icon === icon || icon === ""))
            return;
        const next = Object.assign({}, root.apps);
        next[key] = { name: name, icon: icon !== "" ? icon : (known ? known.icon : "") };
        root.apps = next;
        file.setText(Logic.serializeApps(next));
    }

    // For tests.
    readonly property alias file: file

    FileView {
        id: file

        path: root.stateDir + "/notification-apps.json"
        printErrors: false
        watchChanges: true
        onLoaded: root.apps = Logic.parseApps(file.text())
        onFileChanged: reload()
    }
}
