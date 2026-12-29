import QtQuick
import Quickshell.Networking
import "../../services"
import "../../styles"

PrefsPane {
    id: pane

    readonly property var devices: Networking.devices.values
    readonly property var wifiDevice: devices.find(d => d.type === DeviceType.Wifi) || null
    readonly property var wired: devices.filter(d => d.type === DeviceType.Wired)
    readonly property var networks: wifiDevice ? wifiDevice.networks.values : []
    // Connected first, then by signal strength.
    readonly property var sorted: networks.slice().sort((a, b) =>
        (b.connected - a.connected) || (b.signalStrength - a.signalStrength)).slice(0, 30)

    // The network whose password is being asked for.
    property var pendingNetwork: null

    function isOpen(network) {
        return network.security === WifiSecurityType.Open || network.security === WifiSecurityType.Owe;
    }

    function choose(name) {
        const network = pane.sorted.find(n => n.name === name);
        if (!network)
            return;
        if (network.connected)
            network.disconnect();
        else if (network.known || pane.isOpen(network))
            network.connect();
        else
            pane.pendingNetwork = network;
    }

    function join() {
        if (pane.pendingNetwork && password.text !== "")
            pane.pendingNetwork.connectWithPsk(password.text);
        password.text = "";
        pane.pendingNetwork = null;
    }

    // Scan while this pane is shown.
    Binding {
        target: pane.wifiDevice
        property: "scannerEnabled"
        value: true
        when: pane.wifiDevice !== null
    }

    PrefsText {
        objectName: "noWifi"
        visible: pane.wifiDevice === null
        text: "No Wi-Fi hardware was found."
    }

    PrefsCheckBox {
        objectName: "wifiSwitch"
        visible: pane.wifiDevice !== null
        text: "Wi-Fi"
        checked: Networking.wifiEnabled
        onToggled: Networking.wifiEnabled = !Networking.wifiEnabled
    }

    PrefsList {
        objectName: "networks"
        visible: pane.wifiDevice !== null && Networking.wifiEnabled
        width: parent.width
        visibleRows: 8
        emptyText: "Looking for networks\u2026"
        model: pane.sorted.map(n => ({
                    id: n.name,
                    label: n.name,
                    detail: n.connected ? "Connected" : (pane.isOpen(n) ? "" : "Secured")
                }))
        current: (pane.sorted.find(n => n.connected) || { name: "" }).name
        onSelected: id => pane.choose(id)
    }

    // Password prompt for a new secured network.
    Column {
        objectName: "passwordPrompt"
        visible: pane.pendingNetwork !== null
        width: parent.width
        spacing: 8

        PrefsText {
            text: pane.pendingNetwork ? "Enter the password for \u201C" + pane.pendingNetwork.name + "\u201D" : ""
            secondary: false
        }

        Rectangle {
            width: PrefsTheme.controlWidth
            height: 22
            color: PrefsTheme.controlColor
            border.width: 1
            border.color: PrefsTheme.controlBorderColor

            TextInput {
                id: password

                anchors.fill: parent
                anchors.margins: 4
                echoMode: TextInput.Password
                clip: true
                color: PrefsTheme.textColor
                font.family: MenuTheme.fontFamily
                font.pixelSize: PrefsTheme.fontSize
                onAccepted: pane.join()
            }
        }

        Row {
            spacing: 8

            PrefsButton {
                text: "Cancel"
                onClicked: {
                    password.text = "";
                    pane.pendingNetwork = null;
                }
            }

            PrefsButton {
                objectName: "join"
                text: "Join"
                primary: true
                onClicked: pane.join()
            }
        }
    }

    PrefsText {
        visible: pane.wired.length > 0
        secondary: false
        text: "Ethernet: " + (pane.wired.some(d => d.connected) ? "connected" : "not connected")
    }

    PrefsText {
        text: "Other connections (VPN, static addresses...) are managed with NetworkManager's own tools."
    }
}
