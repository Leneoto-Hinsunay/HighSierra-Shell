import QtQuick
import "../../styles"

// A paragraph of explanation under a control, or a heading (bold).
Text {
    property bool heading: false
    property bool secondary: !heading

    width: parent ? parent.width : 0
    wrapMode: Text.WordWrap
    textFormat: Text.PlainText
    color: secondary ? PrefsTheme.secondaryTextColor : PrefsTheme.textColor
    font.family: MenuTheme.fontFamily
    font.pixelSize: heading ? PrefsTheme.fontSize : PrefsTheme.smallFontSize
    font.bold: heading
}
