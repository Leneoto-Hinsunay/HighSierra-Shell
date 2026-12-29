import QtQuick
import QtMultimedia
import "../lib/prefs.js" as Logic
import "../services"

// The video wallpaper of one display, drawn over its still picture (Desktop.qml). It is the only file that
// needs Qt Multimedia, and Desktop.qml loads it through a Loader: without qt6-multimedia only this file fails to
// load, and the desktop keeps showing the still picture.
// The video loops without end. No audio output is attached, so it is silent and does not use a sound device.
Item {
    id: root

    readonly property alias player: player
    readonly property alias output: output

    MediaPlayer {
        id: player

        source: Logic.fileUrl(ShellConfig.wallpaper)
        videoOutput: output
        loops: MediaPlayer.Infinite

        Component.onCompleted: play()
        // A new file starts from the beginning, and plays.
        onSourceChanged: play()
        onPlaybackStateChanged: {
            if (playbackState === MediaPlayer.PlayingState)
                console.info("[HighSierra] video wallpaper playing:", source);
        }
        onErrorOccurred: (error, errorString) => console.warn("[HighSierra] video wallpaper cannot be played:", errorString, source)
    }

    // "Tile" has no meaning for a video: it is drawn as Fill.
    VideoOutput {
        id: output

        anchors.fill: parent
        fillMode: ShellConfig.wallpaperFillName === "fit" ? VideoOutput.PreserveAspectFit
            : ShellConfig.wallpaperFillName === "stretch" ? VideoOutput.Stretch
            : VideoOutput.PreserveAspectCrop
    }
}
