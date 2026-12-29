pragma Singleton

import QtQuick

// Look of the Launchpad (logical pixels). First estimates of High Sierra's Launchpad: the
// wallpaper blurred and darkened, a search pill at the top, a grid of icons, page dots.
// Estimates from memory of High Sierra, reviewed in the gallery (tests/visual) but not yet
// measured against reference screenshots: docs/PHASE8.md says which values are which.
QtObject {
    // Backdrop (the compositor blurs what is behind the window; this tints it)
    readonly property color backdropColor: Qt.rgba(0.05, 0.06, 0.1, 0.55)

    // The grid: how many cells fit is worked out from the screen (see lib/launchpad.js grid()).
    readonly property int cellWidth: 156
    readonly property int cellHeight: 150
    readonly property int iconSize: 96
    readonly property real gridWidthFraction: 0.82
    readonly property real gridHeightFraction: 0.66
    readonly property int minColumns: 3
    readonly property int maxColumns: 8
    readonly property int minRows: 2
    readonly property int maxRows: 5

    // Labels
    readonly property int labelFontSize: 13
    readonly property color labelColor: "#ffffff"
    readonly property color labelShadowColor: Qt.rgba(0, 0, 0, 0.6)
    readonly property int labelTopGap: 8

    // Selection and hover
    readonly property color selectionColor: Qt.rgba(1, 1, 1, 0.20)
    readonly property color hoverColor: Qt.rgba(1, 1, 1, 0.10)
    readonly property int selectionRadius: 14

    // Search pill
    readonly property int searchWidth: 240
    readonly property int searchHeight: 26
    readonly property int searchTopMargin: 40
    readonly property color searchColor: Qt.rgba(1, 1, 1, 0.20)
    readonly property color searchBorderColor: Qt.rgba(1, 1, 1, 0.38)
    readonly property color searchTextColor: "#ffffff"
    readonly property color searchPlaceholderColor: Qt.rgba(1, 1, 1, 0.65)
    readonly property int searchFontSize: 13
    readonly property string searchPlaceholder: "Search"

    // Page dots
    readonly property int dotSize: 8
    readonly property int dotGap: 14
    readonly property int dotsBottomMargin: 56
    readonly property color dotColor: Qt.rgba(1, 1, 1, 0.35)
    readonly property color dotActiveColor: "#ffffff"

    // Empty search
    readonly property int emptyFontSize: 22
    readonly property color emptyColor: Qt.rgba(1, 1, 1, 0.8)

    // Motion
    readonly property int openMs: 190
    readonly property int pageMs: 260
    readonly property real openScale: 1.08
    // Mouse-wheel page turns: one page per this many milliseconds at most.
    readonly property int wheelThrottleMs: 350
    // A drag must go this far (as a fraction of the width) to turn the page.
    readonly property real swipeFraction: 0.12
}
