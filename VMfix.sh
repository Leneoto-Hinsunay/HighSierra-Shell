#!/usr/bin/env bash
# Read-only diagnostics for HighSierra-Shell. Changes nothing.
# Works from a TTY or inside Hyprland. Share the whole output when asking for help:
#   ./scripts/doctor.sh 2>&1 | tee ~/doctor.txt
set -u

CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"
RUNTIME="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"

hints=()
section() { printf '\n== %s ==\n' "$1"; }
have() { command -v "$1" >/dev/null 2>&1; }
hint() { hints+=("$1"); }
check_file() { # label, path
    if [ -e "$2" ]; then printf '  ok       %s\n' "$1"; else printf '  MISSING  %s (%s)\n' "$1" "$2"; hint "$1 is missing: run ./install.sh"; fi
}

section "System"
virt="none"
if have systemd-detect-virt; then
    virt="$(systemd-detect-virt 2>/dev/null || true)"
    [ -n "$virt" ] || virt="none"
fi
echo "  virtualization: $virt"
if [ -d /dev/dri ]; then echo "  /dev/dri: $(find /dev/dri -maxdepth 1 -name '*card*' -printf '%f ' 2>/dev/null)"; else echo "  /dev/dri: absent"; fi
renderer=""
if have eglinfo; then
    renderer="$(eglinfo -B 2>/dev/null | grep -i -m1 "renderer" || true)"
elif have glxinfo; then
    renderer="$(glxinfo -B 2>/dev/null | grep -i -m1 "renderer" || true)"
fi
if [ -n "$renderer" ]; then echo "  $renderer"; else echo "  renderer: unknown (install mesa-utils for eglinfo/glxinfo to see it)"; fi
case "$renderer" in
    *llvmpipe* | *softpipe*) hint "software OpenGL renderer detected: Hyprland and Qt need 3D acceleration, especially in a VM" ;;
    *) ;;
esac
if [ "$virt" != "none" ]; then
    hint "running in a VM ($virt): Hyprland's documentation requires 3D acceleration (for example virtio GPU with 3D enabled); without it, windows and layer surfaces may not be drawn"
fi
if have pacman; then
    for p in hyprland quickshell; do echo "  $(pacman -Q "$p" 2>/dev/null || echo "$p: NOT INSTALLED")"; done
fi

section "Installed files"
check_file "hyprland.lua" "$CONFIG_HOME/hypr/hyprland.lua"
check_file "hypr modules" "$CONFIG_HOME/hypr/modules/rules.lua"
check_file "quickshell config" "$CONFIG_HOME/quickshell/highsierra/shell.qml"
check_file "default wallpaper" "$DATA_HOME/highsierra/wallpapers/sierra-ridge.jpg"
check_file "System Preferences launcher" "$DATA_HOME/highsierra/bin/hs-preferences"
check_file "System Preferences entry" "$CONFIG_HOME/quickshell/highsierra/prefs.qml"
for flag in safe-mode reduce-motion titlebars do-not-disturb; do
    if [ -e "$CONFIG_HOME/highsierra/$flag" ]; then echo "  flag set: $flag"; fi
done
[ -e "$CONFIG_HOME/hypr/hyprland.conf" ] && echo "  note: hyprland.conf exists but Hyprland 0.57+ ignores it"

section "Hyprland"
sig="${HYPRLAND_INSTANCE_SIGNATURE:-}"
if [ -z "$sig" ] && [ -d "$RUNTIME/hypr" ]; then
    sig="$(find "$RUNTIME/hypr" -mindepth 1 -maxdepth 1 -type d -printf '%T@ %f\n' 2>/dev/null | sort -rn | head -n 1 | cut -d' ' -f2)"
    [ -n "$sig" ] && echo "  (no session in this shell; using the newest instance: $sig)"
fi
hypr_ok=0
if [ -n "$sig" ] && have hyprctl; then
    export HYPRLAND_INSTANCE_SIGNATURE="$sig"
    if hyprctl version >/dev/null 2>&1; then hypr_ok=1; fi
