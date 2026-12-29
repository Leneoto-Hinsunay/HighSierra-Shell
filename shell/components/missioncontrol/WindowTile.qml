import QtQuick
import "../../lib/dock.js" as DockLogic
import "../../styles"

// One window in Mission Control: a picture of it (when the compositor can provide one,
// otherwise a card with the application's icon), the application icon and title under
// it, a close button on hover. A click activates it; dragging it onto a Space moves it.
Item {
    id: root

    // { id, title, appId, iconUrl, ref }
    property var win
    property bool selected: false
    property bool reduceMotion: false
    // Optional: a Component for an Item with `captureSource` and `hasContent` (a ScreencopyView).
    property Component preview
    // What the window being dragged reports its pointer position in.
    property Item space

    readonly property bool hovered: hover.hovered
    readonly property var captureSource: win && win.ref ? win.ref.wayland : null
    readonly property bool previewReady: loader.item !== null && loader.item.hasContent === true
    readonly property alias closeButton: closeButton
    readonly property alias previewLoader: loader

    property bool dragging: false
    property point dragOffset: Qt.point(0, 0)
    property point pressPoint: Qt.point(0, 0)

    signal activated
    signal closeRequested
    // The pointer, in the coordinates of `space`.
    signal dragMoved(real x, real y)
    signal dropped(real x, real y)

    z: dragging ? 100 : 0
    transform: [
        Scale {
            origin.x: root.pressPoint.x
            origin.y: root.pressPoint.y
            xScale: root.dragging ? MissionControlTheme.dragScale : 1
            yScale: root.dragging ? MissionControlTheme.dragScale : 1
        },
        Translate {
            x: root.dragOffset.x
            y: root.dragOffset.y
        }
    ]

    Behavior on x {
        enabled: !root.reduceMotion && !root.dragging
        NumberAnimation { duration: MissionControlTheme.tileMs; easing.type: Easing.OutCubic }
    }
    Behavior on y {
        enabled: !root.reduceMotion && !root.dragging
        NumberAnimation { duration: MissionControlTheme.tileMs; easing.type: Easing.OutCubic }
    }
    Behavior on width {
        enabled: !root.reduceMotion && !root.dragging
        NumberAnimation { duration: MissionControlTheme.tileMs; easing.type: Easing.OutCubic }
    }
    Behavior on height {
        enabled: !root.reduceMotion && !root.dragging
        NumberAnimation { duration: MissionControlTheme.tileMs; easing.type: Easing.OutCubic }
    }

    HoverHandler {
        id: hover
    }

    // ---- the picture -------------------------------------------------------------------------
    Rectangle {
        id: card

        anchors.fill: parent
        radius: MissionControlTheme.tileRadius
        color: MissionControlTheme.tileFallbackColor
        clip: true

        Loader {
            id: loader

            anchors.fill: parent
            sourceComponent: root.preview
        }

        // The preview follows the window it shows.
        Binding {
            target: loader.item
            property: "captureSource"
            value: root.captureSource
            when: loader.item !== null
        }

        // No picture of the window: its application icon on the card.
        Item {
            visible: !root.previewReady
            anchors.centerIn: parent
            width: MissionControlTheme.tileIconSize
            height: width

            Image {
                id: bigIcon

                anchors.fill: parent
                source: root.win && root.win.iconUrl ? root.win.iconUrl : ""
                sourceSize: Qt.size(width * 2, height * 2)
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                smooth: true
            }

            Rectangle {
                visible: bigIcon.status !== Image.Ready
                anchors.fill: parent
                radius: width * 0.22
                color: DockLogic.fallbackColor(root.win ? (root.win.appId || root.win.title) : "")

                Text {
                    anchors.centerIn: parent
                    text: DockLogic.initialOf(root.win ? (root.win.appId || root.win.title) : "")
                    color: Colors.white
                    font.family: MenuTheme.fontFamily
                    font.pixelSize: parent.width * 0.5
                    font.bold: true
                }
            }
        }
    }

    Rectangle {
        objectName: "outline"
        anchors.fill: parent
        radius: MissionControlTheme.tileRadius
        color: "transparent"
        border.width: root.selected ? MissionControlTheme.tileSelectedBorderWidth : MissionControlTheme.tileBorderWidth
        border.color: root.selected ? MissionControlTheme.tileSelectedBorderColor
                                    : (root.hovered ? MissionControlTheme.tileHoverBorderColor : MissionControlTheme.tileBorderColor)
    }

    // ---- title ---------------------------------------------------------------------------------
    Text {
        objectName: "title"
        visible: !root.dragging
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height + 20
        width: Math.max(root.width, 120)
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        text: root.win ? root.win.title : ""
        color: MissionControlTheme.tileTitleColor
        font.family: MenuTheme.fontFamily
        font.pixelSize: MissionControlTheme.tileTitleFontSize
    }

    // The application icon straddling the bottom edge.
    Image {
        visible: !root.dragging && status === Image.Ready
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height - height / 2
        width: 28
        height: 28
        source: root.win && root.win.iconUrl ? root.win.iconUrl : ""
        sourceSize: Qt.size(56, 56)
        asynchronous: true
        smooth: true
    }

    // ---- clicks and dragging ----------------------------------------------------------------------
    MouseArea {
        id: mouse

        property bool wasDragged: false

        anchors.fill: parent
        acceptedButtons: Qt.LeftButton

        function toSpace(x, y) {
            return root.space ? mapToItem(root.space, x, y) : Qt.point(x, y);
        }

        onPressed: event => {
            wasDragged = false;
            root.pressPoint = Qt.point(event.x, event.y);
            mouse.start = toSpace(event.x, event.y);
        }
        onPositionChanged: event => {
            if (!pressed)
                return;
            const p = toSpace(event.x, event.y);
            const dx = p.x - mouse.start.x;
            const dy = p.y - mouse.start.y;
            if (!root.dragging && Math.sqrt(dx * dx + dy * dy) >= MissionControlTheme.dragThreshold) {
                root.dragging = true;
                wasDragged = true;
            }
            if (root.dragging) {
                root.dragOffset = Qt.point(dx, dy);
                root.dragMoved(p.x, p.y);
            }
        }
        onReleased: event => {
            if (!root.dragging)
                return;
            const p = toSpace(event.x, event.y);
            root.dragging = false;
            root.dragOffset = Qt.point(0, 0);
            root.dropped(p.x, p.y);
        }
        onClicked: {
            if (!wasDragged)
                root.activated();
        }

        property point start: Qt.point(0, 0)
    }

    // ---- close -----------------------------------------------------------------------------------------
    Rectangle {
        id: closeButton

        visible: root.hovered && !root.dragging
        x: 6
        y: 6
        width: MissionControlTheme.closeButtonSize
        height: width
        radius: width / 2
        color: closeArea.containsMouse ? MissionControlTheme.closeButtonHoverColor : MissionControlTheme.closeButtonColor

        Text {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -1
            text: "\u00d7"
            color: MissionControlTheme.closeGlyphColor
            font.family: MenuTheme.fontFamily
            font.pixelSize: MissionControlTheme.closeGlyphSize
            font.bold: true
        }

        MouseArea {
            id: closeArea

            anchors.fill: parent
            hoverEnabled: true
            onClicked: root.closeRequested()
        }
    }
}
