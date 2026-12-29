pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import "../lib/notifications.js" as Logic

// The notification daemon (org.freedesktop.Notifications, through Quickshell) and what the
// shell shows of it: banners at the top right, and the list in Notification Center.
//
// A notification is copied into a plain snapshot when it arrives (lib/notifications.js,
// snapshot), so views never hold a Quickshell object that may be destroyed under them. The
// live object is kept only here, to invoke actions and to dismiss.
//
// Another notification daemon (mako, dunst, swaync...) running at the same time owns the
// D-Bus name instead: the shell then receives nothing. Stop it (see docs/PHASE7.md).
Singleton {
    id: root

    // At most this many banners at once; a new one pushes the oldest away.
    readonly property int maxBanners: 3
    // The center keeps at most this many; the oldest are dropped.
    readonly property int maxRecords: 100
    // After the pointer leaves a banner it stays at least this long.
    readonly property int releaseMs: 2000

    // In Notification Center, newest first.
    property var records: []
    // The banners on screen, newest first.
    property var banners: []

    readonly property bool doNotDisturb: ShellConfig.doNotDisturb
    readonly property int count: root.records.length
    // By application, newest first: [{ key, appName, appIcon, latest, items }]
    readonly property var groups: Logic.groupByApp(root.records)

    // id -> the Quickshell Notification. Plain bookkeeping: nothing binds to these.
    property var live: ({})
    property var deadlines: ({})
    property var held: ({})
    property var pendingRefresh: ({})

    // ---- arriving ------------------------------------------------------------------------------------
    // What to show for a notification and how, from its current properties and the settings.
    function evaluate(n) {
        const record = Logic.snapshot(n, Date.now());
        // Views only show this URL; they know nothing of icon themes.
        record.iconUrl = Logic.sourceFor(record.image, record.appIcon, name => Quickshell.iconPath(name, true));
        const settings = ShellConfig.notificationApps;
        const decision = Logic.policy({
            dnd: root.doNotDisturb,
            urgency: record.urgency,
            transient: record.transient,
            style: Logic.styleFor(settings, record.key),
            center: Logic.showInCenterFor(settings, record.key)
        });
        // Carried over from before a reload of the shell: it was shown once already.
        if (n.lastGeneration)
            decision.banner = false;
        decision.bannerMs = Logic.bannerMs(n.expireTimeout, decision.sticky);
        return { record: record, decision: decision };
    }

    function receive(n) {
        const result = root.evaluate(n);
        NotificationApps.note(result.record.key, result.record.appName, result.record.appIcon);

        // Neither shown nor kept: leave it untracked, and the server discards it.
        if (!result.decision.keep && !result.decision.banner)
            return;

        n.tracked = true;
        root.live[n.id] = n;
        root.watch(n);
        root.place(result);
    }

    // A notification the application replaced (same id) does not arrive again; its
    // properties change instead.
    function watch(n) {
        const id = n.id;
        const changed = () => root.scheduleRefresh(id);
        n.summaryChanged.connect(changed);
        n.bodyChanged.connect(changed);
        n.appIconChanged.connect(changed);
        n.imageChanged.connect(changed);
        n.urgencyChanged.connect(changed);
        n.actionsChanged.connect(changed);
        n.closed.connect(reason => root.forget(id));
    }

    // One update changes several properties: refresh once, after all of them.
    function scheduleRefresh(id) {
        if (root.pendingRefresh[id])
            return;
        root.pendingRefresh[id] = true;
        Qt.callLater(() => root.refresh(id));
    }

    function refresh(id) {
        delete root.pendingRefresh[id];
        const n = root.live[id];
        if (!n)
            return;
        root.place(root.evaluate(n));
    }

    function place(result) {
        const record = result.record;
        const decision = result.decision;
        if (decision.keep)
            root.putRecord(record);
        else
            root.removeRecord(record.id);
        if (decision.banner)
            root.showBanner(record, decision);
    }

    function putRecord(record) {
        const rest = root.records.filter(r => r.id !== record.id);
        const trimmed = Logic.trim([record].concat(rest), root.maxRecords);
        root.records = trimmed.kept;
        trimmed.dropped.forEach(old => root.expire(old.id));
    }

    function removeRecord(id) {
        if (root.records.some(r => r.id === id))
            root.records = root.records.filter(r => r.id !== id);
    }

    function isKept(id) {
        return root.records.some(r => r.id === id);
    }

    // ---- banners -------------------------------------------------------------------------------------
    function showBanner(record, decision) {
        const next = [record].concat(root.banners.filter(b => b.id !== record.id));
        const overflow = next.slice(root.maxBanners);
        root.banners = next.slice(0, root.maxBanners);
        root.deadlines[record.id] = decision.sticky ? 0 : Date.now() + decision.bannerMs;
        delete root.held[record.id];
        overflow.forEach(old => root.afterBannerGone(old.id));
    }

    // Hide a banner. The notification stays in the center (when it is kept there).
    function hideBanner(id) {
        if (!root.banners.some(b => b.id === id))
            return;
        root.banners = root.banners.filter(b => b.id !== id);
        root.afterBannerGone(id);
    }

    function afterBannerGone(id) {
        delete root.deadlines[id];
        delete root.held[id];
        // Not kept in the center (transient, or switched off for this application): done.
        if (!root.isKept(id))
            root.expire(id);
    }

    // The pointer is over a banner: keep it. Off the banner: it goes soon.
    function holdBanner(id, on) {
        if (!root.banners.some(b => b.id === id))
            return;
        if (on) {
            root.held[id] = true;
        } else {
            delete root.held[id];
            if (root.deadlines[id] > 0)
                root.deadlines[id] = Date.now() + root.releaseMs;
        }
    }

    // Hide the banners whose time is up (the Timer below calls this).
    function sweep(now) {
        root.banners.filter(b => !root.held[b.id] && root.deadlines[b.id] > 0 && root.deadlines[b.id] <= now)
            .forEach(b => root.hideBanner(b.id));
    }

    Timer {
        interval: 250
        repeat: true
        running: root.banners.length > 0
        onTriggered: root.sweep(Date.now())
    }

    // Do Not Disturb on: the banners on screen go.
    onDoNotDisturbChanged: {
        if (root.doNotDisturb)
            root.banners.slice().forEach(b => root.hideBanner(b.id));
    }

    // ---- leaving -------------------------------------------------------------------------------------
    // Called when the notification is closed (by us, or because the application asked).
    function forget(id) {
        delete root.live[id];
        delete root.deadlines[id];
        delete root.held[id];
        delete root.pendingRefresh[id];
        root.removeRecord(id);
        if (root.banners.some(b => b.id === id))
            root.banners = root.banners.filter(b => b.id !== id);
    }

    // The user closed it: the sender is told it was dismissed.
    function dismiss(id) {
        const n = root.live[id];
        if (n)
            n.dismiss();
        else
            root.forget(id);
    }

    // Closed without the user asking (banner of a transient one, dropped for room).
    function expire(id) {
        const n = root.live[id];
        if (n)
            n.expire();
        else
            root.forget(id);
    }

    function dismissApp(key) {
        root.records.filter(r => r.key === key).forEach(r => root.dismiss(r.id));
    }

    function dismissAll() {
        root.records.slice().forEach(r => root.dismiss(r.id));
        root.banners.slice().forEach(b => root.dismiss(b.id));
    }

    // ---- acting on one ---------------------------------------------------------------------------------
    function invokeAction(id, identifier) {
        const n = root.live[id];
        if (!n)
            return;
        const action = Logic.toArray(n.actions).find(a => a.identifier === identifier);
        if (action)
            action.invoke();
    }

    // Click on a notification: its "default" action if it has one, else bring the sender
    // forward (starting it if needed). Either way the notification is done, as on macOS.
    function activate(id) {
        const n = root.live[id];
        const record = root.records.find(r => r.id === id) || root.banners.find(b => b.id === id);
        if (!n || !record)
            return;
        if (Logic.defaultAction(record))
            root.invokeAction(id, "default");
        else
            root.activateSource(record);
        // Invoking a non-resident notification's action already closed it.
        if (root.live[id])
            root.dismiss(id);
    }

    function activateSource(record) {
        const name = record.desktopEntry !== "" ? record.desktopEntry : record.appName;
        const entry = DesktopEntries.heuristicLookup(name);
        if (!entry)
            return;
        const running = ApplicationManager.applications.find(app => app.entry && app.entry.id === entry.id);
        if (running)
            ApplicationManager.activate(running.appId);
        else
            ApplicationManager.launch(entry);
    }

    // For tests.
    readonly property alias server: server

    NotificationServer {
        id: server

        keepOnReload: true
        persistenceSupported: true
        bodySupported: true
        bodyMarkupSupported: false
        bodyHyperlinksSupported: false
        bodyImagesSupported: false
        actionsSupported: true
        actionIconsSupported: false
        imageSupported: true
        inlineReplySupported: false

        onNotification: n => root.receive(n)
    }
}
