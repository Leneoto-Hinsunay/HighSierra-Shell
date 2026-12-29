pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "../lib/prefs.js" as Logic

// Display brightness through brightnessctl (optional; the brightness keys use it too).
// `available` is false on a desktop monitor or when brightnessctl is not installed.
Singleton {
    id: root

    property bool available: false
    // 0-100
    property int percent: 0

    readonly property alias reader: reader
    readonly property alias writer: writer
    readonly property alias saveTimer: saveTimer

    // Read the current level (System Preferences calls this when the Displays pane opens).
    function refresh() {
        reader.running = false;
        reader.running = true;
    }

    function set(value) {
        root.percent = Math.max(1, Math.min(100, Math.round(value)));
        saveTimer.restart();
    }

    function flush() {
        saveTimer.stop();
        writer.running = false;
        writer.command = Logic.brightnessSetArgv(root.percent);
        writer.running = true;
    }

    Timer {
        id: saveTimer

        interval: 120
        onTriggered: root.flush()
    }

    Process {
        id: reader

        command: ["brightnessctl", "-m"]
        stdout: StdioCollector {
            onStreamFinished: {
                const result = Logic.parseBrightness(text);
                root.available = result.available;
                if (result.available && !saveTimer.running)
                    root.percent = result.percent;
            }
        }
    }

    Process {
        id: writer
    }
}
