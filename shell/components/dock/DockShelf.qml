import QtQuick
import "../../lib/dock.js" as DockLogic
import "../../styles"

// The row of Dock items on its glass shelf, with hover magnification, the name label and
// click handling. Plain QtQuick: it knows nothing about windows or applications.
//
// Geometry: the shelf item is as wide as the screen and tall enough for the largest icon,
// and is anchored to the bottom of its window. The glass is centred and as wide as the
// items need. Icons sit on the glass and grow upwards when magnified.
Item {
    id: root

    property var items: []
    property int iconSize: 56
    property bool magnify: true
    property real maxScale: 1.75
    property bool reduceMotion: false

    // Pointer, in this item's coordinates.
    property bool pointerActive: false
    property real pointerX: 0
    // 0..1: how strongly magnification applies; eases in and out with the pointer.
    property real engage: 0

    // Item under the pointer, or -1.
    readonly property int hoveredIndex: pointerActive ? cellIndexAt(pointerX) : -1
    readonly property var hoveredItem: hoveredIndex >= 0 && hoveredIndex < items.length ? items[hoveredIndex] : null

    // The area that must receive input (the glass plus magnified icons): the layer-shell
    // window uses it as its input region so everything else passes through to windows.
    readonly property Item hitArea: hit

    // The size the icons are drawn at: `iconSize`, or smaller when the Dock would be wider than the
    // screen (the way macOS shrinks the Dock as items are added), never below DockTheme.minIconSize.
    // Without this, the right-hand end of a crowded Dock, the Trash included, is off the screen.
    readonly property int drawSize: {
        let icons = 0;
        let separators = 0;
        items.forEach(item => item.kind === "separator" ? ++separators : ++icons);
        if (icons === 0)
            return iconSize;
        const room = width - 2 * DockTheme.fitMargin - 2 * DockTheme.horizontalPadding - separators * DockTheme.separatorWidth;
        const fits = Math.floor(room / icons) - DockTheme.gap;
        return Math.max(Math.min(iconSize, DockTheme.minIconSize), Math.min(iconSize, fits));
    }

    readonly property real glassHeight: drawSize + 2 * DockTheme.verticalPadding + 6
    // Height needed for the largest magnified icon plus the label.
    readonly property real fullHeight: drawSize * maxScale + 2 * DockTheme.verticalPadding + 6
        + DockTheme.labelHeight + 8

    // A click (any button) on an item. `cell` is its icon, for anchoring menus.
    signal itemClicked(var item, int button, Item cell)

    // The Dock at rest.
    readonly property var restOptions: ({
        iconSize: drawSize,
        gap: DockTheme.gap,
        padding: DockTheme.horizontalPadding,
        separatorWidth: DockTheme.separatorWidth,
        magnify: false,
        maxScale: 1,
        radius: DockTheme.magnifyRadius
    })

    // Width of the un-magnified glass, and where it starts when centred.
    readonly property real baseWidth: DockLogic.layout(items, null, restOptions).width

    // How far the icons may grow under the pointer. Magnifying widens the glass; on a Dock that
    // nearly fills the screen it would push its end off the screen, so the growth is limited to
    // what still fits (judged with the pointer in the middle, where it widens the glass the most).
    // A Dock with room to spare magnifies to the full `maxScale`.
    readonly property real scaleCap: {
        if (!magnify || maxScale <= 1 || items.length === 0)
            return maxScale;
        const full = Object.assign({}, restOptions, { magnify: true, maxScale: maxScale });
        const extra = DockLogic.layout(items, baseWidth / 2, full).width - baseWidth;
        const room = width - 2 * DockTheme.fitMargin - baseWidth;
        if (extra <= 0 || extra <= room)
            return maxScale;
        return 1 + (maxScale - 1) * Math.max(0, room) / extra;
    }

    readonly property var layoutOptions: ({
        iconSize: drawSize,
        gap: DockTheme.gap,
        padding: DockTheme.horizontalPadding,
        separatorWidth: DockTheme.separatorWidth,
        magnify: magnify,
        maxScale: 1 + (scaleCap - 1) * engage,
        radius: DockTheme.magnifyRadius
    })
    readonly property real baseLeft: (width - baseWidth) / 2
    // Once the pointer has visited, its last position is kept so magnification can ease out.
    property bool visited: false
    readonly property var result: DockLogic.layout(items, visited ? pointerX - baseLeft : null, layoutOptions)
    readonly property real glassX: Math.max(0, Math.min(width - result.width, baseLeft + result.offset))

    function cellIndexAt(x) {
        for (let i = 0; i < result.cells.length; ++i) {
            const cell = result.cells[i];
            if (x >= glassX + cell.x && x < glassX + cell.x + cell.width) {
                // While items are being added or removed, `result` can briefly be one step behind `items`.
                const item = items[i];
                return item && item.kind !== "separator" ? i : -1;
            }
        }
        return -1;
    }

    // The icon item for the dock item at `index` (null when not created yet).
    function iconAt(index) {
        return index >= 0 ? icons.itemAt(index) : null;
    }

    Behavior on engage {
        NumberAnimation {
            duration: root.reduceMotion ? 0 : DockTheme.magnifyEaseMs
            easing.type: Easing.OutCubic
        }
    }

    // ---- the glass ------------------------------------------------------------------------------
    Rectangle {
        id: glass
        x: root.glassX
        y: root.height - root.glassHeight
        width: root.result.width
        height: root.glassHeight
        radius: DockTheme.glassRadius
        color: DockTheme.glassColor
        border.width: 1
        border.color: DockTheme.glassBorderColor
    }

    // ---- the items ------------------------------------------------------------------------------------
    Repeater {
        id: icons
        model: root.items

        DockIcon {
            id: icon

            required property var modelData
            required property int index
            readonly property var cell: root.result.cells[index]

            item: modelData
            // A separator's cell has size 0 (it is not an icon); it is drawn as tall as the icons,
            // standing on the same baseline, so it sits inside the glass.
            size: cell && modelData.kind !== "separator" ? cell.size : root.drawSize
            reduceMotion: root.reduceMotion
            x: cell ? root.glassX + cell.x + (cell.width - width) / 2 : 0
            // Icons stand on the glass; magnified ones grow upwards.
            y: root.height - root.glassHeight + DockTheme.verticalPadding + (root.drawSize - size)
        }
    }

    // ---- name label ------------------------------------------------------------------------------------
    Rectangle {
        id: label

        readonly property Item target: root.iconAt(root.hoveredIndex)
        readonly property string text: DockLogic.labelOf(root.hoveredItem)

        visible: text !== "" && target !== null
        opacity: visible ? 1 : 0
        height: labelText.implicitHeight + 10
        width: labelText.implicitWidth + 22
        radius: 6
        color: DockTheme.labelColor
        x: target ? Math.max(4, Math.min(root.width - width - 4, target.x + target.width / 2 - width / 2)) : 0
        y: target ? target.y + target.lift - height - 6 : 0

        Text {
            id: labelText
            anchors.centerIn: parent
            text: label.text
            color: DockTheme.labelTextColor
            font.family: MenuTheme.fontFamily
            font.pixelSize: DockTheme.labelFontSize
        }
    }

    // ---- input region -----------------------------------------------------------------------------------
    Item {
        id: hit

        // Extra height of the tallest icon at the moment (0 when nothing is magnified).
        readonly property real extra: {
            let tallest = 0;
            root.result.cells.forEach(cell => tallest = Math.max(tallest, cell.size - root.drawSize));
            return tallest;
        }

        x: root.glassX
        width: root.result.width
        height: root.glassHeight + extra
        y: root.height - height
    }

    // ---- pointer -----------------------------------------------------------------------------------------------
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton

        // Only the glass band (and magnified icons) count as "on the Dock".
        function onDock(y) {
            return y >= hit.y;
        }

        onPositionChanged: mouse => {
            root.pointerX = mouse.x;
            root.visited = true;
            const inside = onDock(mouse.y);
            if (inside !== root.pointerActive) {
                root.pointerActive = inside;
                root.engage = inside ? 1 : 0;
            }
        }
        onEntered: {
            root.pointerX = mouseX;
            root.visited = true;
            root.pointerActive = onDock(mouseY);
            root.engage = root.pointerActive ? 1 : 0;
        }
        onExited: {
            root.pointerActive = false;
            root.engage = 0;
        }
        onClicked: mouse => {
            const index = root.cellIndexAt(mouse.x);
            if (index >= 0 && onDock(mouse.y))
                root.itemClicked(root.items[index], mouse.button, root.iconAt(index));
        }
    }
}
