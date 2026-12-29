.pragma library
.import "launchpad.js" as Launchpad
.import "notifications.js" as Notifications

// System Preferences logic with no UI and no Quickshell types.

// ---- panes -------------------------------------------------------------------------------------------
// The grid of High Sierra's System Preferences is in rows by kind. Every pane listed here
// has real controls behind it; a pane that would only have decoration is not listed.
var CATEGORIES = [
    { id: "personal", title: "Personal" },
    { id: "hardware", title: "Hardware" },
    { id: "internet", title: "Internet & Wireless" },
    { id: "system", title: "System" }
];

// `file` is the pane's QML file in components/prefs; `icon` is its name in the icon theme
// (KDE Breeze); `glyph` names the drawing in components/prefs/PaneIcon.qml that is used when the
// theme has no such icon, and `tint` is that drawing's background.
var PANES = [
    { id: "general", file: "GeneralPane.qml", title: "General", category: "personal", icon: "preferences-system", glyph: "general", tint: "#8c97a8",
      keywords: ["mission control", "window previews", "spaces"] },
    { id: "appearance", file: "AppearancePane.qml", title: "Appearance", category: "personal", icon: "preferences-desktop-theme", glyph: "appearance", tint: "#6c8ee0",
      keywords: ["reduce motion", "animation", "blur", "shadows", "transparency", "safe mode"] },
    { id: "desktop", file: "DesktopPane.qml", title: "Desktop & Wallpaper", category: "personal", icon: "preferences-desktop-wallpaper", glyph: "desktop", tint: "#4a9fd8",
      keywords: ["wallpaper", "background", "picture", "fill", "fit", "stretch", "tile"] },
    { id: "dock", file: "DockPane.qml", title: "Dock", category: "personal", icon: "preferences-desktop-icons", glyph: "dock", tint: "#5b6b86",
      keywords: ["magnification", "size", "hide", "icons"] },
    { id: "notifications", file: "NotificationsPane.qml", title: "Notifications", category: "personal", icon: "preferences-desktop-notification", glyph: "notifications", tint: "#e9604f",
      keywords: ["do not disturb", "banners", "alerts", "notification center"] },
    { id: "displays", file: "DisplaysPane.qml", title: "Displays", category: "hardware", icon: "preferences-desktop-display", glyph: "displays", tint: "#4f88c9",
      keywords: ["brightness", "screen", "monitor"] },
    { id: "keyboard", file: "KeyboardPane.qml", title: "Keyboard", category: "hardware", icon: "preferences-desktop-keyboard", glyph: "keyboard", tint: "#9aa3ad",
      keywords: ["key repeat", "delay until repeat", "typing"] },
    { id: "mouse", file: "MousePane.qml", title: "Mouse & Touchpad", category: "hardware", icon: "input-mouse", glyph: "mouse", tint: "#a7aeb8",
      keywords: ["trackpad", "scroll", "tap to click", "natural scrolling", "pointer", "tracking speed", "secondary click"] },
    { id: "sound", file: "SoundPane.qml", title: "Sound", category: "hardware", icon: "preferences-desktop-sound", glyph: "sound", tint: "#8a7bd1",
      keywords: ["volume", "output", "input", "microphone", "speaker", "mute"] },
    { id: "power", file: "PowerPane.qml", title: "Power Management", category: "hardware", icon: "preferences-system-power-management", glyph: "power", tint: "#e8b43c",
      keywords: ["battery", "energy", "power source", "power mode", "power profile", "power saver", "balanced", "performance"] },
    { id: "network", file: "NetworkPane.qml", title: "Network", category: "internet", icon: "preferences-system-network", glyph: "network", tint: "#3f8fe0",
      keywords: ["wi-fi", "wifi", "wireless", "ethernet", "internet"] },
    { id: "datetime", file: "DateTimePane.qml", title: "Date & Time", category: "system", icon: "preferences-system-time", glyph: "datetime", tint: "#d9dde3",
      keywords: ["clock", "24-hour", "time", "date", "seconds", "menu bar"] }
];

// Other names a script or a menu may use for a pane (`hs-preferences wifi`).
var ALIASES = {
    "wifi": "network", "wi-fi": "network", "ethernet": "network",
    "wallpaper": "desktop", "background": "desktop", "desktop & wallpaper": "desktop",
    "trackpad": "mouse", "touchpad": "mouse", "mouse & touchpad": "mouse",
    "energy": "power", "energysaver": "power", "battery": "power", "power management": "power",
    "clock": "datetime", "time": "datetime", "date & time": "datetime", "date": "datetime",
    "audio": "sound", "volume": "sound",
    "monitor": "displays", "brightness": "displays",
    "notification": "notifications", "dnd": "notifications"
};

