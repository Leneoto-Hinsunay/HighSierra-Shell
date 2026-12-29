import QtQuick
import Quickshell.Networking
import "../../lib/menus.js" as Menus
import "../../services"
import "../../styles"

// Wi-Fi: signal glyph, and a popover to switch Wi-Fi on or off and join a network.
// Uses NetworkManager through Quickshell. Joining a new secured network asks for its
// password; networks already known to NetworkManager, and open ones, connect directly.
MenuBarButton {
    id: root

    menuId: "wifi"
    horizontalPadding: MenuTheme.barIndicatorPadding

    readonly property var devices: Networking.devices.values
    readonly property var wifiDevice: devices.find(d => d.type === DeviceType.Wifi) || null
    readonly property var wiredDevice: devices.find(d => d.type === DeviceType.Wired && d.connected) || null
    readonly property var networks: wifiDevice ? wifiDevice.networks.values : []
    readonly property var connectedNetwork: networks.find(n => n.connected) || null
    readonly property int bars: Networking.wifiEnabled && connectedNetwork ? Menus.wifiBars(connectedNetwork.signalStrength) : 0
    // Connected first, then by signal strength.
    readonly property var sortedNetworks: networks.slice().sort((a, b) =>
        (b.connected - a.connected) || (b.signalStrength - a.signalStrength)).slice(0, 10)

    // The network whose password is being asked for.
    property var pendingNetwork: null

    function isOpen(network) {
        return network.security === WifiSecurityType.Open || network.security === WifiSecurityType.Owe;
    }

    function choose(network) {
        if (network.connected)
            network.disconnect();
        else if (network.known || isOpen(network))
            network.connect();
        else
            pendingNetwork = network;
    }

    // No Wi-Fi hardware, nothing to show.
    visible: wifiDevice !== null

    // Scan while the popover is open.
    Binding {
        target: root.wifiDevice
        property: "scannerEnabled"
        value: MenuController.isOpen(root.menuId, root.screenName)
        when: root.wifiDevice !== null
    }

    Connections {
        target: MenuController
        function onOpenIdChanged() {
            if (!MenuController.isOpen(root.menuId, root.screenName))
                root.pendingNetwork = null;
        }
    }

    Glyph {
        kind: "wifi"
        color: root.textColor
        bars: root.bars
    }

    PanelPopup {
        anchorItem: root
        menuId: root.menuId
        screenName: root.screenName
        popoverWidth: 260

        Column {
            width: parent.width
            spacing: 6

            Row {
                width: parent.width
                spacing: 8

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 34 - 8
                    text: "Wi-Fi"
                    color: MenuTheme.rowTextColor
                    font.family: MenuTheme.fontFamily
                    font.pixelSize: MenuTheme.fontSize
                    font.bold: true
                }

                ToggleSwitch {
                    anchors.verticalCenter: parent.verticalCenter
                    checked: Networking.wifiEnabled
                    reduceMotion: ShellConfig.reduceMotion
                    onToggled: Networking.wifiEnabled = !Networking.wifiEnabled
                }
            }

            Text {
                visible: root.wiredDevice !== null
                text: "Ethernet connected"
                color: MenuTheme.popoverSecondaryTextColor
                font.family: MenuTheme.fontFamily
                font.pixelSize: MenuTheme.smallFontSize
            }

            Rectangle {
                visible: Networking.wifiEnabled
                width: parent.width
                height: 1
                color: MenuTheme.separatorColor
            }

            Text {
                visible: Networking.wifiEnabled && root.sortedNetworks.length === 0
                text: "Looking for networks\u2026"
                color: MenuTheme.popoverSecondaryTextColor
                font.family: MenuTheme.fontFamily
                font.pixelSize: MenuTheme.fontSize
            }

            Repeater {
                model: Networking.wifiEnabled ? root.sortedNetworks : []

                Rectangle {
                    id: networkRow
                    required property var modelData

                    width: parent.width
                    height: 22
                    radius: 3
                    color: area.containsMouse ? MenuTheme.rowHighlightColor : "transparent"

                    readonly property color textColor: area.containsMouse ? MenuTheme.rowHighlightTextColor : MenuTheme.rowTextColor

                    Text {
                        x: 4
                        width: 14
                        anchors.verticalCenter: parent.verticalCenter
                        text: networkRow.modelData.connected ? "\u2713" : ""
                        color: networkRow.textColor
                        font.pixelSize: MenuTheme.fontSize
                    }

                    Text {
                        x: 20
                        width: parent.width - 20 - 56
                        anchors.verticalCenter: parent.verticalCenter
                        elide: Text.ElideRight
                        text: networkRow.modelData.name + (networkRow.modelData.stateChanging ? "\u2026" : "")
                        color: networkRow.textColor
                        font.family: MenuTheme.fontFamily
                        font.pixelSize: MenuTheme.fontSize
                    }

                    Text {
                        anchors.right: networkGlyph.left
                        anchors.rightMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        visible: !root.isOpen(networkRow.modelData)
                        text: "Secured"
                        color: area.containsMouse ? MenuTheme.rowHighlightTextColor : MenuTheme.popoverSecondaryTextColor
                        font.family: MenuTheme.fontFamily
                        font.pixelSize: MenuTheme.smallFontSize
                    }

                    Glyph {
                        id: networkGlyph
                        anchors.right: parent.right
                        anchors.rightMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        kind: "wifi"
                        color: networkRow.textColor
                        bars: Menus.wifiBars(networkRow.modelData.signalStrength)
                    }

                    MouseArea {
                        id: area
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: root.choose(networkRow.modelData)
                    }
                }
            }

            // Password prompt for a new secured network.
            Column {
                visible: root.pendingNetwork !== null
                width: parent.width
                spacing: 6

                Rectangle {
                    width: parent.width
                    height: 1
                    color: MenuTheme.separatorColor
                }

                Text {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    text: root.pendingNetwork ? "Enter the password for \u201C" + root.pendingNetwork.name + "\u201D" : ""
                    color: MenuTheme.rowTextColor
                    font.family: MenuTheme.fontFamily
                    font.pixelSize: MenuTheme.fontSize
                }

                Rectangle {
                    width: parent.width
                    height: 24
                    radius: 3
                    color: MenuTheme.controlColor
                    border.width: 1
                    border.color: MenuTheme.controlBorderColor

                    TextInput {
                        id: password
                        anchors.fill: parent
                        anchors.margins: 5
                        echoMode: TextInput.Password
                        clip: true
                        font.family: MenuTheme.fontFamily
                        font.pixelSize: MenuTheme.fontSize
                        onAccepted: joinButton.join()
                    }
                }

                Row {
                    anchors.right: parent.right
                    spacing: 8

                    Rectangle {
                        width: 64
                        height: 22
                        radius: 4
                        color: MenuTheme.controlColor
                        border.width: 1
                        border.color: MenuTheme.controlBorderColor

                        Text {
                            anchors.centerIn: parent
                            text: "Cancel"
                            color: MenuTheme.rowTextColor
                            font.family: MenuTheme.fontFamily
                            font.pixelSize: MenuTheme.fontSize
                        }

                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                password.text = "";
                                root.pendingNetwork = null;
                            }
                        }
                    }

                    Rectangle {
                        id: joinButton
                        width: 64
                        height: 22
                        radius: 4
                        color: MenuTheme.rowHighlightColor

                        function join() {
                            if (root.pendingNetwork && password.text !== "")
                                root.pendingNetwork.connectWithPsk(password.text);
                            password.text = "";
                            root.pendingNetwork = null;
                        }

                        Text {
                            anchors.centerIn: parent
                            text: "Join"
                            color: MenuTheme.onAccentTextColor
                            font.family: MenuTheme.fontFamily
                            font.pixelSize: MenuTheme.fontSize
                        }

                        MouseArea {
                            anchors.fill: parent
                            onClicked: joinButton.join()
                        }
                    }
                }
            }

            PreferencesLink {
                pane: "network"
                text: "Open Network Preferences\u2026"
            }
        }
    }
}
