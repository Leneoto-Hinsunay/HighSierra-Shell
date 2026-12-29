import QtQuick
import "../../styles"

// The visible part of a dropdown menu: a list of rows with hover, click and keyboard
// handling. It knows nothing about windows; MenuPopup puts it into one.
//
// Items use the shape described in lib/menus.js:
//   { text, enabled, separator, shortcut, toggle, checked, children, action }
Item {
    id: root

    property var items: []
    // True for a submenu: Left closes it instead of moving to the previous menu.
    property bool isSubmenu: false
    property int highlightedIndex: -1
    // Row whose submenu is currently open, or -1.
    property int submenuIndex: -1
    // Delay before hovering a row with a submenu opens it.
    property int hoverOpenDelay: 130
    // When not empty, hover and click decisions are logged to shell.log under this name
    // (TrayMenuPopup sets it, to find out why a tray menu does not react).
    property string debugName: ""

    // A leaf item was chosen.
    signal activated(var entry)
    // The user wants the submenu of `entry` (shown next to `row`).
    signal submenuRequested(var entry, Item row)
    // Hover moved to a row without a submenu: close any open one.
    signal submenuDismissed()
    // Escape (or Left in a submenu).
    signal closeRequested()
    // Left/Right on a top-level menu: move to the neighbouring menu (-1 or +1).
    signal siblingRequested(int direction)

    property real contentWidth: MenuTheme.minMenuWidth

    implicitWidth: contentWidth + 2
    implicitHeight: column.implicitHeight + 2 * MenuTheme.menuPaddingY + 2

    focus: true

    function selectable(entry) {
        return !!entry && !entry.separator && entry.enabled !== false;
    }

    function rowAtIndex(index) {
        return index >= 0 ? repeater.itemAt(index) : null;
    }

    function indexAt(y) {
        const row = column.childAt(column.width / 2, y - column.y);
        return row && row.rowIndex !== undefined ? row.rowIndex : -1;
    }

    function reflow() {
        let w = MenuTheme.minMenuWidth;
        for (let i = 0; i < repeater.count; ++i) {
            const row = repeater.itemAt(i);
            if (row)
                w = Math.max(w, row.naturalWidth);
        }
        contentWidth = w;
    }

    // Open (submenu) or choose (leaf) the item at `index`.
    function activateIndex(index) {
        const entry = items[index];
        if (!selectable(entry))
            return;
        if (entry.children) {
            submenuIndex = index;
            submenuRequested(entry, rowAtIndex(index));
        } else {
            activated(entry);
        }
    }

    function move(step) {
        if (!items || items.length === 0)
            return;
        let index = highlightedIndex;
        for (let n = 0; n < items.length; ++n) {
            index = (index + step + items.length) % items.length;
            if (selectable(items[index])) {
                highlightedIndex = index;
                return;
            }
        }
    }

    // Highlight the first (or last) selectable row; nothing changes if there is none.
    function jump(fromStart) {
        const count = items ? items.length : 0;
        for (let k = 0; k < count; ++k) {
            const index = fromStart ? k : count - 1 - k;
            if (selectable(items[index])) {
                highlightedIndex = index;
                return;
            }
        }
    }

    function hoverAt(y) {
        const index = indexAt(y);
        const next = selectable(items[index]) ? index : -1;
        if (debugName !== "" && next !== highlightedIndex) {
            const it = items[index];
            console.info("menu hover", debugName, "y=" + Math.round(y), "row=" + index, "highlight=" + next,
                it ? JSON.stringify(it.text) + " enabled=" + it.enabled : "(no row)");
        }
        if (next !== highlightedIndex) {
            highlightedIndex = next;
            hoverTimer.restart();
        }
    }

    Timer {
        id: hoverTimer
        interval: root.hoverOpenDelay
        onTriggered: {
            const entry = root.items[root.highlightedIndex];
            if (entry && entry.children && entry.enabled !== false) {
                root.submenuIndex = root.highlightedIndex;
                root.submenuRequested(entry, root.rowAtIndex(root.highlightedIndex));
            } else if (root.submenuIndex !== -1) {
                root.submenuIndex = -1;
                root.submenuDismissed();
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: MenuTheme.menuRadius
        color: MenuTheme.menuColor
        border.width: 1
        border.color: MenuTheme.menuBorderColor
    }

    Column {
        id: column
        x: 1
        y: 1 + MenuTheme.menuPaddingY
        width: root.contentWidth

        Repeater {
            id: repeater
            model: root.items
            onItemAdded: root.reflow()
            onItemRemoved: root.reflow()

            MenuRow {
                id: row

                required property var modelData
                required property int index
                readonly property int rowIndex: index

                width: column.width
                text: modelData.text
                shortcut: modelData.shortcut
                toggle: modelData.toggle ? modelData.toggle : ""
                checked: modelData.checked
                separator: modelData.separator
                hasSubmenu: !!modelData.children
                enabled: modelData.enabled
                highlighted: index === root.highlightedIndex || index === root.submenuIndex

                onNaturalWidthChanged: root.reflow()
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onEntered: {
            if (root.debugName !== "")
                console.info("menu enter", root.debugName);
            root.hoverAt(mouseY);
        }
        onPositionChanged: mouse => root.hoverAt(mouse.y)
        onExited: {
            // Keep the highlight while a submenu is open, like macOS.
            if (root.submenuIndex === -1)
                root.highlightedIndex = -1;
        }
        onClicked: mouse => {
            const index = root.indexAt(mouse.y);
            if (root.debugName !== "")
                console.info("menu click", root.debugName, "row=" + index);
            if (index >= 0) {
                root.highlightedIndex = root.selectable(root.items[index]) ? index : -1;
                root.activateIndex(index);
            }
        }
    }

    Keys.onPressed: event => {
        event.accepted = true;
        switch (event.key) {
        case Qt.Key_Down:
            move(1);
            break;
        case Qt.Key_Up:
            move(-1);
            break;
        case Qt.Key_Home:
            jump(true);
            break;
        case Qt.Key_End:
            jump(false);
            break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
        case Qt.Key_Space:
            activateIndex(highlightedIndex);
            break;
        case Qt.Key_Right: {
            const entry = items[highlightedIndex];
            if (selectable(entry) && entry.children)
                activateIndex(highlightedIndex);
            else if (!isSubmenu)
                siblingRequested(1);
            break;
        }
        case Qt.Key_Left:
            if (isSubmenu)
                closeRequested();
            else
                siblingRequested(-1);
            break;
        case Qt.Key_Escape:
            closeRequested();
            break;
        default:
            event.accepted = false;
        }
    }
}
