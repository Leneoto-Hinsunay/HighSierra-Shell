import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import "../../services"
import "../../styles"
import "../../lib/dock.js" as DockLogic
import "../menubar"

// The Dock: one per screen, centred on the bottom edge.
//
// Without auto-hide it reserves its own space. With auto-hide it slides away and a thin
// strip along the bottom edge brings it back. The window spans the screen's width so
// magnified icons have room, but only the Dock itself receives input (see `mask`).
Scope {
    id: root

    // Set by Variants.
    required property var modelData
    readonly property string screenName: modelData.name

    // The pointer is on the Dock or on the reveal strip.
    property bool pointerNear: false
    readonly property bool menuOpen: MenuController.anyOpen(screenName) && MenuController.openId.indexOf("dock:") === 0
    readonly property bool wanted: DockLogic.shouldShow({
        autoHide: ShellConfig.dockAutoHide,
        pointerInside: pointerNear,
        menuOpen: menuOpen
    })

    // `shown` follows `wanted`, but hiding waits a moment so the Dock does not flicker
    // when the pointer leaves it briefly.
    property bool shown: wanted
    onWantedChanged: {
        if (wanted) {
            hideTimer.stop();
            shown = true;
        } else {
            hideTimer.restart();
        }
    }

    Timer {
        id: hideTimer
        interval: DockTheme.autoHideDelayMs
        onTriggered: root.shown = root.wanted
    }

    // 0 = fully shown, 1 = fully hidden (slid below the screen edge).
    property real slide: shown ? 0 : 1
    Behavior on slide {
        NumberAnimation {
            duration: ShellConfig.reduceMotion ? 0 : DockTheme.slideMs
            easing.type: Easing.OutCubic
        }
    }

    // The row of items (for tests).
    readonly property alias shelf: shelf

    // The item whose context menu is open.
    property var menuItem: null
    property Item menuAnchor: null
    readonly property string menuKey: menuItem ? "dock:" + menuItem.key : "dock:"

    function handleClick(item, button, cell) {
        if (button === Qt.RightButton) {
            if (item.kind === "app" || item.kind === "minimized" || item.kind === "trash") {
                root.menuItem = item;
                root.menuAnchor = cell;
                MenuController.open("dock:" + item.key, root.screenName);
            }
        } else if (button === Qt.MiddleButton) {
            DockManager.newWindow(item);
        } else {
            MenuController.close();
            DockManager.activate(item);
        }
    }

    // ---- the Dock ---------------------------------------------------------------------------------
    PanelWindow {
        id: window

        screen: root.modelData
        color: "transparent"
        visible: root.slide < 1

        anchors {
            bottom: true
            left: true
            right: true
        }
        implicitHeight: shelf.fullHeight
        margins.bottom: DockTheme.bottomMargin

        // Reserve space only while the Dock stays put.
        exclusionMode: ShellConfig.dockAutoHide ? ExclusionMode.Ignore : ExclusionMode.Normal
        exclusiveZone: ShellConfig.dockAutoHide ? 0 : shelf.glassHeight

        // Only the Dock itself takes input; the transparent rest lets clicks through.
        mask: Region {
            item: shelf.hitArea
        }

        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "hs-dock"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        DockShelf {
            id: shelf

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            // Slide down out of view when hiding.
            anchors.bottomMargin: -root.slide * (glassHeight + DockTheme.bottomMargin + 12)
            height: fullHeight

            items: DockManager.items
            iconSize: ShellConfig.dockIconSize
            magnify: ShellConfig.dockMagnification
            maxScale: ShellConfig.dockMaxScale
            reduceMotion: ShellConfig.reduceMotion

            onItemClicked: (item, button, cell) => root.handleClick(item, button, cell)
            onPointerActiveChanged: root.pointerNear = pointerActive
        }

        // A click outside the Dock and its open menu closes the menu.
        HyprlandFocusGrab {
            windows: [window].concat(MenuController.popups)
            active: root.menuOpen
            onCleared: MenuController.close()
        }

        // The context menu, opening upwards from the clicked icon.
        MenuPopup {
            anchorItem: root.menuAnchor
            items: DockManager.menuFor(root.menuItem)
            menuId: root.menuKey
            screenName: root.screenName
            openUpwards: true
        }
    }

    // ---- the reveal strip (auto-hide only) -----------------------------------------------------------
    PanelWindow {
        screen: root.modelData
        color: "transparent"
        visible: ShellConfig.dockAutoHide && root.slide >= 1

        anchors {
            bottom: true
            left: true
            right: true
        }
        implicitHeight: DockTheme.triggerHeight
        exclusionMode: ExclusionMode.Ignore

        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "hs-dock-trigger"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onEntered: root.pointerNear = true
            onExited: root.pointerNear = false
        }
    }
}
