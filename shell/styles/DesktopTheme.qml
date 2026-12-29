pragma Singleton

import QtQuick

// Look of the desktop layer (wallpaper). A plain QtObject.
QtObject {
    // The wallpaper fades in over the fallback gradient when it has loaded.
    readonly property int wallpaperFadeMs: 250
}
