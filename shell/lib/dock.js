.pragma library
.import "menus.js" as Menus

// Dock logic with no UI and no Quickshell types, so it can be tested on its own.
//
// Dock items are plain objects with a `kind`:
//   "app"        an application (pinned and/or running)
//   "launchpad"  the Launchpad icon (when ctx.launchpad is set): after the file manager, like Finder then Launchpad
//   "separator"  the divider between applications and the right-hand section
//   "minimized"  a minimized window
//   "trash"      the trash can

// ---------------------------------------------------------------------------------
// What is pinned by default
// ---------------------------------------------------------------------------------

// One group per kind of application; the first installed id of each group is pinned.
// (A file manager first, like Finder, then a browser, then a terminal.)
var DEFAULT_PINNED_GROUPS = [
    ["org.kde.dolphin", "org.gnome.Nautilus", "thunar", "pcmanfm-qt", "pcmanfm", "nemo", "io.elementary.files"],
    ["firefox", "org.mozilla.firefox", "librewolf", "chromium", "google-chrome", "brave-browser", "microsoft-edge"],
    ["kitty", "foot", "Alacritty", "org.wezfurlong.wezterm", "com.mitchellh.ghostty", "org.kde.konsole", "org.gnome.Terminal", "xterm"]
];

// isInstalled(id) -> bool. Returns the ids to pin when the user has chosen nothing.
function defaultPinned(isInstalled) {
    const picks = [];
    DEFAULT_PINNED_GROUPS.forEach(group => {
        const found = group.find(id => isInstalled(id));
        if (found !== undefined)
            picks.push(found);
    });
    return picks;
}

// ---------------------------------------------------------------------------------
// Items
// ---------------------------------------------------------------------------------

// "Org.Kde.Dolphin.desktop" -> "org.kde.dolphin"
function normalizeId(id) {
    return String(id === undefined || id === null ? "" : id).toLowerCase().replace(/\.desktop$/, "");
}

// Does the running application `app` correspond to the pinned id `pinnedId`, whose desktop
// entry id is `entryId` (or "" when unknown)?
function matches(app, pinnedId, entryId) {
    const pinned = normalizeId(pinnedId);
    const entry = normalizeId(entryId);
    const appEntry = normalizeId(app.entryId);
    return (appEntry !== "" && (appEntry === pinned || appEntry === entry))
        || normalizeId(app.appId) === pinned
        || (entry !== "" && normalizeId(app.appId) === entry);
}

// Is the application (by any of its ids) in the `launching` map?
function isLaunching(launching, ids) {
    return ids.some(id => id !== "" && id !== undefined && launching[normalizeId(id)] !== undefined);
}

// Icon-theme names (KDE Breeze) of the Dock's own icons. When the theme lacks one, the Dock
// draws its own picture (DockGlyph, LaunchpadGlyph).
var TRASH_ICON = "user-trash";
var TRASH_FULL_ICON = "user-trash-full";
var LAUNCHPAD_ICON = "applications-all";

// The names to try, in order, for an icon that a desktop entry or a notification asks for:
// the name as given, then without a file extension (`Icon=foo.png` is common), then in lower case.
// Absolute paths are the caller's business.
function iconCandidates(name) {
    const raw = String(name === undefined || name === null ? "" : name).trim();
    if (raw === "")
        return [];
    const list = [raw];
    const bare = raw.replace(/\.(png|svg|svgz|xpm|jpg|jpeg|ico)$/i, "");
    [bare, raw.toLowerCase(), bare.toLowerCase()].forEach(candidate => {
        if (candidate !== "" && list.indexOf(candidate) < 0)
            list.push(candidate);
    });
    return list;
}

