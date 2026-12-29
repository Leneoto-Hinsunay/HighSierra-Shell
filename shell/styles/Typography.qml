pragma Singleton

import QtQuick

// Type: one family for the whole shell, and the sizes it uses (logical pixels).
//
// High Sierra's system font is San Francisco, which is not free to redistribute. The
// family is the first of `candidates` that is installed: San Francisco itself when the
// user has it legitimately, then Inter (free, the closest match, and the default
// dependency), then the fonts macOS used before San Francisco, then the system default.
// A plain QtObject so components can be tested without Quickshell.
QtObject {
    readonly property var candidates: ["SF Pro Text", "SF Pro Display", "Inter", "Helvetica Neue", "Helvetica", "Arial"]
    readonly property string family: {
        const available = Qt.fontFamilies();
        for (const name of candidates) {
            if (available.indexOf(name) >= 0)
                return name;
        }
        return Qt.application.font.family;
    }

    // Sizes by role.
    readonly property int body: 13        // menus, controls, labels, the menu bar
    readonly property int small: 11       // captions, secondary lines, hints
    readonly property int title: 15       // the title of an alert sheet
    readonly property int heading: 26     // the big day in the Today view
    readonly property int subheading: 14  // the date under it, pane titles
}
