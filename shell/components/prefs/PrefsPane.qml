import QtQuick
import "../../styles"

// The base of every pane: a column of rows inside the page padding. A pane puts its controls
// inside it; the window scrolls when they do not fit.
Item {
    id: root

    default property alias content: column.data

    implicitHeight: column.implicitHeight + 2 * PrefsTheme.pagePadding
    implicitWidth: PrefsTheme.windowWidth

    Column {
        id: column

        x: PrefsTheme.pagePadding
        y: PrefsTheme.pagePadding
        width: root.width - 2 * PrefsTheme.pagePadding
        spacing: PrefsTheme.rowSpacing
    }
}
