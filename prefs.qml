//@ pragma AppId org.highsierra.SystemPreferences
//@ pragma IconTheme breeze
import QtQuick
import Quickshell
import Quickshell.Io
import "components/prefs"

// System Preferences: a separate Quickshell application that shares the shell's styles and
// settings code. Start it with:  hs-preferences [pane]
// (which runs  qs -p <this file>). It must never use the notification daemon or other
// services of the running shell: tests/test_prefs_isolation.py checks that.
ShellRoot {
    PrefsWindow {
        id: window

        onCloseRequested: Qt.quit()
        Component.onCompleted: {
            const pane = Quickshell.env("HS_PREFS_PANE");
            if (pane)
                window.show(pane);
        }
    }

    // Used by hs-preferences when the application is already running:
    //   qs -p prefs.qml ipc call prefs show network
    IpcHandler {
        target: "prefs"

        function show(pane: string): void {
            window.show(pane);
        }

        function showAll(): void {
            window.showAll();
        }
    }
}
