import QtQuick
import Quickshell
import Quickshell.Io
import "services"

// Command-line access to the shell, used by scripts and for debugging:
//   qs -c highsierra ipc show
//   qs -c highsierra ipc call apps list
//   qs -c highsierra ipc call windows act zoom
//   qs -c highsierra ipc call launchpad toggle
//   qs -c highsierra ipc call missioncontrol toggle
//   qs -c highsierra ipc call switcher next
//   qs -c highsierra ipc call notificationcenter toggle
//   qs -c highsierra ipc call notifications status
//   qs -c highsierra ipc call notifications donotdisturb toggle
Scope {
    IpcHandler {
        target: "apps"

        // JSON array describing the running applications.
        function list(): string {
            return JSON.stringify(ApplicationManager.applications.map(app => ({
                        appId: app.appId,
                        name: app.name,
                        icon: app.icon,
                        active: app.active,
                        hidden: app.hidden,
                        minimizedCount: app.minimizedCount,
                        windows: app.windows.map(window => ({
                                    address: window.address,
                                    title: window.title,
                                    workspace: window.workspace ? window.workspace.name : "",
                                    minimized: WindowManager.isMinimized(window)
                                }))
                    })));
        }

        function activate(appId: string): void {
            ApplicationManager.activate(appId);
        }

        function quit(appId: string): void {
            ApplicationManager.quit(appId);
        }
    }

    IpcHandler {
        target: "spaces"

        // JSON array of the Spaces: id, name, whether it is focused.
        function list(): string {
            return JSON.stringify(WorkspaceManager.spaces.map(space => ({
                        id: space.id,
                        name: space.name,
                        focused: space.focused,
                        monitor: space.monitor ? space.monitor.name : ""
                    })));
        }

        function goTo(id: int): void {
            WorkspaceManager.goTo(id);
        }

        function next(): void {
            WorkspaceManager.next();
        }

        function previous(): void {
            WorkspaceManager.previous();
        }
    }

    IpcHandler {
        target: "windows"

        // Run a window action on the active window.
        // name: close, quit_app, minimize, minimize_app, restore_last_minimized, hide_app, zoom,
        //       toggle_fullscreen, toggle_tiling, show_desktop, or snap_<position> such as
        //       snap_left, snap_restore.
        function act(name: string): void {
            const plain = ["close", "quit_app", "minimize", "minimize_app", "restore_last_minimized", "hide_app", "zoom", "toggle_fullscreen", "toggle_tiling", "show_desktop"];
            if (plain.indexOf(name) >= 0) {
                WindowManager.call(name, []);
            } else if (name.startsWith("snap_")) {
                WindowManager.call("snap", [name.substring(5)]);
            } else {
                console.warn("[HighSierra] windows act: unknown action", name);
            }
        }
    }

    IpcHandler {
        target: "launchpad"

        function toggle(): void {
            Overlays.toggleLaunchpad();
        }

        function open(): void {
            Overlays.openLaunchpad();
        }

        function close(): void {
            Overlays.closeLaunchpad();
        }
    }

    IpcHandler {
        target: "missioncontrol"

        function toggle(): void {
            Overlays.toggleMissionControl();
        }

        function open(): void {
            Overlays.openMissionControl();
        }

        function close(): void {
            Overlays.closeMissionControl();
        }
    }

    IpcHandler {
        target: "notificationcenter"

        function toggle(): void {
            Overlays.toggleNotificationCenter();
        }

        function open(): void {
            Overlays.openNotificationCenter();
        }

        function close(): void {
            Overlays.closeNotificationCenter();
        }
    }

    IpcHandler {
        target: "notifications"

        // JSON: Do Not Disturb, how many notifications wait in Notification Center, and the
        // list (newest first) with what each says.
        function status(): string {
            return JSON.stringify({
                doNotDisturb: Notifications.doNotDisturb,
                count: Notifications.count,
                notifications: Notifications.records.map(r => ({
                            id: r.id,
                            app: r.appName,
                            summary: r.summary,
                            body: r.body,
                            urgency: r.urgency
                        }))
            });
        }

        // mode: on, off or toggle.
        function donotdisturb(mode: string): void {
            if (mode === "on")
                ShellConfig.setDoNotDisturb(true);
            else if (mode === "off")
                ShellConfig.setDoNotDisturb(false);
            else if (mode === "toggle")
                ShellConfig.setDoNotDisturb(!Notifications.doNotDisturb);
            else
                console.warn("[HighSierra] notifications donotdisturb: expected on, off or toggle, got", mode);
        }

        function dismissAll(): void {
            Notifications.dismissAll();
        }
    }

    // The Application Switcher, for scripts and for keyboards that cannot use the
    // Hyprland shortcut: next/previous open it and move; commit switches, cancel closes.
    IpcHandler {
        target: "switcher"

        function next(): void {
            AppSwitcher.next();
        }

        function previous(): void {
            AppSwitcher.previous();
        }

        function commit(): void {
            AppSwitcher.commit();
        }

        function cancel(): void {
            AppSwitcher.cancel();
        }
    }
}
