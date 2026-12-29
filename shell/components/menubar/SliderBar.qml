import QtQuick
import "../../styles"

// A horizontal slider for popovers. `value` is 0-1 and is owned by the caller; the
// slider only reports user changes through `moved`, so it always shows the real state
// (it follows the pointer while dragging).
Item {
    id: root

    property real value: 0
    readonly property bool pressed: mouse.pressed
    readonly property real shown: pressed ? dragValue : Math.max(0, Math.min(1, value))
    property real dragValue: 0
    property real step: 0.05

    signal moved(real value)

    implicitWidth: 200
    implicitHeight: 18
    activeFocusOnTab: true

    readonly property real handleSize: 14

    function valueAt(x) {
        const usable = width - handleSize;
        return usable <= 0 ? 0 : Math.max(0, Math.min(1, (x - handleSize / 2) / usable));
    }

    function change(next) {
        dragValue = next;
        moved(next);
    }

    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        x: root.handleSize / 2
        width: parent.width - root.handleSize
        height: 4
        radius: 2
        color: MenuTheme.controlTrackColor
        opacity: root.enabled ? 1 : 0.5

        Rectangle {
            width: root.shown * parent.width
            height: parent.height
            radius: parent.radius
            color: MenuTheme.controlFillColor
        }
    }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        x: root.shown * (root.width - root.handleSize)
        width: root.handleSize
        height: root.handleSize
        radius: root.handleSize / 2
        color: MenuTheme.controlColor
        border.width: 1
        border.color: MenuTheme.controlBorderColor
        opacity: root.enabled ? 1 : 0.5
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        enabled: root.enabled
        onPressed: event => root.change(root.valueAt(event.x))
        onPositionChanged: event => {
            if (pressed)
                root.change(root.valueAt(event.x));
        }
    }

    Keys.onLeftPressed: change(Math.max(0, value - step))
    Keys.onRightPressed: change(Math.min(1, value + step))
}
