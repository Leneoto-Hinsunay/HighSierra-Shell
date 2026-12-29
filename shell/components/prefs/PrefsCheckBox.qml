import QtQuick
import "../../styles"

// A check box with its label (and an optional line of explanation below). The caller owns
// `checked`; clicking only emits `toggled`, so it always shows the real setting.
Item {
    id: root

    property bool checked: false
    property string text: ""
    property string description: ""

    signal toggled()

    width: parent ? parent.width : 0
    implicitHeight: label.implicitHeight + (note.visible ? note.implicitHeight + 2 : 0) + 2
    opacity: enabled ? 1 : 0.5
    activeFocusOnTab: true

    Rectangle {
        id: box

        y: 1
        width: 15
        height: 15
        radius: 3
        color: root.checked ? PrefsTheme.accentColor : PrefsTheme.controlColor
        border.width: 1
        border.color: root.checked ? Qt.darker(PrefsTheme.accentColor, 1.15) : PrefsTheme.controlBorderColor

        Text {
            anchors.centerIn: parent
            visible: root.checked
            text: "\u2713"
            color: PrefsTheme.onAccentTextColor
            font.pixelSize: PrefsTheme.markFontSize
            font.bold: true
        }
    }

    Text {
        id: label

        x: box.width + 8
        width: root.width - x
        wrapMode: Text.WordWrap
        text: root.text
        color: PrefsTheme.textColor
        font.family: MenuTheme.fontFamily
        font.pixelSize: PrefsTheme.fontSize
    }

    Text {
        id: note

        visible: root.description !== ""
        x: label.x
        y: label.height + 2
        width: root.width - x
        wrapMode: Text.WordWrap
        text: root.description
        color: PrefsTheme.secondaryTextColor
        font.family: MenuTheme.fontFamily
        font.pixelSize: PrefsTheme.smallFontSize
    }

    MouseArea {
        anchors.fill: parent
        onClicked: root.toggled()
    }

    Keys.onSpacePressed: root.toggled()
}
