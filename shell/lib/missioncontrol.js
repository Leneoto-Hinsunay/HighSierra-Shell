.pragma library

// Mission Control logic with no UI and no Quickshell types.
//
// A window here is a plain object read from Hyprland:
//   { id, address, title, appId, x, y, width, height, spaceId, monitorName, ... }
// (x, y, width, height in the compositor's global coordinates.)

// ---------------------------------------------------------------------------------
// Which windows are shown
// ---------------------------------------------------------------------------------

// The windows of one Space on one monitor, in a stable reading order (top to bottom in
// bands, then left to right) so tiles do not jump around when a window closes.
// `where`: { spaceId, monitorName, bandHeight }.
function selectWindows(windows, where) {
    const band = Math.max(1, where.bandHeight || 1);
    return windows
        .filter(w => w.spaceId === where.spaceId && (where.monitorName === "" || w.monitorName === where.monitorName))
        .map((w, index) => ({ w: w, index: index, row: Math.floor((w.y + w.height / 2) / band), cx: w.x + w.width / 2 }))
        .sort((a, b) => a.row - b.row || a.cx - b.cx || a.index - b.index)
        .map(r => r.w);
}

// A free Space number for the "+" button: one past the highest that exists.
function nextSpaceId(ids) {
    return ids.length === 0 ? 1 : Math.max.apply(null, ids) + 1;
}

// ---------------------------------------------------------------------------------
// Tile layout
// ---------------------------------------------------------------------------------

// Place scaled-down windows in `area` ({ x, y, width, height }) without overlap, in rows,
// keeping every window's aspect ratio. Windows are never enlarged beyond `opts.maxScale`.
// opts: { gap, maxScale }
// Returns [{ id, x, y, width, height, scale }] in the order of `windows`.
//
// For every possible number of rows the windows are cut into rows of similar total width,
// all rows get the same height, and the layout whose tiles cover the most area wins
// (fewer rows on a tie).
function layoutTiles(windows, area, opts) {
    const n = windows.length;
    if (n === 0)
        return [];

    const size = windows.map(w => ({ w: Math.max(1, w.width || 0), h: Math.max(1, w.height || 0) }));
    const aspect = size.map(s => s.w / s.h);
    const total = aspect.reduce((a, b) => a + b, 0);
    const gap = opts.gap;

    let best = null;
    for (let rowCount = 1; rowCount <= n; rowCount++) {
        // Window i goes to the row its midpoint falls in along the running width.
        const rowOf = [];
        let running = 0;
        for (let i = 0; i < n; i++) {
            rowOf.push(Math.min(rowCount - 1, Math.floor((running + aspect[i] / 2) / total * rowCount)));
            running += aspect[i];
        }
        const rows = [];
        for (let k = 0; k < rowCount; k++) {
            const members = [];
            rowOf.forEach((r, i) => { if (r === k) members.push(i); });
            if (members.length > 0)
                rows.push(members);
        }

        // One tile height for all rows: what the height allows, and what the widest row allows.
        let tileHeight = (area.height - (rows.length - 1) * gap) / rows.length;
        rows.forEach(members => {
            const sum = members.reduce((acc, i) => acc + aspect[i], 0);
            tileHeight = Math.min(tileHeight, (area.width - (members.length - 1) * gap) / sum);
        });
        if (!(tileHeight > 0))
            continue;

        const tiles = new Array(n);
        let covered = 0;
        const top = area.y + (area.height - (rows.length * tileHeight + (rows.length - 1) * gap)) / 2;
        rows.forEach((members, rowIndex) => {
            const rowWidth = members.reduce((acc, i) => acc + aspect[i] * tileHeight, 0) + (members.length - 1) * gap;
            let x = area.x + (area.width - rowWidth) / 2;
            const y = top + rowIndex * (tileHeight + gap);
            members.forEach(i => {
                const slot = aspect[i] * tileHeight;
                const scale = Math.min(opts.maxScale, tileHeight / size[i].h);
                const width = size[i].w * scale;
                const height = size[i].h * scale;
                tiles[i] = { id: windows[i].id, x: x + (slot - width) / 2, y: y + (tileHeight - height) / 2,
                             width: width, height: height, scale: scale };
                covered += width * height;
                x += slot + gap;
            });
        });

        if (best === null || covered > best.covered + 1e-6)
            best = { covered: covered, tiles: tiles };
    }

    if (best !== null)
        return best.tiles;
    // The area is too small for anything: a degenerate tile per window so callers still get n results.
    return windows.map(w => ({ id: w.id, x: area.x, y: area.y, width: 0, height: 0, scale: 0 }));
}

