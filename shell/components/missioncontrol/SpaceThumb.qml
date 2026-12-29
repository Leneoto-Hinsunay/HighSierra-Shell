import QtQuick
import "../../styles"

// One Space in the strip along the top of Mission Control: a thumbnail of the desktop with
// its windows drawn as small rectangles, and its name underneath.
Item {
    id: root

    property string name: ""
    property bool current: false
    // A window is being dragged over this Space.
    property bool dropTarget: false
    property url wallpaper
    // Small rectangles in this thumbnail's own coordinates: [{ x, y, width, height }].
    property var miniWindows: []

    signal clicked

    readonly property alias frame: frame

    Rectangle {
        id: frame

        width: parent.width
        height: parent.height - MissionControlTheme.labelHeight
        radius: MissionControlTheme.thumbRadius
        color: MissionControlTheme.thumbBackdropColor
        clip: true
        border.width: 0

        Image {
            anchors.fill: parent
            source: root.wallpaper
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize: Qt.size(width * 2, height * 2)
        }

        Repeater {
            model: root.miniWindows

            delegate: Rectangle {
                required property var modelData

                x: modelData.x
                y: modelData.y
                width: modelData.width
                height: modelData.height
                color: MissionControlTheme.thumbWindowColor
                border.width: 1
                border.color: MissionControlTheme.thumbWindowBorderColor
            }
        }
    }

    // The border sits above the thumbnail so it is never covered by the wallpaper.
    Rectangle {
        objectName: "border"
        width: frame.width
        height: frame.height
        radius: MissionControlTheme.thumbRadius
        color: "transparent"
        border.width: root.dropTarget ? MissionControlTheme.thumbCurrentBorderWidth
                                      : (root.current ? MissionControlTheme.thumbCurrentBorderWidth : MissionControlTheme.thumbBorderWidth)
        border.color: root.dropTarget ? MissionControlTheme.dropHighlightColor
                                      : (root.current ? MissionControlTheme.thumbCurrentBorderColor : MissionControlTheme.thumbBorderColor)
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        text: root.name
        color: MissionControlTheme.labelColor
        font.family: MenuTheme.fontFamily
        font.pixelSize: MissionControlTheme.labelFontSize
    }

    MouseArea {
        anchors.fill: frame
        onClicked: root.clicked()
    }
}