function paneById(id) {
    return PANES.find(pane => pane.id === id) || null;
}

// "Network", "wifi", "Date & Time" ... -> a pane id, or "" when it names no pane.
function normalizePane(name) {
    const key = String(name === undefined || name === null ? "" : name).trim().toLowerCase();
    if (key === "")
        return "";
    if (paneById(key))
        return key;
    if (ALIASES[key])
        return ALIASES[key];
    const byTitle = PANES.find(pane => pane.title.toLowerCase() === key);
    return byTitle ? byTitle.id : "";
}

// The panes of one row of the grid.
function panesIn(category) {
    return PANES.filter(pane => pane.category === category);
}

// Search the way System Preferences does: a pane matches when every word typed appears in
// its title or one of its keywords (accents and case ignored). Returns the matching pane ids.
function search(query) {
    const words = Launchpad.fold(query).split(/\s+/).filter(word => word !== "");
    if (words.length === 0)
        return PANES.map(pane => pane.id);
    return PANES.filter(pane => {
        const haystack = Launchpad.fold([pane.title].concat(pane.keywords).join(" "));
        return words.every(word => haystack.indexOf(word) >= 0);
    }).map(pane => pane.id);
}

// ---- keyboard, mouse and touchpad: the Hyprland input override ---------------------------------------
// System Preferences writes ~/.config/highsierra/input-overrides.lua, which hypr/modules/input.lua
// loads on top of its defaults, and applies the same table at once with `hyprctl eval`.
// The keys are Hyprland's own `input` options (checked against its source).

// The shell's own defaults (hypr/modules/input.lua; Hyprland's defaults for the key repeat).
var INPUT_DEFAULTS = {
    repeatRate: 25,            // input.repeat_rate, 0-200 per second
    repeatDelay: 600,          // input.repeat_delay, 0-2000 ms
    pointerSpeed: 0,           // input.sensitivity, -1 to 1
    naturalScroll: true,       // input.natural_scroll and input.touchpad.natural_scroll
    scrollSpeed: 1,            // input.scroll_factor and input.touchpad.scroll_factor, 0.1-5
    tapToClick: true,          // input.touchpad.tap_to_click
    secondaryClick: true,      // input.touchpad.clickfinger_behavior (two fingers = right click)
    disableWhileTyping: true   // input.touchpad.disable_while_typing
};

function clampNumber(value, min, max, fallback) {
    const n = Number(value);
    if (!isFinite(n))
        return fallback;
    return Math.max(min, Math.min(max, n));
}

// Anything missing or out of range falls back to / is clamped into what Hyprland accepts.
function normalizeInput(values) {
    const v = values || {};
    const d = INPUT_DEFAULTS;
    const bool = (value, fallback) => typeof value === "boolean" ? value : fallback;
    return {
        repeatRate: Math.round(clampNumber(v.repeatRate, 0, 200, d.repeatRate)),
        repeatDelay: Math.round(clampNumber(v.repeatDelay, 0, 2000, d.repeatDelay)),
        pointerSpeed: Math.round(clampNumber(v.pointerSpeed, -1, 1, d.pointerSpeed) * 100) / 100,
        naturalScroll: bool(v.naturalScroll, d.naturalScroll),
        scrollSpeed: Math.round(clampNumber(v.scrollSpeed, 0.1, 5, d.scrollSpeed) * 100) / 100,
        tapToClick: bool(v.tapToClick, d.tapToClick),
        secondaryClick: bool(v.secondaryClick, d.secondaryClick),
        disableWhileTyping: bool(v.disableWhileTyping, d.disableWhileTyping)
    };
}

function luaNumber(n) {
    // Plain decimal; "-0" and exponents never appear.
    const text = String(Math.round(n * 100) / 100);
    return text === "-0" ? "0" : text;
}

// The Lua table, as the `input` option. `indent` "" gives one line (for hyprctl eval).
function inputTable(values, multiline) {
    const v = normalizeInput(values);
    const root = [
        ["repeat_rate", String(v.repeatRate)],
        ["repeat_delay", String(v.repeatDelay)],
        ["sensitivity", luaNumber(v.pointerSpeed)],
        ["natural_scroll", String(v.naturalScroll)],
        ["scroll_factor", luaNumber(v.scrollSpeed)]
    ];
    const touchpad = [
        ["natural_scroll", String(v.naturalScroll)],
        ["scroll_factor", luaNumber(v.scrollSpeed)],
        ["tap_to_click", String(v.tapToClick)],
        ["clickfinger_behavior", String(v.secondaryClick)],
        ["disable_while_typing", String(v.disableWhileTyping)]
    ];
    const pair = entry => entry[0] + " = " + entry[1];
    if (multiline) {
        return "{\n" + root.map(e => "    " + pair(e) + ",\n").join("")
            + "    touchpad = {\n" + touchpad.map(e => "        " + pair(e) + ",\n").join("") + "    },\n}";
    }
    return "{ " + root.map(pair).join(", ") + ", touchpad = { " + touchpad.map(pair).join(", ") + " } }";
}

