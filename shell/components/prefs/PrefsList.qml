import QtQuick
import "../../styles"

// A bordered list of rows, one selected (devices, applications, networks). `model` is an
// array of { id, label, detail }; the caller owns `current`, clicking emits `selected(id)`.
Rectangle {
    id: root

    property var model: []
    property string current: ""
    property int rowHeight: 24
    property int visibleRows: 5
    property string emptyText: ""

    signal selected(string id)

    implicitWidth: PrefsTheme.controlWidth
    implicitHeight: Math.max(1, Math.min(visibleRows, Math.max(1, model.length))) * rowHeight + 2
    color: PrefsTheme.controlColor
    border.width: 1
    border.color: PrefsTheme.controlBorderColor
    clip: true

    Text {
        anchors.centerIn: parent
        visible: root.model.length === 0
        width: parent.width - 16
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        text: root.emptyText
        color: PrefsTheme.secondaryTextColor
        font.family: MenuTheme.fontFamily
        font.pixelSize: PrefsTheme.smallFontSize
    }

    ListView {
        id: list

        anchors.fill: parent
        anchors.margins: 1
        model: root.model
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentHeight > height

        delegate: Rectangle {
            id: row

            required property var modelData
            readonly property bool isCurrent: root.current === modelData.id

            objectName: "row-" + modelData.id
            width: list.width
            height: root.rowHeight
            color: isCurrent ? PrefsTheme.accentColor : "transparent"

            Text {
                x: 8
                width: parent.width - 16 - (detail.visible ? detail.implicitWidth + 8 : 0)
                anchors.verticalCenter: parent.verticalCenter
                elide: Text.ElideRight
                text: row.modelData.label
                color: row.isCurrent ? PrefsTheme.onAccentTextColor : PrefsTheme.textColor
                font.family: MenuTheme.fontFamily
                font.pixelSize: PrefsTheme.fontSize
            }

            Text {
                id: detail

                visible: text !== ""
                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                text: row.modelData.detail || ""
                color: row.isCurrent ? PrefsTheme.onAccentTextColor : PrefsTheme.secondaryTextColor
                font.family: MenuTheme.fontFamily
                font.pixelSize: PrefsTheme.smallFontSize
            }

            MouseArea {
                anchors.fill: parent
                onClicked: root.selected(row.modelData.id)
            }
        }
    }
}
