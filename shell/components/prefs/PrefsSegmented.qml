import QtQuick
import "../../styles"

// A row of buttons of which one is selected (a segmented control). `options` is
// [{ id, label }]; the caller owns `current`, clicking emits `selected(id)`.
Row {
    id: root

    property var options: []
    property string current: ""

    signal selected(string id)

    spacing: 0
    opacity: enabled ? 1 : 0.5

    Repeater {
        model: root.options

        Rectangle {
            id: segment

            required property var modelData
            required property int index
            readonly property bool isCurrent: root.current === modelData.id

            objectName: "segment-" + modelData.id
            width: Math.max(64, label.implicitWidth + 24)
            height: 22
            color: isCurrent ? PrefsTheme.accentColor : PrefsTheme.controlColor
            border.width: 1
            border.color: isCurrent ? Qt.darker(PrefsTheme.accentColor, 1.15) : PrefsTheme.controlBorderColor
            radius: 4
            // Square the inner corners so neighbours join.
            Rectangle {
                visible: segment.index > 0
                anchors.left: parent.left
                width: 5
                height: parent.height - 2
                y: 1
                color: parent.color
            }
            Rectangle {
                visible: segment.index < root.options.length - 1
                anchors.right: parent.right
                width: 5
                height: parent.height - 2
                y: 1
                color: parent.color
            }

            Text {
                id: label

                anchors.centerIn: parent
                text: segment.modelData.label
                color: segment.isCurrent ? PrefsTheme.onAccentTextColor : PrefsTheme.textColor
                font.family: MenuTheme.fontFamily
                font.pixelSize: PrefsTheme.fontSize
            }

            MouseArea {
                anchors.fill: parent
                onClicked: root.selected(segment.modelData.id)
            }
        }
    }
}