// The whole override file.
function inputFile(values) {
    return "-- Written by System Preferences (Keyboard, Mouse & Touchpad). Hyprland's `input` options,\n"
        + "-- loaded by hypr/modules/input.lua after its defaults. Delete this file to go back to them.\n"
        + "return " + inputTable(values, true) + "\n";
}

// The command that applies the override to the running compositor.
function inputApplyArgv(values) {
    return ["hyprctl", "eval", "hl.config({ input = " + inputTable(values, false) + " })"];
}

// Read the file back (only the format inputFile() writes). Anything not found stays default.
function parseInputFile(text) {
    const found = {};
    const touchpad = {};
    let inTouchpad = false;
    String(text === undefined || text === null ? "" : text).split("\n").forEach(line => {
        if (/^\s*touchpad\s*=\s*\{/.test(line)) {
            inTouchpad = true;
            return;
        }
        if (/^\s*\}/.test(line)) {
            inTouchpad = false;
            return;
        }
        const m = /^\s*([a-z_]+)\s*=\s*(true|false|-?[0-9]+(?:\.[0-9]+)?)\s*,?\s*$/.exec(line);
        if (!m)
            return;
        const value = m[2] === "true" ? true : m[2] === "false" ? false : Number(m[2]);
        (inTouchpad ? touchpad : found)[m[1]] = value;
    });
    return normalizeInput({
        repeatRate: found.repeat_rate,
        repeatDelay: found.repeat_delay,
        pointerSpeed: found.sensitivity,
        scrollSpeed: found.scroll_factor,
        naturalScroll: touchpad.natural_scroll !== undefined ? touchpad.natural_scroll : found.natural_scroll,
        tapToClick: touchpad.tap_to_click,
        secondaryClick: touchpad.clickfinger_behavior,
        disableWhileTyping: touchpad.disable_while_typing
    });
}

// ---- wallpapers ---------------------------------------------------------------------------------------
var IMAGE_EXTENSIONS = ["jpg", "jpeg", "png", "webp", "bmp"];

function isImage(path) {
    const m = /\.([A-Za-z0-9]+)$/.exec(String(path));
    return !!m && IMAGE_EXTENSIONS.indexOf(m[1].toLowerCase()) >= 0;
}

function fileName(path) {
    return String(path).split("/").pop();
}

// "sierra-ridge.jpg" -> "sierra-ridge" (the name shown under a thumbnail).
function wallpaperName(path) {
    return fileName(path).replace(/\.[A-Za-z0-9]+$/, "");
}

// Pictures that move: an animated GIF is drawn by QtQuick itself, a video needs Qt Multimedia
// (components/VideoWallpaper.qml).
var ANIMATED_EXTENSIONS = ["gif"];
var VIDEO_EXTENSIONS = ["mp4", "m4v", "mkv", "webm", "mov", "avi", "ogv"];

function extensionOf(path) {
    const m = /\.([A-Za-z0-9]+)$/.exec(String(path));
    return m ? m[1].toLowerCase() : "";
}

// What a file is as a wallpaper: "image" (a still picture), "gif" (an animated picture),
// "video", or "" (not a wallpaper).
function wallpaperKind(path) {
    const ext = extensionOf(path);
    if (IMAGE_EXTENSIONS.indexOf(ext) >= 0)
        return "image";
    if (ANIMATED_EXTENSIONS.indexOf(ext) >= 0)
        return "gif";
    if (VIDEO_EXTENSIONS.indexOf(ext) >= 0)
        return "video";
    return "";
}

// The small label on the thumbnail of a wallpaper that moves.
function wallpaperKindLabel(kind) {
    return kind === "video" ? "VIDEO" : (kind === "gif" ? "GIF" : "");
}

// A file URL that survives spaces, "#", "?" and "%" in the path (a plain "file://" + path does not).
function fileUrl(path) {
    return "file://" + String(path).split("/").map(encodeURIComponent).join("/");
}

