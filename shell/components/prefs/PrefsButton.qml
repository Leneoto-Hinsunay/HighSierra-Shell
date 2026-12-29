import QtQuick
import "../../styles"

// A push button.
Rectangle {
    id: root

    property string text: ""
    property bool primary: false

    signal clicked()

    implicitWidth: Math.max(72, label.implicitWidth + 24)
    implicitHeight: 22
    radius: 4
    opacity: enabled ? 1 : 0.5
    color: primary ? (area.pressed ? Qt.darker(PrefsTheme.accentColor, 1.2) : PrefsTheme.accentColor)
        : (area.pressed ? PrefsTheme.controlPressedColor : PrefsTheme.controlColor)
    border.width: 1
    border.color: primary ? Qt.darker(PrefsTheme.accentColor, 1.15) : PrefsTheme.controlBorderColor

    Text {
        id: label

        anchors.centerIn: parent
        text: root.text
        color: root.primary ? PrefsTheme.onAccentTextColor : PrefsTheme.textColor
        font.family: MenuTheme.fontFamily
        font.pixelSize: PrefsTheme.fontSize
    }

    MouseArea {
        id: area

        anchors.fill: parent
        onClicked: root.clicked()
    }
}