fi
if [ "$hypr_ok" -eq 1 ]; then
    hyprctl version 2>/dev/null | head -n 4 | sed 's/^/  /'
    echo "  -- monitors:"
    hyprctl monitors 2>/dev/null | grep -E "^Monitor|^\s+[0-9]+x[0-9]+@|scale:" | sed 's/^/    /'
    echo "  -- windows:"
    clients="$(hyprctl clients 2>/dev/null | grep -E "^Window|mapped:|hidden:|\bat:|size:|workspace:|floating:|class:" | sed 's/^/    /')"
    if [ -n "$clients" ]; then echo "$clients"; else echo "    (none)"; fi
    echo "  -- plugins:"
    plugins="$(hyprctl plugin list 2>/dev/null | grep -i -E "^Plugin|name" | sed 's/^/    /')"
    echo "${plugins:-    (none loaded)}"
    if [ -e "$CONFIG_HOME/highsierra/titlebars" ]; then
        case "$plugins" in
            *hyprbars*) ;;
            *) hint "title bars are enabled but hyprbars is not loaded: run ./scripts/setup-titlebars.sh --update" ;;
        esac
    fi
    echo "  -- layer surfaces:"
    layers="$(hyprctl layers 2>/dev/null | grep -E "^Monitor|namespace" | sed 's/^/    /')"
    echo "${layers:-    (none)}"
    case "$layers" in
        *hs-desktop*) ;;
        *) hint "no 'hs-desktop' layer surface exists: Quickshell is not running or failed to start (see the Quickshell log above)" ;;
    esac
else
    echo "  Hyprland is not reachable (not running, or hyprctl missing)."
fi
hlog="$RUNTIME/hypr/$sig/hyprland.log"
if [ -n "$sig" ] && [ -f "$hlog" ]; then
    echo "  -- problems in $hlog (last 15):"
    grep -i -E "err|crit|fail|lua|cannot|couldn" "$hlog" | tail -n 15 | cut -c1-200 | sed 's/^/    /'
fi

section "Quickshell"
if have qs; then
    echo "  $(qs --version 2>/dev/null | head -n 1)"
    echo "  -- running instances:"
    qs list 2>/dev/null | sed 's/^/    /'
fi
if pgrep -x quickshell >/dev/null 2>&1 || pgrep -x qs >/dev/null 2>&1; then
    echo "  process: running"
else
    echo "  process: NOT running"
    hint "Quickshell is not running: check the log above, then press Super+Ctrl+Alt+R (restart_shell in hypr/modules/keymap.lua) or start it by hand with: qs -c highsierra"
fi
shelllog="$STATE_HOME/highsierra/shell.log"
if [ -f "$shelllog" ]; then
    echo "  -- $shelllog (last 25 lines):"
    tail -n 25 "$shelllog" | cut -c1-220 | sed 's/^/    /'
    if grep -q "wallpaper failed to load" "$shelllog"; then hint "the wallpaper file could not be loaded (see the path in the log above)"; fi
else
    echo "  no $shelllog yet (the log is written when Hyprland starts the shell)"
fi

section "Notifications"
# Only one program can own org.freedesktop.Notifications. The shell's banners and Notification
# Center need it; another daemon running means they will stay empty.
others=""
for daemon in mako dunst swaync fnott deadd-notification-center xfce4-notifyd notification-daemon; do
    if pgrep -x "$daemon" >/dev/null 2>&1; then others="$others $daemon"; fi
done
if [ -n "$others" ]; then
    echo "  another notification daemon is running:$others"
    hint "stop$others (and remove it from your autostart): only one program can own org.freedesktop.Notifications, and the shell's banners and Notification Center need it"
else
    echo "  no other notification daemon found"
fi

section "Icons"
# The shell asks Qt for the KDE Breeze icon theme (IconTheme pragma in shell.qml and prefs.qml).
# Without the theme installed, Qt falls back to hicolor and many icons come out blank.
breeze_dir=""
for dir in "$DATA_HOME/icons/breeze" /usr/share/icons/breeze /usr/local/share/icons/breeze; do
    if [ -f "$dir/index.theme" ]; then breeze_dir="$dir"; break; fi
done
if [ -n "$breeze_dir" ]; then
    echo "  ok       Breeze icon theme: $breeze_dir"
