pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "../lib/prefs.js" as Logic

// Keyboard, mouse and touchpad options (System Preferences). They are Hyprland `input`
// options, kept in ~/.config/highsierra/input-overrides.lua, which hypr/modules/input.lua
// loads at start-up; a change is also applied to the running compositor with `hyprctl eval`.
// Changes are written a moment after the last one, so dragging a slider is one write.
Singleton {
    id: root

    readonly property string path: ShellConfig.configDir + "/input-overrides.lua"

    // lib/prefs.js, INPUT_DEFAULTS: repeatRate, repeatDelay, pointerSpeed, naturalScroll,
    // scrollSpeed, tapToClick, secondaryClick, disableWhileTyping
    property var values: Logic.normalizeInput({})

    readonly property alias applier: applier
    readonly property alias saveTimer: saveTimer
    readonly property alias file: file

    // Change some options: `patch` holds the ones that change.
    function set(patch) {
        root.values = Logic.normalizeInput(Object.assign({}, root.values, patch));
        saveTimer.restart();
    }

    // Back to the shell's own defaults.
    function reset() {
        root.values = Logic.normalizeInput({});
        saveTimer.restart();
    }

    function flush() {
        saveTimer.stop();
        file.setText(Logic.inputFile(root.values));
        applier.running = false;
        applier.command = Logic.inputApplyArgv(root.values);
        applier.running = true;
    }

    Timer {
        id: saveTimer

        interval: 250
        onTriggered: root.flush()
    }

    FileView {
        id: file

        path: root.path
        printErrors: false
        watchChanges: true
        // Not while a change is waiting to be written: the file is older than what is shown.
        onLoaded: {
            if (!saveTimer.running)
                root.values = Logic.parseInputFile(file.text());
        }
        onFileChanged: reload()
    }

    Process {
        id: applier
    }
}
