import QtQuick
import "../../lib/notifications.js" as Logic
import "../../services"
import "../../styles"

PrefsPane {
    id: pane

    // The application key being edited.
    property string selectedKey: ""

    readonly property var apps: NotificationApps.list
    readonly property var selectedApp: apps.find(app => app.key === selectedKey) || null
    readonly property string style: selectedApp ? Logic.styleFor(ShellConfig.notificationApps, selectedApp.key) : "banners"
    readonly property bool inCenter: selectedApp ? Logic.showInCenterFor(ShellConfig.notificationApps, selectedApp.key) : true

    onAppsChanged: {
        if (!selectedApp && apps.length > 0)
            selectedKey = apps[0].key;
    }
    Component.onCompleted: {
        if (apps.length > 0)
            selectedKey = apps[0].key;
    }

    PrefsCheckBox {
        objectName: "doNotDisturb"
        text: "Do Not Disturb"
        description: "No banners appear. Notifications still collect in Notification Center."
        checked: ShellConfig.doNotDisturb
        onToggled: ShellConfig.setDoNotDisturb(!ShellConfig.doNotDisturb)
    }

    PrefsText {
        heading: true
        text: "Applications"
    }

    PrefsText {
        visible: pane.apps.length === 0
        text: "No application has sent a notification yet. Each one appears here after its first notification."
    }

    Row {
        visible: pane.apps.length > 0
        spacing: 20
        width: parent.width

        PrefsList {
            id: appList

            width: 220
            visibleRows: 8
            model: pane.apps.map(app => ({ id: app.key, label: app.name }))
            current: pane.selectedKey
            onSelected: id => pane.selectedKey = id
        }

        Column {
            width: parent.width - appList.width - 20
            spacing: 10

            PrefsText {
                heading: true
                text: pane.selectedApp ? pane.selectedApp.name : ""
            }

            PrefsText {
                text: "Alert style"
                secondary: false
            }

            PrefsSegmented {
                id: styleControl

                options: [
                    { id: "none", label: "None" },
                    { id: "banners", label: "Banners" },
                    { id: "alerts", label: "Alerts" }
                ]
                current: pane.style
                enabled: pane.selectedApp !== null
                onSelected: id => ShellConfig.setNotificationApp(pane.selectedKey, { style: id })
            }

            PrefsText {
                text: pane.style === "none" ? "Notifications are only listed in Notification Center."
                    : pane.style === "alerts" ? "Alerts stay on the screen until you dismiss them."
                    : "Banners appear at the top right and go away by themselves."
            }

            PrefsCheckBox {
                objectName: "showInCenter"
                text: "Show in Notification Center"
                enabled: pane.selectedApp !== null
                checked: pane.inCenter
                onToggled: ShellConfig.setNotificationApp(pane.selectedKey, { center: !pane.inCenter })
            }
        }
    }
}
