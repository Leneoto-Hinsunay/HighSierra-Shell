import QtQuick
import "../../styles"

// The unified toolbar of System Preferences: traffic lights, Back / Forward, Show All, the
// title, and a search field. It also is the part of the window you drag. Purely
// presentational: it reports what was clicked.
Rectangle {
    id: root

    property string title: "System Preferences"
    property bool canGoBack: false
    property bool canGoForward: false
    property string query: ""

    readonly property alias searchInput: searchInput

    signal closeRequested()
    signal minimizeRequested()
    signal zoomRequested()
    signal backRequested()
    signal forwardRequested()
    signal showAllRequested()
    signal queryEdited(string query)
    signal searchAccepted()
    // The pointer went down on the bar itself: the window may start to move.
    signal dragRequested()

    implicitHeight: PrefsTheme.toolbarHeight
    gradient: Gradient {
        GradientStop { position: 0; color: PrefsTheme.toolbarTopColor }
        GradientStop { position: 1; color: PrefsTheme.toolbarBottomColor }
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 1
        color: PrefsTheme.toolbarBorderColor
    }

    // The bar itself: drag to move, double-click to zoom.
    MouseArea {
        anchors.fill: parent
        onPressed: root.dragRequested()
        onDoubleClicked: root.zoomRequested()
    }

    // ---- traffic lights ------------------------------------------------------------------------------
    Row {
        id: lights

        x: 14
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        Repeater {
            model: [
                { id: "close", color: PrefsTheme.closeColor, mark: "\u00d7" },
                { id: "minimize", color: PrefsTheme.minimizeColor, mark: "\u2212" },
                { id: "zoom", color: PrefsTheme.zoomColor, mark: "+" }
            ]

            Rectangle {
                id: light

                required property var modelData

                objectName: "light-" + modelData.id
                width: 13
                height: 13
                radius: 6.5
                color: modelData.color
                border.width: 1
                border.color: Qt.darker(modelData.color, 1.25)

                Text {
                    anchors.centerIn: parent
                    visible: lightsHover.containsMouse
                    text: light.modelData.mark
                    color: Qt.darker(light.modelData.color, 2.2)
                    font.pixelSize: PrefsTheme.markFontSize
                    font.bold: true
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        if (light.modelData.id === "close")
                            root.closeRequested();
                        else if (light.modelData.id === "minimize")
                            root.minimizeRequested();
                        else
                            root.zoomRequested();
                    }
                }
            }
        }
    }

    // Hover over any of the three shows the marks on all of them.
    MouseArea {
        id: lightsHover

        x: lights.x - 4
        width: lights.width + 8
        height: parent.height
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
    }

    // ---- Back / Forward ------------------------------------------------------------------------------
    Row {
        id: arrows

        x: 88
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1

        Repeater {
            model: [{ id: "back", mark: "\u2039" }, { id: "forward", mark: "\u203a" }]

            Rectangle {
                id: arrow

                required property var modelData
                readonly property bool usable: modelData.id === "back" ? root.canGoBack : root.canGoForward

                objectName: "arrow-" + modelData.id
                width: 30
                height: 22
                radius: 4
                color: arrowArea.pressed && usable ? PrefsTheme.buttonPressedColor : PrefsTheme.buttonColor
                border.width: 1
                border.color: PrefsTheme.controlBorderColor
                opacity: usable ? 1 : 0.45

                Text {
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: -1
                    text: arrow.modelData.mark
                    color: PrefsTheme.textColor
                    font.pixelSize: PrefsTheme.arrowFontSize
                }

                MouseArea {
                    id: arrowArea

                    anchors.fill: parent
                    enabled: arrow.usable
                    onClicked: arrow.modelData.id === "back" ? root.backRequested() : root.forwardRequested()
                }
            }
        }
    }

    // ---- Show All ------------------------------------------------------------------------------------
    Rectangle {
        id: showAll

        objectName: "showAll"
        x: arrows.x + arrows.width + 12
        anchors.verticalCenter: parent.verticalCenter
        width: 40
        height: 22
        radius: 4
        color: showAllArea.pressed ? PrefsTheme.buttonPressedColor : PrefsTheme.buttonColor
        border.width: 1
        border.color: PrefsTheme.controlBorderColor

        Grid {
            anchors.centerIn: parent
            columns: 3
            spacing: 2

            Repeater {
                model: 9

                Rectangle {
                    width: 4
                    height: 4
                    radius: 1
                    color: PrefsTheme.textColor
                }
            }
        }

        MouseArea {
            id: showAllArea

            anchors.fill: parent
            onClicked: root.showAllRequested()
        }
    }

    // ---- title ---------------------------------------------------------------------------------------
    Text {
        objectName: "title"
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        text: root.title
        color: PrefsTheme.textColor
        font.family: MenuTheme.fontFamily
        font.pixelSize: PrefsTheme.titleFontSize
    }

    // ---- search --------------------------------------------------------------------------------------
    Rectangle {
        id: searchBox

        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        width: 170
        height: 22
        radius: 11
        color: PrefsTheme.controlColor
        border.width: 1
        border.color: searchInput.activeFocus ? PrefsTheme.accentColor : PrefsTheme.controlBorderColor

        Text {
            visible: searchInput.text === ""
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: "Search"
            color: PrefsTheme.disabledTextColor
            font.family: MenuTheme.fontFamily
            font.pixelSize: PrefsTheme.fontSize
        }

        TextInput {
            id: searchInput

            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.right: clearButton.left
            anchors.verticalCenter: parent.verticalCenter
            clip: true
            selectByMouse: true
            text: root.query
            color: PrefsTheme.textColor
            font.family: MenuTheme.fontFamily
            font.pixelSize: PrefsTheme.fontSize
            onTextEdited: root.queryEdited(text)
            onAccepted: root.searchAccepted()
            Keys.onEscapePressed: root.queryEdited("")
        }

        Rectangle {
            id: clearButton

            objectName: "clearSearch"
            visible: searchInput.text !== ""
            anchors.right: parent.right
            anchors.rightMargin: 5
            anchors.verticalCenter: parent.verticalCenter
            width: 14
            height: 14
            radius: 7
            color: PrefsTheme.clearButtonColor

            Text {
                anchors.centerIn: parent
                text: "\u00d7"
                color: PrefsTheme.onAccentTextColor
                font.pixelSize: PrefsTheme.markFontSize
                font.bold: true
            }

            MouseArea {
                anchors.fill: parent
                onClicked: root.queryEdited("")
            }
        }
    }
}