// The command that lists the wallpaper files (pictures, GIFs, videos) in the given folders (two
// levels deep). Folders that do not exist are skipped. Output: one path per line.
function wallpaperFindArgv(dirs) {
    const names = IMAGE_EXTENSIONS.concat(ANIMATED_EXTENSIONS, VIDEO_EXTENSIONS).map(ext => "-iname '*." + ext + "'").join(" -o ");
    const script = "for d in \"$@\"; do [ -d \"$d\" ] && find \"$d\" -maxdepth 2 -type f \\( " + names + " \\) 2>/dev/null; done; true";
    return ["sh", "-c", script, "sh"].concat(dirs);
}

// The output of that command -> [{ path, name }], without duplicates, sorted by name.
function parseWallpapers(text) {
    const seen = {};
    const list = [];
    String(text === undefined || text === null ? "" : text).split("\n").forEach(line => {
        const path = line.trim();
        if (path === "" || seen[path] || wallpaperKind(path) === "")
            return;
        seen[path] = true;
        list.push({ path: path, name: wallpaperName(path) });
    });
    list.sort((a, b) => Notifications.compareText(a.name, b.name) || Notifications.compareText(a.path, b.path));
    return list;
}

// The first moments of a video stand in for it wherever a still picture is needed: its thumbnail, Mission Control,
// the desktop while the video loads or when animation is off. ffmpeg makes them, once per video, in `cacheDir`
// (named after the path, made again when the video is newer). Output: "<video>\t<poster>" per video, with an
// empty poster when none could be made; "ffmpeg-missing" instead when there is no ffmpeg.
function posterArgv(cacheDir, paths) {
    // Options before -i belong to the input, the ones after it to the picture that is written.
    const quiet = "-nostdin -loglevel error -y";
    const frame = "-frames:v 1 -vf \"scale='min(1920,iw)':-2\" -q:v 3";
    const script = [
        "command -v ffmpeg >/dev/null 2>&1 || { echo ffmpeg-missing; exit 0; }",
        "cache=\"$1\"; shift",
        "mkdir -p \"$cache\" 2>/dev/null",
        "for v in \"$@\"; do",
        "  key=\"$(printf '%s' \"$v\" | md5sum | cut -d' ' -f1)\"",
        "  out=\"$cache/$key.jpg\"",
        "  if [ ! -s \"$out\" ] || [ \"$v\" -nt \"$out\" ]; then",
        "    rm -f \"$out\"",
        "    timeout 30 ffmpeg " + quiet + " -ss 1 -i \"$v\" " + frame + " \"$out\" >/dev/null 2>&1",
        "    [ -s \"$out\" ] || timeout 30 ffmpeg " + quiet + " -i \"$v\" " + frame + " \"$out\" >/dev/null 2>&1",
        "  fi",
        "  if [ -s \"$out\" ]; then printf '%s\\t%s\\n' \"$v\" \"$out\"; else rm -f \"$out\"; printf '%s\\t\\n' \"$v\"; fi",
        "done"
    ].join("\n");
    return ["sh", "-c", script, "sh", cacheDir].concat(paths);
}

// -> { missing, posters: { "<video>": "<poster>" } }; a video that has no poster maps to "".
function parsePosters(text) {
    const raw = String(text === undefined || text === null ? "" : text);
    if (/^ffmpeg-missing\s*$/m.test(raw))
        return { missing: true, posters: {} };
    const posters = {};
    raw.split("\n").forEach(line => {
        const tab = line.lastIndexOf("\t");
        if (tab > 0)
            posters[line.slice(0, tab)] = line.slice(tab + 1).trim();
    });
    return { missing: false, posters: posters };
}

// The line under the name of the wallpaper in use, for one that moves ("" for a still picture).
// state: { animate, videoUnavailable, ffmpegMissing, fill }
function animatedWallpaperNote(kind, state) {
    if (kind !== "gif" && kind !== "video")
        return "";
    if (!state.animate)
        return "Animation is off, so a still picture is shown. Turn it on below.";
    if (kind === "video" && state.videoUnavailable)
        return "This video cannot be played: Qt Multimedia is not installed. Install qt6-multimedia-ffmpeg and restart the shell (see CHANGES-vi.md).";
    let note = kind === "video" ? "Video wallpaper, played without sound on every display." : "Animated picture, played on every display.";
    if (kind === "video" && state.fill === "tile")
        note += " Tile does not apply to videos: it is shown as Fill.";
    if (kind === "video" && state.ffmpegMissing)
        note += " Install ffmpeg to get preview pictures of videos.";
    return note;
}

