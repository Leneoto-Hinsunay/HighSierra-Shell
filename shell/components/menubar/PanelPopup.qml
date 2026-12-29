import QtQuick
import Quickshell
import "../../services"
import "../../styles"

// A popover under a menu bar indicator: a rounded translucent panel holding any content.
// It is open while MenuController says `menuId` is open on this screen, and registers
// itself so the menu bar's focus grab treats clicks inside it as "inside".
PopupWindow {
    id: root

    property Item anchorItem
    property string menuId: ""
    property string screenName: ""
    property int popoverWidth: MenuTheme.popoverWidth

    default property alias content: holder.data

    anchor.item: root.anchorItem
    anchor.edges: Edges.Bottom | Edges.Right
    anchor.gravity: Edges.Bottom | Edges.Left
    anchor.adjustment: PopupAdjustment.Slide | PopupAdjustment.Flip

    visible: MenuController.isOpen(menuId, screenName)
    implicitWidth: popoverWidth
    implicitHeight: holder.childrenRect.height + 2 * MenuTheme.popoverPadding + 2
    color: "transparent"

    onVisibleChanged: {
        if (visible)
            MenuController.register(root);
        else
            MenuController.unregister(root);
    }

    Rectangle {
        anchors.fill: parent
        radius: MenuTheme.menuRadius
        color: MenuTheme.menuColor
        border.width: 1
        border.color: MenuTheme.menuBorderColor
        opacity: root.visible ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: ShellConfig.reduceMotion ? 0 : MenuTheme.popupFadeMs
                easing.type: Easing.OutCubic
            }
        }

        Item {
            id: holder
            x: MenuTheme.popoverPadding + 1
            y: MenuTheme.popoverPadding + 1
            width: parent.width - 2 * MenuTheme.popoverPadding - 2
            height: childrenRect.height
        }
    }
}
