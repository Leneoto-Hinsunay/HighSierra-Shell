import QtQuick
import QtQuick.Shapes
import "../../styles"

// The Hyprland logo (the short mark: a drop with a split top) for the system menu, drawn as one
// shape that follows the text colour like the other menu bar glyphs.
//
// The outline is the official artwork from the Hyprland repository (assets/logo/header.svg), only
// moved to the origin and drawn in a single colour. "Hyprland" and its logo are registered
// trademarks of Hyprland Development: https://hypr.land/trademark-usage/ says what that allows.
Item {
    id: root

    property color color: MenuTheme.barTextColor
    // Height in pixels; the width follows the proportions of the logo.
    property real markHeight: 15

    // Size of the artwork that `path` below is drawn in.
    readonly property real sourceWidth: 241.33
    readonly property real sourceHeight: 312.91

    implicitWidth: markHeight * sourceWidth / sourceHeight
    implicitHeight: markHeight
    width: implicitWidth
    height: implicitHeight

    Shape {
        // Kept in artwork units and scaled down into the item (top left corner is the origin).
        width: root.sourceWidth
        height: root.sourceHeight
        transform: Scale {
            xScale: root.width / root.sourceWidth
            yScale: root.height / root.sourceHeight
        }
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: root.color
            strokeColor: "transparent"

            PathSvg {
                path: "M 229.56,144.76 C 220.47,124.2 207.14,105.05 194.27,86.54 C 191.89,83.13 189.65,79.9 187.43,76.67 C 184.28,72.07 180.01,66.18 175.07,59.36 C 163.78,43.77 146.15,19.74 134.23,0 L 134.23,49.42 C 146.51,67.04 158.43,82.91 164.80,92.2 C 178.74,112.53 194.89,134.2 204.47,155.86 C 233.25,220.99 192.77,284.71 122.42,285.47 L 121.16,285.47 C 120.98,285.47 120.81,285.47 120.63,285.47 C 120.45,285.47 120.28,285.47 120.10,285.47 L 118.84,285.47 C 48.49,284.71 8.00,220.99 36.79,155.86 C 46.37,134.19 62.51,112.53 76.46,92.2 C 82.82,82.92 94.74,67.04 107.03,49.42 L 107.03,0 C 95.11,19.75 77.48,43.78 66.19,59.36 C 61.25,66.17 56.98,72.06 53.83,76.67 C 51.61,79.9 49.37,83.12 46.99,86.54 C 34.11,105.06 20.78,124.21 11.70,144.76 C 2.87,164.73 -0.99,185.14 0.21,205.41 C 1.37,225.06 7.49,243.98 17.89,260.14 C 28.17,276.11 42.63,289.35 59.70,298.43 C 77.34,307.8 97.14,312.68 118.57,312.91 C 119.09,312.91 119.60,312.91 120.13,312.91 C 120.31,312.91 120.48,312.91 120.66,312.91 C 120.84,312.91 121.01,312.91 121.19,312.91 C 121.71,312.91 122.22,312.91 122.75,312.91 C 144.18,312.68 163.98,307.81 181.62,298.43 C 198.69,289.35 213.14,276.11 223.43,260.14 C 233.83,243.98 239.95,225.06 241.11,205.41 C 242.31,185.14 238.44,164.73 229.62,144.76 Z"
            }
        }
    }
}
