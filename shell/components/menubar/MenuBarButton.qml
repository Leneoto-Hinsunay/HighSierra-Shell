import QtQuick
import "../../services"
import "../../styles"

// A clickable item in the menu bar (a menu title or an indicator). It shows the
// hover / open states and talks to MenuController; its content is whatever is placed
// inside it. Content should use `textColor` so it follows the open state.
Item {
    id: root

    property string menuId: ""
    property string screenName: ""
    property int horizontalPadding: MenuTheme.barTitlePadding
    // Open or close the menu `menuId` when clicked with the left button.
    property bool toggleOnClick: true
    property alias acceptedButtons: mouse.acceptedButtons
    // Show the pressed look although no menu of ours is open (the Notification Center button).
    property bool active: false

    default property alias content: holder.data

    readonly property bool open: active || MenuController.isOpen(menuId, screenName)
    readonly property bool hovered: mouse.containsMouse
    readonly property color textColor: !enabled ? MenuTheme.barTextDisabledColor
        : open ? MenuTheme.barOpenTextColor : MenuTheme.barTextColor

    // Any mouse button. `mouse.button` tells which.
    signal clicked(var mouse)
    // Mouse wheel; `delta` is the vertical angle delta.
    signal scrolled(int delta)

    implicitWidth: holder.childrenRect.width + 2 * horizontalPadding
    implicitHeight: MenuTheme.barHeight

    Rectangle {
        anchors.fill: parent
        color: root.open ? MenuTheme.barOpenColor
            : root.hovered && root.enabled ? MenuTheme.barHoverColor : "transparent"
    }

    Item {
        id: holder
        x: root.horizontalPadding
        anchors.verticalCenter: parent.verticalCenter
        width: childrenRect.width
        height: childrenRect.height
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton

        onEntered: {
            if (root.menuId !== "")
                MenuController.hover(root.menuId, root.screenName);
        }
        onClicked: event => {
            if (root.toggleOnClick && event.button === Qt.LeftButton && root.menuId !== "")
                MenuController.toggle(root.menuId, root.screenName);
            root.clicked(event);
        }
        onWheel: wheel => root.scrolled(wheel.angleDelta.y)
    }
}
