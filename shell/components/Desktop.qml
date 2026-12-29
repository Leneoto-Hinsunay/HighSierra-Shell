import QtQuick
import Quickshell
import Quickshell.Wayland
import "../lib/prefs.js" as Logic
import "../services"
import "../styles"

// The desktop background: one full-screen layer-shell surface per monitor,
// below all windows, never taking keyboard focus.
// The wallpaper is a picture, an animated GIF or a video. Underneath is always a still picture (the picture itself,
// the first frame of the GIF, the poster frame of the video); the GIF or the video plays over it.
PanelWindow {
    id: root

    // Set by Variants.
    required property var modelData

    // "image", "gif" or "video" ("" for a file that is tried as a picture).
    readonly property string kind: Logic.wallpaperKind(ShellConfig.wallpaper)
    // GIFs and videos move unless animation is turned off in System Preferences.
    readonly property bool animated: ShellConfig.wallpaperAnimate
    readonly property int decodeLimit: {
        const screenSize = root.screen ? Math.max(root.screen.width, root.screen.height) * (root.screen.devicePixelRatio || 1) : 0;
        return Math.max(4096, Math.ceil(screenSize));
    }

    screen: modelData
    color: Colors.desktopGradientTop

    // Cover the whole output, ignoring space reserved by panels.
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore

    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "hs-desktop"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Component.onCompleted: console.info("[HighSierra] desktop surface created for screen", screen ? screen.name : "(none)")

    // Fallback shown until the wallpaper is ready, or permanently if it fails to load.
    Rectangle {
        anchors.fill: parent

        gradient: Gradient {
            GradientStop {
                position: 0.0
                color: Colors.desktopGradientTop
            }
            GradientStop {
                position: 1.0
                color: Colors.desktopGradientBottom
            }
        }
    }

    Image {
        id: still

        anchors.fill: parent
        source: WallpaperStills.current
        fillMode: ShellConfig.wallpaperFillMode
        asynchronous: true
        smooth: true

        // A photo of 12000 x 8000 pixels takes about 380 MB of memory once decoded (and a texture
        // larger than the graphics card allows is not drawn at all), for a screen that shows at most
        // 4K. sourceSize only ever reduces: pictures are decoded at no more than 4096 pixels on the
        // longer side, or the screen's own size when that is larger. Tiles keep their native size.
        sourceSize: ShellConfig.wallpaperFillMode === Image.Tile
            ? Qt.size(0, 0)
            : Qt.size(root.decodeLimit, root.decodeLimit)

        onStatusChanged: {
            if (status === Image.Error)
                console.warn("[HighSierra] wallpaper failed to load:", source);
            else if (status === Image.Ready)
                console.info("[HighSierra] wallpaper loaded:", source);
        }

        // Fade in once decoded so the wallpaper never pops.
        opacity: status === Image.Ready ? 1 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: ShellConfig.reduceMotion ? 0 : DesktopTheme.wallpaperFadeMs
                easing.type: Easing.OutCubic
            }
        }
    }

    // An animated GIF, drawn by QtQuick itself.
    AnimatedImage {
        id: gif

        anchors.fill: parent
        source: root.kind === "gif" && root.animated ? Logic.fileUrl(ShellConfig.wallpaper) : ""
        fillMode: ShellConfig.wallpaperFillMode
        playing: true
        smooth: true

        opacity: status === Image.Ready ? 1 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: ShellConfig.reduceMotion ? 0 : DesktopTheme.wallpaperFadeMs
                easing.type: Easing.OutCubic
            }
        }
    }

    // A video. It needs Qt Multimedia, which is not a dependency of Quickshell: VideoWallpaper.qml is loaded only
    // when a video is the wallpaper and animation is on, and if it cannot be loaded the still picture stays.
    Loader {
        id: video

        anchors.fill: parent
        active: root.kind === "video" && root.animated && !WallpaperStills.videoUnavailable
        source: "VideoWallpaper.qml"

        onStatusChanged: {
            if (status === Loader.Error) {
                console.warn("[HighSierra] video wallpaper unavailable: Qt Multimedia could not be loaded (install qt6-multimedia-ffmpeg)");
                WallpaperStills.videoUnavailable = true;
            }
        }
    }
}
