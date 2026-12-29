.pragma library

// Menu logic with no UI and no Quickshell types, so it can be tested on its own.
//
// A menu item is a plain object:
//   { text, enabled, separator, shortcut, toggle, checked, children, action, id }
//   toggle   null | "checkmark" | "radio"
//   children null (no submenu) or an array of items
//   action   function called when the item is chosen, or null

function separator() {
    return { separator: true, enabled: false, text: "", shortcut: "", toggle: null, checked: false, children: null, action: null, id: null };
}

function item(text, action, options) {
    const o = options || {};
    return {
        text: text,
        enabled: o.enabled !== false,
        separator: false,
        shortcut: o.shortcut || "",
        toggle: o.toggle || null,
        checked: !!o.checked,
        children: o.children || null,
        action: action || null,
        id: o.id === undefined ? null : o.id
    };
}

function submenu(text, children, options) {
    const o = Object.assign({}, options || {});
    o.children = children;
    return item(text, null, o);
}

// "Safari — A very long page title that keeps going" -> shortened with an ellipsis.
function shorten(text, max) {
    const s = String(text === undefined || text === null ? "" : text);
    return s.length <= max ? s : s.substring(0, Math.max(1, max - 1)).replace(/\s+$/, "") + "\u2026";
}

// ---------------------------------------------------------------------------------
// Apple-menu equivalent
// ---------------------------------------------------------------------------------

// ctx: {
//   userName,
//   canPreferences, canLock, canSleep, canRestart, canShutdown, canLogout,
//   apps: [{ appId, name }],                       running applications (for Force Quit)
//   act: { about, preferences, forceQuit(app), lock, sleep, restart, shutdown, logout }
// }
function systemMenu(ctx) {
    const act = ctx.act;
    const apps = ctx.apps || [];

    const forceQuitChildren = apps.length > 0
        ? apps.map(app => item(app.name, () => act.forceQuit(app)))
        : [item("No applications running", null, { enabled: false })];

    return [
        item("About This Computer", act.about),
        separator(),
        item("System Preferences\u2026", act.preferences, { enabled: !!ctx.canPreferences }),
        separator(),
        submenu("Force Quit", forceQuitChildren, { enabled: apps.length > 0 }),
        separator(),
        item("Sleep", act.sleep, { enabled: !!ctx.canSleep }),
        item("Restart\u2026", act.restart, { enabled: !!ctx.canRestart }),
        item("Shut Down\u2026", act.shutdown, { enabled: !!ctx.canShutdown }),
        separator(),
        item("Lock Screen", act.lock, { enabled: !!ctx.canLock }),
        item(ctx.userName ? "Log Out " + ctx.userName + "\u2026" : "Log Out\u2026", act.logout, { enabled: !!ctx.canLogout })
    ];
}

// ---------------------------------------------------------------------------------
// Menus for applications that publish none (fallback)
// ---------------------------------------------------------------------------------

// Real actions only: everything here is carried out by the window manager.
//
// ctx: {
//   app:    { appId, name, hidden, windows: [{ title, active, minimized, ref }] } or null
//   others: [{ appId, hidden }]               every other running application
//   act:    { hideApp, hideOthers, showAll, quitApp, minimize, zoom, fullscreen,
//             snap(where), restoreSize, close, focusWindow(window) }
// }
// Returns [{ title, items }]; empty when no application is focused.
function fallbackMenus(ctx) {
    const app = ctx.app;
    if (!app)
        return [];
    const act = ctx.act;
    const others = ctx.others || [];

    const appMenu = [
        item("Hide " + app.name, act.hideApp, { shortcut: "Super+H" }),
        item("Hide Others", act.hideOthers, { enabled: others.some(o => !o.hidden) }),
        item("Show All", act.showAll, { enabled: others.some(o => o.hidden) || !!app.hidden }),
        separator(),
        item("Quit " + app.name, act.quitApp, { shortcut: "Super+Q" })
    ];

    const arrange = [
        item("Left Half", () => act.snap("left"), { shortcut: "Super+Ctrl+Left" }),
        item("Right Half", () => act.snap("right"), { shortcut: "Super+Ctrl+Right" }),
        item("Top Half", () => act.snap("top"), { shortcut: "Super+Ctrl+Up" }),
        item("Bottom Half", () => act.snap("bottom"), { shortcut: "Super+Ctrl+Down" }),
        item("Center", () => act.snap("center"), { shortcut: "Super+Ctrl+C" }),
        separator(),
        item("Return to Previous Size", act.restoreSize, { shortcut: "Super+Ctrl+Backspace" })
    ];

    const windows = app.windows || [];
    const windowMenu = [
        item("Minimize", act.minimize, { shortcut: "Super+M" }),
        item("Zoom", act.zoom, { shortcut: "Super+Z" }),
        item("Enter Full Screen", act.fullscreen, { shortcut: "Super+Ctrl+F" }),
        separator(),
        submenu("Move & Resize", arrange),
        separator(),
        item("Close Window", act.close, { shortcut: "Super+W" })
    ];
    if (windows.length > 0) {
        windowMenu.push(separator());
        windows.forEach(w => {
            const title = shorten(w.title && w.title !== "" ? w.title : app.name, 40) + (w.minimized ? " (Minimized)" : "");
            windowMenu.push(item(title, () => act.focusWindow(w), { toggle: "checkmark", checked: !!w.active }));
        });
    }

    return [
        { title: app.name, items: appMenu },
        { title: "Window", items: windowMenu }
    ];
}

