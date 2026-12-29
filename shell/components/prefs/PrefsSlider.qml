import QtQuick
import "../menubar"
import "../../styles"

// A slider with a caption at each end ("Small" ... "Large"). `value` is 0-1 and owned by the
// caller; `moved` reports the user's changes.
Item {
    id: root

    property alias value: slider.value
    property string leftLabel: ""
    property string rightLabel: ""
    property real step: 0.05

    signal moved(real value)

    width: Math.min(parent ? parent.width : PrefsTheme.controlWidth, PrefsTheme.controlWidth)
    implicitHeight: slider.height + (leftText.visible || rightText.visible ? leftText.implicitHeight + 2 : 0)
    opacity: enabled ? 1 : 0.5

    SliderBar {
        id: slider

        width: parent.width
        enabled: root.enabled
        step: root.step
        onMoved: v => root.moved(v)
    }

    Text {
        id: leftText

        visible: root.leftLabel !== ""
        anchors.left: parent.left
        y: slider.height + 2
        text: root.leftLabel
        color: PrefsTheme.secondaryTextColor
        font.family: MenuTheme.fontFamily
        font.pixelSize: PrefsTheme.smallFontSize
    }

    Text {
        id: rightText

        visible: root.rightLabel !== ""
        anchors.right: parent.right
        y: slider.height + 2
        text: root.rightLabel
        color: PrefsTheme.secondaryTextColor
        font.family: MenuTheme.fontFamily
        font.pixelSize: PrefsTheme.smallFontSize
    }
}