// ctx: {
//   pinned:    ["id", ...]                      desktop entry ids, in Dock order
//   running:   [{ appId, entryId, name, icon, windows, active, hidden, minimizedCount }]
//   resolve:   id => { id, name, icon, entry } | null    an installed application
//   iconUrl:   name => url                       icon name or path -> image source
//   minimized: [{ address, ref, title, appId, icon }]    windows in the minimized workspace
//   launching: { normalizedId: startedAtMs }
//   trashFull: bool
// }
// Pinned applications that are no longer installed are left out.
function buildItems(ctx) {
    const items = [];
    const used = new Set();
    const pinnedKeys = new Set();

    function appItem(app, pinned, info) {
        const entryId = app && app.entryId ? app.entryId : (info ? info.id : "");
        const name = app ? app.name : info.name;
        const icon = app ? app.icon : info.icon;
        const appId = app ? app.appId : info.id;
        return {
            kind: "app",
            key: "app:" + normalizeId(entryId !== "" ? entryId : appId),
            appId: appId,
            entryId: entryId,
            name: name,
            iconName: icon,
            iconUrl: ctx.iconUrl(icon),
            entry: info ? info.entry : (app ? app.entry : null),
            running: !!app,
            active: !!app && !!app.active,
            hidden: !!app && !!app.hidden,
            windows: app ? app.windows : [],
            pinned: pinned,
            launching: !app && isLaunching(ctx.launching, [appId, entryId])
        };
    }

    (ctx.pinned || []).forEach(pinnedId => {
        const info = ctx.resolve(pinnedId);
        if (!info)
            return;
        const key = normalizeId(info.id || pinnedId);
        if (pinnedKeys.has(key))
            return;                                   // pinned twice: show once
        pinnedKeys.add(key);
        const app = (ctx.running || []).find((candidate, index) => !used.has(index)
            && matches(candidate, pinnedId, info.id));
        if (app)
            used.add(ctx.running.indexOf(app));
        items.push(appItem(app || null, true, info));
    });

    (ctx.running || []).forEach((app, index) => {
        if (!used.has(index))
            items.push(appItem(app, false, null));
    });

    if (ctx.launchpad) {
        // Right after the file manager when that comes first (Finder, then Launchpad), else first.
        const first = items[0];
        const afterFileManager = !!first && first.kind === "app"
            && DEFAULT_PINNED_GROUPS[0].some(id => normalizeId(id) === normalizeId(first.entryId !== "" ? first.entryId : first.appId));
        items.splice(afterFileManager ? 1 : 0, 0, { kind: "launchpad", key: "launchpad", iconName: LAUNCHPAD_ICON, iconUrl: ctx.iconUrl(LAUNCHPAD_ICON) });
    }

    items.push({ kind: "separator", key: "separator" });

    (ctx.minimized || []).forEach(window => items.push({
        kind: "minimized",
        key: "min:" + window.address,
        address: window.address,
        ref: window.ref,
        title: window.title,
        appId: window.appId,
        iconName: window.icon,
        iconUrl: ctx.iconUrl(window.icon)
    }));

    const trashIcon = ctx.trashFull ? TRASH_FULL_ICON : TRASH_ICON;
    items.push({ kind: "trash", key: "trash", full: !!ctx.trashFull, iconName: trashIcon, iconUrl: ctx.iconUrl(trashIcon) });
    return items;
}

// ---------------------------------------------------------------------------------
// Launch tracking (the bouncing icon)
// ---------------------------------------------------------------------------------

function markLaunching(launching, id, now) {
    const next = Object.assign({}, launching);
    next[normalizeId(id)] = now;
    return next;
}

// Drop applications that have a window now, or have been launching for too long.
// runningIds: every id (class and desktop entry id) of the running applications.
function pruneLaunching(launching, runningIds, now, timeoutMs) {
    const running = new Set(runningIds.map(normalizeId));
    const next = {};
    Object.keys(launching).forEach(id => {
        if (!running.has(id) && now - launching[id] < timeoutMs)
            next[id] = launching[id];
    });
    return next;
}

// ---------------------------------------------------------------------------------
// Magnification and layout
// ---------------------------------------------------------------------------------

// Scale of an icon whose centre is `distance` px from the pointer: 1 beyond `radius`,
// up to `maxScale` right under the pointer, following a smooth cosine bump.
function scaleAt(distance, radius, maxScale) {
    const d = Math.abs(distance);
    if (d >= radius || radius <= 0)
        return 1;
    return 1 + (maxScale - 1) * 0.5 * (1 + Math.cos(Math.PI * d / radius));
}

// Lay the items out in a row.
//
//   items     Dock items (only `kind` is read)
//   pointerX  pointer position along the Dock, measured in the *un-magnified* layout
//             (0 = left edge of the glass), or null when the pointer is away
//   opts      { iconSize, gap, padding, separatorWidth, magnify, maxScale, radius }
//
// Returns { cells: [{ x, width, size }], width, offset }:
//   cells[i].x      left edge of the cell, from the left edge of the magnified glass
//   cells[i].size   icon size (0 for separators)
//   width           width of the magnified glass
//   offset          where the magnified glass starts, in the un-magnified frame: the icon
//                   under the pointer stays under the pointer instead of sliding away
function layout(items, pointerX, opts) {
    if (items.length === 0)
        return { cells: [], width: 2 * opts.padding, offset: 0 };

    const baseWidths = items.map(item => item.kind === "separator" ? opts.separatorWidth : opts.iconSize + opts.gap);
    const baseTotal = baseWidths.reduce((sum, w) => sum + w, 0) + 2 * opts.padding;

    // Centres in the un-magnified layout.
    const centres = [];
    let cursor = opts.padding;
    baseWidths.forEach(w => {
        centres.push(cursor + w / 2);
        cursor += w;
    });

    const active = !!opts.magnify && pointerX !== null && pointerX !== undefined;
    const sizes = items.map((item, i) => {
        if (item.kind === "separator")
            return 0;
        return active ? opts.iconSize * scaleAt(pointerX - centres[i], opts.radius, opts.maxScale) : opts.iconSize;
    });
    const widths = items.map((item, i) => item.kind === "separator" ? opts.separatorWidth : sizes[i] + opts.gap);

    const cells = [];
    let x = opts.padding;
    widths.forEach((w, i) => {
        cells.push({ x: x, width: w, size: sizes[i] });
        x += w;
    });
    const total = x + opts.padding;

    // Map the pointer through the cell it is over, so that point stays put.
    let offset = (baseTotal - total) / 2;
    if (active) {
        let before = opts.padding;
        let mapped = pointerX < opts.padding ? pointerX - opts.padding + cells[0].x : null;
        for (let i = 0; i < baseWidths.length && mapped === null; ++i) {
            if (pointerX < before + baseWidths[i]) {
                mapped = cells[i].x + (pointerX - before) / baseWidths[i] * widths[i];
            }
            before += baseWidths[i];
        }
        if (mapped === null)
            mapped = pointerX - (baseTotal - opts.padding) + (total - opts.padding);
        offset = pointerX - mapped;
    }
    return { cells: cells, width: total, offset: offset };
}

