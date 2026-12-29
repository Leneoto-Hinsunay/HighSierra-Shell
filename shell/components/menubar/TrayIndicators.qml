import QtQuick
import Quickshell.Services.SystemTray
import "../../services"
import "../../styles"

// Status icons from applications (StatusNotifierItem). Left click activates the
// application, middle click does its secondary action, right click opens its menu
// (or does the secondary action when it has none), and the wheel scrolls.
Row {
    id: root

    property string screenName: ""

    Repeater {
        model: SystemTray.items

        MenuBarButton {
            id: button

            required property var modelData

            // Items that are not shown get an empty id, so hovering them while a menu is
            // open does not switch to a menu that does not exist.
            menuId: modelData.hasMenu ? "tray:" + modelData.id : ""
            screenName: root.screenName
            toggleOnClick: false
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            horizontalPadding: 5
            visible: modelData.status !== Status.Passive

            Image {
                width: 16
                height: 16
                source: button.modelData.icon
                sourceSize: Qt.size(32, 32)
                smooth: true
                fillMode: Image.PreserveAspectFit
            }

            onClicked: mouse => {
                const item = button.modelData;
                if (mouse.button === Qt.LeftButton) {
                    if (item.onlyMenu && item.hasMenu)
                        MenuController.toggle(button.menuId, root.screenName);
                    else
                        item.activate();
                } else if (mouse.button === Qt.RightButton) {
                    if (item.hasMenu)
                        MenuController.toggle(button.menuId, root.screenName);
                    else
                        item.secondaryActivate();
                } else {
                    item.secondaryActivate();
                }
            }

            onScrolled: delta => button.modelData.scroll(delta, false)

            TrayMenuPopup {
                anchorItem: button
                handle: button.modelData.menu
                menuId: button.menuId
                screenName: root.screenName
            }
        }
    }
}
