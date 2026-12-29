pragma Singleton

import QtQuick

// Look of System Preferences (logical pixels): High Sierra's light window with a unified
// toolbar. Estimates from memory of High Sierra, reviewed in the gallery (tests/visual) but not
// yet measured against reference screenshots: docs/PHASE8.md says which values are which.
QtObject {
    // The window has a fixed size: a compositor-side resize of a Quickshell window while it
    // is shown is not supported, so every pane scrolls inside this frame.
    readonly property int windowWidth: 720
    readonly property int windowHeight: 540
    readonly property int toolbarHeight: 54
    readonly property int pagePadding: 24

    readonly property color windowColor: "#ececec"
    readonly property color toolbarTopColor: "#ebebeb"
    readonly property color toolbarBottomColor: "#d3d3d3"
    readonly property color toolbarBorderColor: "#a9a9a9"
    readonly property color separatorColor: Qt.rgba(0, 0, 0, 0.14)

    readonly property color textColor: "#262626"
    readonly property color secondaryTextColor: "#6f6f6f"
    readonly property color disabledTextColor: "#a6a6a6"
    readonly property color accentColor: Colors.accent
    readonly property color onAccentTextColor: Colors.white
    readonly property color controlPressedColor: "#e2e2e2"
    readonly property color buttonColor: "#fafafa"
    readonly property color buttonPressedColor: "#dcdcdc"
    readonly property color clearButtonColor: "#b9b9b9"
    readonly property color previewBackdropColor: "#000000"
    readonly property color thumbBackdropColor: "#d8d8d8"
    readonly property color paneGridPressedColor: Qt.rgba(0, 0, 0, 0.12)
    readonly property color controlColor: Colors.white
    readonly property color controlBorderColor: "#b4b4b4"
    readonly property color boxColor: "#f7f7f7"

    readonly property color closeColor: Colors.trafficClose
    readonly property color minimizeColor: Colors.trafficMinimize
    readonly property color zoomColor: Colors.trafficZoom

    // Typography
    readonly property int fontSize: Typography.body
    readonly property int smallFontSize: Typography.small
    readonly property int titleFontSize: Typography.subheading
    readonly property int markFontSize: 11       // the glyph inside a traffic light, a check mark
    readonly property int arrowFontSize: 20      // the back / forward arrows

    // The grid of panes
    readonly property int iconSize: 52
    readonly property int cellWidth: 104
    readonly property int cellHeight: 92
    readonly property int sectionPadding: 12

    // Forms
    readonly property int labelWidth: 170
    readonly property int rowSpacing: 12
    readonly property int controlWidth: 260

    readonly property int fadeMs: 140
}
