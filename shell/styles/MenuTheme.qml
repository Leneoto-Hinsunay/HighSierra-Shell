pragma Singleton

import QtQuick

// Look of the menu bar, dropdown menus and popovers (logical pixels, light appearance).
// Estimates from memory of High Sierra, reviewed in the gallery (tests/visual) but not yet
// measured against reference screenshots: docs/PHASE8.md says which values are which.
// Deliberately a plain QtObject (not a
// Quickshell Singleton) so the components that use it can be tested without Quickshell.
QtObject {
    // Typography (see Typography.qml; kept here because every component already reads it here).
    readonly property string fontFamily: Typography.family
    readonly property int fontSize: Typography.body
    readonly property int smallFontSize: Typography.small

    // Menu bar
    readonly property int barHeight: 22
    readonly property color barColor: Qt.rgba(0.93, 0.93, 0.93, 0.80)
    readonly property color barBorderColor: Qt.rgba(0, 0, 0, 0.22)
    readonly property color barTextColor: Qt.rgba(0, 0, 0, 0.88)
    readonly property color barTextDisabledColor: Qt.rgba(0, 0, 0, 0.35)
    readonly property color barHoverColor: Qt.rgba(0, 0, 0, 0.06)
    readonly property color barOpenColor: Qt.rgba(0, 0, 0, 0.72)
    readonly property color barOpenTextColor: Colors.white
    readonly property int barTitlePadding: 9
    readonly property int barIndicatorPadding: 7
    readonly property int barEdgePadding: 4

    // Dropdown menus
    readonly property color menuColor: Qt.rgba(0.95, 0.95, 0.95, 0.94)
    readonly property color menuBorderColor: Qt.rgba(0, 0, 0, 0.28)
    readonly property int menuRadius: 5
    readonly property int menuPaddingY: 4
    readonly property int minMenuWidth: 150
    readonly property int rowHeight: 20
    readonly property int separatorRowHeight: 9
    readonly property int checkColumnWidth: 20
    readonly property int rowPaddingRight: 14
    readonly property int shortcutGap: 28
    readonly property int submenuColumnWidth: 14
    readonly property color rowTextColor: Qt.rgba(0, 0, 0, 0.88)
    readonly property color rowDisabledTextColor: Qt.rgba(0, 0, 0, 0.35)
    readonly property color rowShortcutColor: Qt.rgba(0, 0, 0, 0.55)
    readonly property color rowHighlightColor: Colors.accent
    readonly property color rowHighlightTextColor: Colors.white
    readonly property color separatorColor: Qt.rgba(0, 0, 0, 0.16)

    // Popovers (indicators)
    readonly property int popoverWidth: 280
    readonly property int popoverPadding: 12
    readonly property color popoverSecondaryTextColor: Qt.rgba(0, 0, 0, 0.55)
    readonly property color controlTrackColor: Qt.rgba(0, 0, 0, 0.18)
    readonly property color controlFillColor: Colors.accent
    // Small controls in a popover or an alert: text field, push button, slider knob.
    readonly property color controlColor: Colors.white
    readonly property color controlBorderColor: Qt.rgba(0, 0, 0, 0.3)
    readonly property color controlPressedColor: "#d4d4d4"
    readonly property color onAccentTextColor: Colors.white
    readonly property int submenuArrowSize: 8

    // Alert sheets (components/dialog)
    readonly property color sheetColor: "#f4f4f4"
    readonly property color scrimColor: Qt.rgba(0, 0, 0, 0.3)
    readonly property int sheetTitleFontSize: Typography.title

    // "About This Computer" (components/dialog/AboutSheet.qml), laid out like KDE's Info Center.
    readonly property int aboutWidth: 500
    readonly property int aboutPadding: 24
    readonly property int aboutLogoSize: 80
    readonly property int aboutTitleFontSize: 20
    readonly property int aboutLabelWidth: 140
    readonly property int aboutColumnGap: 12
    readonly property int aboutSectionGap: 14
    readonly property int aboutRowGap: 5

    // Motion
    readonly property int popupFadeMs: 90
}