// Should the Dock be showing?
function shouldShow(state) {
    return !state.autoHide || !!state.pointerInside || !!state.menuOpen;
}

// ---------------------------------------------------------------------------------
// Context menus (menus.js item shape)
// ---------------------------------------------------------------------------------

// ctx: {
//   item:    a Dock "app" item
//   actions: [{ name, run }]                  desktop-entry actions ("New Window", ...)
//   windows: [{ title, active, minimized, ref }]
//   act:     { open, focusWindow(w), runAction(a), togglePin, hide, show, quit }
// }
function appMenu(ctx) {
    const item = ctx.item;
    const act = ctx.act;
    const windows = ctx.windows || [];
    const actions = ctx.actions || [];
    const list = [];

    if (windows.length > 0) {
        windows.forEach(w => {
            const title = Menus.shorten(w.title && w.title !== "" ? w.title : item.name, 40) + (w.minimized ? " (Minimized)" : "");
            list.push(Menus.item(title, () => act.focusWindow(w), { toggle: "checkmark", checked: !!w.active }));
        });
        list.push(Menus.separator());
    }

    if (actions.length > 0) {
        actions.forEach(a => list.push(Menus.item(a.name, () => act.runAction(a))));
        list.push(Menus.separator());
    }

    list.push(Menus.submenu("Options", [
        Menus.item("Keep in Dock", act.togglePin, { toggle: "checkmark", checked: !!item.pinned })
    ]));
    list.push(Menus.separator());

    if (item.running) {
        list.push(item.hidden
            ? Menus.item("Show", act.show)
            : Menus.item("Hide " + item.name, act.hide));
        list.push(Menus.item("Quit", act.quit));
    } else {
        list.push(Menus.item("Open", act.open));
    }
    return list;
}

function minimizedMenu(act) {
    return [
        Menus.item("Restore", act.restore),
        Menus.item("Close Window", act.close)
    ];
}

function trashMenu(full, act) {
    return [
        Menus.item("Open Trash", act.open),
        Menus.separator(),
        Menus.item("Empty Trash\u2026", act.empty, { enabled: !!full })
    ];
}

// The text of the label shown above a hovered item ("" for none).
function labelOf(item) {
    if (!item)
        return "";
    if (item.kind === "app")
        return item.name || "";
    if (item.kind === "minimized")
        return item.title && item.title !== "" ? item.title : (item.appId || "");
    if (item.kind === "trash")
        return "Trash";
    if (item.kind === "launchpad")
        return "Launchpad";
    return "";
}

// ---------------------------------------------------------------------------------
// Fallback icon (an application with no usable icon)
// ---------------------------------------------------------------------------------

function initialOf(name) {
    const s = String(name || "").trim();
    return s === "" ? "?" : s.charAt(0).toUpperCase();
}

// A stable, pleasant colour for a name: "#rrggbb".
function fallbackColor(name) {
    let hash = 0;
    const s = String(name || "");
    for (let i = 0; i < s.length; ++i)
        hash = (hash * 31 + s.charCodeAt(i)) % 360;
    const h = hash / 360, sat = 0.45, light = 0.5;
    const q = light + sat - light * sat, p = 2 * light - q;
    function channel(t) {
        t = (t + 1) % 1;
        const v = t < 1 / 6 ? p + (q - p) * 6 * t : t < 1 / 2 ? q : t < 2 / 3 ? p + (q - p) * (2 / 3 - t) * 6 : p;
        return ("0" + Math.round(v * 255).toString(16)).slice(-2);
    }
    return "#" + channel(h + 1 / 3) + channel(h) + channel(h - 1 / 3);
}