// ---------------------------------------------------------------------------------
// Menus published by applications (hs-appmenu)
// ---------------------------------------------------------------------------------

// Convert the daemon's items. `activate(id)` is called when a leaf item is chosen.
function fromDaemon(list, activate) {
    return (list || []).map(entry => {
        if (entry.separator)
            return separator();
        const kids = entry.children === undefined ? null : fromDaemon(entry.children, activate);
        return {
            text: entry.label || "",
            enabled: entry.enabled !== false,
            separator: false,
            shortcut: entry.shortcut || "",
            toggle: entry.toggle || null,
            checked: !!entry.checked,
            children: kids,
            action: kids === null ? () => activate(entry.id) : null,
            id: entry.id
        };
    });
}

// Top-level menus for the bar: [{ title, id, enabled, items }].
// A top-level entry that has no submenu (rare) is shown as a menu with a single item.
function daemonMenus(list, activate) {
    return fromDaemon(list, activate)
        .filter(entry => !entry.separator && entry.text !== "")
        .map(entry => ({
            title: entry.text,
            id: entry.id,
            enabled: entry.enabled,
            items: entry.children !== null ? entry.children : [Object.assign({}, entry, { action: () => activate(entry.id) })]
        }));
}

// ---------------------------------------------------------------------------------
// Indicators
// ---------------------------------------------------------------------------------

// Clock text such as "Sun 2:30 PM" or "Sun Dec 6  14:30".
function clockText(date, options) {
    const o = options || {};
    const time = (o.use24Hour ? "HH:mm" : "h:mm") + (o.showSeconds ? ":ss" : "") + (o.use24Hour ? "" : " AP");
    return Qt.formatDateTime(date, o.showDate ? "ddd MMM d  " + time : "ddd " + time);
}

// Battery summary lines for the dropdown.
// state is UPowerDeviceState: 1 charging, 2 discharging, 3 empty, 4 fully charged.
function batteryDetail(percentage, state, secondsToEmpty, secondsToFull) {
    const percent = Math.round(Math.max(0, Math.min(1, percentage)) * 100);
    if (state === 4)
        return { source: "Power Adapter", text: "Fully charged" };
    if (state === 1)
        return {
            source: "Power Adapter",
            text: secondsToFull > 0 ? formatDuration(secondsToFull) + " until fully charged" : "Charging, " + percent + "%"
        };
    if (state === 2)
        return {
            source: "Battery",
            text: secondsToEmpty > 0 ? formatDuration(secondsToEmpty) + " remaining" : "Calculating time remaining\u2026"
        };
    return { source: "Battery", text: percent + "%" };
}

function formatDuration(seconds) {
    const total = Math.max(0, Math.round(seconds / 60));
    const hours = Math.floor(total / 60);
    const minutes = total % 60;
    return hours + ":" + (minutes < 10 ? "0" : "") + minutes;
}

// Wi-Fi bars (0-3) from a signal strength between 0 and 1.
function wifiBars(strength) {
    if (!(strength > 0))
        return 0;
    if (strength < 0.34)
        return 1;
    if (strength < 0.67)
        return 2;
    return 3;
}

// Speaker waves (0-3) from a volume (1.0 = 100%); a muted output shows none.
function volumeWaves(volume, muted) {
    if (muted || !(volume > 0))
        return 0;
    if (volume < 0.34)
        return 1;
    if (volume < 0.67)
        return 2;
    return 3;
}

// ---------------------------------------------------------------------------------
// Calendar
// ---------------------------------------------------------------------------------

var MONTH_NAMES = ["January", "February", "March", "April", "May", "June", "July",
                   "August", "September", "October", "November", "December"];

// A month laid out in weeks for the clock popover.
// month is 0-11; weekStart is the first column's weekday (0 = Sunday, 1 = Monday).
// Returns { title: "December 2026", weekdays: ["S", "M", ...], weeks: [[{ day, inMonth, today }]] }
// where days outside the month are included (inMonth false) so every week has 7 cells.
function monthGrid(year, month, today, weekStart) {
    const start = weekStart === 1 ? 1 : 0;
    const first = new Date(year, month, 1);
    const offset = (first.getDay() - start + 7) % 7;
    const daysInMonth = new Date(year, month + 1, 0).getDate();
    const weekCount = Math.ceil((offset + daysInMonth) / 7);

    const letters = ["S", "M", "T", "W", "T", "F", "S"];
    const weekdays = [];
    for (let i = 0; i < 7; ++i)
        weekdays.push(letters[(i + start) % 7]);

    const weeks = [];
    for (let w = 0; w < weekCount; ++w) {
        const week = [];
        for (let d = 0; d < 7; ++d) {
            const date = new Date(year, month, 1 - offset + w * 7 + d);
            week.push({
                day: date.getDate(),
                inMonth: date.getMonth() === month,
                today: !!today && date.getFullYear() === today.getFullYear()
                       && date.getMonth() === today.getMonth() && date.getDate() === today.getDate()
            });
        }
        weeks.push(week);
    }
    return { title: MONTH_NAMES[month] + " " + year, weekdays: weekdays, weeks: weeks };
}
