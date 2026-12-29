import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

// SPIKE 2b: for every Hyprland toplevel, show a live thumbnail (ScreencopyView),
// its workspace and minimized state, and a button that requests (un)minimize
// through wlr-foreign-toplevel-management.
//
// Run (inside Hyprland):  qs -p /ABSOLUTE/PATH/TO/scripts/spikes/02-toplevel-probe.qml
// Questions to answer:
//   1. Does a thumbnail still update after the window is moved to special:minimized?
//   2. Does "toggle minimized" trigger "window.minimize" in spike 2a?
//   3. Per the 0.57.2 source Hyprland never reports a minimized state over
//      wlr-foreign-toplevel, so "wlr minimized" should stay false; the shell must
//      derive minimized from the workspace name instead ("derived" below).
FloatingWindow {
    title: "hs-spike-toplevels"
    implicitWidth: 960
    implicitHeight: 600
    color: "#1e1e1e"

    Flow {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 12

        Repeater {
            model: Hyprland.toplevels

            Rectangle {
                id: card

                required property var modelData

                width: 300
                height: 250
                color: "#2c2c2c"
                radius: 6

                ScreencopyView {
                    x: 10
                    y: 10
                    width: 280
                    height: 160
                    captureSource: card.modelData.wayland
                    live: true
                }

                Text {
                    x: 10
                    y: 176
                    width: 280
                    elide: Text.ElideRight
                    color: "white"
                    font.pixelSize: 12
                    text: card.modelData.title
                }

                Text {
                    x: 10
                    y: 194
                    width: 280
                    elide: Text.ElideRight
                    color: "#aaaaaa"
                    font.pixelSize: 11
                    text: "workspace: " + (card.modelData.workspace ? card.modelData.workspace.name : "?")
                        + "  wlr minimized: " + (card.modelData.wayland ? card.modelData.wayland.minimized : "n/a")
                        + "  derived: " + (card.modelData.workspace && card.modelData.workspace.name === "special:minimized")
                }

                Rectangle {
                    x: 10
                    y: 214
                    width: 160
                    height: 26
                    radius: 4
                    color: "#3a6ea5"

                    Text {
                        anchors.centerIn: parent
                        color: "white"
                        font.pixelSize: 11
                        text: "toggle minimized"
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            const t = card.modelData.wayland;
                            if (t)
                                t.minimized = !t.minimized;
                        }
                    }
                }
            }
        }
    }
}
