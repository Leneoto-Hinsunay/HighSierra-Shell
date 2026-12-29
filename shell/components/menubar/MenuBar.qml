import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import "../../services"
import "../../styles"

// The menu bar: one per screen, across the top, above windows, reserving its own space.
//
//   left   system menu, application name and its menus
//   right  system tray, Wi-Fi, volume, battery, clock
PanelWindow {
    id: root

    // Set by Variants.
    required property var modelData
    readonly property string screenName: modelData.name

    screen: modelData
    color: "transparent"

    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: MenuTheme.barHeight

    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "hs-menubar"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    // A click outside the bar and its open menus closes them.
    HyprlandFocusGrab {
        windows: [root].concat(MenuController.popups)
        // The Dock has its own grab for its own menus.
        active: MenuController.anyOpen(root.screenName) && MenuController.openId.indexOf("dock:") !== 0
        onCleared: MenuController.close()
    }

    Rectangle {
        anchors.fill: parent
        color: MenuTheme.barColor

        Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width
            height: 1
            color: MenuTheme.barBorderColor
        }
    }

    // The system menu, the application name and its menus. On a screen too narrow for an application
    // with many menus they would run under the indicators on the right: they stop at the indicators
    // instead, and what does not fit is cut off (and does not take clicks). A wide enough screen
    // shows them all.
    Row {
        id: left
        objectName: "menuTitles"
        anchors.left: parent.left
        anchors.leftMargin: MenuTheme.barEdgePadding
        height: parent.height
        width: Math.min(implicitWidth, Math.max(0, indicators.x - x - MenuTheme.barEdgePadding))
        clip: true

        SystemMenuButton {
            screenName: root.screenName
            onSiblingRequested: direction => MenuController.step(direction, ActiveApp.menuOrder, root.screenName)
        }

        // Nothing is focused: just the name "Desktop".
        MenuBarButton {
            visible: ActiveApp.menus.length === 0
            enabled: false
            toggleOnClick: false

            Text {
                text: "Desktop"
                color: MenuTheme.barTextColor
                font.family: MenuTheme.fontFamily
                font.pixelSize: MenuTheme.fontSize
                font.bold: true
            }
        }

        Repeater {
            model: ActiveApp.menus

            MenuBarButton {
                id: title

                required property var modelData

                menuId: modelData.id
                screenName: root.screenName
                enabled: modelData.enabled

                Text {
                    text: title.modelData.title
                    color: title.textColor
                    font.family: MenuTheme.fontFamily
                    font.pixelSize: MenuTheme.fontSize
                    font.bold: title.modelData.bold
                }

                MenuPopup {
                    anchorItem: title
                    items: title.modelData.items
                    fromApplication: title.modelData.fromApplication
                    aboutToShowId: title.modelData.aboutToShowId
                    menuId: title.modelData.id
                    screenName: root.screenName
                    onSiblingRequested: direction => MenuController.step(direction, ActiveApp.menuOrder, root.screenName)
                }
            }
        }
    }

    Row {
        id: indicators
        objectName: "indicators"
        anchors.right: parent.right
        anchors.rightMargin: MenuTheme.barEdgePadding
        height: parent.height

        TrayIndicators {
            screenName: root.screenName
            height: parent.height
        }

        WifiIndicator {
            screenName: root.screenName
        }

        VolumeIndicator {
            screenName: root.screenName
        }

        BatteryIndicator {
            screenName: root.screenName
        }

        ClockIndicator {
            screenName: root.screenName
        }

        // The far right, as on a Mac: Notification Center.
        NotificationIndicator {
            screenName: root.screenName
        }
    }
}
