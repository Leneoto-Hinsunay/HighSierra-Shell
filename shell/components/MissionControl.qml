import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import "../../lib/missioncontrol.js" as MC
import "../../services"
import "../../styles"

// Mission Control: one full-screen layer per screen showing that screen's Spaces and the
// windows of its current Space, read from Hyprland. Every screen shows its own; the
// keyboard belongs to the screen that was focused when it opened.
Scope {
    id: root

    // Set by Variants.
    required property var modelData
    readonly property string screenName: modelData.name

    readonly property bool open: Overlays.missionControlOpen
    readonly property bool hasKeyboard: open && Overlays.screenName === screenName
    property real progress: open ? 1 : 0
    Behavior on progress {
        NumberAnimation {
            duration: ShellConfig.reduceMotion ? 0 : MissionControlTheme.openMs
            easing.type: Easing.OutCubic
        }
    }

    readonly property alias view: view

    readonly property var monitor: Hyprland.monitorFor(modelData)
    readonly property int currentSpaceId: monitor && monitor.activeWorkspace ? monitor.activeWorkspace.id : -1
    // This screen's rectangle in the compositor's coordinates (logical pixels).
    readonly property var screenRect: ({ x: modelData.x || 0, y: modelData.y || 0, width: modelData.width, height: modelData.height })

    // Every normal window Hyprland knows, as plain data. Minimized and hidden windows live
    // in special workspaces (negative ids), which are not Spaces, and are left out.
    function collect() {
        return Hyprland.toplevels.values.map(toplevel => {
            const info = toplevel.lastIpcObject || {};
            const appId = ApplicationManager.appIdOf(toplevel);
            const app = appId !== "" ? ApplicationManager.find(appId) : null;
            return {
                id: toplevel.address,
                address: toplevel.address,
                title: toplevel.title,
                appId: appId,
                iconUrl: DockManager.iconUrl(app ? app.icon : appId.toLowerCase()),
                x: info.at ? info.at[0] : 0,
                y: info.at ? info.at[1] : 0,
                width: info.size ? info.size[0] : 0,
                height: info.size ? info.size[1] : 0,
                spaceId: toplevel.workspace ? toplevel.workspace.id : -1,
                monitorName: toplevel.monitor ? toplevel.monitor.name : "",
                ref: toplevel
            };
        }).filter(window => window.spaceId > 0);
    }

    readonly property var allWindows: open ? collect() : []

    readonly property var spaces: {
        const list = monitor ? WorkspaceManager.spacesOf(monitor) : WorkspaceManager.spaces;
        return list.map(space => ({
            id: space.id,
            name: "Desktop " + space.id,
            current: space.id === currentSpaceId,
            windows: allWindows.filter(window => window.spaceId === space.id && window.monitorName === screenName)
        }));
    }

    readonly property var windows: MC.selectWindows(allWindows, {
        spaceId: currentSpaceId,
        monitorName: screenName,
        bandHeight: modelData.height / 3
    })

    // The window the click asked for comes forward; Mission Control closes.
    function activate(window) {
        WindowManager.restore(window.ref);
        Overlays.closeMissionControl();
    }

    function goToSpace(id) {
        WorkspaceManager.goTo(id);
        Overlays.closeMissionControl();
    }

    PanelWindow {
        screen: root.modelData
        color: "transparent"
        visible: root.open || root.progress > 0

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        exclusionMode: ExclusionMode.Ignore

        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "hs-mission-control"
        WlrLayershell.keyboardFocus: root.hasKeyboard ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        Rectangle {
            anchors.fill: parent
            color: MissionControlTheme.backdropColor
            opacity: root.progress
        }

        MissionControlView {
            id: view

            anchors.fill: parent
            focus: true
            opacity: root.progress
            monitor: root.screenRect
            spaces: root.spaces
            windows: root.windows
            wallpaper: WallpaperStills.current
            reduceMotion: ShellConfig.reduceMotion
            preview: previewComponent

            onWindowActivated: window => root.activate(window)
            onWindowClosed: window => WindowManager.close(window.ref)
            onSpaceSelected: id => root.goToSpace(id)
            onWindowDropped: (window, spaceId) => WorkspaceManager.moveWindowTo(window.ref, spaceId)
            onNewSpaceRequested: root.goToSpace(MC.nextSpaceId(WorkspaceManager.spaces.map(space => space.id)))
            onDismissed: Overlays.closeMissionControl()
        }

        // A picture of the window, from the compositor (hyprland-toplevel-export). A single
        // still frame unless live previews are switched on in shell.json.
        Component {
            id: previewComponent

            ScreencopyView {
                live: ShellConfig.missionControlLivePreviews
                paintCursor: false
            }
        }
    }

    onOpenChanged: {
        if (open && hasKeyboard)
            view.forceActiveFocus();
    }
}
