pragma Singleton

import QtQuick
import Quickshell

// Which menu is open (at most one), on which screen, and the popup windows that belong
// to it. The menu bar's focus grab uses `popups` so clicks inside any open menu are not
// treated as clicks outside.
//
// Menu ids are plain strings: "system", "app:0", "app:1", "clock", "wifi", "volume",
// "battery", "tray:<item id>".
Singleton {
    id: root

    property string openId: ""
    property string openScreen: ""
    property var popups: []

    function isOpen(id, screen) {
        return root.openId === id && root.openScreen === screen;
    }

    // Is any menu open on this screen?
    function anyOpen(screen) {
        return root.openId !== "" && root.openScreen === screen;
    }

    function open(id, screen) {
        root.openScreen = screen;
        root.openId = id;
    }

    function close() {
        root.openId = "";
        root.openScreen = "";
    }

    // Click on a menu title: open it, or close it if it is already open.
    function toggle(id, screen) {
        if (root.isOpen(id, screen))
            root.close();
        else
            root.open(id, screen);
    }

    // Pointer moved onto a title: while a menu is open on this screen, switch to it.
    function hover(id, screen) {
        if (root.anyOpen(screen) && !root.isOpen(id, screen))
            root.open(id, screen);
    }

    // Open the menu `direction` (-1 or +1) steps away from the open one in `order`.
    function step(direction, order, screen) {
        if (!root.anyOpen(screen) || order.length === 0)
            return;
        const index = order.indexOf(root.openId);
        if (index < 0)
            return;
        root.open(order[(index + direction + order.length) % order.length], screen);
    }

    function register(popup) {
        if (root.popups.indexOf(popup) < 0)
            root.popups = root.popups.concat([popup]);
    }

    function unregister(popup) {
        root.popups = root.popups.filter(p => p !== popup);
    }
}