// The id of the tile under the point, or null.
function hitTest(tiles, x, y) {
    const hit = tiles.find(t => x >= t.x && x < t.x + t.width && y >= t.y && y < t.y + t.height);
    return hit ? hit.id : null;
}

// ---------------------------------------------------------------------------------
// Space thumbnails
// ---------------------------------------------------------------------------------

// A window's rectangle inside a thumbnail of its monitor, or null when it is off the monitor.
// monitor: { x, y, width, height }; the thumbnail is thumbWidth x thumbHeight.
function thumbRect(win, monitor, thumbWidth, thumbHeight) {
    // A monitor that reports no size (it is being unplugged) has nothing to draw a thumbnail in.
    if (!(monitor.width > 0) || !(monitor.height > 0))
        return null;
    const fx = thumbWidth / monitor.width;
    const fy = thumbHeight / monitor.height;
    const left = Math.max(0, (win.x - monitor.x) * fx);
    const top = Math.max(0, (win.y - monitor.y) * fy);
    const right = Math.min(thumbWidth, (win.x + win.width - monitor.x) * fx);
    const bottom = Math.min(thumbHeight, (win.y + win.height - monitor.y) * fy);
    if (right <= left || bottom <= top)
        return null;
    return { x: left, y: top, width: right - left, height: bottom - top };
}

// Where to put the Space thumbnails in the strip: equal-sized, centred, `gap` apart.
// `count` includes the "+" button. Returns [{ x, width, height }].
function stripLayout(count, availableWidth, thumbHeight, aspect, gap) {
    if (count <= 0)
        return [];
    const wanted = thumbHeight * aspect;
    const width = Math.min(wanted, Math.max(1, (availableWidth - (count - 1) * gap) / count));
    const height = width / aspect;
    const total = count * width + (count - 1) * gap;
    const start = (availableWidth - total) / 2;
    return Array.from({ length: count }, (_, i) => ({ x: start + i * (width + gap), width: width, height: height }));
}

// ---------------------------------------------------------------------------------
// Keyboard
// ---------------------------------------------------------------------------------

// The tile to select after an arrow key. Left and Right follow the reading order;
// Up and Down pick the closest tile above or below (below or above a tile's half height away,
// so tiles of the same row never count), preferring the one most directly in line.
// Returns `index` when there is nothing in that direction, 0 when nothing was selected.
function neighbour(tiles, index, direction) {
    if (tiles.length === 0)
        return -1;
    if (index < 0 || index >= tiles.length)
        return 0;
    if (direction === "left")
        return Math.max(0, index - 1);
    if (direction === "right")
        return Math.min(tiles.length - 1, index + 1);

    const here = tiles[index];
    const cx = here.x + here.width / 2;
    const cy = here.y + here.height / 2;
    let best = index;
    let bestScore = Infinity;
    tiles.forEach((t, i) => {
        const dy = t.y + t.height / 2 - cy;
        const wanted = direction === "up" ? dy < -here.height / 2 : dy > here.height / 2;
        if (!wanted)
            return;
        const score = Math.abs(t.x + t.width / 2 - cx) + 2 * Math.abs(dy);
        if (score < bestScore) {
            bestScore = score;
            best = i;
        }
    });
    return best;
}
