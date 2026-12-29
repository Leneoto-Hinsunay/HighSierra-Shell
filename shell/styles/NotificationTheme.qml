pragma Singleton

import QtQuick

// Look of banners and Notification Center (logical pixels). First estimates of High
// Sierra's: light banners at the top right; a dark translucent panel from the right edge.
// Estimates from memory of High Sierra, reviewed in the gallery (tests/visual) but not yet
// measured against reference screenshots: docs/PHASE8.md says which values are which.
QtObject {
    // Banners
    readonly property int bannerWidth: 344
    readonly property int bannerMinHeight: 62
    readonly property int bannerRadius: 7
    readonly property int bannerSpacing: 8
    readonly property int bannerEdgeMargin: 8
    readonly property int bannerTopGap: 6
    readonly property int cardPadding: 10
    readonly property int iconSize: 38
    readonly property color bannerColor: Qt.rgba(0.97, 0.97, 0.97, 0.95)
    readonly property color bannerBorderColor: Qt.rgba(0, 0, 0, 0.22)
    readonly property color bannerTextColor: Qt.rgba(0, 0, 0, 0.88)
    readonly property color bannerSecondaryTextColor: Qt.rgba(0, 0, 0, 0.58)
    readonly property color bannerButtonColor: Qt.rgba(0, 0, 0, 0.07)
    readonly property color bannerButtonHoverColor: Qt.rgba(0, 0, 0, 0.14)

    // Notification Center
    readonly property int panelWidth: 344
    readonly property int panelPadding: 12
    readonly property int panelRadius: 0
    readonly property color panelColor: Qt.rgba(0.13, 0.13, 0.14, 0.90)
    readonly property color panelBorderColor: Qt.rgba(1, 1, 1, 0.10)
    readonly property color panelTextColor: Qt.rgba(1, 1, 1, 0.92)
    readonly property color panelSecondaryTextColor: Qt.rgba(1, 1, 1, 0.55)
    readonly property color cardColor: Qt.rgba(1, 1, 1, 0.12)
    readonly property color cardHoverColor: Qt.rgba(1, 1, 1, 0.17)
    readonly property color separatorColor: Qt.rgba(1, 1, 1, 0.14)
    readonly property color tabActiveColor: Qt.rgba(1, 1, 1, 0.22)
    readonly property int tabHeight: 24
    readonly property int groupHeaderHeight: 26
    readonly property color accentColor: Colors.accent
    readonly property color todayColor: Colors.todayRed
    readonly property color dimDayColor: Qt.rgba(1, 1, 1, 0.3)
    readonly property color clearButtonColor: Qt.rgba(1, 1, 1, 0.18)
    readonly property color clearButtonHoverColor: Qt.rgba(1, 1, 1, 0.32)
    // A button on a card that sits in the dark Notification Center.
    readonly property color darkButtonColor: Qt.rgba(1, 1, 1, 0.14)
    readonly property color darkButtonHoverColor: Qt.rgba(1, 1, 1, 0.26)
    // The little x that removes a card from the Notification Center.
    readonly property color closeCircleColor: Qt.rgba(1, 1, 1, 0.65)
    readonly property color closeCircleHoverColor: Qt.rgba(1, 1, 1, 0.9)
    readonly property color closeCircleBorderColor: Qt.rgba(0, 0, 0, 0.35)
    readonly property color closeCircleGlyphColor: "#202020"
    readonly property int closeCircleGlyphSize: 12
    readonly property int clearGlyphSize: 13
    readonly property int initialFontSize: 18
    readonly property int emptyFontSize: 16
    readonly property int dayFontSize: Typography.heading
    readonly property int dateFontSize: Typography.subheading

    // Motion
    readonly property int slideMs: 240
    readonly property int bannerInMs: 260
}
