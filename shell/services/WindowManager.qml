pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland

// QML front end of the in-compositor WindowManager (hypr/modules/window_manager.lua).
// Every behaviour is implemented once, in Lua; this singleton only forwards calls,
// so the Dock, Menu Bar and keyboard shortcuts always do exactly the same thing.
// Windows are identified by their HyprlandToplevel (or null for the active window).
Singleton {
    id: root

    readonly property string minimizedWorkspace: "special:minimized"
    readonly property string hiddenWorkspace: "special:hidden"

    // Lua literal for a JavaScript value.
    function luaLiteral(value) {
        if (value === undefined || value === null)
            return "nil";
        if (typeof value === "number" || typeof value === "boolean")
            return String(value);
        return "\"" + String(value).replace(/\\/g, "\\\\").replace(/"/g, "\\\"").replace(/\n/g, "\\n").replace(/\r/g, "\\r") + "\"";
    }

    // Window selector understood by Hyprland, or nil for the active window.
    //
    // The functions below that act on one window do nothing when they are given no window. Those
    // calls always name a window (a Dock item, a Mission Control tile, the active application);
    // when the window is gone by the time the call is made (it closed a moment ago) the reference
    // is null, and passing nil on to the compositor would act on the *active* window instead:
    // closing or hiding the wrong application.
    function selector(toplevel) {
        return toplevel ? "address:0x" + toplevel.address : null;
    }

    // Run `require("modules.window_manager").<name>(<args>)` inside the compositor.
    function call(name, args) {
        const list = (args || []).map(root.luaLiteral).join(", ");
        Hyprland.dispatch("function() require(\"modules.window_manager\")." + name + "(" + list + ") end");
    }

    function isMinimized(toplevel) {
        return !!toplevel && !!toplevel.workspace && toplevel.workspace.name === root.minimizedWorkspace;
    }

    function isHidden(toplevel) {
        return !!toplevel && !!toplevel.workspace && toplevel.workspace.name === root.hiddenWorkspace;
    }

    function close(toplevel) {
        if (!toplevel)
            return;
        root.call("close", [root.selector(toplevel)]);
    }

    function quitApp(toplevel) {
        if (!toplevel)
            return;
        root.call("quit_app", [root.selector(toplevel)]);
    }

    function minimize(toplevel) {
        if (!toplevel)
            return;
        root.call("minimize", [root.selector(toplevel)]);
    }

    function restore(toplevel) {
        if (!toplevel)
            return;
        root.call("restore", [root.selector(toplevel)]);
    }

    function minimizeApp(toplevel) {
        if (!toplevel)
            return;
        root.call("minimize_app", [root.selector(toplevel)]);
    }

    function hideApp(toplevel) {
        if (!toplevel)
            return;
        root.call("hide_app", [root.selector(toplevel)]);
    }

    function zoom(toplevel) {
        if (!toplevel)
            return;
        root.call("zoom", [root.selector(toplevel)]);
    }

    function toggleFullscreen(toplevel) {
        if (!toplevel)
            return;
        root.call("toggle_fullscreen", [root.selector(toplevel)]);
    }

    function toggleTiling(toplevel) {
        if (!toplevel)
            return;
        root.call("toggle_tiling", [root.selector(toplevel)]);
    }

    // where: left, right, top, bottom, top_left, top_right, bottom_left, bottom_right, center, restore
    function snap(where, toplevel) {
        if (!toplevel)
            return;
        root.call("snap", [where, root.selector(toplevel)]);
    }

    function activateApp(appId) {
        root.call("activate_app", [appId]);
    }

    function unhideApp(appId) {
        root.call("unhide_app", [appId]);
    }

    function showDesktop() {
        root.call("show_desktop", []);
    }
}