else
    echo "  MISSING  Breeze icon theme (no breeze/index.theme under the icon directories)"
    hint "the Breeze icon theme is missing, so many icons will not show: sudo pacman -S breeze-icons"
fi

section "Screen capture (OBS, screen sharing)"
echo "  XDG_CURRENT_DESKTOP=${XDG_CURRENT_DESKTOP:-<unset>}  XDG_SESSION_TYPE=${XDG_SESSION_TYPE:-<unset>}  WAYLAND_DISPLAY=${WAYLAND_DISPLAY:-<unset>}"
case "${XDG_CURRENT_DESKTOP:-}" in
    *Hyprland*) ;;
    *) hint "XDG_CURRENT_DESKTOP is not 'Hyprland' in this shell: portals will not pick the Hyprland backend (run ./install.sh again, then log out and in)" ;;
esac
unit_state() { # unit -> active / inactive / unknown
    if have systemctl; then systemctl --user is-active "$1" 2>/dev/null || true; else echo unknown; fi
}
for unit in pipewire wireplumber xdg-desktop-portal xdg-desktop-portal-hyprland; do
    state="$(unit_state "$unit.service")"
    printf '  %-32s %s\n' "$unit" "${state:-unknown}"
    case "$state" in
        active) ;;
        *) [ "$unit" = "xdg-desktop-portal" ] || hint "$unit is not running: OBS screen capture needs it (sudo pacman -S pipewire wireplumber xdg-desktop-portal xdg-desktop-portal-hyprland)" ;;
    esac
done
if have pacman; then
    for p in xdg-desktop-portal xdg-desktop-portal-hyprland xdg-desktop-portal-gtk pipewire wireplumber qt6-wayland grim slurp wl-clipboard; do
        if pacman -Qq "$p" >/dev/null 2>&1; then printf '  ok       %s\n' "$p"; else printf '  MISSING  %s\n' "$p"; fi
    done
fi
check_file "portal backend choice" "$CONFIG_HOME/xdg-desktop-portal/hyprland-portals.conf"
check_file "screenshot script" "$DATA_HOME/highsierra/bin/hs-screenshot"
echo "  note: Spectacle cannot take screenshots on Hyprland (it needs KWin); use Print / Shift+Print (grim + slurp)."

section "Global menu"
if [ -e "$CONFIG_HOME/highsierra/global-menu" ]; then
    echo "  flag set: global-menu (hs-appmenu runs and owns com.canonical.AppMenu.Registrar)"
else
    echo "  flag not set: hs-appmenu is off, applications keep their own menu bar (default)"
fi
if have busctl; then
    owner="$(busctl --user list 2>/dev/null | grep -m1 'com.canonical.AppMenu.Registrar' || true)"
    if [ -n "$owner" ]; then
        echo "  registrar on the bus: $owner"
        if [ ! -e "$CONFIG_HOME/highsierra/global-menu" ]; then
            hint "something owns com.canonical.AppMenu.Registrar although the global-menu flag is off: applications such as LibreOffice hide their menu bar while it exists (a global-menu applet, appmenu-gtk-module or an old hs-appmenu is running)"
        fi
    else
        echo "  registrar on the bus: none"
    fi
fi
echo "  QT_QPA_PLATFORMTHEME=${QT_QPA_PLATFORMTHEME:-<unset>} (Qt applications only publish a global menu with a KDE platform theme)"

section "Input method (fcitx5)"
if pgrep -x fcitx5 >/dev/null 2>&1; then echo "  fcitx5: running"; else echo "  fcitx5: NOT running"; fi
echo "  XMODIFIERS=${XMODIFIERS:-<unset>}  QT_IM_MODULE=${QT_IM_MODULE:-<unset>}  GTK_IM_MODULE=${GTK_IM_MODULE:-<unset>}"
if [ -f "$STATE_HOME/highsierra/shell.log" ]; then
    echo "  -- tray menu entries seen by the shell (right-click the fcitx5 icon first):"
    grep -E "TrayMenuPopup|entry [0-9]+ |menu (enter|hover|click)" "$STATE_HOME/highsierra/shell.log" | tail -n 30 | sed 's/^/    /'
fi

