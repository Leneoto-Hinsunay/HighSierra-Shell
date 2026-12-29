import QtQuick
import "../../lib/prefs.js" as Logic
import "../../services"
import "../../styles"

PrefsPane {
    id: pane

    // What the wallpaper in use is: "image", "gif" or "video".
    readonly property string kind: Logic.wallpaperKind(ShellConfig.wallpaper)
    readonly property var allPictures: Wallpapers.list.filter(item => Logic.wallpaperKind(item.path) !== "video")
    readonly property var allVideos: Wallpapers.list.filter(item => Logic.wallpaperKind(item.path) === "video")
    readonly property var pictures: allPictures.slice(0, 120)
    readonly property var videos: allVideos.slice(0, 60)
    readonly property string animatedNote: Logic.animatedWallpaperNote(kind, {
        animate: ShellConfig.wallpaperAnimate,
        videoUnavailable: WallpaperStills.videoUnavailable,
        ffmpegMissing: WallpaperStills.ffmpegMissing,
        fill: ShellConfig.wallpaperFillName
    })

    Component.onCompleted: Wallpapers.scan()

    Row {
        spacing: 16

        Rectangle {
            width: 200
            height: 125
            color: PrefsTheme.previewBackdropColor
            border.width: 1
            border.color: PrefsTheme.controlBorderColor

            Image {
                anchors.fill: parent
                anchors.margins: 1
                asynchronous: true
                source: WallpaperStills.current
                fillMode: ShellConfig.wallpaperFillMode
                sourceSize: Qt.size(400, 250)
            }

            KindBadge {
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: 6
                kind: pane.kind
            }
        }

        Column {
            width: pane.width - 2 * PrefsTheme.pagePadding - 216
            spacing: 6

            PrefsText {
                heading: true
                text: Logic.wallpaperName(ShellConfig.wallpaper)
            }

            PrefsText {
                text: ShellConfig.wallpaper
                elide: Text.ElideMiddle
                wrapMode: Text.NoWrap
            }

            PrefsText {
                objectName: "animatedNote"
                visible: pane.animatedNote !== ""
                text: pane.animatedNote
            }
        }
    }

    FormRow {
        label: "Fill:"

        PrefsSegmented {
            options: [
                { id: "fill", label: "Fill" },
                { id: "fit", label: "Fit" },
                { id: "stretch", label: "Stretch" },
                { id: "tile", label: "Tile" }
            ]
            current: ShellConfig.wallpaperFillName
            onSelected: id => ShellConfig.setValue("wallpaperFill", id)
        }
    }

    PrefsCheckBox {
        objectName: "wallpaperAnimate"
        text: "Play animated wallpapers"
        description: "GIF and video wallpapers move. Turn it off to show a still picture and stop the video decoding, which saves battery."
        checked: ShellConfig.wallpaperAnimate
        onToggled: ShellConfig.setValue("wallpaperAnimate", !ShellConfig.wallpaperAnimate)
    }

    PrefsText {
        heading: true
        text: "Pictures"
    }

    PrefsText {
        visible: Wallpapers.scanning && pane.pictures.length === 0
        text: "Looking for pictures\u2026"
    }

    PrefsText {
        visible: !Wallpapers.scanning && pane.pictures.length === 0
        text: "No pictures found in " + Wallpapers.folders.slice(0, 2).join(" or ") + "."
    }

    Flow {
        width: parent.width
        spacing: 12

        Repeater {
            model: pane.pictures

            WallpaperThumb {}
        }
    }

    PrefsText {
        visible: pane.allPictures.length > pane.pictures.length
        text: "Showing the first " + pane.pictures.length + " of " + pane.allPictures.length + " pictures."
    }

    PrefsText {
        heading: true
        text: "Videos"
    }

    PrefsText {
        text: "A video plays without sound on every display, over and over. Put .mp4, .webm, .mkv or .mov files in " + Wallpapers.videos + "."
    }

    PrefsText {
        visible: Wallpapers.scanning && pane.videos.length === 0
        text: "Looking for videos\u2026"
    }

    PrefsText {
        visible: !Wallpapers.scanning && pane.videos.length === 0
        text: "No videos found."
    }

    Flow {
        width: parent.width
        spacing: 12

        Repeater {
            model: pane.videos

            WallpaperThumb {}
        }
    }

    PrefsText {
        visible: pane.allVideos.length > pane.videos.length
        text: "Showing the first " + pane.videos.length + " of " + pane.allVideos.length + " videos."
    }
}
