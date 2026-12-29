pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "../lib/prefs.js" as Logic
import "../lib/finder.js" as FinderLogic

// The files that can be the wallpaper (pictures, animated GIFs and videos): the shell's own wallpapers folder and
// the user's Pictures and Videos folders (two levels deep). Scanned when the Desktop & Wallpaper pane opens.
Singleton {
    id: root

    readonly property string pictures: dirs.pictures
    readonly property string videos: dirs.videos
    readonly property var folders: [ShellConfig.dataRoot + "/wallpapers", dirs.pictures, dirs.videos]

    // [{ path, name }]; Logic.wallpaperKind(path) says whether one is a picture, a GIF or a video.
    property var list: []
    property bool scanning: false

    property var dirs: FinderLogic.parseUserDirs("", ShellConfig.home)

    readonly property alias scanner: scanner

    function scan() {
        root.scanning = true;
        scanner.running = false;
        scanner.command = Logic.wallpaperFindArgv(root.folders);
        scanner.running = true;
    }

    FileView {
        path: ShellConfig.xdgConfigHome + "/user-dirs.dirs"
        printErrors: false
        onLoaded: root.dirs = FinderLogic.parseUserDirs(text(), ShellConfig.home)
    }

    Process {
        id: scanner

        stdout: StdioCollector {
            onStreamFinished: {
                root.list = Logic.parseWallpapers(text);
                root.scanning = false;
            }
        }
    }
}
