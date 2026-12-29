import QtQuick
import "../../styles"

// A modal sheet: title, message or a list of facts, and one or two buttons.
// Enter confirms and Escape cancels. Used for confirmations and "About This Computer".
Item {
    id: root

    property string title: ""
    property string message: ""
    property string confirmText: "OK"
    property bool showCancel: true
    // [{ label, value }] shown as two columns below the message.
    property var facts: []

    signal accepted()
    signal cancelled()

    implicitWidth: 360
    implicitHeight: content.implicitHeight + 2 * 20
    focus: true

    Keys.onReturnPressed: root.accepted()
    Keys.onEnterPressed: root.accepted()
    Keys.onEscapePressed: root.cancelled()

    Rectangle {
        anchors.fill: parent
        radius: 8
        color: MenuTheme.sheetColor
        border.width: 1
        border.color: MenuTheme.controlBorderColor
    }

    Column {
        id: content
        x: 20
        y: 20
        width: parent.width - 40
        spacing: 10

        Text {
            width: parent.width
            text: root.title
            wrapMode: Text.WordWrap
            font.family: MenuTheme.fontFamily
            font.pixelSize: MenuTheme.sheetTitleFontSize
            font.bold: true
            color: MenuTheme.rowTextColor
        }

        Text {
            visible: root.message !== ""
            width: parent.width
            text: root.message
            wrapMode: Text.WordWrap
            font.family: MenuTheme.fontFamily
            font.pixelSize: MenuTheme.fontSize
            color: MenuTheme.rowTextColor
        }

        Column {
            visible: root.facts.length > 0
            width: parent.width
            spacing: 4

            Repeater {
                model: root.facts

                Row {
                    required property var modelData
                    spacing: 8

                    Text {
                        width: 110
                        horizontalAlignment: Text.AlignRight
                        text: modelData.label
                        font.family: MenuTheme.fontFamily
                        font.pixelSize: MenuTheme.fontSize
                        color: MenuTheme.rowShortcutColor
                    }

                    Text {
                        width: parent.width - 118
                        text: modelData.value
                        elide: Text.ElideRight
                        font.family: MenuTheme.fontFamily
                        font.pixelSize: MenuTheme.fontSize
                        color: MenuTheme.rowTextColor
                    }
                }
            }
        }

        Item {
            width: parent.width
            height: 4
        }

        Row {
            anchors.right: parent.right
            spacing: 10
            layoutDirection: Qt.RightToLeft

            // Rows are laid out right to left: the default button comes first.
            Rectangle {
                id: okButton
                objectName: "okButton"
                width: Math.max(72, okText.implicitWidth + 28)
                height: 22
                radius: 4
                color: okArea.pressed ? Qt.darker(MenuTheme.rowHighlightColor, 1.15) : MenuTheme.rowHighlightColor

                Text {
                    id: okText
                    anchors.centerIn: parent
                    text: root.confirmText
                    color: MenuTheme.onAccentTextColor
                    font.family: MenuTheme.fontFamily
                    font.pixelSize: MenuTheme.fontSize
                }

                MouseArea {
                    id: okArea
                    anchors.fill: parent
                    onClicked: root.accepted()
                }
            }

            Rectangle {
                id: cancelButton
                objectName: "cancelButton"
                visible: root.showCancel
                width: 72
                height: 22
                radius: 4
                color: cancelArea.pressed ? MenuTheme.controlPressedColor : MenuTheme.controlColor
                border.width: 1
                border.color: MenuTheme.controlBorderColor

                Text {
                    anchors.centerIn: parent
                    text: "Cancel"
                    color: MenuTheme.rowTextColor
                    font.family: MenuTheme.fontFamily
                    font.pixelSize: MenuTheme.fontSize
                }

                MouseArea {
                    id: cancelArea
                    anchors.fill: parent
                    onClicked: root.cancelled()
                }
            }
        }
    }
}
