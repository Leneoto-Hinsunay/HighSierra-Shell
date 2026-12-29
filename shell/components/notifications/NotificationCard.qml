import QtQuick
import "../../lib/notifications.js" as Logic
import "../../styles"

// One notification: a light banner (inCenter false) or a card in Notification Center
// (inCenter true, on the dark panel). Purely presentational: it shows the snapshot it is
// given (lib/notifications.js, snapshot, plus `iconUrl`) and reports what the user did.
// Moving the pointer onto it shows its buttons.
Item {
    id: root

    required property var record
    property bool inCenter: false
    // The time the "5m ago" label counts from; the caller refreshes it now and then.
    property real now: Date.now()

    readonly property bool hovered: hover.hovered
    readonly property var buttons: Logic.buttonActions(record).slice(0, 2)
    readonly property bool showButtons: hovered && (!inCenter || buttons.length > 0)
    readonly property color textColor: inCenter ? NotificationTheme.panelTextColor : NotificationTheme.bannerTextColor
    readonly property color secondaryTextColor: inCenter ? NotificationTheme.panelSecondaryTextColor : NotificationTheme.bannerSecondaryTextColor
    readonly property int sideWidth: 64

    // The card was clicked (not a button on it).
    signal activated()
    // Banner: Close. Center: the small x.
    signal closeRequested()
    signal actionTriggered(string identifier)

    implicitWidth: inCenter ? NotificationTheme.panelWidth - 2 * NotificationTheme.panelPadding : NotificationTheme.bannerWidth
    implicitHeight: Math.max(NotificationTheme.bannerMinHeight, texts.implicitHeight + 2 * NotificationTheme.cardPadding)

    HoverHandler {
        id: hover
    }

    Rectangle {
        id: background

        anchors.fill: parent
        radius: NotificationTheme.bannerRadius
        color: root.inCenter ? (root.hovered ? NotificationTheme.cardHoverColor : NotificationTheme.cardColor) : NotificationTheme.bannerColor
        border.width: root.inCenter ? 0 : 1
        border.color: NotificationTheme.bannerBorderColor
    }

    // The whole card; the buttons above it take their own clicks.
    MouseArea {
        anchors.fill: parent
        onClicked: root.activated()
    }

    Item {
        id: iconBox

        x: NotificationTheme.cardPadding
        y: NotificationTheme.cardPadding
        width: NotificationTheme.iconSize
        height: NotificationTheme.iconSize

        Image {
            id: iconImage

            anchors.fill: parent
            visible: source != "" && status === Image.Ready
            source: root.record.iconUrl !== undefined ? root.record.iconUrl : ""
            sourceSize: Qt.size(NotificationTheme.iconSize * 2, NotificationTheme.iconSize * 2)
            fillMode: Image.PreserveAspectFit
            smooth: true
            asynchronous: true
        }

        // No picture: a coloured square with the application's initial.
        Rectangle {
            anchors.fill: parent
            visible: !iconImage.visible
            radius: 8
            color: Logic.placeholderColor(root.record.appName)

            Text {
                anchors.centerIn: parent
                text: Logic.initial(root.record.appName)
                color: Colors.white
                font.family: MenuTheme.fontFamily
                font.pixelSize: NotificationTheme.initialFontSize
                font.bold: true
            }
        }
    }

    Column {
        id: texts

        anchors.left: iconBox.right
        anchors.leftMargin: 10
        anchors.right: side.visible ? side.left : parent.right
        anchors.rightMargin: NotificationTheme.cardPadding
        anchors.top: parent.top
        anchors.topMargin: NotificationTheme.cardPadding
        spacing: 2

        Item {
            width: parent.width
            height: summary.implicitHeight

            Text {
                id: summary

                anchors.left: parent.left
                anchors.right: timeLabel.visible ? timeLabel.left : parent.right
                anchors.rightMargin: timeLabel.visible ? 6 : 0
                elide: Text.ElideRight
                maximumLineCount: 1
                textFormat: Text.PlainText
                text: root.record.summary !== "" ? root.record.summary : root.record.appName
                color: root.textColor
                font.family: MenuTheme.fontFamily
                font.pixelSize: MenuTheme.fontSize
                font.bold: true
            }

            Text {
                id: timeLabel

                visible: root.inCenter
                anchors.right: parent.right
                anchors.baseline: summary.baseline
                text: Logic.relativeTime(root.record.time, root.now)
                color: root.secondaryTextColor
                font.family: MenuTheme.fontFamily
                font.pixelSize: MenuTheme.smallFontSize
            }
        }

        Text {
            id: bodyText

            visible: root.record.body !== ""
            width: parent.width
            wrapMode: Text.Wrap
            maximumLineCount: root.inCenter ? 4 : 2
            elide: Text.ElideRight
            textFormat: Text.PlainText
            text: root.record.body
            color: root.inCenter ? root.textColor : NotificationTheme.bannerTextColor
            font.family: MenuTheme.fontFamily
            font.pixelSize: MenuTheme.fontSize
        }
    }

    // Buttons: Close (banner) and up to two actions, while the pointer is over the card.
    Column {
        id: side

        visible: root.showButtons
        anchors.right: parent.right
        anchors.rightMargin: NotificationTheme.cardPadding
        anchors.verticalCenter: parent.verticalCenter
        width: root.sideWidth
        spacing: 4

        CardButton {
            objectName: "close"
            visible: !root.inCenter
            width: parent.width
            dark: false
            text: "Close"
            onClicked: root.closeRequested()
        }

        Repeater {
            model: root.buttons

            CardButton {
                required property var modelData

                objectName: "action"
                width: side.width
                dark: root.inCenter
                text: modelData.text
                onClicked: root.actionTriggered(modelData.identifier)
            }
        }
    }

    // Center: a small x at the top left corner while hovered.
    Rectangle {
        id: closeCircle

        objectName: "closeCircle"
        visible: root.inCenter && root.hovered
        x: -5
        y: -5
        width: 16
        height: 16
        radius: 8
        color: closeArea.containsMouse ? NotificationTheme.closeCircleHoverColor : NotificationTheme.closeCircleColor
        border.width: 1
        border.color: NotificationTheme.closeCircleBorderColor

        Text {
            anchors.centerIn: parent
            text: "\u00d7"
            color: NotificationTheme.closeCircleGlyphColor
            font.pixelSize: NotificationTheme.closeCircleGlyphSize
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
