import QtQuick
import Quickshell
import Quickshell.Wayland
import "../lib/prefs.js" as Logic
import "../services"

// Software dimming: a black layer over one screen, for a display that has no hardware brightness
// control (see services/DisplayBrightness.qml). Nothing is drawn, and no surface exists, at 100%.
// It takes no input. It is a layer-shell surface like the rest of the shell, so screenshots and screen
// recordings are darkened too, and the overlays that open later (Launchpad, Mission Control, menus)
// are drawn above it.
PanelWindow {
    id: root

    // Set by Variants.
    required property var modelData

    readonly property int level: DisplayBrightness.softLevel(modelData.name)

    screen: modelData
    visible: level < 100
    color: "transparent"

    // Cover the whole output, ignoring space reserved by panels.
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore

    // An empty region: every click goes to what is underneath.
    mask: Region {}

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "hs-dim"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Rectangle {
        anchors.fill: parent
        color: "black"
        opacity: Logic.softDimOpacity(root.level)
    }
}
