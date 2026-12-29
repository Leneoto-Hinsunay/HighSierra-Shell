import QtQuick
import Quickshell
import "../../services"
import "../../styles"

// A dropdown (or submenu) window showing a list of menu items from lib/menus.js.
// Top-level menus hang below `anchorItem`; submenus open to the right of the row that
// asked for them, and nest to any depth.
PopupWindow {
    id: root

    property Item anchorItem
    property var items: []
    property bool isSubmenu: false
    // A top-level menu that opens above its anchor instead of below (the Dock's menus).
    property bool openUpwards: false
    // Menu id (top level) or "" ; set when the items come from an application, so
    // empty menus can ask the application to fill them in.
    property bool fromApplication: false
    property var aboutToShowId: null
    property string menuId: ""
    property string screenName: ""

    // Set while a submenu of one of our rows is open.
    property var submenuEntry: null
    property Item submenuAnchor: null
    // The submenu's window. It is created on demand from this same file at run time: a
    // QML type may not instantiate itself in its own definition.
    property var submenuPopup: null
    property var submenuComponent: null

    // The user pressed Left/Escape in this submenu: ask the parent to close it.
    signal closeSelfRequested()
    // Left/Right on a top-level menu.
    signal siblingRequested(int direction)

    anchor.item: root.anchorItem
    anchor.edges: isSubmenu ? (Edges.Right | Edges.Top) : (openUpwards ? (Edges.Top | Edges.Left) : (Edges.Bottom | Edges.Left))
    anchor.gravity: (openUpwards && !isSubmenu) ? (Edges.Top | Edges.Right) : (Edges.Bottom | Edges.Right)
    anchor.adjustment: PopupAdjustment.Flip | PopupAdjustment.Slide

    visible: isSubmenu ? true : MenuController.isOpen(menuId, screenName)
    implicitWidth: panel.implicitWidth
    implicitHeight: panel.implicitHeight
    color: "transparent"

    function choose(entry) {
        MenuController.close();
        if (entry.action)
            entry.action();
    }

    function closeSubmenu() {
        if (submenuPopup) {
            const popup = submenuPopup;
            submenuPopup = null;
            popup.visible = false;      // unregisters from the focus grab at once
            popup.destroy();
        }
    }

    function openSubmenu() {
        if (!submenuComponent)
            submenuComponent = Qt.createComponent(Qt.resolvedUrl("MenuPopup.qml"));
        if (submenuComponent.status !== Component.Ready) {
            console.warn("MenuPopup: cannot create the submenu:", submenuComponent.errorString());
            return;
        }
        const popup = submenuComponent.createObject(root, {
            isSubmenu: true,
            fromApplication: fromApplication,
            anchorItem: submenuAnchor
        });
        // Follow the parent's items, so a submenu the application fills in later appears.
        popup.items = Qt.binding(() => {
            const entry = root.items[panel.submenuIndex];
            return entry && entry.children ? entry.children : [];
        });
        popup.closeSelfRequested.connect(() => root.submenuEntry = null);
        submenuPopup = popup;
    }

    onSubmenuEntryChanged: {
        closeSubmenu();
        if (submenuEntry !== null && visible)
            openSubmenu();
    }

    onVisibleChanged: {
        if (visible) {
            MenuController.register(root);
            if (!isSubmenu && fromApplication && aboutToShowId !== null && items.length === 0)
                AppMenuService.aboutToShow(aboutToShowId);
        } else {
            MenuController.unregister(root);
            submenuEntry = null;
        }
    }

    Component.onDestruction: MenuController.unregister(root)

    MenuPanel {
        id: panel

        items: root.items
        isSubmenu: root.isSubmenu
        debugName: root.isSubmenu ? "" : "bar:" + root.menuId
        opacity: root.visible ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: ShellConfig.reduceMotion ? 0 : MenuTheme.popupFadeMs
                easing.type: Easing.OutCubic
            }
        }

        onActivated: entry => root.choose(entry)
        onSubmenuRequested: (entry, row) => {
            root.submenuAnchor = row;
            root.submenuEntry = entry;
            if (root.fromApplication && entry.id !== null && entry.id !== undefined && entry.children.length === 0)
                AppMenuService.aboutToShow(entry.id);
        }
        onSubmenuDismissed: root.submenuEntry = null
        onSiblingRequested: direction => root.siblingRequested(direction)
        onCloseRequested: {
            if (root.isSubmenu)
                root.closeSelfRequested();
            else
                MenuController.close();
        }
    }
}