section "LibreOffice"
for dir in /usr/lib/libreoffice/program /opt/libreoffice/program /usr/lib64/libreoffice/program; do
    if [ -d "$dir" ]; then
        echo "  VCL backends in $dir: $(find "$dir" -maxdepth 1 -name 'libvclplug_*' -printf '%f ' 2>/dev/null | sed 's/libvclplug_//g; s/lo\.so//g')"
        break
    fi
done
echo "  SAL_USE_VCLPLUGIN=${SAL_USE_VCLPLUGIN:-<unset>}"
xcu="$CONFIG_HOME/libreoffice/4/user/registrymodifications.xcu"
if [ -f "$xcu" ]; then
    style="$(grep -o 'name="SymbolStyle"[^<]*<value>[^<]*' "$xcu" | sed 's/.*<value>//' | tail -n 1)"
    echo "  icon style in $xcu: ${style:-<not set: automatic>}"
    case "$style" in
        *dark*) ;;
        *) hint "LibreOffice icons are black on a dark window: run ./scripts/fix-libreoffice.sh (with LibreOffice closed), or Tools > Options > LibreOffice > Appearance > Icon style: a '...dark' one" ;;
    esac
else
    echo "  no LibreOffice profile yet ($xcu)"
fi

section "Animated wallpaper (System Preferences > Desktop & Wallpaper)"
shelljson="$CONFIG_HOME/highsierra/shell.json"
wallpaper=""
if [ -f "$shelljson" ]; then
    wallpaper="$(sed -n 's/.*"wallpaper"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$shelljson" | head -n 1)"
fi
wallpaper_kind="picture"
case "$(printf '%s' "$wallpaper" | tr '[:upper:]' '[:lower:]')" in
    *.gif) wallpaper_kind="animated GIF" ;;
    *.mp4 | *.m4v | *.mkv | *.webm | *.mov | *.avi | *.ogv) wallpaper_kind="video" ;;
    *) ;;
esac
echo "  wallpaper in use: ${wallpaper:-<the default picture>} ($wallpaper_kind)"
if [ -n "$wallpaper" ] && [ ! -e "$wallpaper" ]; then
    echo "  that file does not exist"
    hint "the wallpaper file in $shelljson does not exist: choose another one in System Preferences > Desktop & Wallpaper"
fi
if [ -f "$shelljson" ] && grep -q '"wallpaperAnimate"[[:space:]]*:[[:space:]]*false' "$shelljson"; then
    echo "  animation: OFF (GIFs and videos show a still picture; System Preferences > Desktop & Wallpaper > Play animated wallpapers)"
fi
if have pacman; then
    if pacman -Q qt6-multimedia >/dev/null 2>&1; then
        backend="$(pacman -Q qt6-multimedia-ffmpeg 2>/dev/null || pacman -Q qt6-multimedia-gstreamer 2>/dev/null || true)"
        echo "  $(pacman -Q qt6-multimedia)   backend: ${backend:-NONE}"
        if [ -z "$backend" ]; then
            hint "qt6-multimedia has no backend: sudo pacman -S qt6-multimedia-ffmpeg, then restart the shell (Super+Ctrl+Alt+R). Video wallpapers need it"
        fi
    else
        echo "  qt6-multimedia: NOT INSTALLED (video wallpapers cannot play; pictures and GIFs are not affected)"
        if [ "$wallpaper_kind" = "video" ]; then
            hint "the wallpaper is a video but Qt Multimedia is missing: sudo pacman -S qt6-multimedia-ffmpeg, then restart the shell (Super+Ctrl+Alt+R)"
        fi
    fi
fi
if have ffmpeg; then
    echo "  $(ffmpeg -version 2>/dev/null | head -n 1 | cut -c1-60)   (makes the preview pictures of videos)"
else
    echo "  ffmpeg: NOT INSTALLED (videos have no preview pictures; they still play)"
fi
if [ -f "$STATE_HOME/highsierra/shell.log" ]; then
    if grep -q "video wallpaper unavailable" "$STATE_HOME/highsierra/shell.log"; then
        hint "the shell could not load Qt Multimedia for the video wallpaper (see 'video wallpaper unavailable' in the log): install qt6-multimedia-ffmpeg and restart the shell"
    fi
    if grep -q "video wallpaper cannot be played" "$STATE_HOME/highsierra/shell.log"; then
        hint "a video wallpaper could not be played (see 'video wallpaper cannot be played' in the log): the codec may be missing; try an H.264 .mp4 or a VP9 .webm"
    fi
