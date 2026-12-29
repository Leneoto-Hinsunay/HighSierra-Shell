import QtQuick
import "../../services"
import "../../styles"

// "Open ... Preferences..." at the bottom of a menu bar popover. Opens System Preferences at
// `pane` (lib/prefs.js names) and closes the popover. Absent when System Preferences is not
// installed.
Column {
    id: root

    property string pane: ""
    property string text: ""

    width: parent ? parent.width : 0
    spacing: 6
    visible: Session.canPreferences

    Rectangle {
        width: parent.width
        height: 1
        color: MenuTheme.separatorColor
    }

    Rectangle {
        width: parent.width
        height: 22
        radius: 3
        color: area.containsMouse ? MenuTheme.rowHighlightColor : "transparent"

        Text {
            x: 4
            width: parent.width - 8
            anchors.verticalCenter: parent.verticalCenter
            elide: Text.ElideRight
            text: root.text
            color: area.containsMouse ? MenuTheme.rowHighlightTextColor : MenuTheme.rowTextColor
            font.family: MenuTheme.fontFamily
            font.pixelSize: MenuTheme.fontSize
        }

        MouseArea {
            id: area

            anchors.fill: parent
            hoverEnabled: true
            onClicked: {
                MenuController.close();
                Session.openPreferences(root.pane);
            }
        }
    }
}
