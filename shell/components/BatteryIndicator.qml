import QtQuick
import Quickshell.Services.UPower
import "../../lib/menus.js" as Menus
import "../../services"
import "../../styles"

// Battery level (laptops only), with the power source and time remaining in its popover.
MenuBarButton {
    id: root

    menuId: "battery"
    horizontalPadding: MenuTheme.barIndicatorPadding

    readonly property var device: UPower.displayDevice
    readonly property real charge: device ? device.percentage : 0
    readonly property int powerState: device ? device.state : 0
    readonly property bool charging: powerState === UPowerDeviceState.Charging || powerState === UPowerDeviceState.FullyCharged
    readonly property var detail: Menus.batteryDetail(charge, powerState, device ? device.timeToEmpty : 0, device ? device.timeToFull : 0)

    // Desktops have no battery.
    visible: device !== null && device.ready && device.isPresent

    Row {
        spacing: 5

        Text {
            visible: ShellConfig.batteryShowPercentage
            anchors.verticalCenter: parent.verticalCenter
            text: Math.round(root.charge * 100) + "%"
            color: root.textColor
            font.family: MenuTheme.fontFamily
            font.pixelSize: MenuTheme.fontSize
        }

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            kind: "battery"
            color: root.textColor
            charge: root.charge
            charging: root.charging
            low: root.charge <= 0.2 && !root.charging
        }
    }

    PanelPopup {
        anchorItem: root
        menuId: root.menuId
        screenName: root.screenName
        popoverWidth: 220

        Column {
            width: parent.width
            spacing: 6

            Text {
                text: "Power Source: " + root.detail.source
                color: MenuTheme.rowTextColor
                font.family: MenuTheme.fontFamily
                font.pixelSize: MenuTheme.fontSize
                font.bold: true
            }

            Text {
                text: root.detail.text
                color: MenuTheme.rowTextColor
                font.family: MenuTheme.fontFamily
                font.pixelSize: MenuTheme.fontSize
            }

            Text {
                text: "Charge: " + Math.round(root.charge * 100) + "%"
                color: MenuTheme.popoverSecondaryTextColor
                font.family: MenuTheme.fontFamily
                font.pixelSize: MenuTheme.smallFontSize
            }

            PreferencesLink {
                pane: "power"
                text: "Open Power Management Preferences\u2026"
            }
        }
    }
}
