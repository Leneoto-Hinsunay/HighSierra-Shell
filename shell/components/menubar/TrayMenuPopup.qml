import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../services"
import "../../styles"

// The context menu of a system tray item (D-Bus menu), drawn with the shell's own menu
// look. Items are read live from the application through QsMenuOpener.
//
// It is a layer-shell window of its own (like the menu bar), placed under the tray icon,
// and not an xdg popup: on Hyprland the focus grab that closes menus on an outside click did not
// accept the tray menu's popup surface, so a click inside it was taken for a click outside, and
// it closed at once without hover or selection ever reaching it.
PanelWindow {
    id: root

    property Item anchorItem
    // QsMenuHandle: the tray item's menu, or a submenu entry.
    property var handle: null
    property bool isSubmenu: false
    property string menuId: ""
    property string screenName: ""

    // Set while a submenu is open (see MenuPopup for why it is created at run time).
    property var submenuHandle: null
    property Item submenuAnchor: null
    property var submenuPopup: null
    property var submenuComponent: null

    signal closeSelfRequested()

    // Where the window that holds anchorItem sits on the screen: the menu bar is at 0,0; a
    // submenu's anchor lives in its parent menu, which sets these.
    property real anchorOriginX: 0
    property real anchorOriginY: 0
    // The anchor's rectangle on the screen, taken each time the menu is about to be shown.
    property real anchorLeft: 0
    property real anchorRight: 0
    property real anchorTop: 0
    property real anchorBottom: 0
    property bool placed: false

    readonly property real screenWidth: screen ? screen.width : 100000
    readonly property real screenHeight: screen ? screen.height : 100000

    // Top left corner of this menu on the screen. Tray icons sit at the right of the bar, so a
    // top-level menu is right-aligned to its icon and opens under it; a submenu opens to the
    // right of its row (to the left when there is no room). It follows the menu's real size.
    readonly property real placeX: {
        const width = panel.implicitWidth;
        let x = anchorRight - width;
        if (isSubmenu)
            x = anchorRight + width > screenWidth ? anchorLeft - width : anchorRight;
        return Math.max(0, Math.min(x, screenWidth - width));
    }
    readonly property real placeY: {
        const height = panel.implicitHeight;
        const y = isSubmenu ? anchorTop - MenuTheme.menuPaddingY - 1 : anchorBottom;
        return Math.max(0, Math.min(y, screenHeight - height));
    }

    screen: {
        for (const candidate of Quickshell.screens) {
            if (candidate.name === root.screenName)
                return candidate;
        }
        return null;
    }
    color: "transparent"

    anchors {
        top: true
        left: true
    }
    // Margins count from the screen edges because the exclusion zones are ignored.
    margins {
        top: Math.round(root.placeY)
        left: Math.round(root.placeX)
    }
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: panel.implicitWidth
    implicitHeight: panel.implicitHeight

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "hs-tray-menu"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    // Shown only once the entries are known and laid out, so the window is created with its final
    // size and place. (A tray menu arrives from the application a moment after the click.)
    readonly property bool wantVisible: items.length > 0 && (isSubmenu ? true : MenuController.isOpen(menuId, screenName))
    visible: wantVisible && placed

    onWantVisibleChanged: {
        if (wantVisible)
            Qt.callLater(root.show);
        else
            placed = false;
    }

    Component.onCompleted: {
        if (wantVisible)
            Qt.callLater(root.show);
    }

    // Runs after the entries have been laid out (callLater): remember where the anchor is, show.
    function show() {
        if (!wantVisible || !anchorItem)
            return;
        const point = anchorItem.mapToItem(null, 0, 0);
        anchorLeft = anchorOriginX + point.x;
        anchorTop = anchorOriginY + point.y;
        anchorRight = anchorLeft + anchorItem.width;
        anchorBottom = anchorTop + anchorItem.height;
        placed = true;
    }

    function closeSubmenu() {
        if (submenuPopup) {
            const popup = submenuPopup;
            submenuPopup = null;
            popup.visible = false;
            popup.destroy();
        }
    }

    function openSubmenu() {
        if (!submenuComponent)
            submenuComponent = Qt.createComponent(Qt.resolvedUrl("TrayMenuPopup.qml"));
        if (submenuComponent.status !== Component.Ready) {
            console.warn("TrayMenuPopup: cannot create the submenu:", submenuComponent.errorString());
            return;
        }
        const popup = submenuComponent.createObject(root, {
            isSubmenu: true,
            anchorItem: submenuAnchor,
            anchorOriginX: root.placeX,
            anchorOriginY: root.placeY,
            screenName: root.screenName,
            handle: submenuHandle
        });
        popup.closeSelfRequested.connect(() => root.submenuHandle = null);
        submenuPopup = popup;
    }

    onSubmenuHandleChanged: {
        closeSubmenu();
        if (submenuHandle !== null && visible)
            openSubmenu();
    }

    onVisibleChanged: {
        if (visible) {
            MenuController.register(root);
        } else {
            MenuController.unregister(root);
            submenuHandle = null;
        }
    }

    Component.onDestruction: MenuController.unregister(root)

    // The menu is read from the application each time it is opened (a submenu is always read), not
    // once at start-up: some applications (fcitx5 among them) only have the right entries once the
    // menu is about to be shown, and then a menu read earlier stays empty or stale.
    QsMenuOpener {
        id: opener
        menu: (root.isSubmenu || MenuController.isOpen(root.menuId, root.screenName)) ? root.handle : null
    }

    // Diagnostics: ~/.local/state/highsierra/shell.log says how many entries the menu has.
    onItemsChanged: {
        if (root.isSubmenu || !MenuController.isOpen(root.menuId, root.screenName))
            return;
        console.info("TrayMenuPopup:", root.menuId, "entries:", root.items.length);
        for (let i = 0; i < root.items.length; ++i) {
            const it = root.items[i];
            console.info("  entry", i, JSON.stringify(it.text), "enabled=" + it.enabled,
                "separator=" + it.separator, "submenu=" + !!it.children, "toggle=" + it.toggle);
        }
    }

    // QsMenuEntry list -> the plain item shape used by MenuPanel. `entry` keeps the
    // original so it can be triggered or opened.
    readonly property var items: opener.children ? opener.children.values.map(entry => ({
        text: entry.text,
        enabled: entry.enabled,
        separator: entry.isSeparator,
        shortcut: "",
        toggle: entry.buttonType === QsMenuButtonType.CheckBox ? "checkmark"
              : entry.buttonType === QsMenuButtonType.RadioButton ? "radio" : null,
        checked: entry.checkState === Qt.Checked,
        children: entry.hasChildren ? [] : null,
        action: null,
        entry: entry
    })) : []

    MenuPanel {
        id: panel

        items: root.items
        isSubmenu: root.isSubmenu
        debugName: root.isSubmenu ? "" : root.menuId
        opacity: root.visible ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: ShellConfig.reduceMotion ? 0 : MenuTheme.popupFadeMs
                easing.type: Easing.OutCubic
            }
        }

        onActivated: entry => {
            MenuController.close();
            entry.entry.triggered();
        }
        onSubmenuRequested: (entry, row) => {
            root.submenuAnchor = row;
            root.submenuHandle = entry.entry;
        }
        onSubmenuDismissed: root.submenuHandle = null
        onCloseRequested: {
            if (root.isSubmenu)
                root.closeSelfRequested();
            else
                MenuController.close();
        }
    }
}
