pragma Singleton

import QtQuick

// Look of the Dock (logical pixels): High Sierra's flat translucent Dock.
// Estimates from memory of High Sierra, reviewed in the gallery (tests/visual) but not yet
// measured against reference screenshots: docs/PHASE8.md says which values are which.
QtObject {
    // Geometry. The icon size and magnification come from ShellConfig at run time;
    // these are the structural constants.
    readonly property int gap: 6
    readonly property int horizontalPadding: 8
    readonly property int verticalPadding: 6
    readonly property int separatorWidth: 16
    readonly property int bottomMargin: 6
    readonly property int labelHeight: 30
    readonly property real magnifyRadius: 160
    // Icons are rasterised once at this size (largest Dock icon at 2x).
    readonly property int maxRasterSize: 224
    // A Dock with more items than fit shrinks its icons, but not below this (below it they stop
    // being usable); the space kept free at each end of the screen while it does.
    readonly property int minIconSize: 16
    readonly property int fitMargin: 12

    // Glass
    readonly property int glassRadius: 10
    readonly property color glassColor: Qt.rgba(1, 1, 1, 0.30)
    readonly property color glassBorderColor: Qt.rgba(1, 1, 1, 0.50)
    readonly property color glassShadowColor: Qt.rgba(0, 0, 0, 0.18)
    readonly property color separatorColor: Qt.rgba(0, 0, 0, 0.28)

    // Running indicator
    readonly property int dotSize: 4
    readonly property color dotColor: Qt.rgba(0, 0, 0, 0.75)
    readonly property color dotHaloColor: Qt.rgba(1, 1, 1, 0.7)

    // Name label above a hovered icon
    readonly property color labelColor: Qt.rgba(0.2, 0.2, 0.2, 0.92)
    readonly property color labelTextColor: Colors.white

    // A minimized window: the application's icon on a small window-shaped card.
    readonly property color minimizedCardColor: Qt.rgba(1, 1, 1, 0.82)
    readonly property color minimizedCardBorderColor: Qt.rgba(0, 0, 0, 0.35)
    readonly property color fallbackTextColor: Colors.white
    readonly property int hiddenFadeMs: 120
    readonly property int labelFontSize: 12

    // Motion
    readonly property int bounceHeight: 28
    readonly property int bounceDuration: 360
    readonly property int magnifyEaseMs: 110
    readonly property int slideMs: 230
    readonly property int autoHideDelayMs: 450
    readonly property int triggerHeight: 2
    readonly property int launchTimeoutMs: 15000
}
