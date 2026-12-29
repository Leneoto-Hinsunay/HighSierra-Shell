import QtQuick
import "../../lib/prefs.js" as Logic
import "../../styles"

// The "VIDEO" or "GIF" label in the corner of a wallpaper that moves. Nothing for a still picture.
Rectangle {
    id: root

    property string kind: ""
    readonly property string label: Logic.wallpaperKindLabel(kind)

    visible: label !== ""
    width: labelText.implicitWidth + 8
    height: labelText.implicitHeight + 2
    radius: 3
    color: "#b3000000"

    Text {
        id: labelText

        anchors.centerIn: parent
        text: root.label
        color: "white"
        font.family: MenuTheme.fontFamily
        font.pixelSize: PrefsTheme.smallFontSize - 1
        font.bold: true
    }
}
