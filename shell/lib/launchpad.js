.pragma library

// Launchpad logic with no UI and no Quickshell types, so it can be tested on its own.
//
// An "entry" is anything that looks like a Quickshell DesktopEntry:
//   { id, name, genericName, comment, icon, keywords: [string], noDisplay }
// An "app" (what the Launchpad shows) wraps an entry: { id, name, icon, entry, ... }.

// ---------------------------------------------------------------------------------
// Text
// ---------------------------------------------------------------------------------

// Lower-case and strip accents, so "tro" finds "Trò" and "dong ho" finds "Đồng hồ".
// (Đ/đ do not decompose, so they are mapped by hand.)
function fold(text) {
    const s = String(text === undefined || text === null ? "" : text);
    return s.normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/\u0110/g, "D").replace(/\u0111/g, "d").toLowerCase();
}

// ---------------------------------------------------------------------------------
// The list of applications
// ---------------------------------------------------------------------------------

// Hidden entries (NoDisplay) and entries without a name are not applications to show.
// One app per desktop entry id; sorted by name the way a person reads it (accents ignored).
function buildApps(entries) {
    const seen = new Set();
    const apps = [];
    (entries || []).forEach(entry => {
        if (!entry || entry.noDisplay || !entry.name || String(entry.name).trim() === "")
            return;
        const key = fold(entry.id);
        if (seen.has(key))
            return;
        seen.add(key);
        apps.push({
            id: entry.id,
            name: String(entry.name),
            icon: entry.icon || "",
            entry: entry,
            nameFolded: fold(entry.name),
            extraFolded: [entry.genericName].concat(entry.keywords || []).map(fold).filter(t => t !== ""),
            commentFolded: fold(entry.comment)
        });
    });
    apps.sort((a, b) => a.nameFolded < b.nameFolded ? -1 : (a.nameFolded > b.nameFolded ? 1 : (a.id < b.id ? -1 : 1)));
    return apps;
}

// ---------------------------------------------------------------------------------
// Search
// ---------------------------------------------------------------------------------

// How well one query word matches an app: 0 = not at all, higher is better.
//   100 the whole name   80 start of the name   60 start of a word in the name
//    40 inside the name  20 generic name or keyword   10 comment
function wordScore(app, word) {
    const name = app.nameFolded;
    if (name === word)
        return 100;
    if (name.indexOf(word) === 0)
        return 80;
    if (name.split(/[\s\-_.]+/).some(part => part.indexOf(word) === 0))
        return 60;
    if (name.indexOf(word) >= 0)
        return 40;
    if (app.extraFolded.some(text => text.indexOf(word) >= 0))
        return 20;
    if (app.commentFolded.indexOf(word) >= 0)
        return 10;
    return 0;
}

// Several words must all match; the weakest one decides. The whole query is tried as one
// string too, so "visual studio" ranks names that start with exactly that first.
function score(app, query) {
    const q = fold(query).trim();
    if (q === "")
        return 0;
    const whole = wordScore(app, q);
    const words = q.split(/\s+/);
    if (words.length === 1)
        return whole;
    const weakest = Math.min.apply(null, words.map(word => wordScore(app, word)));
    return Math.max(whole, weakest);
}

// Matching apps, best first; equal scores keep the alphabetical order of `apps`.
function search(apps, query) {
    if (fold(query).trim() === "")
        return apps.slice();
    return apps.map((app, index) => ({ app: app, index: index, score: score(app, query) }))
        .filter(r => r.score > 0)
        .sort((a, b) => b.score - a.score || a.index - b.index)
        .map(r => r.app);
}

// ---------------------------------------------------------------------------------
// Pages and the grid
// ---------------------------------------------------------------------------------

// opts: { cellWidth, cellHeight, widthFraction, heightFraction, minCols, maxCols, minRows, maxRows }
// How many columns and rows fit in the part of the screen the grid may use.
function grid(width, height, opts) {
    const cols = Math.max(opts.minCols, Math.min(opts.maxCols, Math.floor(width * opts.widthFraction / opts.cellWidth)));
    const rows = Math.max(opts.minRows, Math.min(opts.maxRows, Math.floor(height * opts.heightFraction / opts.cellHeight)));
    return { cols: cols, rows: rows, perPage: cols * rows };
}

function pageCount(count, perPage) {
    return Math.max(1, Math.ceil(count / Math.max(1, perPage)));
}

function pageOf(index, perPage) {
    return index < 0 ? 0 : Math.floor(index / Math.max(1, perPage));
}

// The items of one page.
function pageItems(list, page, perPage) {
    return list.slice(page * perPage, (page + 1) * perPage);
}

// ---------------------------------------------------------------------------------
// Keyboard
// ---------------------------------------------------------------------------------

// New selected index after a navigation key. `index` is -1 when nothing is selected.
// keys: left, right, up, down, pageup, pagedown, home, end.
// ctx: { count, cols, perPage }
// Left and Right run through the pages in order; Up and Down stay in their column and
// stop at the first and last row instead of wrapping.
function move(index, key, ctx) {
    if (ctx.count <= 0)
        return -1;
    if (index < 0 || index >= ctx.count)
        return 0;
    const last = ctx.count - 1;
    switch (key) {
    case "left":
        return Math.max(0, index - 1);
    case "right":
        return Math.min(last, index + 1);
    case "up":
        return index - ctx.cols >= 0 ? index - ctx.cols : index;
    case "down":
        return index + ctx.cols <= last ? index + ctx.cols : index;
    case "pageup":
        return Math.max(0, index - ctx.perPage);
    case "pagedown":
        return Math.min(last, index + ctx.perPage);
    case "home":
        return 0;
    case "end":
        return last;
    }
    return index;
}