// ---- display brightness (brightnessctl) -------------------------------------------------------------------
// `brightnessctl -m` prints  device,class,current,percent%,max  for each device.
function parseBrightness(text) {
    const lines = String(text === undefined || text === null ? "" : text).split("\n");
    for (let i = 0; i < lines.length; i++) {
        const parts = lines[i].trim().split(",");
        if (parts.length >= 5 && parts[1] === "backlight") {
            const percent = parseInt(parts[3], 10);
            if (isFinite(percent))
                return { available: true, device: parts[0], percent: Math.max(0, Math.min(100, percent)) };
        }
    }
    return { available: false, device: "", percent: 0 };
}

// The lowest setting is 1%: 0% can leave the screen dark with no way to see the slider.
function brightnessSetArgv(percent) {
    const p = Math.round(Math.max(1, Math.min(100, Number(percent) || 1)));
    return ["brightnessctl", "-n2", "set", p + "%"];
}

// ---- brightness of the other displays: DDC/CI (ddcutil) and software dimming ------------------------------
// The backlight above belongs to the built-in panel only. An external monitor has no backlight device;
// it is set through its own menu protocol (DDC/CI, `ddcutil`), and a display that offers neither
// is dimmed by a dark layer drawn over it (components/DimOverlay.qml).

// The kernel's names for the connector of a built-in panel (the names Hyprland gives its outputs).
function isInternalOutput(name) {
    return /^(eDP|LVDS|DSI)(-|$)/i.test(String(name === undefined || name === null ? "" : name));
}

// `sh` prints "ddcutil-missing" instead of failing, so a missing tool and a monitor that does not
// answer can be told apart without depending on how a process that cannot start is reported.
function ddcDetectArgv() {
    return ["sh", "-c", "command -v ddcutil >/dev/null 2>&1 || { echo ddcutil-missing; exit 0; }; ddcutil detect --brief 2>&1"];
}

// `ddcutil detect --brief`:
//   Display 1
//      I2C bus:        /dev/i2c-5
//      DRM connector:  card1-DP-2
//      Monitor:        ACR:Acer XV272U:ABC123
//   Invalid display            <- a block that does not start with "Display N" is skipped
// -> { problem, displays: [{ bus, connector, model }] }. `problem` is "" when a display was found, else
// "missing" (no ddcutil), "i2c" (no access to /dev/i2c-*) or "none" (nothing answered DDC/CI).
function parseDdcDetect(text) {
    const raw = String(text === undefined || text === null ? "" : text);
    if (/ddcutil-missing/.test(raw))
        return { problem: "missing", displays: [] };
    const displays = [];
    let current = null;
    raw.split("\n").forEach(line => {
        if (/^\S/.test(line)) {
            current = /^Display\s+\d+/i.test(line) ? { bus: -1, connector: "", model: "" } : null;
            if (current)
                displays.push(current);
            return;
        }
        if (!current)
            return;
        let m = line.match(/I2C bus:\s*\/dev\/i2c-(\d+)/i);
        if (m) {
            current.bus = parseInt(m[1], 10);
            return;
        }
        m = line.match(/DRM connector:\s*(\S+)/i);
        if (m) {
            current.connector = m[1].replace(/^card\d+-/, "");
            return;
        }
        m = line.match(/^\s*Monitor:\s*(.+)$/i);
        if (m) {
            const parts = m[1].trim().split(":");
            current.model = (parts.length >= 2 && parts[1] !== "" ? parts[1] : m[1].trim());
            return;
        }
        m = line.match(/^\s*Model:\s*(.+)$/i);
        if (m && current.model === "")
            current.model = m[1].trim();
    });
    const usable = displays.filter(d => d.bus >= 0);
    if (usable.length > 0)
        return { problem: "", displays: usable };
    const noAccess = /no \/dev\/i2c|i2c[-_]dev|permission denied|unable to open|cannot open|are you root/i.test(raw);
    return { problem: noAccess ? "i2c" : "none", displays: [] };
}

// The "BUS n" line lets the answer say which monitor it belongs to however the reads are ordered.
function ddcGetArgv(bus) {
    return ["sh", "-c", "echo \"BUS $1\"; ddcutil --bus \"$1\" getvcp 10 --terse 2>&1", "sh", String(Math.round(Number(bus)))];
}

// VCP feature 0x10 is luminosity. `getvcp --terse` prints  VCP 10 C <current> <max>.
function parseDdcBrightness(text) {
    const raw = String(text === undefined || text === null ? "" : text);
    const bus = raw.match(/^BUS\s+(\d+)/m);
    const vcp = raw.match(/^VCP\s+10\s+C\s+(\d+)\s+(\d+)/mi);
    if (!bus || !vcp)
        return { ok: false, bus: bus ? parseInt(bus[1], 10) : -1, percent: 0, max: 0 };
    const current = parseInt(vcp[1], 10);
    const max = parseInt(vcp[2], 10);
    if (!(max > 0))
        return { ok: false, bus: parseInt(bus[1], 10), percent: 0, max: 0 };
    return {
        ok: true,
        bus: parseInt(bus[1], 10),
        current: current,
        max: max,
        percent: Math.max(0, Math.min(100, Math.round(current * 100 / max)))
    };
}

