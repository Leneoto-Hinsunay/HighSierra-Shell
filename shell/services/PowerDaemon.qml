pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import "../lib/prefs.js" as Logic

// power-profiles-daemon (optional): the power profiles it detected on this computer and the one in use.
// The names and the number of profiles are the daemon's own and differ between computers, so they are
// read from it (busctl, lib/prefs.js) rather than assumed. System Preferences > Power Management shows
// them. `checked` is false until the first answer, so a note about a missing daemon does not flash up
// while the question is out.
Singleton {
    id: root

    property bool checked: false
    // The daemon answers and has at least one profile.
    property bool available: false
    // [{ id, label }], in the order the pane shows them.
    property var profiles: []
    // The id of the profile in use.
    property string active: ""

    readonly property alias reader: reader
    readonly property alias writer: writer

    // Ask the daemon again (System Preferences calls this when the Power Management pane opens).
    function refresh() {
        reader.running = false;
        reader.running = true;
    }

    // Switch to one of `profiles`. It shows at once; the daemon's answer, read when the change is
    // done, decides in the end (a refusal puts the old profile back).
    function setProfile(id) {
        if (!root.available || id === root.active)
            return;
        root.active = id;
        writer.running = false;
        writer.command = Logic.powerDaemonSetArgv(id);
        writer.running = true;
    }

    // The profile changed somewhere else (a key, powerprofilesctl, a program holding a mode). Quickshell
    // reports this for the standard names; any other change is seen the next time the pane opens.
    Connections {
        target: PowerProfiles

        function onProfileChanged() {
            root.refresh();
        }

        function onHasPerformanceProfileChanged() {
            root.refresh();
        }
    }

    Process {
        id: reader

        command: Logic.powerDaemonReadArgv()
        stdout: StdioCollector {
            onStreamFinished: {
                const result = Logic.parsePowerDaemon(text);
                root.available = result.available;
                root.profiles = result.profiles;
                // Not while a change is being made: what the daemon says is older than what is shown.
                if (!writer.running)
                    root.active = result.active;
                root.checked = true;
            }
        }
    }

    Process {
        id: writer

        onExited: root.refresh()
    }
}
