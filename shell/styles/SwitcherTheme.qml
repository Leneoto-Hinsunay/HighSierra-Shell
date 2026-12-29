pragma Singleton

import QtQuick

// Look of the Application Switcher (logical pixels): a dark translucent panel with the
// applications in a row, the selected one lit, its name underneath.
QtObject {
    readonly property int iconSize: 88
    readonly property int cellPadding: 12
    readonly property int panelPadding: 16
    readonly property int panelRadius: 18
    readonly property color panelColor: Qt.rgba(0.16, 0.16, 0.17, 0.72)
    readonly property color panelBorderColor: Qt.rgba(1, 1, 1, 0.18)
    readonly property color selectionColor: Qt.rgba(1, 1, 1, 0.26)
    readonly property int selectionRadius: 12
    readonly property int labelFontSize: 14
    readonly property color labelColor: "#ffffff"
    readonly property int labelHeight: 30
    readonly property real hiddenOpacity: 0.55
    // The panel keeps this fraction of the screen width at most; more applications wrap to a new row.
    readonly property real maxWidthFraction: 0.9

    // A quick press-and-release of the shortcut switches without ever showing the panel.
    readonly property int showDelayMs: 130
    readonly property int fadeMs: 80
    // The switcher owns the keyboard while it is open. If nothing happens for this long
    // (the key release was missed), it closes by itself so the keyboard is never locked.
    readonly property int watchdogMs: 15000
}