// 1% is the lowest setting, as for the backlight: a black screen leaves nothing to drag back.
function ddcValue(percent, max) {
    const top = Math.max(1, Math.round(Number(max) || 100));
    const p = Math.max(1, Math.min(100, Number(percent) || 1));
    return Math.max(1, Math.round(p * top / 100));
}

function ddcSetArgv(bus, percent, max) {
    return ["ddcutil", "--bus", String(Math.round(Number(bus))), "setvcp", "10", String(ddcValue(percent, max)), "--noverify"];
}

// Which detected monitor is which screen: by connector name ("DP-2"). A monitor that came without
// one (old ddcutil, some NVIDIA setups) is paired by elimination, only when that is unambiguous.
// -> { "<screen name>": display }
function matchDdcToScreens(displays, screenNames) {
    const map = {};
    const nameless = [];
    displays.forEach(d => {
        if (d.connector === "")
            nameless.push(d);
        else if (screenNames.indexOf(d.connector) >= 0 && !map[d.connector])
            map[d.connector] = d;
    });
    const free = screenNames.filter(name => !map[name] && !isInternalOutput(name));
    if (nameless.length === 1 && free.length === 1)
        map[free[0]] = nameless[0];
    return map;
}

// Software dimming never goes below 20%: the darkest picture must still show the slider.
var SOFT_MIN = 20;

// "Not set" (undefined, null, garbage) is 100%, no dimming.
function clampSoftLevel(value) {
    if (value === undefined || value === null)
        return 100;
    const n = Math.round(Number(value));
    return isFinite(n) ? Math.max(SOFT_MIN, Math.min(100, n)) : 100;
}

// How dark the layer over the screen is: clear at 100%, 80% black at the lowest level.
function softDimOpacity(level) {
    return Math.round((1 - clampSoftLevel(level) / 100) * 100) / 100;
}

// The slider's 0-1 spans SOFT_MIN..100, so its whole length is usable.
function softLevelToSlider(level) {
    return (clampSoftLevel(level) - SOFT_MIN) / (100 - SOFT_MIN);
}

function sliderToSoftLevel(value) {
    return clampSoftLevel(SOFT_MIN + Math.max(0, Math.min(1, Number(value) || 0)) * (100 - SOFT_MIN));
}

// The line under a display's brightness slider: how the slider works, and what to do for a better one.
// `method` is what DisplayBrightness.methodFor says; `problem` is parseDdcDetect's.
function brightnessNote(method, problem, internal) {
    switch (method) {
    case "backlight":
        return "";
    case "probing":
        return "Looking for a way to change this display's brightness\u2026";
    case "ddc":
        return "Changes the monitor's own brightness (DDC/CI).";
    default: {
        const base = "Software dimming: the picture is darkened on screen, so screenshots and recordings are darker too.";
        if (internal)
            return base + " Install brightnessctl to change the real backlight.";
        if (problem === "missing")
            return base + " Install ddcutil to change the monitor's real brightness.";
        if (problem === "i2c")
            return base + " ddcutil cannot reach the monitor: load the i2c-dev module and give your user access to /dev/i2c-* (see CHANGES-vi.md).";
        if (problem === "none")
            return base + " This monitor did not answer DDC/CI: turn DDC/CI on in its own menu, or try another cable or port.";
        return base;
    }
    }
}

// ---- power modes (power-profiles-daemon) ------------------------------------------------------------------
// Power Management > Power mode shows the profiles the daemon itself reports: its D-Bus property `Profiles`
// is the list (names and number depend on the computer: Performance, for one, exists only where the daemon
// has a driver for it) and `ActiveProfile` is the one in use. Both are read, and the profile is set, with
// busctl: Quickshell's PowerProfiles knows only the three standard names, so it cannot show or set any other.

var POWER_DAEMON = {
    name: "org.freedesktop.UPower.PowerProfiles",
    path: "/org/freedesktop/UPower/PowerProfiles",
    iface: "org.freedesktop.UPower.PowerProfiles"
};

// Text for the standard names. A profile with any other name is shown under its own name, made readable
// ("turbo-boost" -> "Turbo Boost"), with no explanation under it.
var POWER_PROFILE_TEXT = {
    "power-saver": { label: "Power Saver",
        note: "Limits performance to save power: longer battery life, a cooler and quieter computer." },
    "balanced": { label: "Balanced",
        note: "Standard performance and power use." },
    "performance": { label: "Performance",
        note: "Highest performance, at the cost of more power use, heat and fan noise." }
};
var POWER_PROFILE_ORDER = ["power-saver", "balanced", "performance"];

