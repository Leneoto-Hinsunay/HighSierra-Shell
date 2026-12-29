import QtQuick
import "../../lib/dock.js" as DockLogic
import "../../styles"

// One application in the Launchpad grid: icon and name. Purely visual; LaunchpadView
// places it and decides what a click does.
Item {
    id: root

    // An app from lib/launchpad.js, plus `iconUrl`.
    property var app
    property bool selected: false
    property bool hovered: false

    signal clicked

    readonly property alias image: image
    readonly property bool showsFallback: image.status !== Image.Ready
    readonly property string label: app ? app.name : ""

    implicitWidth: LaunchpadTheme.cellWidth
    implicitHeight: LaunchpadTheme.cellHeight

    Rectangle {
        anchors.fill: parent
        anchors.margins: 4
        radius: LaunchpadTheme.selectionRadius
        color: root.selected ? LaunchpadTheme.selectionColor : (root.hovered ? LaunchpadTheme.hoverColor : "transparent")
    }

    Item {
        id: art

        width: LaunchpadTheme.iconSize
        height: LaunchpadTheme.iconSize
        anchors.horizontalCenter: parent.horizontalCenter
        y: 12

        Image {
            id: image

            anchors.fill: parent
            source: root.app && root.app.iconUrl ? root.app.iconUrl : ""
            sourceSize: Qt.size(LaunchpadTheme.iconSize * 2, LaunchpadTheme.iconSize * 2)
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
            color: DockLogic.fallbackColor(root.label)

            Text {
                anchors.centerIn: parent
                text: DockLogic.initialOf(root.label)
                color: Colors.white
                font.family: MenuTheme.fontFamily
                font.pixelSize: parent.width * 0.5
                font.bold: true
            }
        }
    }

    // The name, with a soft shadow underneath so it reads on any wallpaper.
    Item {
        anchors.top: art.bottom
        anchors.topMargin: LaunchpadTheme.labelTopGap
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        height: LaunchpadTheme.labelFontSize * 1.5

        Text {
            x: 1
            y: 1
            width: parent.width
            text: root.label
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignHCenter
            color: LaunchpadTheme.labelShadowColor
            font.family: MenuTheme.fontFamily
            font.pixelSize: LaunchpadTheme.labelFontSize
        }

        Text {
            id: labelText

            objectName: "label"
            width: parent.width
            text: root.label
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignHCenter
            color: LaunchpadTheme.labelColor
            font.family: MenuTheme.fontFamily
            font.pixelSize: LaunchpadTheme.labelFontSize
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onEntered: root.hovered = true
        onExited: root.hovered = false
        onClicked: root.clicked()
    }
}