fi

section "Display brightness (System Preferences > Displays)"
if have brightnessctl; then
    backlight="$(brightnessctl -m 2>/dev/null | awk -F, '$2 == "backlight" { print $1 " at " $4; exit }')"
    if [ -n "$backlight" ]; then
        echo "  built-in display: backlight $backlight (brightnessctl)"
    else
        echo "  built-in display: no backlight device (normal on a desktop PC)"
    fi
else
    echo "  brightnessctl: NOT INSTALLED (the laptop backlight and the brightness keys need it)"
fi
if have ddcutil; then
    echo "  $(ddcutil --version 2>/dev/null | head -n 1)"
    i2c_present=0
    i2c_usable=0
    for dev in /dev/i2c-*; do
        [ -e "$dev" ] || continue
        i2c_present=1
        if [ -r "$dev" ] && [ -w "$dev" ]; then i2c_usable=1; fi
    done
    if [ "$i2c_present" -eq 0 ]; then
        echo "  /dev/i2c-*: absent (the i2c-dev kernel module is not loaded)"
        hint "no /dev/i2c-* devices: load the module (sudo modprobe i2c-dev; to load it at every boot: echo i2c-dev | sudo tee /etc/modules-load.d/i2c-dev.conf), then reopen System Preferences > Displays. See CHANGES-vi.md, section 5"
    elif [ "$i2c_usable" -eq 0 ]; then
        echo "  /dev/i2c-*: present, but your user cannot read and write them"
        hint "no access to /dev/i2c-*: ddcutil cannot reach your monitors. See CHANGES-vi.md, section 5 (the i2c group)"
    else
        echo "  /dev/i2c-*: present and accessible"
        detected="$(timeout 30 ddcutil detect --brief 2>&1 || true)"
        count="$(printf '%s\n' "$detected" | grep -c '^Display ')"
        echo "  monitors that answer DDC/CI: $count (each can be set from Displays; the others use software dimming)"
        if [ "$count" -eq 0 ]; then
            hint "no monitor answers DDC/CI: switch DDC/CI on in the monitor's own menu, or try another cable/port. Until then Displays uses software dimming for it"
        fi
    fi
else
    echo "  ddcutil: not installed (external monitors only get software dimming; sudo pacman -S ddcutil for their real brightness)"
fi

section "Power mode (System Preferences > Power Management)"
if have pacman; then
    if pacman -Qq power-profiles-daemon >/dev/null 2>&1; then
        echo "  ok       power-profiles-daemon"
    else
        echo "  MISSING  power-profiles-daemon (System Preferences > Power Management has no Power mode switch without it)"
        hint "power-profiles-daemon is not installed: sudo pacman -S power-profiles-daemon, then restart the shell"
    fi
fi
if have busctl; then
    active="$(busctl --system get-property org.freedesktop.UPower.PowerProfiles /org/freedesktop/UPower/PowerProfiles org.freedesktop.UPower.PowerProfiles ActiveProfile 2>/dev/null || true)"
    if [ -n "$active" ]; then
        echo "  daemon answers on the system bus, active profile: $active"
    else
        echo "  daemon: does not answer on the system bus"
        hint "power-profiles-daemon does not answer on the system bus: check 'systemctl status power-profiles-daemon' (the Power mode switch stays hidden until it answers)"
    fi
fi
if have powerprofilesctl; then
    echo "  -- profiles the daemon detected (powerprofilesctl list):"
    powerprofilesctl list 2>/dev/null | sed 's/^/    /'
fi

section "What the screen should show"
echo "  near-black flat colour   -> the shell draws nothing (not running, or surfaces not rendered)"
echo "  navy-to-purple gradient  -> the shell is drawing, but the wallpaper image is missing or failed"
echo "  mountain wallpaper       -> everything works"

section "Hints"
if [ "${#hints[@]}" -eq 0 ]; then
    echo "  nothing suspicious found"
else
    for h in "${hints[@]}"; do echo "  * $h"; done
fi