function powerProfileText(id) {
    return Object.prototype.hasOwnProperty.call(POWER_PROFILE_TEXT, id) ? POWER_PROFILE_TEXT[id] : null;
}

function powerProfileLabel(id) {
    const known = powerProfileText(id);
    if (known)
        return known.label;
    return String(id).split(/[-_\s]+/).filter(word => word !== "")
        .map(word => word.charAt(0).toUpperCase() + word.slice(1)).join(" ");
}

// The line under the control: what the chosen mode does ("" for a name the shell does not know).
function powerProfileNote(id) {
    const known = powerProfileText(id);
    return known ? known.note : "";
}

// One D-Bus string out of busctl's JSON: { "type": "s", "data": "balanced" }.
function powerJsonString(variant) {
    return variant && typeof variant.data === "string" ? variant.data : "";
}

// What the daemon says, from the output of powerDaemonReadArgv(): { available, active, profiles: [{ id, label }] }.
// `available` is false for an empty or unreadable answer (no daemon) and for a daemon with no profile.
// The standard names come in the order Power Saver, Balanced, Performance; when a name is not one of
// them the daemon's own order is kept.
function parsePowerDaemon(text) {
    const none = { available: false, active: "", profiles: [] };
    let root = null;
    try {
        root = JSON.parse(String(text === undefined || text === null ? "" : text));
    } catch (e) {
        return none;
    }
    const props = root && Array.isArray(root.data) ? root.data[0] : null;
    if (!props || typeof props !== "object")
        return none;
    const entries = props.Profiles && Array.isArray(props.Profiles.data) ? props.Profiles.data : [];
    const profiles = [];
    entries.forEach(entry => {
        const id = powerJsonString(entry ? entry.Profile : null);
        if (id !== "" && !profiles.some(profile => profile.id === id))
            profiles.push({ id: id, label: powerProfileLabel(id) });
    });
    if (profiles.every(profile => POWER_PROFILE_ORDER.indexOf(profile.id) >= 0))
        profiles.sort((a, b) => POWER_PROFILE_ORDER.indexOf(a.id) - POWER_PROFILE_ORDER.indexOf(b.id));
    return { available: profiles.length > 0, active: powerJsonString(props.ActiveProfile), profiles: profiles };
}

// All properties of the daemon in one call. Asking also starts the daemon when it is installed and
// D-Bus-activatable; it fails (and prints nothing) when there is none.
function powerDaemonReadArgv() {
    return ["busctl", "--system", "--json=short", "call", POWER_DAEMON.name, POWER_DAEMON.path,
            "org.freedesktop.DBus.Properties", "GetAll", "s", POWER_DAEMON.iface];
}

// Change the active profile: `id` is one of the names the daemon reported.
function powerDaemonSetArgv(id) {
    return ["busctl", "--system", "set-property", POWER_DAEMON.name, POWER_DAEMON.path, POWER_DAEMON.iface,
            "ActiveProfile", "s", String(id)];
}

// PerformanceDegradationReason (Quickshell's PowerProfiles.degradationReason): 0 none, 1 lap detected,
// 2 high temperature. The daemon reports it while the Performance mode cannot deliver full speed.
function powerDegradationNote(reason) {
    switch (reason) {
    case 1:
        return "Performance is reduced: the computer detects that it is on your lap.";
    case 2:
        return "Performance is reduced: the computer is running hot.";
    default:
        return "";
    }
}

// Programs can hold a mode while they run (a game holding Performance, for example), and the mode then
// changes without the user touching it. `holds` is PowerProfiles.holds: [{ profile, applicationId, reason }].
function powerHoldsNote(holds) {
    const count = holds && holds.length > 0 ? holds.length : 0;
    if (count === 0)
        return "";
    const names = [];
    for (let i = 0; i < count; i++) {
        const name = holds[i] && holds[i].applicationId ? String(holds[i].applicationId) : "";
        if (name !== "" && names.indexOf(name) < 0)
            names.push(name);
    }
    const who = names.length > 0 ? names.join(", ") : (count === 1 ? "an application" : "applications");
    return "Held by " + who + " while it runs. Choosing a mode here ends the hold.";
}

// ---- small helpers for the panes --------------------------------------------------------------------------
// The Dock size slider (0-1) <-> icon size in pixels, within the range ShellConfig accepts.
var DOCK_MIN = 32;
var DOCK_MAX = 128;

