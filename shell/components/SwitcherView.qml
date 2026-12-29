import QtQuick
import "../../lib/dock.js" as DockLogic
import "../../styles"

// The Application Switcher's panel: the running applications in a row (wrapping when
// there are too many for the screen), the selected one lit and its name underneath.
// Purely presentational; AppSwitcher (the service) owns the list and the selection.
Item {
    id: root

    // [{ appId, name, iconUrl, hidden }] in switcher order.
    property var entries: []
    property int index: -1
    // The most width the panel may take.
    property real maxWidth: 1200

    // A click on an application.
    signal chosen(int index)

    readonly property int cellSize: SwitcherTheme.iconSize + 2 * SwitcherTheme.cellPadding
    readonly property int columns: Math.max(1, Math.min(entries.length, Math.floor((maxWidth - 2 * SwitcherTheme.panelPadding) / cellSize)))
    readonly property int rowCount: Math.max(1, Math.ceil(entries.length / columns))
    readonly property string selectedName: index >= 0 && index < entries.length ? entries[index].name : ""
    readonly property alias panel: panel

    implicitWidth: panel.width
    implicitHeight: panel.height

    function cellAt(i) {
        return cells.itemAt(i);
    }

    Rectangle {
        id: panel

        width: root.columns * root.cellSize + 2 * SwitcherTheme.panelPadding
        height: root.rowCount * root.cellSize + 2 * SwitcherTheme.panelPadding + SwitcherTheme.labelHeight
        radius: SwitcherTheme.panelRadius
        color: SwitcherTheme.panelColor
        border.width: 1
        border.color: SwitcherTheme.panelBorderColor

        Grid {
            x: SwitcherTheme.panelPadding
            y: SwitcherTheme.panelPadding
            columns: root.columns

            Repeater {
                id: cells

                model: root.entries

                delegate: Item {
                    id: cell

                    required property var modelData
                    required property int index
                    readonly property bool selected: index === root.index
                    readonly property alias image: image
                    readonly property bool showsFallback: image.status !== Image.Ready

                    width: root.cellSize
                    height: root.cellSize

                    Rectangle {
                        anchors.fill: parent
                        radius: SwitcherTheme.selectionRadius
                        color: SwitcherTheme.selectionColor
                        visible: cell.selected
                    }

                    Item {
                        anchors.centerIn: parent
                        width: SwitcherTheme.iconSize
                        height: SwitcherTheme.iconSize
                        opacity: cell.modelData.hidden ? SwitcherTheme.hiddenOpacity : 1

                        Image {
                            id: image

                            anchors.fill: parent
                            source: cell.modelData.iconUrl ? cell.modelData.iconUrl : ""
                            sourceSize: Qt.size(SwitcherTheme.iconSize * 2, SwitcherTheme.iconSize * 2)
                            fillMode: Image.PreserveAspectFit
                            asynchronous: true
                            smooth: true
                            mipmap: true
                        }

                        Rectangle {
                            visible: cell.showsFallback
                            anchors.fill: parent
                            radius: width * 0.22
                            color: DockLogic.fallbackColor(cell.modelData.name)

                            Text {
                                anchors.centerIn: parent
                                text: DockLogic.initialOf(cell.modelData.name)
                                color: Colors.white
                                font.family: MenuTheme.fontFamily
                                font.pixelSize: parent.width * 0.5
                                font.bold: true
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: root.chosen(cell.index)
                    }
                }
            }
        }

        Text {
            id: nameLabel

            objectName: "name"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: SwitcherTheme.panelPadding / 2
            width: parent.width - 2 * SwitcherTheme.panelPadding
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: root.selectedName
            color: SwitcherTheme.labelColor
            font.family: MenuTheme.fontFamily
            font.pixelSize: SwitcherTheme.labelFontSize
        }
    }
}
