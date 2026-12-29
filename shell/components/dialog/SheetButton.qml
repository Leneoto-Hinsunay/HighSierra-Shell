import QtQuick
import "../../styles"

// A push button for a sheet: filled with the accent colour when it is the default button, white
// with a thin border otherwise.
Rectangle {
    id: root

    property string text: ""
    property bool primary: false

    signal clicked()

    width: Math.max(72, label.implicitWidth + 28)
    height: 22
    radius: 4
    color: root.primary
        ? (area.pressed ? Qt.darker(MenuTheme.rowHighlightColor, 1.15) : MenuTheme.rowHighlightColor)
        : (area.pressed ? MenuTheme.controlPressedColor : MenuTheme.controlColor)
    border.width: root.primary ? 0 : 1
    border.color: MenuTheme.controlBorderColor

    Text {
        id: label
        anchors.centerIn: parent
        text: root.text
        color: root.primary ? MenuTheme.onAccentTextColor : MenuTheme.rowTextColor
        font.family: MenuTheme.fontFamily
        font.pixelSize: MenuTheme.fontSize
    }

    MouseArea {
        id: area
        anchors.fill: parent
        onClicked: root.clicked()
    }
}