function dockSizeToSlider(px) {
    return (Math.max(DOCK_MIN, Math.min(DOCK_MAX, px)) - DOCK_MIN) / (DOCK_MAX - DOCK_MIN);
}

function sliderToDockSize(value) {
    return Math.round(DOCK_MIN + Math.max(0, Math.min(1, value)) * (DOCK_MAX - DOCK_MIN));
}

// Magnification slider (0-1) <-> max scale (1-3, as ShellConfig clamps it).
function sliderToMaxScale(value) {
    return Math.round((1 + Math.max(0, Math.min(1, value)) * 2) * 100) / 100;
}

function maxScaleToSlider(scale) {
    return (Math.max(1, Math.min(3, scale)) - 1) / 2;
}

// ---- navigation: Back, Forward and Show All ------------------------------------------------------------
// The window shows "all" (the grid) or a pane id. The history works like a browser's.
function historyNew(start) {
    return { stack: [start || "all"], index: 0 };
}

function historyCurrent(h) {
    return h.stack[h.index];
}

function historyGo(h, target) {
    if (historyCurrent(h) === target)
        return h;
    return { stack: h.stack.slice(0, h.index + 1).concat([target]), index: h.index + 1 };
}

function historyCanBack(h) {
    return h.index > 0;
}

function historyCanForward(h) {
    return h.index < h.stack.length - 1;
}

function historyBack(h) {
    return historyCanBack(h) ? { stack: h.stack, index: h.index - 1 } : h;
}

function historyForward(h) {
    return historyCanForward(h) ? { stack: h.stack, index: h.index + 1 } : h;
}

// The traffic lights act on the active window (the one just clicked), through the window
// manager module, exactly as the hyprbars buttons do (hypr/modules/titlebars.lua).
function windowActionArgv(action) {
    const allowed = ["minimize", "zoom"];
    if (allowed.indexOf(action) < 0)
        return [];
    return ["hyprctl", "eval", "require(\"modules.window_manager\")." + action + "()"];
}

// ---- keyboard and mouse sliders ----------------------------------------------------------------------------
// Key repeat: the slider runs from Off (0) to Fast (1); 60 repeats a second is the fast end.
var REPEAT_RATE_MAX = 60;

function sliderToRepeatRate(value) {
    return Math.round(Math.max(0, Math.min(1, value)) * REPEAT_RATE_MAX);
}

function repeatRateToSlider(rate) {
    return Math.max(0, Math.min(REPEAT_RATE_MAX, rate)) / REPEAT_RATE_MAX;
}

// Delay until repeat: the slider runs from Long (0, 2000 ms) to Short (1, 150 ms).
var DELAY_LONG = 2000;
var DELAY_SHORT = 150;

function sliderToDelay(value) {
    return Math.round(DELAY_LONG - Math.max(0, Math.min(1, value)) * (DELAY_LONG - DELAY_SHORT));
}

function delayToSlider(ms) {
    return (DELAY_LONG - Math.max(DELAY_SHORT, Math.min(DELAY_LONG, ms))) / (DELAY_LONG - DELAY_SHORT);
}

// Pointer tracking speed: Slow (0) to Fast (1) is Hyprland's -1 to 1.
function sliderToPointerSpeed(value) {
    return Math.round((Math.max(0, Math.min(1, value)) * 2 - 1) * 100) / 100;
}

function pointerSpeedToSlider(speed) {
    return (Math.max(-1, Math.min(1, speed)) + 1) / 2;
}

// Scrolling speed: Slow (0) to Fast (1) is a factor of 0.2 to 3.
function sliderToScrollSpeed(value) {
    return Math.round((0.2 + Math.max(0, Math.min(1, value)) * 2.8) * 100) / 100;
}

function scrollSpeedToSlider(factor) {
    return (Math.max(0.2, Math.min(3, factor)) - 0.2) / 2.8;
}

// ---- displays ---------------------------------------------------------------------------------------------
// "2560 x 1440, 60 Hz, scale 1.5" from a Quickshell screen and Hyprland's monitor object
// (`ipc` may be null). Hyprland's size is in physical pixels, the screen's in logical ones.
function describeDisplay(screen, ipc) {
    const width = ipc && ipc.width ? ipc.width : screen.width;
    const height = ipc && ipc.height ? ipc.height : screen.height;
    const parts = [width + " \u00d7 " + height];
    if (ipc && ipc.refreshRate > 0)
        parts.push(Math.round(ipc.refreshRate) + " Hz");
    if (ipc && ipc.scale > 0)
        parts.push("scale " + Math.round(ipc.scale * 100) / 100);
    return parts.join(", ");
}
