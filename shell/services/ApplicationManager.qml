pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import "."

// Running applications, derived from the windows Hyprland reports and matched to
// desktop entries. The list updates by itself whenever a window opens, closes,
// moves, changes title or changes focus.
//
// Limit: an application with no window is not listed. Hyprland only reports
// windows, so a process that keeps running without one cannot be seen here.
Singleton {
    id: root

    // [{ appId, name, icon, entry, windows: [HyprlandToplevel], active, hidden, minimizedCount }]
    readonly property var applications: root.computeApplications()

    function appIdOf(toplevel) {
        const info = toplevel.lastIpcObject;
        return info && info.class ? info.class : "";
    }

    function computeApplications() {
        const byId = {};
        const order = [];
        const toplevels = Hyprland.toplevels.values;

        for (let i = 0; i < toplevels.length; i++) {
            const toplevel = toplevels[i];
            const appId = root.appIdOf(toplevel);
            if (appId === "")
                continue;

            if (!byId[appId]) {
                const entry = DesktopEntries.heuristicLookup(appId);
                byId[appId] = {
                    appId: appId,
                    entry: entry,
                    name: entry ? entry.name : appId,
                    icon: entry ? entry.icon : "",
                    windows: [],
                    active: false,
                    hidden: false,
                    minimizedCount: 0
                };
                order.push(appId);
            }

            const app = byId[appId];
            app.windows.push(toplevel);
            if (toplevel.activated)
                app.active = true;
            if (WindowManager.isMinimized(toplevel))
                app.minimizedCount += 1;
            if (WindowManager.isHidden(toplevel))
                app.hidden = true;
        }

        return order.map(appId => byId[appId]).sort((a, b) => a.name.localeCompare(b.name));
    }

    function find(appId) {
        return root.applications.find(app => app.appId === appId) || null;
    }

    // Bring an application forward, or start it when it has no window.
    function activate(appId) {
        if (root.find(appId)) {
            WindowManager.activateApp(appId);
            return;
        }
        const entry = DesktopEntries.heuristicLookup(appId);
        if (entry)
            entry.execute();
    }

    function launch(entry) {
        if (entry)
            entry.execute();
    }

    function quit(appId) {
        const app = root.find(appId);
        if (app && app.windows.length > 0)
            WindowManager.quitApp(app.windows[0]);
    }
}
