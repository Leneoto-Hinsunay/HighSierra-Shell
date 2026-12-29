pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import "."

// Spaces: Hyprland workspaces presented the way macOS presents Spaces.
// Special workspaces (minimized or hidden windows) are not Spaces.
Singleton {
    id: root

    // Numbered workspaces, in order.
    readonly property var spaces: Hyprland.workspaces.values.filter(workspace => workspace.id > 0).sort((a, b) => a.id - b.id)

    readonly property var focusedSpace: Hyprland.focusedWorkspace

    // Spaces that live on one monitor (a HyprlandMonitor).
    function spacesOf(monitor) {
        return root.spaces.filter(workspace => workspace.monitor === monitor);
    }

    function goTo(id) {
        WindowManager.call("space_goto", [id]);
    }

    function next() {
        WindowManager.call("space_step", [1]);
    }

    function previous() {
        WindowManager.call("space_step", [-1]);
    }

    function moveWindowTo(toplevel, id) {
        WindowManager.call("move_to_space", [id, WindowManager.selector(toplevel)]);
    }
}
