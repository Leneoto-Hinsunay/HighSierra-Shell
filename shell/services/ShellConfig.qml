pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// User settings read from ~/.config/highsierra/shell.json.
// The file is optional; every value has a default. Changes on disk apply live.
Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")
    // Settings and flag files live in $XDG_CONFIG_HOME/highsierra (~/.config/highsierra by default);
    // hypr/modules/flags.lua and the scripts use the same folder.
    // $XDG_CONFIG_HOME itself (where user-dirs.dirs is, too).
    readonly property string xdgConfigHome: {
        const xdg = Quickshell.env("XDG_CONFIG_HOME");
        return xdg ? xdg : home + "/.config";
    }
    readonly property string configDir: xdgConfigHome + "/highsierra"
    readonly property string configPath: configDir + "/shell.json"
    readonly property string dataRoot: {
        const xdg = Quickshell.env("XDG_DATA_HOME");
        return (xdg ? xdg : home + "/.local/share") + "/highsierra";
    }

    // Files the shell can make again (the still pictures of video wallpapers): $XDG_CACHE_HOME/highsierra.
    readonly property string cacheDir: {
        const xdg = Quickshell.env("XDG_CACHE_HOME");
        return (xdg ? xdg : home + "/.cache") + "/highsierra";
    }

    readonly property string defaultWallpaper: dataRoot + "/wallpapers/sierra-ridge.jpg"

    // The System Preferences launcher (installed by install.sh); the Preferences entries of
    // the system menu and of the menu bar popovers are enabled only when it exists.
    readonly property string preferencesLauncher: dataRoot + "/bin/hs-preferences"

    // Absolute path of the wallpaper in use: a picture, an animated GIF or a video (wallpaperKind in
    // lib/prefs.js tells which).
    readonly property string wallpaper: adapter.wallpaper !== "" ? adapter.wallpaper : defaultWallpaper

    // GIF and video wallpapers move only when this is true; otherwise a still picture is shown.
    readonly property bool wallpaperAnimate: adapter.wallpaperAnimate

    // How the wallpaper fills the screen: "fill" (crop), "fit", "stretch" or "tile".
    readonly property string wallpaperFillName: ["fit", "stretch", "tile"].indexOf(adapter.wallpaperFill) >= 0 ? adapter.wallpaperFill : "fill"
    readonly property int wallpaperFillMode: {
        switch (adapter.wallpaperFill) {
        case "fit":
            return Image.PreserveAspectFit;
        case "stretch":
            return Image.Stretch;
        case "tile":
            return Image.Tile;
        default:
            return Image.PreserveAspectCrop;
        }
    }

    // Menu bar. All of these can be changed live by editing shell.json.
    readonly property bool clock24Hour: adapter.clock24Hour
    readonly property bool clockShowDate: adapter.clockShowDate
    readonly property bool clockShowSeconds: adapter.clockShowSeconds
    readonly property bool batteryShowPercentage: adapter.batteryShowPercentage

    // Dock. Edit shell.json, or use "Keep in Dock" in a Dock icon's menu for the pinned list.
    readonly property bool dockAutoHide: adapter.dockAutoHide
    readonly property bool dockMagnification: adapter.dockMagnification
    readonly property int dockIconSize: Math.max(32, Math.min(128, adapter.dockIconSize))
    readonly property real dockMaxScale: Math.max(1, Math.min(3, adapter.dockMaxScale))
    // Desktop entry ids in Dock order, or null when the user has not chosen (defaults apply).
    readonly property var dockPinned: Array.isArray(adapter.dockPinned) ? adapter.dockPinned : null

    // Mission Control: show live pictures of the windows instead of one still frame each.
    // Costs GPU time while it is open.
    readonly property bool missionControlLivePreviews: adapter.missionControlLivePreviews

    // Animations that move things (bounce, slide) are replaced by instant changes when the
    // file ~/.config/highsierra/reduce-motion exists (the Hyprland side reads the same file).
    property bool reduceMotion: false

    // Safe mode: no blur, no shadows, software cursor (the Hyprland side reads the file
    // ~/.config/highsierra/safe-mode when its configuration is loaded).
    property bool safeMode: false

    // Global menu (hs-appmenu): off unless the file ~/.config/highsierra/global-menu exists.
    // While the daemon runs it owns com.canonical.AppMenu.Registrar, and applications that find
    // that name HIDE their own in-window menu bar and export it instead (LibreOffice, GTK3 and Qt
    // apps with the KDE platform theme). GTK3 apps on Wayland export it in a form hs-appmenu cannot
    // read, so they end up with no menu bar at all. Hence it is opt-in.
    property bool globalMenu: false

    // Do Not Disturb: no notification banners while the file ~/.config/highsierra/do-not-disturb
    // exists. A flag file (like reduce-motion), so the shell (Notification Center) and System
    // Preferences can both switch it without overwriting each other's changes to shell.json.
    property bool doNotDisturb: false

    // Per-application notification settings, written by System Preferences:
    // { "<application key>": { style: "none" | "banners" | "alerts", center: true | false } }
    // (lib/notifications.js: styleFor, showInCenterFor).
    readonly property var notificationApps: adapter.notificationApps !== null && typeof adapter.notificationApps === "object"
        ? adapter.notificationApps : ({})

    // Software dimming of the displays that have no hardware brightness control, written by
    // System Preferences > Displays: { "<screen name>": 20-100 } (services/DisplayBrightness.qml).
    // A display that is not listed is not dimmed.
    readonly property var displayDimLevels: adapter.displayDim !== null && typeof adapter.displayDim === "object"
        ? adapter.displayDim : ({})

    // The raw settings object, for tests that need to change an option without a file.
    readonly property alias settings: adapter

    // A FileView cannot write into a folder that does not exist yet, and a fresh install has no
    // ~/.config/highsierra: without this, the first change made in System Preferences or the Dock
    // would be lost without a message (printErrors is off).
    Component.onCompleted: Quickshell.execDetached(["mkdir", "-p", root.configDir])

    function setDockPinned(list) {
        adapter.dockPinned = list;
        configFile.writeAdapter();
    }

    // Change one option of shell.json and save it. System Preferences uses this; every shell
    // component sees the change at once (and a second process sees it when the file reloads).
    function setValue(name, value) {
        adapter[name] = value;
        configFile.writeAdapter();
    }

    // Change what one application's notifications do: `patch` is { style } and/or { center }.
    function setNotificationApp(key, patch) {
        const map = Object.assign({}, root.notificationApps);
        map[key] = Object.assign({}, map[key] || {}, patch);
        adapter.notificationApps = map;
        configFile.writeAdapter();
    }

    // Create or delete a flag file in ~/.config/highsierra. The matching property above
    // follows when the file watcher sees the change, so it always shows the real state.
    function setFlag(name, on) {
        const dir = root.configDir;
        Quickshell.execDetached(["sh", "-c", on ? "mkdir -p \"$1\" && : > \"$1/$2\"" : "rm -f \"$1/$2\"", "sh", dir, name]);
    }

    function setDoNotDisturb(on) {
        root.setFlag("do-not-disturb", on);
    }

    function setGlobalMenu(on) {
        root.setFlag("global-menu", on);
    }

    function setReduceMotion(on) {
        root.setFlag("reduce-motion", on);
    }

    function setSafeMode(on) {
        root.setFlag("safe-mode", on);
    }

    // Make Hyprland read its configuration again (the flags above are read when it loads).
    function reloadCompositor() {
        Quickshell.execDetached(["sh", "-c", "sleep 0.4; hyprctl reload"]);
    }

    FileView {
        path: root.configDir + "/reduce-motion"
        printErrors: false
        watchChanges: true
        onLoaded: root.reduceMotion = true
        onLoadFailed: error => root.reduceMotion = false
        onFileChanged: reload()
    }

    FileView {
        path: root.configDir + "/safe-mode"
        printErrors: false
        watchChanges: true
        onLoaded: root.safeMode = true
        onLoadFailed: error => root.safeMode = false
        onFileChanged: reload()
    }

    FileView {
        path: root.configDir + "/global-menu"
        printErrors: false
        watchChanges: true
        onLoaded: root.globalMenu = true
        onLoadFailed: error => root.globalMenu = false
        onFileChanged: reload()
    }

    FileView {
        path: root.configDir + "/do-not-disturb"
        printErrors: false
        watchChanges: true
        onLoaded: root.doNotDisturb = true
        onLoadFailed: error => root.doNotDisturb = false
        onFileChanged: reload()
    }

    FileView {
        id: configFile

        path: root.configPath
        printErrors: false
        watchChanges: true
        onFileChanged: reload()

        JsonAdapter {
            id: adapter

            property string wallpaper: ""
            property string wallpaperFill: "fill"
            property bool wallpaperAnimate: true
            property bool clock24Hour: false
            property bool clockShowDate: false
            property bool clockShowSeconds: false
            property bool batteryShowPercentage: true
            property bool dockAutoHide: false
            property bool dockMagnification: true
            property int dockIconSize: 56
            property real dockMaxScale: 1.75
            property var dockPinned: null
            property bool missionControlLivePreviews: false
            property var notificationApps: ({})
            property var displayDim: ({})
        }
    }
}
