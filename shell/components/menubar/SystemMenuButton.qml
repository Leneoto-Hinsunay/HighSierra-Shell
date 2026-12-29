import QtQuick
import "../../lib/menus.js" as Menus
import "../../services"
import "../../styles"

// The first item of the bar: the system menu (About, Preferences, Force Quit, Sleep,
// Restart, Shut Down, Lock Screen, Log Out).
MenuBarButton {
    id: root

    menuId: "system"
    horizontalPadding: 13

    signal siblingRequested(int direction)

    readonly property var items: Menus.systemMenu({
        userName: Session.userName,
        canPreferences: Session.canPreferences,
        canLock: Session.canLock,
        canSleep: Session.canSystemctl,
        canRestart: Session.canSystemctl,
        canShutdown: Session.canSystemctl,
        canLogout: true,
        apps: ApplicationManager.applications,
        act: {
            about: () => Session.aboutOpen = true,
            preferences: () => Session.openPreferences(""),
            forceQuit: app => Session.requestForceQuit(app),
            lock: () => Session.lock(),
            sleep: () => Session.sleep(),
            restart: () => Session.requestRestart(),
            shutdown: () => Session.requestShutdown(),
            logout: () => Session.requestLogout()
        }
    })

    HyprlandMark {
        color: root.textColor
    }

    MenuPopup {
        anchorItem: root
        items: root.items
        menuId: root.menuId
        screenName: root.screenName
        onSiblingRequested: direction => root.siblingRequested(direction)
    }
}
