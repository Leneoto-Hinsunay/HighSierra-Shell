pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import "../lib/dock.js" as DockLogic
import "../styles"

// What the Dock shows and what its items do.
//
//   pinned apps (the user's list, or sensible defaults) + other running apps
//   | separator |
//   minimized windows, Trash
//
// "Running" means "has a window": Hyprland only knows applications through their windows,
// so an application that is running without any window does not show as running.
Singleton {
    id: root

    // ---- applications ------------------------------------------------------------------------
    // Touching this makes bindings below re-evaluate when the desktop entries (re)load.
    readonly property var catalog: DesktopEntries.applications.values

    function lookup(id) {
        return DesktopEntries.byId(id) || DesktopEntries.heuristicLookup(id);
    }

    // An installed application by desktop entry id (or window class), or null.
    function resolve(id) {
        const entry = lookup(id);
        return entry ? { id: entry.id, name: entry.name, icon: entry.icon, entry: entry } : null;
    }

    // Every icon in the shell (Dock, Launchpad, Switcher, Mission Control) comes through here.
    // Names are looked up in the icon theme (KDE Breeze, see the IconTheme pragma in shell.qml).
    function iconUrl(name) {
        if (!name || name === "")
            return "";
        if (name.charAt(0) === "/") {
            // A path is not a URL: "#", "?" and "%" in a file name (a screenshot called "#1.png")
            // would cut the name short or be read as an escape.
            return "file://" + encodeURI(name).replace(/#/g, "%23").replace(/\?/g, "%3F");
        }
        // check = true: an empty string for a missing icon, so the caller draws its own tile.
        const candidates = DockLogic.iconCandidates(name);
        for (let i = 0; i < candidates.length; ++i) {
            const url = Quickshell.iconPath(candidates[i], true);
            if (url && url !== "")
                return url;
        }
        return "";
    }

    // The defaults use exact ids only, so an unrelated application is never pinned by a loose match.
    readonly property var defaultPinned: {
        const loaded = catalog;
        return DockLogic.defaultPinned(id => DesktopEntries.byId(id) !== null && DesktopEntries.byId(id) !== undefined);
    }
    readonly property var pinned: ShellConfig.dockPinned !== null ? ShellConfig.dockPinned : defaultPinned

    readonly property var running: ApplicationManager.applications.map(app => ({
        appId: app.appId,
        entryId: app.entry ? app.entry.id : "",
        name: app.name,
        icon: app.icon,
        windows: app.windows,
        active: app.active,
        hidden: app.hidden,
        minimizedCount: app.minimizedCount,
        entry: app.entry
    }))

    readonly property var minimized: Hyprland.toplevels.values
        .filter(window => WindowManager.isMinimized(window))
        .map(window => {
            const appId = ApplicationManager.appIdOf(window);
            const app = ApplicationManager.find(appId);
            return { address: window.address, ref: window, title: window.title, appId: appId, icon: app ? app.icon : "" };
        })

    // ---- applications that were just started (the bouncing icon) ---------------------------------
    property var launching: ({})
    readonly property var runningIds: running.reduce((ids, app) => ids.concat([app.appId, app.entryId]), [])

    onRunningIdsChanged: prune()

    function prune() {
        root.launching = DockLogic.pruneLaunching(root.launching, root.runningIds, Date.now(), DockTheme.launchTimeoutMs);
    }

    Timer {
        interval: 1000
        repeat: true
        running: Object.keys(root.launching).length > 0
        onTriggered: root.prune()
    }

    // ---- trash ---------------------------------------------------------------------------------------
    property bool trashFull: false

    function checkTrash() {
        trashProbe.running = true;
    }

    Process {
        id: trashProbe
        command: ["sh", "-c", "d=\"${XDG_DATA_HOME:-$HOME/.local/share}/Trash/files\"; if [ -n \"$(find \"$d\" -mindepth 1 -maxdepth 1 -print -quit 2>/dev/null)\" ]; then echo full; else echo empty; fi"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: root.trashFull = text.trim() === "full"
        }
    }

    // Nothing notifies when the trash changes, so look now and then.
    Timer {
        interval: 10000
        repeat: true
        running: true
        onTriggered: root.checkTrash()
    }

    // ---- the list ------------------------------------------------------------------------------------------
    readonly property var items: DockLogic.buildItems({
        pinned: pinned,
        running: running,
        resolve: id => root.resolve(id),
        iconUrl: name => root.iconUrl(name),
        minimized: minimized,
        launching: launching,
        trashFull: trashFull,
        launchpad: true
    })

    // ---- actions ---------------------------------------------------------------------------------------------
    function launch(item) {
        if (!item.entry)
            return;
        root.launching = DockLogic.markLaunching(root.launching, item.appId, Date.now());
        ApplicationManager.launch(item.entry);
    }

    // Click: bring a running application forward (restoring it if minimized or hidden),
    // start one that is not running, restore a minimized window, open the Trash or the Launchpad.
    function activate(item) {
        if (item.kind === "app") {
            if (item.running)
                ApplicationManager.activate(item.appId);
            else
                launch(item);
        } else if (item.kind === "minimized") {
            WindowManager.restore(item.ref);
        } else if (item.kind === "trash") {
            openTrash();
        } else if (item.kind === "launchpad") {
            Overlays.toggleLaunchpad();
        }
    }

    // Middle click: another window of the same application.
    function newWindow(item) {
        if (item.kind === "app" && item.entry)
            ApplicationManager.launch(item.entry);
    }

    function togglePin(item) {
        const id = item.entryId !== "" ? item.entryId : item.appId;
        const current = root.pinned.slice();
        const index = current.findIndex(p => DockLogic.normalizeId(p) === DockLogic.normalizeId(id)
            || DockLogic.normalizeId(p) === DockLogic.normalizeId(item.appId));
        if (index >= 0)
            current.splice(index, 1);
        else
            current.push(id);
        ShellConfig.setDockPinned(current);
    }

    function openTrash() {
        Quickshell.execDetached(["xdg-open", "trash:///"]);
    }

    function emptyTrash() {
        Session.confirm("Are you sure you want to permanently erase the items in the Trash?",
                        "You can\u2019t undo this action.", "Empty Trash",
                        () => {
                            Quickshell.execDetached(["gio", "trash", "--empty"]);
                            recheck.start();
                        });
    }

    Timer {
        id: recheck
        interval: 1500
        onTriggered: root.checkTrash()
    }

    // ---- context menus ------------------------------------------------------------------------------------------------
    function menuFor(item) {
        if (!item)
            return [];
        if (item.kind === "minimized") {
            return DockLogic.minimizedMenu({
                restore: () => WindowManager.restore(item.ref),
                close: () => WindowManager.close(item.ref)
            });
        }
        if (item.kind === "trash")
            return DockLogic.trashMenu(item.full, { open: () => root.openTrash(), empty: () => root.emptyTrash() });
        if (item.kind !== "app")
            return [];

        const actions = item.entry && item.entry.actions
            ? item.entry.actions.map(action => ({ name: action.name, run: () => action.execute() })) : [];
        return DockLogic.appMenu({
            item: item,
            actions: actions,
            windows: item.windows.map(window => ({
                title: window.title,
                active: window.activated,
                minimized: WindowManager.isMinimized(window),
                ref: window
            })),
            act: {
                open: () => root.activate(item),
                focusWindow: window => WindowManager.restore(window.ref),
                runAction: action => action.run(),
                togglePin: () => root.togglePin(item),
                hide: () => {
                    if (item.windows.length > 0)
                        WindowManager.hideApp(item.windows[0]);
                },
                show: () => WindowManager.unhideApp(item.appId),
                quit: () => ApplicationManager.quit(item.appId)
            }
        });
    }
}
