pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "../lib/finder.js" as FinderLogic

// "Finder" integration. The shell does not include a file manager; it finds the one the
// system uses for folders, gives it a Finder-style Go menu in the menu bar, and opens
// folders in it (through xdg-open, so whatever the system's default is).
Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")

    // Desktop entry id of the default file manager ("" until known or when there is none).
    property string defaultManager: ""

    // The user's folders (Desktop, Documents, ...).
    property var dirs: FinderLogic.parseUserDirs("", home)

    function isFinder(appId) {
        return FinderLogic.isFileManager(appId, root.defaultManager);
    }

    function openFolder(path) {
        Quickshell.execDetached(["xdg-open", path]);
    }

    // Items of the Go menu.
    readonly property var goMenu: FinderLogic.goMenu({
        home: root.home,
        dirs: root.dirs,
        act: {
            open: path => root.openFolder(path),
            applications: () => Overlays.openLaunchpad(),
            trash: () => DockManager.openTrash()
        }
    })

    Process {
        command: ["xdg-mime", "query", "default", "inode/directory"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: root.defaultManager = FinderLogic.parseDefaultManager(text)
        }
    }

    FileView {
        path: ShellConfig.xdgConfigHome + "/user-dirs.dirs"
        printErrors: false
        watchChanges: true
        onLoaded: root.dirs = FinderLogic.parseUserDirs(text(), root.home)
        onFileChanged: reload()
    }
}
