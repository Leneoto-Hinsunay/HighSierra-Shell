import QtQuick
import "../../lib/missioncontrol.js" as MC
import "../../styles"

// Mission Control's contents: the Spaces along the top and the windows of the current
// Space laid out below. Purely presentational: the window around it reads the compositor's
// state, supplies it here and carries out what the signals ask for.
//
//   monitor   { x, y, width, height } of this screen in compositor coordinates
//   spaces    [{ id, name, current, windows: [{ x, y, width, height }] }]
//   windows   [{ id, title, appId, iconUrl, width, height, ref }] of the current Space
FocusScope {
    id: root

    property var monitor: ({ x: 0, y: 0, width: 1920, height: 1080 })
    property var spaces: []
    property var windows: []
    property url wallpaper
    property bool reduceMotion: false
    property Component preview

    // The selected tile (-1 = none), for the keyboard.
    property int selected: -1
    // The Space a dragged window is over, or -1.
    property int dropSpaceId: -1

    signal windowActivated(var window)
    signal windowClosed(var window)
    signal spaceSelected(int id)
    signal windowDropped(var window, int spaceId)
    signal newSpaceRequested
    signal dismissed

    // ---- geometry -------------------------------------------------------------------------------
    readonly property real aspect: monitor.height > 0 ? monitor.width / monitor.height : 16 / 9
    readonly property var strip: MC.stripLayout(spaces.length + 1, width, MissionControlTheme.thumbHeight, aspect, MissionControlTheme.thumbGap)
    readonly property real stripBottom: MissionControlTheme.stripTopMargin + MissionControlTheme.thumbHeight + MissionControlTheme.labelHeight
    readonly property var area: ({
        x: MissionControlTheme.areaMargin,
        y: stripBottom + MissionControlTheme.areaTopGap,
        width: Math.max(0, width - 2 * MissionControlTheme.areaMargin),
        height: Math.max(0, height - stripBottom - MissionControlTheme.areaTopGap - MissionControlTheme.areaMargin)
    })
    readonly property var tiles: MC.layoutTiles(windows.map(w => ({ id: w.id, width: w.width, height: w.height })), area, {
        gap: MissionControlTheme.tileGap,
        maxScale: MissionControlTheme.maxScale
    })
    // The strip's thumbnails as rectangles in this item's coordinates (for dropping).
    readonly property var thumbRects: spaces.map((space, i) => ({
        id: space.id,
        x: slot(i).x,
        y: MissionControlTheme.stripTopMargin,
        width: slot(i).width,
        height: slot(i).height
    }))

    readonly property alias tileRepeater: tileRepeater
    readonly property alias thumbRepeater: thumbRepeater

    onWindowsChanged: selected = Math.min(selected, windows.length - 1)

    // While `spaces` or `windows` change, the layouts below are re-evaluated one after the
    // other; a delegate may briefly ask for an entry that does not exist yet.
    function slot(index) {
        return strip[index] || { x: 0, width: 0, height: 0 };
    }

    function tile(index) {
        return tiles[index] || { x: 0, y: 0, width: 0, height: 0 };
    }

    function tileAt(index) {
        return tileRepeater.itemAt(index);
    }

    function thumbAt(index) {
        return thumbRepeater.itemAt(index);
    }

    function activateSelected() {
        if (selected >= 0 && selected < windows.length)
            windowActivated(windows[selected]);
    }

    function dropTargetAt(x, y, fromSpaceId) {
        const id = MC.hitTest(thumbRects, x, y);
        return id !== null && id !== fromSpaceId ? id : -1;
    }

    Keys.onPressed: event => {
        event.accepted = true;
        switch (event.key) {
        case Qt.Key_Escape:
            dismissed();
            break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            activateSelected();
            break;
        case Qt.Key_Left:
            selected = MC.neighbour(tiles, selected, "left");
            break;
        case Qt.Key_Right:
            selected = MC.neighbour(tiles, selected, "right");
            break;
        case Qt.Key_Up:
            selected = MC.neighbour(tiles, selected, "up");
            break;
        case Qt.Key_Down:
            selected = MC.neighbour(tiles, selected, "down");
            break;
        case Qt.Key_1:
        case Qt.Key_2:
        case Qt.Key_3:
        case Qt.Key_4:
        case Qt.Key_5:
        case Qt.Key_6:
        case Qt.Key_7:
        case Qt.Key_8:
        case Qt.Key_9:
            spaceSelected(event.key - Qt.Key_0);
            break;
        default:
            event.accepted = false;
        }
    }

    // A click on the empty desktop leaves Mission Control.
    MouseArea {
        anchors.fill: parent
        onClicked: root.dismissed()
    }

    // ---- the Spaces ------------------------------------------------------------------------------------
    Repeater {
        id: thumbRepeater

        model: root.spaces

        delegate: SpaceThumb {
            required property var modelData
            required property int index

            x: root.slot(index).x
            y: MissionControlTheme.stripTopMargin
            width: root.slot(index).width
            height: root.slot(index).height + MissionControlTheme.labelHeight
            name: modelData.name
            current: modelData.current
            dropTarget: root.dropSpaceId === modelData.id
            wallpaper: root.wallpaper
            miniWindows: modelData.windows.map(w => MC.thumbRect(w, root.monitor, width, root.slot(index).height)).filter(r => r !== null)
            onClicked: root.spaceSelected(modelData.id)
        }
    }

    // "+": a new Space.
    Rectangle {
        id: addButton

        objectName: "add"
        x: root.slot(root.spaces.length).x
        y: MissionControlTheme.stripTopMargin
        width: root.slot(root.spaces.length).width
        height: root.slot(root.spaces.length).height
        radius: MissionControlTheme.thumbRadius
        color: addArea.containsMouse ? MissionControlTheme.addHoverColor : MissionControlTheme.addColor

        Text {
            anchors.centerIn: parent
            text: "+"
            color: Colors.white
            font.family: MenuTheme.fontFamily
            font.pixelSize: MissionControlTheme.addFontSize
            font.weight: Font.Light
        }

        MouseArea {
            id: addArea

            anchors.fill: parent
            hoverEnabled: true
            onClicked: root.newSpaceRequested()
        }
    }

    // ---- the windows ---------------------------------------------------------------------------------------
    Repeater {
        id: tileRepeater

        model: root.windows

        delegate: WindowTile {
            required property var modelData
            required property int index

            win: modelData
            selected: index === root.selected
            reduceMotion: root.reduceMotion
            preview: root.preview
            space: root
            x: root.tile(index).x
            y: root.tile(index).y
            width: root.tile(index).width
            height: root.tile(index).height

            onActivated: root.windowActivated(modelData)
            onCloseRequested: root.windowClosed(modelData)
            onDragMoved: (px, py) => {
                const current = root.spaces.find(s => s.current);
                root.dropSpaceId = root.dropTargetAt(px, py, current ? current.id : -1);
            }
            onDropped: (px, py) => {
                const current = root.spaces.find(s => s.current);
                const target = root.dropTargetAt(px, py, current ? current.id : -1);
                root.dropSpaceId = -1;
                if (target >= 0)
                    root.windowDropped(modelData, target);
            }
        }
    }
}
