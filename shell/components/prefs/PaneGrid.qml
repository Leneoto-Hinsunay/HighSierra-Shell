import QtQuick
import "../../lib/prefs.js" as Logic
import "../../styles"

// "Show All": every pane as an icon with its name, in rows by kind. While the search field
// has text, the panes that match stay bright and the others dim.
Item {
    id: root

    // Pane ids that match the search (all of them when it is empty).
    property var matches: Logic.PANES.map(pane => pane.id)

    // Turns an icon-theme name into an image URL ("" when the theme has no such icon).
    // PrefsWindow supplies Quickshell.iconPath; without it the panes keep their drawings.
    property var iconResolver: name => ""
    property bool reduceMotion: false

    signal opened(string id)

    implicitHeight: column.height

    Column {
        id: column

        width: parent.width

        Repeater {
            model: Logic.CATEGORIES

            Item {
                id: section

                required property var modelData
                readonly property var panes: Logic.panesIn(modelData.id)

                width: column.width
                height: PrefsTheme.cellHeight + 2 * PrefsTheme.sectionPadding
                visible: panes.length > 0

                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: 1
                    color: PrefsTheme.separatorColor
                }

                Row {
                    x: PrefsTheme.pagePadding - 8
                    y: PrefsTheme.sectionPadding

                    Repeater {
                        model: section.panes

                        Item {
                            id: cell

                            required property var modelData
                            readonly property bool match: root.matches.indexOf(modelData.id) >= 0

                            objectName: "pane-" + modelData.id
                            width: PrefsTheme.cellWidth
                            height: PrefsTheme.cellHeight
                            opacity: match ? 1 : 0.28

                            Behavior on opacity {
                                NumberAnimation {
                                    duration: root.reduceMotion ? 0 : PrefsTheme.fadeMs
                                }
                            }

                            Rectangle {
                                anchors.fill: parent
                                anchors.margins: 2
                                radius: 6
                                color: area.pressed ? PrefsTheme.paneGridPressedColor : "transparent"
                            }

                            PaneIcon {
                                anchors.horizontalCenter: parent.horizontalCenter
                                y: 8
                                width: PrefsTheme.iconSize
                                height: PrefsTheme.iconSize
                                glyph: cell.modelData.glyph
                                tint: cell.modelData.tint
                                iconUrl: cell.modelData.icon ? root.iconResolver(cell.modelData.icon) : ""
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                y: PrefsTheme.iconSize + 14
                                width: parent.width - 8
                                horizontalAlignment: Text.AlignHCenter
                                wrapMode: Text.WordWrap
                                maximumLineCount: 2
                                elide: Text.ElideRight
                                text: cell.modelData.title
                                color: PrefsTheme.textColor
                                font.family: MenuTheme.fontFamily
                                font.pixelSize: PrefsTheme.smallFontSize + 1
                            }

                            MouseArea {
                                id: area

                                anchors.fill: parent
                                onClicked: root.opened(cell.modelData.id)
                            }
                        }
                    }
                }
            }
        }
    }
}
