pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "../lib/prefs.js" as Logic

// The still picture that stands for a wallpaper: the picture itself, the first frame of an animated GIF, or the
// poster frame of a video (made once by ffmpeg, kept in ~/.cache/highsierra). It is what Mission Control and the
// System Preferences thumbnails show, and what the desktop shows while a video loads, when animation is off, or
// when Qt Multimedia is not installed. Without ffmpeg a video has no still picture ("").
Singleton {
    id: root

    // Video path -> path of its poster picture, "" when none could be made.
    property var posters: ({})
    property bool ffmpegMissing: false
    // Qt Multimedia could not be loaded (set by Desktop.qml): videos then stay still pictures.
    property bool videoUnavailable: false

    readonly property string cacheDir: ShellConfig.cacheDir + "/wallpaper-posters"
    readonly property string wallpaperPath: ShellConfig.wallpaper
    // The still picture of the wallpaper in use, as a URL ("" while a poster is being made).
    readonly property string current: root.stillFor(root.wallpaperPath)

    // Internal: paths waiting for a poster, the ones ffmpeg is working on now.
    property var queue: []
    property var batch: []
    property bool making: false

    readonly property alias maker: maker
    readonly property alias batchTimer: batchTimer
    readonly property alias watchdog: watchdog

    onWallpaperPathChanged: root.request(root.wallpaperPath)
    Component.onCompleted: root.request(root.wallpaperPath)

    // The URL of the still picture of `path`, or "" (a video that has no poster yet or for good). Any other file
    // is tried as a picture, whatever its extension, as the desktop always did.
    function stillFor(path) {
        if (!path)
            return "";
        if (Logic.wallpaperKind(path) === "video") {
            const poster = root.posters[path];
            return poster ? Logic.fileUrl(poster) : "";
        }
        return Logic.fileUrl(path);
    }

    // Ask for the poster of a video. Asking again is harmless; many requests made together share one ffmpeg run.
    function request(path) {
        if (Logic.wallpaperKind(path) !== "video")
            return;
        if (root.posters[path] !== undefined || root.queue.indexOf(path) >= 0 || root.batch.indexOf(path) >= 0)
            return;
        root.queue = root.queue.concat([path]);
        batchTimer.restart();
    }

    function startBatch() {
        if (root.making || root.queue.length === 0)
            return;
        root.making = true;
        root.batch = root.queue.slice(0, 6);
        root.queue = root.queue.slice(6);
        watchdog.restart();
        maker.running = false;
        maker.command = Logic.posterArgv(root.cacheDir, root.batch);
        maker.running = true;
    }

    function onMade(text) {
        if (!root.making)
            return;
        const result = Logic.parsePosters(text);
        // The script names every video it was given, so an answer that names none of the current run's is the
        // late (usually empty) end of a run that was stopped: not an answer to this one.
        if (!result.missing && !root.batch.some(path => result.posters[path] !== undefined))
            return;
        const next = Object.assign({}, root.posters);
        root.batch.forEach(path => {
            // Without ffmpeg nothing is recorded, so the next request (the pane opening again, after the user
            // installed ffmpeg) tries again.
            if (!result.missing)
                next[path] = result.posters[path] !== undefined ? result.posters[path] : "";
        });
        root.ffmpegMissing = result.missing;
        root.posters = next;
        root.finishBatch();
    }

    function finishBatch() {
        watchdog.stop();
        root.batch = [];
        root.making = false;
        root.startBatch();
    }

    // ffmpeg that never ends must not stop the posters of every later video.
    function abortBatch() {
        maker.running = false;
        const next = Object.assign({}, root.posters);
        root.batch.forEach(path => next[path] = "");
        root.posters = next;
        root.finishBatch();
    }

    Timer {
        id: batchTimer

        interval: 60
        onTriggered: root.startBatch()
    }

    Timer {
        id: watchdog

        interval: 300000
        onTriggered: root.abortBatch()
    }

    Process {
        id: maker

        stdout: StdioCollector {
            onStreamFinished: root.onMade(text)
        }
    }
}
