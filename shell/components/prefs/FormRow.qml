import QtQuick
import "../../styles"

// "Label:" on the left, right-aligned in a fixed column, and the control on the right.
Item {
    id: root

    property string label: ""
    default property alias content: holder.data

    width: parent ? parent.width : 0
    implicitHeight: Math.max(labelText.implicitHeight, holder.childrenRect.height, 22)

    Text {
        id: labelText

        width: PrefsTheme.labelWidth
        height: 22
        verticalAlignment: Text.AlignVCenter
        horizontalAlignment: Text.AlignRight
        elide: Text.ElideRight
        text: root.label
        color: PrefsTheme.textColor
        font.family: MenuTheme.fontFamily
        font.pixelSize: PrefsTheme.fontSize
    }

    Item {
        id: holder

        x: PrefsTheme.labelWidth + 12
        width: root.width - x
        height: childrenRect.height
    }
}
