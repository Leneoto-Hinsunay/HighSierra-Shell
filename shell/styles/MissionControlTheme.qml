pragma Singleton

import QtQuick

// Look of Mission Control (logical pixels): the desktop dimmed, a strip of Spaces along the
// top, the windows of the current Space laid out below it.
QtObject {
    readonly property color backdropColor: Qt.rgba(0.04, 0.05, 0.09, 0.50)

    // Strip of Spaces
    readonly property int stripTopMargin: 14
    readonly property int thumbHeight: 96
    readonly property int thumbGap: 18
    readonly property int thumbRadius: 4
    readonly property int labelHeight: 22
    readonly property int labelFontSize: 12
    readonly property color labelColor: "#ffffff"
    readonly property color thumbBorderColor: Qt.rgba(1, 1, 1, 0.35)
    readonly property color thumbCurrentBorderColor: "#ffffff"
    readonly property int thumbBorderWidth: 1
    readonly property int thumbCurrentBorderWidth: 3
    readonly property color thumbWindowColor: Qt.rgba(1, 1, 1, 0.78)
    readonly property color thumbWindowBorderColor: Qt.rgba(0, 0, 0, 0.35)
    readonly property color dropHighlightColor: "#5aa0ff"
    readonly property color addColor: Qt.rgba(1, 1, 1, 0.16)
    readonly property color addHoverColor: Qt.rgba(1, 1, 1, 0.28)
    readonly property int addFontSize: 34

    // Windows
    readonly property int areaMargin: 48
    readonly property int areaTopGap: 28
    readonly property int tileGap: 44
    readonly property real maxScale: 0.92
    readonly property int tileRadius: 6
    readonly property color tileFallbackColor: Qt.rgba(0.93, 0.93, 0.94, 0.95)
    readonly property color tileBorderColor: Qt.rgba(0, 0, 0, 0.40)
    readonly property color tileHoverBorderColor: Qt.rgba(1, 1, 1, 0.85)
    readonly property color tileSelectedBorderColor: "#4d90fe"
    readonly property int tileBorderWidth: 1
    readonly property int tileSelectedBorderWidth: 4
    readonly property int tileIconSize: 56
    readonly property int tileTitleFontSize: 13
    readonly property color tileTitleColor: "#ffffff"
    readonly property int tileTitleHeight: 24
    readonly property int closeButtonSize: 22
    readonly property color closeButtonColor: Qt.rgba(0.35, 0.35, 0.37, 0.92)
    readonly property color closeButtonHoverColor: Colors.trafficClose
    readonly property color thumbBackdropColor: Qt.rgba(0.1, 0.12, 0.2, 1)
    readonly property color closeGlyphColor: Colors.white
    readonly property int closeGlyphSize: 17
    readonly property real dragScale: 0.55
    // A press must move this far before it is a drag rather than a click.
    readonly property int dragThreshold: 8

    // Motion
    readonly property int openMs: 220
    readonly property int tileMs: 200
}
