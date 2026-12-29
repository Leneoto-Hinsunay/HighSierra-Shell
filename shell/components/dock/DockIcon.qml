import QtQuick
import "../../lib/dock.js" as DockLogic
import "../../styles"

// One thing in the Dock: an application icon (with its running dot), a minimized window,
// the separator or the Trash. Purely visual; DockShelf places it and handles the pointer.
Item {
    id: root

    // A Dock item from lib/dock.js.
    property var item
    // Current icon size (changes while the Dock magnifies).
    property real size: 56
    property bool reduceMotion: false

    readonly property string kind: item ? item.kind : ""
    readonly property bool launching: !!item && !!item.launching
    // How far the icon is lifted by the launch bounce (0 or negative).
    property real lift: 0

    // Room under the icon for the running dot.
    readonly property int dotArea: 8
    // What is currently drawn (also what tests look at).
    readonly property bool showsDot: kind === "app" && !!item && !!item.running
    readonly property bool showsFallback: (kind === "app" || kind === "minimized") && image.status !== Image.Ready
    // The Launchpad and the Trash show the icon theme's picture (KDE Breeze) when it has one,
    // else the drawings of LaunchpadGlyph and DockGlyph.
    readonly property bool usesThemeArt: (kind === "launchpad" || kind === "trash") && themeImage.status === Image.Ready

    implicitWidth: kind === "separator" ? 1 : size
    implicitHeight: size + dotArea

    // ---- separator -----------------------------------------------------------------------
    Rectangle {
        objectName: "separatorLine"
        visible: root.kind === "separator"
        width: 1
        height: root.size > 0 ? root.size : 40
        anchors.horizontalCenter: parent.horizontalCenter
        color: DockTheme.separatorColor
    }

    // ---- the icon itself ---------------------------------------------------------------------
    Item {
        id: art

        visible: root.kind !== "separator"
        width: root.size
        height: root.size
        y: root.lift
        opacity: root.item && root.item.hidden ? 0.6 : (root.launching && root.reduceMotion ? 0.7 : 1)

        // Minimized window: the icon on a small window-shaped card.
        Rectangle {
            visible: root.kind === "minimized"
            anchors.fill: parent
            anchors.margins: root.size * 0.06
            radius: root.size * 0.1
            color: DockTheme.minimizedCardColor
            border.width: 1
            border.color: DockTheme.minimizedCardBorderColor
        }

        Item {
            id: appArt
            visible: root.kind === "app" || root.kind === "minimized"
            anchors.centerIn: parent
            width: root.kind === "minimized" ? root.size * 0.62 : root.size
            height: width

            Image {
                id: image
                anchors.fill: parent
                source: root.item && root.item.iconUrl ? root.item.iconUrl : ""
                // Rasterise once at the largest size the Dock can reach, so magnifying
                // never reloads the icon.
                sourceSize: Qt.size(DockTheme.maxRasterSize, DockTheme.maxRasterSize)
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                smooth: true
                mipmap: true
            }

            // No usable icon: a coloured tile with the application's initial.
            Rectangle {
                visible: root.showsFallback
                anchors.fill: parent
                radius: width * 0.22
                color: DockLogic.fallbackColor(root.item ? (root.item.name || root.item.title) : "")

                Text {
                    anchors.centerIn: parent
                    text: DockLogic.initialOf(root.item ? (root.item.name || root.item.title) : "")
                    color: DockTheme.fallbackTextColor
                    font.family: MenuTheme.fontFamily
                    font.pixelSize: parent.width * 0.5
                    font.bold: true
                }
            }
        }

        Image {
            id: themeImage

            visible: root.usesThemeArt
            anchors.fill: parent
            source: (root.kind === "launchpad" || root.kind === "trash") && root.item && root.item.iconUrl ? root.item.iconUrl : ""
            sourceSize: Qt.size(DockTheme.maxRasterSize, DockTheme.maxRasterSize)
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            smooth: true
            mipmap: true
        }

        LaunchpadGlyph {
            visible: root.kind === "launchpad" && !root.usesThemeArt
            anchors.fill: parent
        }

        DockGlyph {
            visible: root.kind === "trash" && !root.usesThemeArt
            anchors.fill: parent
            full: root.item ? !!root.item.full : false
        }
    }

    // ---- running dot -----------------------------------------------------------------------------
    Rectangle {
        visible: root.showsDot
        width: DockTheme.dotSize + 2
        height: width
        radius: width / 2
        color: DockTheme.dotHaloColor
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.size + 2

        Rectangle {
            anchors.centerIn: parent
            width: DockTheme.dotSize
            height: width
            radius: width / 2
            color: DockTheme.dotColor
        }
    }

    // ---- launch bounce -----------------------------------------------------------------------------
    SequentialAnimation {
        running: root.launching && !root.reduceMotion
        loops: Animation.Infinite

        NumberAnimation {
            target: root
            property: "lift"
            to: -DockTheme.bounceHeight
            duration: DockTheme.bounceDuration
            easing.type: Easing.OutQuad
        }
        NumberAnimation {
            target: root
            property: "lift"
            to: 0
            duration: DockTheme.bounceDuration
            easing.type: Easing.InQuad
        }
        PauseAnimation {
            duration: DockTheme.hiddenFadeMs
        }

        onRunningChanged: {
            if (!running)
                root.lift = 0;
        }
    }
}
