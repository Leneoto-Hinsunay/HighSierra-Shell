.pragma library

// Notification logic with no UI and no Quickshell types, so it can be tested on its own.
//
// Vocabulary (what macOS High Sierra calls things):
//   banner   the card that slides in at the top right and goes away by itself
//   alert    a banner that stays until you act on it
//   center   the list in Notification Center, where notifications wait until dismissed
// A banner going away is NOT the notification going away: it stays in the center.

// freedesktop urgency levels (Quickshell's NotificationUrgency).
var URGENCY_LOW = 0;
var URGENCY_NORMAL = 1;
var URGENCY_CRITICAL = 2;

var STYLES = ["none", "banners", "alerts"];
var DEFAULT_STYLE = "banners";

var DEFAULT_BANNER_MS = 5000;
var MIN_BANNER_MS = 3000;
var MAX_BANNER_MS = 15000;

// The body of a notification may contain the small HTML subset of the specification
// (<b>, <i>, <u>, <a>, <img>, <br>). The shell advertises plain text, but clients may send
// markup anyway, and it must never reach a Text item as markup. Turn it into plain text.
function stripMarkup(text) {
    let s = String(text === undefined || text === null ? "" : text);
    s = s.replace(/<\s*br\s*\/?\s*>/gi, "\n");
    s = s.replace(/<\s*\/\s*(p|div|li)\s*>/gi, "\n");
    s = s.replace(/<[^>]*>/g, "");
    s = s.replace(/&lt;/gi, "<").replace(/&gt;/gi, ">").replace(/&quot;/gi, "\"")
        .replace(/&apos;/gi, "'").replace(/&#39;/g, "'").replace(/&nbsp;/gi, " ")
        .replace(/&amp;/gi, "&");
    s = s.replace(/[ \t]+\n/g, "\n").replace(/\n{3,}/g, "\n\n");
    return s.trim();
}

// The key notifications of one application are grouped and configured under: the desktop
// entry the sender gave, else its name. Lower case, so "Firefox" and "firefox" are one app.
function appKey(appName, desktopEntry) {
    const entry = String(desktopEntry || "").trim().toLowerCase().replace(/\.desktop$/, "");
    if (entry !== "")
        return entry;
    const name = String(appName || "").trim().toLowerCase();
    return name !== "" ? name : "unknown";
}

function appLabel(appName, desktopEntry) {
    const name = String(appName || "").trim();
    if (name !== "")
        return name;
    const entry = String(desktopEntry || "").trim();
    return entry !== "" ? entry : "Notification";
}

// ---- per-application settings (System Preferences > Notifications) ---------------------------------
// settings: { "<appKey>": { style: "none" | "banners" | "alerts", center: true | false } }

function styleFor(settings, key) {
    const entry = settings && settings[key];
    if (entry && STYLES.indexOf(entry.style) >= 0)
        return entry.style;
    return DEFAULT_STYLE;
}

function showInCenterFor(settings, key) {
    const entry = settings && settings[key];
    return !(entry && entry.center === false);
}

// What to do with a notification that just arrived.
//   input:  { dnd, urgency, transient, style, center }
//   result: { banner, sticky, keep }
//     banner  show a banner now
//     sticky  the banner stays until dismissed (alert style, or critical urgency)
//     keep    put it in Notification Center
// Do Not Disturb silences every banner (like macOS) but the notification is still kept.
// Low urgency never gets a banner. A "transient" notification is a one-shot hint (a volume
// pop-up, say): banner only, never kept.
function policy(input) {
    const urgency = input.urgency === undefined ? URGENCY_NORMAL : input.urgency;
    const style = STYLES.indexOf(input.style) >= 0 ? input.style : DEFAULT_STYLE;
    const keep = !input.transient && input.center !== false;
    const banner = !input.dnd && style !== "none" && urgency !== URGENCY_LOW;
    const sticky = banner && (style === "alerts" || urgency === URGENCY_CRITICAL);
    return { banner: banner, sticky: sticky, keep: keep };
}

// How long a banner stays, in ms; 0 means until dismissed. `expireTimeout` is what the
// sender asked for in seconds (<= 0: no preference).
function bannerMs(expireTimeout, sticky) {
    if (sticky)
        return 0;
    const seconds = Number(expireTimeout);
    if (!(seconds > 0))
        return DEFAULT_BANNER_MS;
    return Math.max(MIN_BANNER_MS, Math.min(MAX_BANNER_MS, Math.round(seconds * 1000)));
}

// Case-insensitive, and the same in every locale (localeCompare depends on LC_ALL).
function compareText(a, b) {
    const x = String(a).toLowerCase();
    const y = String(b).toLowerCase();
    if (x !== y)
        return x < y ? -1 : 1;
    return a < b ? -1 : a > b ? 1 : 0;
}

// ---- Notification Center list -------------------------------------------------------------------------

// records: [{ id, key, appName, appIcon, time (ms), ... }] in any order.
// Result: groups by application, the group with the newest notification first; inside a
// group the newest first. [{ key, appName, appIcon, latest, latestId, items }]
function groupByApp(records) {
    const byKey = {};
    const order = [];
    records.forEach(record => {
        if (!byKey[record.key]) {
            byKey[record.key] = { key: record.key, appName: record.appName, appIcon: record.appIcon, latest: 0, latestId: 0, items: [] };
            order.push(record.key);
        }
        const group = byKey[record.key];
        group.items.push(record);
        // Two notifications in the same millisecond: the higher id is the newer.
        if (record.time > group.latest || (record.time === group.latest && record.id >= group.latestId)) {
            group.latest = record.time;
            group.latestId = record.id;
            // The newest notification names the group (an app may rename itself).
            group.appName = record.appName;
            group.appIcon = record.appIcon || group.appIcon;
        }
    });
    const groups = order.map(key => byKey[key]);
    groups.forEach(group => group.items.sort((a, b) => (b.time - a.time) || (b.id - a.id)));
    groups.sort((a, b) => (b.latest - a.latest) || (b.latestId - a.latestId) || compareText(a.appName, b.appName));
    return groups;
}

// "Now", "5m ago", "3h ago", "Yesterday", or "Dec 3" for older ones. Times in ms.
function relativeTime(then, now) {
    const seconds = Math.max(0, Math.floor((now - then) / 1000));
    if (seconds < 45)
        return "Now";
    const minutes = Math.round(seconds / 60);
    if (minutes < 60)
        return Math.max(1, minutes) + "m ago";
    // 59.5 minutes rounds to 60 above: that is one hour, not "0h".
    const hours = Math.max(1, Math.floor(seconds / 3600));
    if (hours < 24)
        return hours + "h ago";
    const a = new Date(then);
    const b = new Date(now);
    const dayStart = d => new Date(d.getFullYear(), d.getMonth(), d.getDate()).getTime();
    const days = Math.round((dayStart(b) - dayStart(a)) / 86400000);
    if (days <= 1)
        return "Yesterday";
    const months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
    return months[a.getMonth()] + " " + a.getDate();
}

// Keep at most `max` records; the oldest are dropped. Returns { kept, dropped } (both newest first).
function trim(records, max) {
    const sorted = records.slice().sort((a, b) => (b.time - a.time) || (b.id - a.id));
    return { kept: sorted.slice(0, max), dropped: sorted.slice(max) };
}

// A Quickshell list property (notification actions) is not a real Array: copy it into one.
function toArray(list) {
    const out = [];
    for (let i = 0; list && i < list.length; i++)
        out.push(list[i]);
    return out;
}

// Make a plain, copyable snapshot of what a view needs from a Quickshell notification.
// `n` is anything with the Notification properties; `now` is the arrival time in ms.
function snapshot(n, now) {
    // The "default" action is the one for clicking the notification itself, not a button
    // (buttonActions leaves it out).
    const actions = toArray(n.actions).map(a => ({ identifier: a.identifier, text: a.text }));
    return {
        id: n.id,
        key: appKey(n.appName, n.desktopEntry),
        appName: appLabel(n.appName, n.desktopEntry),
        desktopEntry: n.desktopEntry || "",
        appIcon: n.appIcon || "",
        image: n.image || "",
        summary: stripMarkup(n.summary),
        body: stripMarkup(n.body),
        urgency: n.urgency === undefined ? URGENCY_NORMAL : n.urgency,
        transient: !!n.transient,
        resident: !!n.resident,
        actions: actions,
        time: now
    };
}

// The action that runs when the notification itself is clicked: the one named "default".
function defaultAction(record) {
    return (record.actions || []).find(a => a.identifier === "default") || null;
}

// The buttons: every action except "default" (and ones with no text).
function buttonActions(record) {
    return (record.actions || []).filter(a => a.identifier !== "default" && String(a.text || "").trim() !== "");
}

// ---- the list of applications that have sent notifications ----------------------------------------------
// Kept in ~/.local/state/highsierra/notification-apps.json (written by the shell, read by
// System Preferences, whose Notifications pane lists them): { "<appKey>": { name, icon } }.

function parseApps(text) {
    let data = null;
    try {
        data = JSON.parse(String(text === undefined || text === null ? "" : text));
    } catch (error) {
        return {};
    }
    const apps = {};
    if (data === null || typeof data !== "object" || Array.isArray(data))
        return apps;
    Object.keys(data).forEach(key => {
        const entry = data[key];
        if (entry && typeof entry === "object" && typeof entry.name === "string")
            apps[key] = { name: entry.name, icon: typeof entry.icon === "string" ? entry.icon : "" };
    });
    return apps;
}

function serializeApps(apps) {
    return JSON.stringify(apps, null, 2) + "\n";
}

// The apps as a list for a view: [{ key, name, icon }], by name.
function appList(apps) {
    return Object.keys(apps).map(key => ({ key: key, name: apps[key].name, icon: apps[key].icon }))
        .sort((a, b) => compareText(a.name, b.name) || compareText(a.key, b.key));
}

// ---- icons ---------------------------------------------------------------------------------------------
// Where a notification's picture comes from: its image (a contact photo, say), else its
// application icon. Each may be an absolute path, a URL or an icon-theme name; `resolveIcon`
// turns a theme name into a URL (Quickshell.iconPath). "" when there is nothing to show.
function sourceFor(image, appIcon, resolveIcon) {
    const pick = text => {
        const s = String(text === undefined || text === null ? "" : text).trim();
        if (s === "")
            return "";
        if (s.charAt(0) === "/") {
            // A path is not a URL: "#", "?" and "%" in a file name must be escaped.
            return "file://" + encodeURI(s).replace(/#/g, "%23").replace(/\?/g, "%3F");
        }
        if (/^[a-z][a-z0-9+.\-]*:/i.test(s))
            return s;
        return resolveIcon(s);
    };
    return pick(image) || pick(appIcon);
}

// The letter shown when an application has no icon.
function initial(name) {
    const m = /[A-Za-z0-9\u00C0-\u1EF9]/.exec(String(name || ""));
    return m ? m[0].toUpperCase() : "?";
}

// A steady colour for an application without an icon, from its name: "#rrggbb".
function placeholderColor(name) {
    let hash = 0;
    const text = String(name || "").toLowerCase();
    for (let i = 0; i < text.length; i++)
        hash = (hash * 31 + text.charCodeAt(i)) >>> 0;
    const hue = (hash % 360) / 360;
    const s = 0.45;
    const l = 0.50;
    const q = l < 0.5 ? l * (1 + s) : l + s - l * s;
    const p = 2 * l - q;
    const channel = t => {
        let x = t;
        if (x < 0)
            x += 1;
        if (x > 1)
            x -= 1;
        if (x < 1 / 6)
            return p + (q - p) * 6 * x;
        if (x < 1 / 2)
            return q;
        if (x < 2 / 3)
            return p + (q - p) * (2 / 3 - x) * 6;
        return p;
    };
    const hex = v => ("0" + Math.round(v * 255).toString(16)).slice(-2);
    return "#" + hex(channel(hue + 1 / 3)) + hex(channel(hue)) + hex(channel(hue - 1 / 3));
}
