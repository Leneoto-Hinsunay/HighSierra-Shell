import QtQuick
import "../../lib/prefs.js" as Logic
import "../../services"
import "../../styles"

// One wallpaper in the grids of Desktop & Wallpaper: its still picture (for a video, the poster frame that ffmpeg
// makes the first time), a label when it moves, and its name. Clicking it makes it the wallpaper.
Item {
    id: thumb

    required property var modelData
    readonly property string kind: Logic.wallpaperKind(modelData.path)
    readonly property bool isCurrent: ShellConfig.wallpaper === modelData.path
    readonly property string still: WallpaperStills.stillFor(modelData.path)

    objectName: "wallpaper-" + modelData.name
    width: 144
    height: 108

    Component.onCompleted: WallpaperStills.request(modelData.path)

    Rectangle {
        x: 0
        y: 0
        width: 144
        height: 90
        color: PrefsTheme.thumbBackdropColor
        border.width: thumb.isCurrent ? 3 : 1
        border.color: thumb.isCurrent ? PrefsTheme.accentColor : PrefsTheme.controlBorderColor

        Image {
            anchors.fill: parent
            anchors.margins: thumb.isCurrent ? 3 : 1
            asynchronous: true
            source: thumb.still
            fillMode: Image.PreserveAspectCrop
            sourceSize: Qt.size(288, 180)
        }

        // A video whose poster is not there (yet, or without ffmpeg).
        Text {
            anchors.centerIn: parent
            visible: thumb.kind === "video" && thumb.still === ""
            text: WallpaperStills.ffmpegMissing ? "No preview" : "\u2026"
            color: PrefsTheme.secondaryTextColor
            font.family: MenuTheme.fontFamily
            font.pixelSize: PrefsTheme.smallFontSize
        }

        KindBadge {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 5
            kind: thumb.kind
        }
    }

    Text {
        y: 93
        width: parent.width
        elide: Text.ElideRight
        horizontalAlignment: Text.AlignHCenter
        text: thumb.modelData.name
        color: PrefsTheme.textColor
        font.family: MenuTheme.fontFamily
        font.pixelSize: PrefsTheme.smallFontSize
    }

    MouseArea {
        anchors.fill: parent
        onClicked: ShellConfig.setValue("wallpaper", thumb.modelData.path)
    }
}
