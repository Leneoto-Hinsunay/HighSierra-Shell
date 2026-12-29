import QtQuick
import Quickshell
import "../../lib/menus.js" as Menus
import "../../services"
import "../../styles"

// Date and time, with a month calendar in its popover.
MenuBarButton {
    id: root

    menuId: "clock"
    horizontalPadding: MenuTheme.barIndicatorPadding + 2

    readonly property var grid: Menus.monthGrid(clock.date.getFullYear(), clock.date.getMonth(), clock.date, 0)

    SystemClock {
        id: clock
        precision: ShellConfig.clockShowSeconds ? SystemClock.Seconds : SystemClock.Minutes
    }

    Text {
        text: Menus.clockText(clock.date, {
            use24Hour: ShellConfig.clock24Hour,
            showDate: ShellConfig.clockShowDate,
            showSeconds: ShellConfig.clockShowSeconds
        })
        color: root.textColor
        font.family: MenuTheme.fontFamily
        font.pixelSize: MenuTheme.fontSize
    }

    PanelPopup {
        anchorItem: root
        menuId: root.menuId
        screenName: root.screenName
        popoverWidth: 7 * 30 + 2 * MenuTheme.popoverPadding + 2

        Column {
            width: parent.width
            spacing: 6

            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: Qt.formatDate(clock.date, "dddd, MMMM d, yyyy")
                color: MenuTheme.rowTextColor
                font.family: MenuTheme.fontFamily
                font.pixelSize: MenuTheme.fontSize
                font.bold: true
            }

            Rectangle {
                width: parent.width
                height: 1
                color: MenuTheme.separatorColor
            }

            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: root.grid.title
                color: MenuTheme.rowTextColor
                font.family: MenuTheme.fontFamily
                font.pixelSize: MenuTheme.fontSize
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter

                Repeater {
                    model: root.grid.weekdays

                    Text {
                        required property string modelData
                        width: 30
                        horizontalAlignment: Text.AlignHCenter
                        text: modelData
                        color: MenuTheme.popoverSecondaryTextColor
                        font.family: MenuTheme.fontFamily
                        font.pixelSize: MenuTheme.smallFontSize
                    }
                }
            }

            Repeater {
                model: root.grid.weeks

                Row {
                    id: week
                    required property var modelData
                    anchors.horizontalCenter: parent.horizontalCenter

                    Repeater {
                        model: week.modelData

                        Item {
                            required property var modelData
                            width: 30
                            height: 22

                            Rectangle {
                                visible: parent.modelData.today
                                anchors.centerIn: parent
                                width: 22
                                height: 22
                                radius: 11
                                color: MenuTheme.rowHighlightColor
                            }

                            Text {
                                anchors.centerIn: parent
                                text: parent.modelData.day
                                color: parent.modelData.today ? MenuTheme.onAccentTextColor
                                    : parent.modelData.inMonth ? MenuTheme.rowTextColor : MenuTheme.rowDisabledTextColor
                                font.family: MenuTheme.fontFamily
                                font.pixelSize: MenuTheme.fontSize
                            }
                        }
                    }
                }
            }

            PreferencesLink {
                pane: "datetime"
                text: "Open Date & Time Preferences\u2026"
            }
        }
    }
}
