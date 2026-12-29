import QtQuick
import "../../styles"

// An on/off switch. The caller owns `checked`; clicking only emits `toggled`.
Item {
    id: root

    property bool checked: false
    property bool reduceMotion: false

    signal toggled()

    implicitWidth: 34
    implicitHeight: 20

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.checked ? MenuTheme.controlFillColor : MenuTheme.controlTrackColor
        opacity: root.enabled ? 1 : 0.5

        Behavior on color {
            ColorAnimation {
                duration: root.reduceMotion ? 0 : MenuTheme.popupFadeMs
            }
        }
    }

    Rectangle {
        y: 2
        x: root.checked ? root.width - width - 2 : 2
        width: root.height - 4
        height: width
        radius: width / 2
        color: MenuTheme.controlColor

        Behavior on x {
            NumberAnimation {
                duration: root.reduceMotion ? 0 : MenuTheme.popupFadeMs
                easing.type: Easing.OutCubic
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.enabled
        onClicked: root.toggled()
    }
}
