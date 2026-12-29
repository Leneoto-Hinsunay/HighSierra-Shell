import QtQuick
import "../../styles"

// A small text button on a notification: Close, or one of the notification's actions.
Rectangle {
    id: root

    property string text: ""
    property bool dark: false

    signal clicked()

    implicitWidth: label.implicitWidth + 16
    implicitHeight: 20
    radius: 4
    color: area.containsMouse
        ? (dark ? NotificationTheme.darkButtonHoverColor : NotificationTheme.bannerButtonHoverColor)
        : (dark ? NotificationTheme.darkButtonColor : NotificationTheme.bannerButtonColor)

    Text {
        id: label

        anchors.centerIn: parent
        width: Math.min(implicitWidth, root.width - 8)
        elide: Text.ElideRight
        text: root.text
        color: root.dark ? NotificationTheme.panelTextColor : NotificationTheme.bannerTextColor
        font.family: MenuTheme.fontFamily
        font.pixelSize: MenuTheme.smallFontSize
    }

    MouseArea {
        id: area

        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.clicked()
    }
}
