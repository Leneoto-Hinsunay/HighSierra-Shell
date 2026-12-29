.pragma library

// Application Switcher logic with no UI and no Quickshell types.
//
// `mru` is the list of application ids, most recently used first.

var MAX_REMEMBERED = 64;

// `appId` was just used: move it to the front.
function touch(mru, appId) {
    if (appId === undefined || appId === null || appId === "")
        return mru;
    const next = [appId].concat(mru.filter(id => id !== appId));
    return next.length > MAX_REMEMBERED ? next.slice(0, MAX_REMEMBERED) : next;
}

// The running applications in switcher order: most recently used first; applications the
// shell never saw in use (they were running before it started) follow, by name.
function order(apps, mru) {
    const position = id => {
        const index = mru.indexOf(id);
        return index < 0 ? Infinity : index;
    };
    return apps.map((app, index) => ({ app: app, index: index }))
        .sort((a, b) => {
            const pa = position(a.app.appId);
            const pb = position(b.app.appId);
            if (pa !== pb)
                return pa < pb ? -1 : 1;
            const byName = String(a.app.name).localeCompare(String(b.app.name));
            return byName !== 0 ? byName : a.index - b.index;
        })
        .map(r => r.app);
}

// Which entry is selected when the switcher opens: the previous application (index 1),
// or the least recently used one when going backwards. With fewer than two entries
// there is nothing to switch to.
function startIndex(count, reverse) {
    if (count < 2)
        return count === 1 ? 0 : -1;
    return reverse ? count - 1 : 1;
}

// Move the selection by `delta` entries, wrapping around.
function step(index, count, delta) {
    if (count <= 0)
        return -1;
    return ((index + delta) % count + count) % count;
}

// Does the key release (Qt key code) end the gesture? The modifier that was held to
// open the switcher is released; Shift is not one of them (Shift+Tab goes backwards).
// `keys` is { meta, alt, control, superL, superR }, the Qt.Key_* codes.
function endsGesture(key, keys) {
    return key === keys.meta || key === keys.alt || key === keys.control
        || key === keys.superL || key === keys.superR;
}
