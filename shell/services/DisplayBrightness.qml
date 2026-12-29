pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "../lib/prefs.js" as Logic

// Brightness of the displays that the built-in backlight (Brightness.qml) does not cover.
// `methodFor(screenName)` says how a display is controlled:
//   "backlight"  the built-in panel, through brightnessctl (Brightness.qml, the slider at the top of Displays)
//   "ddc"        an external monitor that answers DDC/CI: its real brightness, through ddcutil
//   "software"   a dark layer over the screen (components/DimOverlay.qml); the fallback for everything else
//   "probing"    ddcutil is still looking at the monitors
// ddcutil is slow (a read or a write takes a fraction of a second, detecting a few seconds), so nothing here
// runs until System Preferences > Displays opens, and slider moves are throttled.
Singleton {
    id: root

    property bool probing: false
    property bool probed: false
    // "" or why no monitor could be controlled over DDC/CI: "missing" (no ddcutil), "i2c" (no access to
    // /dev/i2c-*) or "none" (no monitor answered). Only meaningful once `probed`.
    property string ddcProblem: ""
    // Screen name -> { bus, model, percent, max } for each monitor that answers DDC/CI.
    property var ddc: ({})

    // Software levels (screen name -> 20-100) that were moved but are not saved in shell.json yet.
    property var liveDim: ({})

    // Internal state of the probe and of the writes.
    property string probedScreens: ""
    property var detected: []
    property var readQueue: []
    property var readings: ({})
    property var pending: ({})

    readonly property alias detector: detector
    readonly property alias reader: reader
    readonly property alias writer: writer
    readonly property alias saveTimer: saveTimer
    readonly property alias persistTimer: persistTimer

    function screenNames() {
        const names = [];
        for (let i = 0; i < Quickshell.screens.length; i++)
            names.push(Quickshell.screens[i].name);
        return names;
    }

    function methodFor(name) {
        const internal = Logic.isInternalOutput(name);
        if (internal && Brightness.available)
            return "backlight";
        if (root.ddc[name] !== undefined)
            return "ddc";
        if (root.probing && !internal)
            return "probing";
        return "software";
    }

    // ---- what the Displays pane shows --------------------------------------------------------------------
    // The slider position (0-1) of a display, and what moving it does.
    function sliderValue(name) {
        const method = root.methodFor(name);
        if (method === "ddc")
            return root.ddc[name].percent / 100;
        if (method === "software")
            return Logic.softLevelToSlider(root.softLevel(name));
        return 0;
    }

    function moveSlider(name, value) {
        const method = root.methodFor(name);
        if (method === "ddc")
            root.setDdc(name, value * 100);
        else if (method === "software")
            root.setSoft(name, Logic.sliderToSoftLevel(value));
    }

    // ---- looking for monitors that answer DDC/CI -----------------------------------------------------------
    // Called when the Displays pane opens. The levels are read again every time (a monitor's own buttons can
    // change them); ddcutil is asked what is connected only when the screens changed since last time, or when
    // nothing worked because ddcutil or the i2c access was missing (the user may have fixed it since).
    function probe() {
        if (root.probing)
            return;
        const signature = root.screenNames().join(",");
        const retry = root.ddcProblem === "missing" || root.ddcProblem === "i2c";
        root.probing = true;
        watchdog.restart();
        root.readings = {};
        if (root.probed && !retry && signature === root.probedScreens) {
            root.readQueue = root.detected.map(display => display.bus);
            root.readNext();
            return;
        }
        root.probedScreens = signature;
        detector.running = false;
        detector.running = true;
    }

    function onDetected(text) {
        if (!root.probing)
            return;
        const result = Logic.parseDdcDetect(text);
        root.ddcProblem = result.problem;
        root.detected = result.displays;
        root.readQueue = result.displays.map(display => display.bus);
        root.readNext();
    }

    function readNext() {
        if (root.readQueue.length === 0) {
            root.finishProbe();
            return;
        }
        const bus = root.readQueue[0];
        root.readQueue = root.readQueue.slice(1);
        reader.running = false;
        reader.command = Logic.ddcGetArgv(bus);
        reader.running = true;
    }

    function onRead(text) {
        if (!root.probing)
            return;
        const result = Logic.parseDdcBrightness(text);
        if (result.ok) {
            const copy = Object.assign({}, root.readings);
            copy[result.bus] = result;
            root.readings = copy;
        }
        root.readNext();
    }

    function finishProbe() {
        const matched = Logic.matchDdcToScreens(root.detected, root.screenNames());
        const found = {};
        Object.keys(matched).forEach(name => {
            const display = matched[name];
            const reading = root.readings[display.bus];
            const before = root.ddc[name];
            if (reading)
                found[name] = { bus: display.bus, model: display.model, percent: reading.percent, max: reading.max };
            else if (before !== undefined && before.bus === display.bus)
                found[name] = before; // one failed read does not take the slider away
        });
        root.ddc = found;
        if (Object.keys(found).length === 0 && root.ddcProblem === "")
            root.ddcProblem = "none";
        root.probed = true;
        root.probing = false;
        watchdog.stop();
        root.dropStaleDim();
    }

    // ddcutil that never answers must not leave the pane waiting for ever.
    function abortProbe() {
        detector.running = false;
        reader.running = false;
        root.readQueue = [];
        root.probing = false;
    }

    // ---- DDC/CI writes -------------------------------------------------------------------------------------
    // The slider shows the new level at once; the monitor gets it at most every 350 ms, one write at a time
    // (two ddcutil processes on one I2C bus step on each other).
    function setDdc(name, percent) {
        const target = root.ddc[name];
        if (target === undefined)
            return;
        const value = Math.max(1, Math.min(100, Math.round(percent)));
        const next = Object.assign({}, root.ddc);
        next[name] = Object.assign({}, target, { percent: value });
        root.ddc = next;
        root.pending[name] = value;
        if (!saveTimer.running)
            saveTimer.start();
    }

    function flush() {
        if (writer.running) {
            saveTimer.restart();
            return;
        }
        let target = null;
        let percent = 0;
        Object.keys(root.pending).forEach(name => {
            if (target === null && root.ddc[name] !== undefined) {
                target = root.ddc[name];
                percent = root.pending[name];
                delete root.pending[name];
            } else if (root.ddc[name] === undefined) {
                delete root.pending[name];
            }
        });
        if (target === null)
            return;
        writer.command = Logic.ddcSetArgv(target.bus, percent, target.max);
        writer.running = true;
        if (Object.keys(root.pending).length > 0)
            saveTimer.restart();
    }

    // ---- software dimming ----------------------------------------------------------------------------------
    // The level of a display, 20-100 (100: not dimmed). DimOverlay draws it.
    function softLevel(name) {
        const live = root.liveDim[name];
        return Logic.clampSoftLevel(live !== undefined ? live : ShellConfig.displayDimLevels[name]);
    }

    function setSoft(name, level) {
        const next = Object.assign({}, root.liveDim);
        next[name] = Logic.clampSoftLevel(level);
        root.liveDim = next;
        persistTimer.restart();
    }

    function persistDim() {
        const merged = Object.assign({}, ShellConfig.displayDimLevels, root.liveDim);
        Object.keys(merged).forEach(name => {
            if (merged[name] >= 100)
                delete merged[name];
        });
        root.liveDim = {};
        ShellConfig.setValue("displayDim", merged);
    }

    // A display that has a hardware control must not keep an old software level on top of it (a monitor that
    // was dimmed by software before ddcutil was installed, a laptop whose brightnessctl was missing).
    function dropStaleDim() {
        if (root.probing)
            return;
        const merged = Object.assign({}, ShellConfig.displayDimLevels);
        const live = Object.assign({}, root.liveDim);
        let changed = false;
        root.screenNames().forEach(name => {
            if (root.methodFor(name) === "software")
                return;
            if (merged[name] !== undefined || live[name] !== undefined) {
                delete merged[name];
                delete live[name];
                changed = true;
            }
        });
        if (!changed)
            return;
        root.liveDim = live;
        ShellConfig.setValue("displayDim", merged);
    }

    Connections {
        target: Brightness

        function onAvailableChanged() {
            root.dropStaleDim();
        }
    }

    Timer {
        id: saveTimer

        interval: 350
        onTriggered: root.flush()
    }

    Timer {
        id: persistTimer

        interval: 500
        onTriggered: root.persistDim()
    }

    Timer {
        id: watchdog

        interval: 30000
        onTriggered: root.abortProbe()
    }

    Process {
        id: detector

        command: Logic.ddcDetectArgv()
        stdout: StdioCollector {
            onStreamFinished: root.onDetected(text)
        }
    }

    Process {
        id: reader

        stdout: StdioCollector {
            onStreamFinished: root.onRead(text)
        }
    }

    Process {
        id: writer
    }
}
