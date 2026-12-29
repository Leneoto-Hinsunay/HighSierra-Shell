import QtQuick
import "../../lib/menus.js" as Menus
import "../menubar"
import "../../styles"

// What Notification Center shows: the Today / Notifications tabs, Do Not Disturb, and the
// notifications grouped by application. Purely presentational: it is given the data and
// reports what the user did, so it can be tested without a compositor.
Item {
    id: root

    // [{ key, appName, appIcon, latest, items }] (lib/notifications.js, groupByApp)
    property var groups: []
    property bool doNotDisturb: false
    property bool reduceMotion: false
    property real now: Date.now()
    // The day the Today tab shows.
    property date today: new Date()
    // "notifications" or "today"
    property string tab: "notifications"

    readonly property var grid: Menus.monthGrid(today.getFullYear(), today.getMonth(), today, 0)
    readonly property alias flick: flick

    signal doNotDisturbToggled()
    signal dismissItem(int id)
    signal dismissGroup(string key)
    signal activateItem(int id)
    signal actionTriggered(int id, string identifier)
    signal closeRequested()

    function reset() {
        tab = "notifications";
        flick.contentY = 0;
    }

    Keys.onEscapePressed: closeRequested()

    // The panel is flush with the top (under the menu bar), the right and the bottom of the
    // screen: only its left edge is an edge you can see, so only that one gets the hairline.
    Rectangle {
        anchors.fill: parent
        color: NotificationTheme.panelColor
    }

    Rectangle {
        objectName: "panelEdge"
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        width: 1
        color: NotificationTheme.panelBorderColor
    }

    // Clicks on the panel's background must not fall through and close it.
    MouseArea {
        anchors.fill: parent
    }

    // ---- tabs ------------------------------------------------------------------------------------------
    Row {
        id: tabs

        anchors.top: parent.top
        anchors.topMargin: 12
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 2

        Repeater {
            model: [{ id: "today", label: "Today" }, { id: "notifications", label: "Notifications" }]

            Rectangle {
                id: tabButton

                required property var modelData
                readonly property bool current: root.tab === modelData.id

                objectName: "tab-" + modelData.id
                width: tabLabel.implicitWidth + 24
                height: NotificationTheme.tabHeight
                radius: 5
                color: current ? NotificationTheme.tabActiveColor : "transparent"

                Text {
                    id: tabLabel

                    anchors.centerIn: parent
                    text: tabButton.modelData.label
                    color: tabButton.current ? NotificationTheme.panelTextColor : NotificationTheme.panelSecondaryTextColor
                    font.family: MenuTheme.fontFamily
                    font.pixelSize: MenuTheme.fontSize
                    font.bold: tabButton.current
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: root.tab = tabButton.modelData.id
                }
            }
        }
    }

    // ---- content ---------------------------------------------------------------------------------------
    Flickable {
        id: flick

        anchors.top: tabs.bottom
        anchors.topMargin: 12
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        contentWidth: width
        contentHeight: column.height + 2 * NotificationTheme.panelPadding
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: column

            x: NotificationTheme.panelPadding
            y: 0
            width: flick.width - 2 * NotificationTheme.panelPadding
            spacing: 10

            // ---- Notifications tab ----------------------------------------------------------------
            Item {
                objectName: "dndRow"
                visible: root.tab === "notifications"
                width: parent.width
                height: 28

                Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Do Not Disturb"
                    color: NotificationTheme.panelTextColor
                    font.family: MenuTheme.fontFamily
                    font.pixelSize: MenuTheme.fontSize
                    font.bold: true
                }

                ToggleSwitch {
                    objectName: "dndSwitch"
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    checked: root.doNotDisturb
                    reduceMotion: root.reduceMotion
                    onToggled: root.doNotDisturbToggled()
                }
            }

            Text {
                objectName: "emptyLabel"
                visible: root.tab === "notifications" && root.groups.length === 0
                width: parent.width
                height: 120
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: "No Notifications"
                color: NotificationTheme.panelSecondaryTextColor
                font.family: MenuTheme.fontFamily
                font.pixelSize: NotificationTheme.emptyFontSize
            }

            Repeater {
                model: root.tab === "notifications" ? root.groups : []

                Column {
                    id: group

                    required property var modelData

                    objectName: "group-" + modelData.key
                    width: column.width
                    spacing: 8

                    Item {
                        width: parent.width
                        height: NotificationTheme.groupHeaderHeight

                        HoverHandler {
                            id: headerHover
                        }

                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: 2
                            anchors.right: clearButton.left
                            anchors.verticalCenter: parent.verticalCenter
                            elide: Text.ElideRight
                            text: group.modelData.appName.toUpperCase()
                            color: NotificationTheme.panelSecondaryTextColor
                            font.family: MenuTheme.fontFamily
                            font.pixelSize: MenuTheme.smallFontSize
                            font.bold: true
                        }

                        Rectangle {
                            id: clearButton

                            objectName: "clearGroup"
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            width: 18
                            height: 18
                            radius: 9
                            visible: headerHover.hovered
                            color: clearArea.containsMouse ? NotificationTheme.clearButtonHoverColor : NotificationTheme.clearButtonColor

                            Text {
                                anchors.centerIn: parent
                                text: "\u00d7"
                                color: NotificationTheme.panelTextColor
                                font.pixelSize: NotificationTheme.clearGlyphSize
                                font.bold: true
                            }

                            MouseArea {
                                id: clearArea

                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: root.dismissGroup(group.modelData.key)
                            }
                        }
                    }

                    Repeater {
                        model: group.modelData.items

                        NotificationCard {
                            required property var modelData

                            objectName: "card-" + modelData.id
                            record: modelData
                            inCenter: true
                            now: root.now
                            width: group.width

                            onActivated: root.activateItem(record.id)
                            onCloseRequested: root.dismissItem(record.id)
                            onActionTriggered: identifier => root.actionTriggered(record.id, identifier)
                        }
                    }
                }
            }

            // ---- Today tab -------------------------------------------------------------------------------
            Column {
                objectName: "todayPage"
                visible: root.tab === "today"
                width: parent.width
                spacing: 4

                Text {
                    width: parent.width
                    text: Qt.formatDate(root.today, "dddd")
                    color: NotificationTheme.panelTextColor
                    font.family: MenuTheme.fontFamily
                    font.pixelSize: NotificationTheme.dayFontSize
                    font.bold: true
                }

                Text {
                    width: parent.width
                    text: Qt.formatDate(root.today, "MMMM d, yyyy")
                    color: NotificationTheme.panelSecondaryTextColor
                    font.family: MenuTheme.fontFamily
                    font.pixelSize: NotificationTheme.dateFontSize
                }

                Item {
                    width: 1
                    height: 8
                }

                Rectangle {
                    width: parent.width
                    height: calendar.height + 20
                    radius: NotificationTheme.bannerRadius
                    color: NotificationTheme.cardColor

                    Column {
                        id: calendar

                        x: 10
                        y: 10
                        width: parent.width - 20
                        spacing: 4

                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: root.grid.title
                            color: NotificationTheme.panelTextColor
                            font.family: MenuTheme.fontFamily
                            font.pixelSize: MenuTheme.fontSize
                            font.bold: true
                        }

                        Row {
                            Repeater {
                                model: root.grid.weekdays

                                Text {
                                    required property string modelData

                                    width: calendar.width / 7
                                    horizontalAlignment: Text.AlignHCenter
                                    text: modelData
                                    color: NotificationTheme.panelSecondaryTextColor
                                    font.family: MenuTheme.fontFamily
                                    font.pixelSize: MenuTheme.smallFontSize
                                }
                            }
                        }

                        Repeater {
                            model: root.grid.weeks

                            Row {
                                required property var modelData

                                Repeater {
                                    model: parent.modelData

                                    Item {
                                        required property var modelData

                                        width: calendar.width / 7
                                        height: 24

                                        Rectangle {
                                            anchors.centerIn: parent
                                            width: 22
                                            height: 22
                                            radius: 11
                                            visible: parent.modelData.today
                                            color: NotificationTheme.todayColor
                                        }

                                        Text {
                                            anchors.centerIn: parent
                                            text: parent.modelData.day
                                            color: parent.modelData.today ? Colors.white
                                                : parent.modelData.inMonth ? NotificationTheme.panelTextColor : NotificationTheme.dimDayColor
                                            font.family: MenuTheme.fontFamily
                                            font.pixelSize: MenuTheme.fontSize
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
