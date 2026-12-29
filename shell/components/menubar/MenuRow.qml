import QtQuick
import "../../styles"

// One row of a dropdown menu: check/radio mark, label, shortcut, submenu arrow.
// Purely visual: hit-testing and keyboard handling live in MenuPanel.
Item {
    id: root

    property string text: ""
    property string shortcut: ""
    property string toggle: ""      // "", "checkmark" or "radio"
    property bool checked: false
    property bool separator: false
    property bool hasSubmenu: false
    property bool highlighted: false

    // Width this row needs to show everything without clipping.
    readonly property real naturalWidth: separator ? 0
        : MenuTheme.checkColumnWidth + label.implicitWidth
          + (shortcut !== "" ? MenuTheme.shortcutGap + shortcutLabel.implicitWidth : 0)
          + MenuTheme.submenuColumnWidth + MenuTheme.rowPaddingRight

    readonly property color textColor: !enabled ? MenuTheme.rowDisabledTextColor
        : highlighted ? MenuTheme.rowHighlightTextColor : MenuTheme.rowTextColor

    implicitHeight: separator ? MenuTheme.separatorRowHeight : MenuTheme.rowHeight

    // Highlight bar, inset slightly from the menu edge.
    Rectangle {
        visible: root.highlighted && !root.separator
        anchors.fill: parent
        anchors.leftMargin: 1
        anchors.rightMargin: 1
        color: MenuTheme.rowHighlightColor
    }

    Rectangle {
        visible: root.separator
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 1
        anchors.rightMargin: 1
        height: 1
        color: MenuTheme.separatorColor
    }

    Text {
        id: mark
        visible: !root.separator && root.toggle !== "" && root.checked
        x: 5
        anchors.verticalCenter: parent.verticalCenter
        text: root.toggle === "radio" ? "\u2022" : "\u2713"
        color: root.textColor
        font.family: MenuTheme.fontFamily
        font.pixelSize: MenuTheme.fontSize
    }

    Text {
        id: label
        visible: !root.separator
        x: MenuTheme.checkColumnWidth
        anchors.verticalCenter: parent.verticalCenter
        text: root.text
        color: root.textColor
        font.family: MenuTheme.fontFamily
        font.pixelSize: MenuTheme.fontSize
    }

    Text {
        id: shortcutLabel
        visible: !root.separator && root.shortcut !== ""
        anchors.verticalCenter: parent.verticalCenter
        anchors.right: parent.right
        anchors.rightMargin: MenuTheme.rowPaddingRight + MenuTheme.submenuColumnWidth
        text: root.shortcut
        color: !root.enabled ? MenuTheme.rowDisabledTextColor
            : root.highlighted ? MenuTheme.rowHighlightTextColor : MenuTheme.rowShortcutColor
        font.family: MenuTheme.fontFamily
        font.pixelSize: MenuTheme.fontSize
    }

    Text {
        visible: root.hasSubmenu
        anchors.verticalCenter: parent.verticalCenter
        anchors.right: parent.right
        anchors.rightMargin: 8
        text: "\u25B6"
        color: root.textColor
        font.pixelSize: MenuTheme.submenuArrowSize
    }
}
