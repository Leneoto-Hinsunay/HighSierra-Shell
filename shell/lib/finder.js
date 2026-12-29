.pragma library
.import "dock.js" as Dock
.import "menus.js" as Menus

// "Finder" integration with no UI and no Quickshell types.
//
// The shell does not ship a file manager. It finds the one the system uses for folders,
// gives it a Finder-style "Go" menu in the menu bar and opens folders in it.

// "org.kde.dolphin.desktop\n" -> "org.kde.dolphin"; "" when there is no answer.
// (Output of `xdg-mime query default inode/directory`.)
function parseDefaultManager(text) {
    const firstLine = String(text === undefined || text === null ? "" : text).trim().split("\n")[0];
    return Dock.normalizeId(firstLine.trim());
}

// Is `appId` (a window class or desktop entry id) a file manager? True for the system's
// default one and for the well-known ones.
function isFileManager(appId, defaultManagerId) {
    const id = Dock.normalizeId(appId);
    if (id === "")
        return false;
    if (Dock.normalizeId(defaultManagerId) === id)
        return true;
    return Dock.DEFAULT_PINNED_GROUPS[0].some(known => Dock.normalizeId(known) === id);
}

// Read ~/.config/user-dirs.dirs. Lines look like  XDG_DOWNLOAD_DIR="$HOME/Downloads".
// Missing or unreadable entries fall back to the usual folder under `home`.
function parseUserDirs(text, home) {
    const defaults = { desktop: "Desktop", documents: "Documents", download: "Downloads",
                       music: "Music", pictures: "Pictures", videos: "Videos" };
    const keys = { XDG_DESKTOP_DIR: "desktop", XDG_DOCUMENTS_DIR: "documents", XDG_DOWNLOAD_DIR: "download",
                   XDG_MUSIC_DIR: "music", XDG_PICTURES_DIR: "pictures", XDG_VIDEOS_DIR: "videos" };
    const dirs = {};
    Object.keys(defaults).forEach(name => dirs[name] = home + "/" + defaults[name]);

    String(text === undefined || text === null ? "" : text).split("\n").forEach(line => {
        const m = /^\s*(XDG_[A-Z]+_DIR)\s*=\s*"([^"]*)"\s*$/.exec(line);
        if (!m || !keys[m[1]])
            return;
        const path = m[2].replace(/^\$HOME(?=\/|$)/, () => home).replace(/\/+$/, "");
        // Only absolute paths; "$HOME" or "$HOME/" means the XDG directory is switched off.
        if (path.charAt(0) === "/" && path !== home)
            dirs[keys[m[1]]] = path;
    });
    return dirs;
}

// The "Go" menu: Home, the user's folders, Applications (the Launchpad), Trash.
// ctx: { home, dirs, act: { open(path), applications(), trash() } }
function goMenu(ctx) {
    const folder = (text, path) => Menus.item(text, () => ctx.act.open(path));
    return [
        folder("Home", ctx.home),
        folder("Desktop", ctx.dirs.desktop),
        folder("Documents", ctx.dirs.documents),
        folder("Downloads", ctx.dirs.download),
        folder("Pictures", ctx.dirs.pictures),
        folder("Music", ctx.dirs.music),
        folder("Videos", ctx.dirs.videos),
        Menus.separator(),
        Menus.item("Applications", ctx.act.applications),
        Menus.separator(),
        Menus.item("Trash", ctx.act.trash)
    ];
}
