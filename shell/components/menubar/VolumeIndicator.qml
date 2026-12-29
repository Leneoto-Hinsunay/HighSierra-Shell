import QtQuick
import Quickshell.Services.Pipewire
import "../../lib/menus.js" as Menus
import "../../services"
import "../../styles"

// Output volume: a speaker glyph, and a popover with a slider, mute and the output devices.
MenuBarButton {
    id: root

    menuId: "volume"
    horizontalPadding: MenuTheme.barIndicatorPadding

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var audio: sink ? sink.audio : null
    readonly property real volume: audio ? audio.volume : 0
    readonly property bool muted: audio ? audio.muted : false
    readonly property var outputs: Pipewire.nodes.values.filter(node => node.isSink && !node.isStream && node.audio)

    // Without an audio server there is nothing to show.
    visible: sink !== null

    PwObjectTracker {
        objects: root.outputs.concat(root.sink ? [root.sink] : [])
    }

    Glyph {
        kind: "volume"
        color: root.textColor
        bars: Menus.volumeWaves(root.volume, root.muted)
        muted: root.muted
    }

    PanelPopup {
        anchorItem: root
        menuId: root.menuId
        screenName: root.screenName
        popoverWidth: 240

        Column {
            width: parent.width
            spacing: 8

            Row {
                width: parent.width
                spacing: 8

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Output volume"
                    color: MenuTheme.rowTextColor
                    font.family: MenuTheme.fontFamily
                    font.pixelSize: MenuTheme.fontSize
                    font.bold: true
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Math.round(root.volume * 100) + "%"
                    color: MenuTheme.popoverSecondaryTextColor
                    font.family: MenuTheme.fontFamily
                    font.pixelSize: MenuTheme.fontSize
                }
            }

            SliderBar {
                width: parent.width
                enabled: root.audio !== null && !root.muted
                value: root.volume
                onMoved: value => {
                    if (root.audio)
                        root.audio.volume = value;
                }
            }

            Row {
                width: parent.width
                spacing: 8

                ToggleSwitch {
                    anchors.verticalCenter: parent.verticalCenter
                    checked: root.muted
                    reduceMotion: ShellConfig.reduceMotion
                    enabled: root.audio !== null
                    onToggled: root.audio.muted = !root.muted
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Mute"
                    color: MenuTheme.rowTextColor
                    font.family: MenuTheme.fontFamily
                    font.pixelSize: MenuTheme.fontSize
                }
            }

            Rectangle {
                visible: root.outputs.length > 1
                width: parent.width
                height: 1
                color: MenuTheme.separatorColor
            }

            Repeater {
                model: root.outputs.length > 1 ? root.outputs : []

                Rectangle {
                    id: outputRow
                    required property var modelData
                    readonly property bool current: root.sink === modelData

                    width: parent.width
                    height: 22
                    radius: 3
                    color: outputArea.containsMouse ? MenuTheme.rowHighlightColor : "transparent"

                    Text {
                        x: 4
                        width: 14
                        anchors.verticalCenter: parent.verticalCenter
                        text: outputRow.current ? "\u2713" : ""
                        color: outputArea.containsMouse ? MenuTheme.rowHighlightTextColor : MenuTheme.rowTextColor
                        font.pixelSize: MenuTheme.fontSize
                    }

                    Text {
                        x: 20
                        width: parent.width - 26
                        anchors.verticalCenter: parent.verticalCenter
                        elide: Text.ElideRight
                        text: outputRow.modelData.nickname || outputRow.modelData.description || outputRow.modelData.name
                        color: outputArea.containsMouse ? MenuTheme.rowHighlightTextColor : MenuTheme.rowTextColor
                        font.family: MenuTheme.fontFamily
                        font.pixelSize: MenuTheme.fontSize
                    }

                    MouseArea {
                        id: outputArea
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: Pipewire.preferredDefaultAudioSink = outputRow.modelData
                    }
                }
            }

            PreferencesLink {
                pane: "sound"
                text: "Sound Preferences\u2026"
            }
        }
    }
}
