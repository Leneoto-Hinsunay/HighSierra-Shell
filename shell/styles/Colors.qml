pragma Singleton

import QtQuick

// Central colour palette. Components and themes read shared colours from here and never
// hardcode them (tests/test_phase8.py enforces this). Colours that belong to one part of
// the interface live in that part's theme (MenuTheme, DockTheme, ...); what is shared
// between parts is here, so that one thing has one value.
//
// A plain QtObject (not a Quickshell Singleton) so that the themes, which use it, can be
// tested without Quickshell.
QtObject {
    // Fallback desktop gradient, shown while the wallpaper loads or if it cannot be loaded.
    // Intentionally unlike Hyprland's own background colour (see hypr/modules/looknfeel.lua)
    // so a screenshot tells which of the two layers is visible.
    readonly property color desktopGradientTop: "#1d2a44"
    readonly property color desktopGradientBottom: "#6b3f73"

    readonly property color white: "#ffffff"

    // The system accent (High Sierra's default, blue): menu highlight, checked controls,
    // default buttons, the focus ring of a text field. One value for all of them.
    readonly property color accent: "#3b8cf7"

    // The window "traffic lights". The same three colours are used by the title bars that
    // Hyprland draws (hypr/modules/titlebars.lua); tests/test_phase8.py keeps the two equal.
    readonly property color trafficClose: "#fc615d"
    readonly property color trafficMinimize: "#fdbc40"
    readonly property color trafficZoom: "#34c84a"

    // Today in a calendar.
    readonly property color todayRed: "#e9503f"
}
