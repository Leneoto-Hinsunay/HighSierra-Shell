pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../lib/menus.js" as Menus

// The focused window's application and the menus the menu bar shows for it.
//
//   app name menu   Hide / Hide Others / Show All / Quit            (always the shell's own)
//   the app's menus from the global menu, when the app publishes one (see AppMenuService)
//   Window menu     Minimize / Zoom / Full Screen / arrange / Close / window list
//
// Applications without a global menu get just the app name menu and the Window menu;
// file managers also get a Go menu (see Finder).
Singleton {
    id: root

    readonly property var toplevel: Hyprland.activeToplevel
    readonly property string address: toplevel ? toplevel.address : ""
    readonly property int pid: toplevel && toplevel.lastIpcObject && Number.isInteger(toplevel.lastIpcObject.pid)
        ? toplevel.lastIpcObject.pid : -1
    readonly property string appId: toplevel ? ApplicationManager.appIdOf(toplevel) : ""
    readonly property var app: appId !== "" ? ApplicationManager.find(appId) : null

    // Name shown in bold at the start of the bar ("Desktop" when nothing is focused).
    readonly property string appName: app ? app.name : (toplevel ? toplevel.title : "Desktop")

    readonly property bool globalMenuReady: address !== "" && AppMenuService.menuAddress === address
        && AppMenuService.menus.length > 0

    // Tell the global-menu daemon which window has focus.
    readonly property string focusKey: pid + "/" + address
    onFocusKeyChanged: AppMenuService.focus(pid, address)
    Component.onCompleted: AppMenuService.focus(pid, address)

    // Actions behind the fallback menus. All of them go through the window manager.
    readonly property var actions: ({
        hideApp: () => WindowManager.hideApp(root.toplevel),
        hideOthers: () => {
            ApplicationManager.applications.forEach(other => {
                if (other.appId !== root.appId && !other.hidden && other.windows.length > 0)
                    WindowManager.hideApp(other.windows[0]);
            });
        },
        showAll: () => {
            ApplicationManager.applications.forEach(other => {
                if (other.hidden)
                    WindowManager.unhideApp(other.appId);
            });
        },
        quitApp: () => ApplicationManager.quit(root.appId),
        minimize: () => WindowManager.minimize(root.toplevel),
        zoom: () => WindowManager.zoom(root.toplevel),
        fullscreen: () => WindowManager.toggleFullscreen(root.toplevel),
        snap: where => WindowManager.snap(where, root.toplevel),
        restoreSize: () => WindowManager.snap("restore", root.toplevel),
        close: () => WindowManager.close(root.toplevel),
        focusWindow: window => WindowManager.restore(window.ref)
    })

    readonly property var shellMenus: Menus.fallbackMenus({
        app: app ? {
            appId: app.appId,
            name: app.name,
            hidden: app.hidden,
            windows: app.windows.map(w => ({
                title: w.title,
                active: w.activated,
                minimized: WindowManager.isMinimized(w),
                ref: w
            }))
        } : null,
        others: ApplicationManager.applications
            .filter(other => other.appId !== appId)
            .map(other => ({ appId: other.appId, hidden: other.hidden })),
        act: actions
    })

    // Everything the bar shows after the system menu: [{ id, title, items, bold, enabled,
    // fromApplication, aboutToShowId }]. Empty when no application is focused.
    readonly property var menus: {
        if (shellMenus.length === 0)
            return [];

        const list = [{ id: "app:0", title: shellMenus[0].title, items: shellMenus[0].items, bold: true,
                        enabled: true, fromApplication: false, aboutToShowId: null }];
        let next = 1;
        if (globalMenuReady) {
            AppMenuService.menus.forEach(menu => {
                list.push({ id: "app:" + next, title: menu.title, items: menu.items, bold: false,
                            enabled: menu.enabled, fromApplication: true, aboutToShowId: menu.id });
                next += 1;
            });
        }
        // A file manager gets a Finder-style Go menu, unless it publishes one itself.
        if (Finder.isFinder(appId) && !(globalMenuReady && AppMenuService.menus.some(menu => menu.title === "Go"))) {
            list.push({ id: "app:" + next, title: "Go", items: Finder.goMenu, bold: false,
                        enabled: true, fromApplication: false, aboutToShowId: null });
            next += 1;
        }
        // The shell's Window menu, unless the application already has one.
        if (!(globalMenuReady && AppMenuService.menus.some(menu => menu.title === "Window"))) {
            list.push({ id: "app:" + next, title: "Window", items: shellMenus[1].items, bold: false,
                        enabled: true, fromApplication: false, aboutToShowId: null });
        }
        return list;
    }

    // Left-to-right order of every menu in the bar, for Left/Right navigation.
    readonly property var menuOrder: ["system"].concat(menus.map(menu => menu.id))
}
