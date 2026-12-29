import QtQuick
import "../../lib/sysinfo.js" as Parse
import "../../styles"
import "../menubar"

// "About This Computer", laid out like KDE's Info Center ("About this System"): the distribution's
// logo and name on top, then a Software and a Hardware section of "Label: value" rows, and a
// "Copy to Clipboard" button. Enter and Escape close it.
//
// It knows nothing about the system: SystemInfo hands it the rows (see lib/sysinfo.js: aboutSections).
Item {
    id: root

    property string title: ""
    // URL of the distribution's logo; "" draws the Hyprland mark instead.
    property string logoSource: ""
    // [{ title, rows: [{ label, value }] }]
    property var sections: []
    property bool canCopy: false
    // Set for a moment after the text was copied.
    property bool copied: false

    signal accepted()
    signal copyRequested(string text)

    function copy() {
        root.copyRequested(Parse.clipboardText(root.sections));
        root.copied = true;
        copiedTimer.restart();
    }

    implicitWidth: MenuTheme.aboutWidth
    implicitHeight: content.implicitHeight + 2 * MenuTheme.aboutPadding
    focus: true

    Keys.onReturnPressed: root.accepted()
    Keys.onEnterPressed: root.accepted()
    Keys.onEscapePressed: root.accepted()
    Keys.onPressed: event => {
        if (root.canCopy && event.matches(StandardKey.Copy)) {
            root.copy();
            event.accepted = true;
        }
    }

    Timer {
        id: copiedTimer

        interval: 1500
        onTriggered: root.copied = false
    }

    Rectangle {
        anchors.fill: parent
        radius: 8
        color: MenuTheme.sheetColor
        border.width: 1
        border.color: MenuTheme.controlBorderColor
    }

    Column {
        id: content
        x: MenuTheme.aboutPadding
        y: MenuTheme.aboutPadding
        width: parent.width - 2 * MenuTheme.aboutPadding
        spacing: MenuTheme.aboutSectionGap

        // Logo and name
        Column {
            width: parent.width
            spacing: 8

            Item {
                width: parent.width
                height: MenuTheme.aboutLogoSize

                Image {
                    id: logo

                    anchors.centerIn: parent
                    width: MenuTheme.aboutLogoSize
                    height: MenuTheme.aboutLogoSize
                    visible: root.logoSource !== "" && status !== Image.Error
                    source: root.logoSource
                    sourceSize: Qt.size(2 * MenuTheme.aboutLogoSize, 2 * MenuTheme.aboutLogoSize)
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                    asynchronous: true
                }

                HyprlandMark {
                    anchors.centerIn: parent
                    visible: !logo.visible
                    markHeight: 0.8 * MenuTheme.aboutLogoSize
                    color: MenuTheme.rowTextColor
                }
            }

            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: root.title
                wrapMode: Text.WordWrap
                font.family: MenuTheme.fontFamily
                font.pixelSize: MenuTheme.aboutTitleFontSize
                font.bold: true
                color: MenuTheme.rowTextColor
            }
        }

        // Software, Hardware
        Repeater {
            model: root.sections

            Column {
                id: section

                required property var modelData

                width: parent.width
                spacing: MenuTheme.aboutRowGap

                // The section's name sits in the label column, a thin rule runs on to the right edge.
                Item {
                    width: parent.width
                    height: sectionTitle.implicitHeight + 2

                    Text {
                        id: sectionTitle

                        width: MenuTheme.aboutLabelWidth
                        horizontalAlignment: Text.AlignRight
                        text: section.modelData.title
                        font.family: MenuTheme.fontFamily
                        font.pixelSize: MenuTheme.fontSize
                        font.bold: true
                        color: MenuTheme.rowTextColor
                    }

                    Rectangle {
                        x: MenuTheme.aboutLabelWidth + MenuTheme.aboutColumnGap
                        anchors.verticalCenter: sectionTitle.verticalCenter
                        width: parent.width - x
                        height: 1
                        color: MenuTheme.separatorColor
                    }
                }

                Repeater {
                    model: section.modelData.rows

                    Row {
                        id: infoRow

                        required property var modelData

                        width: parent.width
                        spacing: MenuTheme.aboutColumnGap

                        Text {
                            width: MenuTheme.aboutLabelWidth
                            horizontalAlignment: Text.AlignRight
                            text: infoRow.modelData.label + ":"
                            font.family: MenuTheme.fontFamily
                            font.pixelSize: MenuTheme.fontSize
                            color: MenuTheme.rowTextColor
                        }

                        Text {
                            width: infoRow.width - MenuTheme.aboutLabelWidth - MenuTheme.aboutColumnGap
                            text: infoRow.modelData.value
                            wrapMode: Text.Wrap
                            font.family: MenuTheme.fontFamily
                            font.pixelSize: MenuTheme.fontSize
                            color: MenuTheme.rowTextColor
                        }
                    }
                }
            }
        }

        Row {
            anchors.right: parent.right
            spacing: 10
            layoutDirection: Qt.RightToLeft

            // Rows are laid out right to left: the default button comes first.
            SheetButton {
                objectName: "okButton"
                primary: true
                text: "OK"
                onClicked: root.accepted()
            }

            SheetButton {
                objectName: "copyButton"
                visible: root.canCopy
                text: root.copied ? "Copied" : "Copy to Clipboard"
                onClicked: root.copy()
            }
        }
    }
}
