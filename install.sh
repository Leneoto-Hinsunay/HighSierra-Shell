#!/usr/bin/env bash
# HighSierra-Shell installer.
# - Never uses sudo and never installs packages; it only reports what is missing.
# - Backs up everything it replaces, so uninstall.sh can restore the previous state.
# - Run with --dry-run first to see exactly what would change.
set -euo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"

HYPR_DIR="$CONFIG_HOME/hypr"
QS_DIR="$CONFIG_HOME/quickshell/highsierra"
DATA_DIR="$DATA_HOME/highsierra"
BACKUP_ROOT="$STATE_HOME/highsierra/backups"
# The desktop entry of System Preferences names the launcher by absolute path, so it is
# generated at install time (it is kept here so --link mode has something to link to).
GENERATED_DIR="$STATE_HOME/highsierra/generated"
DESKTOP_ENTRY="$GENERATED_DIR/org.highsierra.SystemPreferences.desktop"

DRY_RUN=0
ASSUME_YES=0
LINK=0
SKIP_CHECKS=0

usage() {
    cat <<USAGE
Usage: ./install.sh [options]

  --dry-run       Show what would happen; change nothing.
  --yes           Do not ask for confirmation.
  --link          Symlink into this repository instead of copying (for development).
  --skip-checks   Skip the package and version checks.
  -h, --help      Show this help.

Installs:
  $HYPR_DIR/hyprland.lua and $HYPR_DIR/modules/
  $QS_DIR/
  $DATA_DIR/wallpapers/
  $DATA_DIR/bin/ (hs-appmenu, hs-preferences, hs-screenshot, hs-shell)
  $CONFIG_HOME/xdg-desktop-portal/hyprland-portals.conf (portal backends: screen capture, file dialogs)
  $DATA_HOME/applications/org.highsierra.SystemPreferences.desktop and its icon
Existing copies are backed up to $BACKUP_ROOT/<timestamp>/.
USAGE
}

while [ $# -gt 0 ]; do
    case "$1" in
        --dry-run) DRY_RUN=1 ;;
        --yes) ASSUME_YES=1 ;;
        --link) LINK=1 ;;
        --skip-checks) SKIP_CHECKS=1 ;;
        -h | --help) usage; exit 0 ;;
        *) echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
    esac
    shift
done

say() { printf '%s\n' "$*"; }
warn() { printf 'warning: %s\n' "$*" >&2; }
die() { printf 'error: %s\n' "$*" >&2; exit 1; }

if [ "$(id -u)" -eq 0 ]; then
    die "do not run as root; this installer only touches your home directory."
fi

# --- requirement checks -------------------------------------------------------------
# A package counts as installed when pacman can satisfy it (this includes "provides", so
# quickshell-git satisfies quickshell) or when a program of that name is on the PATH (hyprpm
# ships inside the hyprland package and is not a package of its own).
have_package() {
    local pkg="$1"
    [ -z "$(pacman -T "$pkg" 2>/dev/null)" ] && return 0
    command -v "$pkg" >/dev/null 2>&1
}

check_requirements() {
    if ! command -v pacman >/dev/null 2>&1; then
        warn "pacman not found; package and version checks skipped (this project targets Arch Linux)."
        return 0
    fi

    local missing_required=() missing_optional=() kind pkg
    while read -r kind pkg _; do
        case "$kind" in
            required) have_package "$pkg" || missing_required+=("$pkg") ;;
            optional) have_package "$pkg" || missing_optional+=("$pkg") ;;
            *) ;;
        esac
    done < <(grep -E '^(required|optional)[[:space:]]' "$SRC/dependencies/packages.txt")

    if [ "${#missing_optional[@]}" -gt 0 ]; then
        warn "optional packages not installed: ${missing_optional[*]}"
    fi
    if [ "${#missing_required[@]}" -gt 0 ]; then
        say "Missing required packages: ${missing_required[*]}"
        say "Install them yourself, then run this script again:"
        say "  sudo pacman -S ${missing_required[*]}"
        exit 1
    fi

    # hyprland-git and friends have no package called "hyprland" to ask for a version: skip then.
    local version
    version="$(pacman -Q hyprland 2>/dev/null | awk '{print $2}')" || version=""
    if [ -z "$version" ]; then
        warn "cannot read the Hyprland version from pacman; the version check is skipped (0.57 or newer is required)."
    elif [ "$(vercmp "$version" 0.57.0)" -lt 0 ]; then
        die "Hyprland $version is too old; 0.57 or newer is required (Lua configuration)."
    fi
}

if [ "$SKIP_CHECKS" -eq 0 ]; then
    check_requirements
fi

# --- wallpapers ---------------------------------------------------------------------
# The repository normally ships wallpapers/sierra-ridge.jpg. When that folder is missing (a copy
# of the project without the pictures) the installer does not stop: it uses a staged folder, which
# holds a picture drawn by scripts/generate-wallpaper.py when python-pillow and python-numpy are
# there, and is empty otherwise (the shell then shows its own gradient until a wallpaper is chosen
# in System Preferences).
WALLPAPER_SRC="$SRC/wallpapers"
WALLPAPER_STAGED=0
if [ ! -d "$WALLPAPER_SRC" ]; then
    WALLPAPER_SRC="$GENERATED_DIR/wallpapers"
    WALLPAPER_STAGED=1
fi

# --- plan ---------------------------------------------------------------------------
# Each entry: <source>|<destination>
ENTRIES=(
    "$SRC/hypr/hyprland.lua|$HYPR_DIR/hyprland.lua"
    "$SRC/hypr/modules|$HYPR_DIR/modules"
    "$SRC/shell|$QS_DIR"
    "$WALLPAPER_SRC|$DATA_DIR/wallpapers"
    "$SRC/scripts/hs-appmenu|$DATA_DIR/bin/hs-appmenu"
    "$SRC/scripts/hs-preferences|$DATA_DIR/bin/hs-preferences"
    "$SRC/scripts/hs-screenshot|$DATA_DIR/bin/hs-screenshot"
    "$SRC/scripts/hs-shell|$DATA_DIR/bin/hs-shell"
    "$SRC/portals/hyprland-portals.conf|$CONFIG_HOME/xdg-desktop-portal/hyprland-portals.conf"
    "$SRC/applications/system-preferences/highsierra-system-preferences.svg|$DATA_HOME/icons/hicolor/scalable/apps/highsierra-system-preferences.svg"
    "$DESKTOP_ENTRY|$DATA_HOME/applications/org.highsierra.SystemPreferences.desktop"
)

[ -f "$SRC/applications/system-preferences/org.highsierra.SystemPreferences.desktop.in" ] || die "missing source: $SRC/applications/system-preferences/org.highsierra.SystemPreferences.desktop.in"
for entry in "${ENTRIES[@]}"; do
    # The desktop entry and the staged wallpapers are generated further down (not in a dry run),
    # so they may not exist yet.
    [ "${entry%%|*}" = "$DESKTOP_ENTRY" ] && continue
    [ "$WALLPAPER_STAGED" -eq 1 ] && [ "${entry%%|*}" = "$WALLPAPER_SRC" ] && continue
    [ -e "${entry%%|*}" ] || die "missing source: ${entry%%|*}"
done

say "HighSierra-Shell install plan ($([ "$LINK" -eq 1 ] && echo symlink || echo copy) mode)"
for entry in "${ENTRIES[@]}"; do
    dest="${entry##*|}"
    if [ -e "$dest" ] || [ -L "$dest" ]; then
        say "  replace  $dest   (existing one is backed up)"
    else
        say "  create   $dest"
    fi
done
if [ "$WALLPAPER_STAGED" -eq 1 ]; then
    warn "$SRC/wallpapers not found: the default wallpaper is generated at install time (or left empty)."
fi
if [ -e "$HYPR_DIR/hyprland.conf" ]; then
    warn "$HYPR_DIR/hyprland.conf exists. Hyprland 0.57 ignores .conf files; it is left untouched."
fi

if [ "$DRY_RUN" -eq 1 ]; then
    say "Dry run: nothing was changed."
    exit 0
fi

if [ "$ASSUME_YES" -eq 0 ]; then
    printf 'Continue? [y/N] '
    read -r answer
    case "$answer" in
        y | Y | yes | YES) ;;
        *) say "Aborted."; exit 1 ;;
    esac
fi

# --- generate the desktop entry -------------------------------------------------------
mkdir -p "$GENERATED_DIR"
# '|' is the sed delimiter and '&' and '\\' mean something in the replacement: escape them, so an
# unusual XDG_DATA_HOME cannot produce a broken Exec= line.
escaped_data_dir="$(printf '%s' "$DATA_DIR" | sed 's/[\\&|]/\\&/g')"
sed "s|@DATA_DIR@|$escaped_data_dir|g" "$SRC/applications/system-preferences/org.highsierra.SystemPreferences.desktop.in" >"$DESKTOP_ENTRY"

if [ "$WALLPAPER_STAGED" -eq 1 ]; then
    rm -rf "$WALLPAPER_SRC"
    mkdir -p "$WALLPAPER_SRC"
    if command -v python3 >/dev/null 2>&1 \
        && python3 -c 'import numpy, PIL' >/dev/null 2>&1 \
        && python3 "$SRC/scripts/generate-wallpaper.py" "$WALLPAPER_SRC/sierra-ridge.jpg" 2560 1440 >/dev/null 2>&1; then
        say "Generated the default wallpaper: $WALLPAPER_SRC/sierra-ridge.jpg"
    else
        rm -f "$WALLPAPER_SRC/sierra-ridge.jpg"
        warn "could not generate the default wallpaper (needs python-pillow and python-numpy); installing an empty wallpapers folder."
    fi
fi

# --- backup then install ------------------------------------------------------------
# One backup directory per run, never shared: two runs in the same second must not mix (the
# second would overwrite the record of what the first backed up, i.e. your original files).
# The suffix is zero-padded so that the names still sort in the order the runs happened.
STAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP_DIR="$BACKUP_ROOT/$STAMP"
run_number=1
while [ -e "$BACKUP_DIR" ]; do
    BACKUP_DIR="$BACKUP_ROOT/$STAMP-$(printf '%02d' "$run_number")"
    run_number=$((run_number + 1))
done
MANIFEST="$BACKUP_DIR/manifest.tsv"
mkdir -p "$BACKUP_DIR"
: >"$MANIFEST"

index=0
for entry in "${ENTRIES[@]}"; do
    src="${entry%%|*}"
    dest="${entry##*|}"
    index=$((index + 1))

    backup="-"
    if [ -e "$dest" ] || [ -L "$dest" ]; then
        backup="$BACKUP_DIR/$index-$(basename "$dest")"
        cp -a "$dest" "$backup"
    fi
    printf '%s\t%s\n' "$dest" "$backup" >>"$MANIFEST"

    mkdir -p "$(dirname "$dest")"
    rm -rf "$dest"
    if [ "$LINK" -eq 1 ]; then
        ln -s "$src" "$dest"
    else
        cp -a "$src" "$dest"
    fi
done

ln -sfn "$BACKUP_DIR" "$BACKUP_ROOT/latest"

say "Installed. Backup and rollback data: $BACKUP_DIR"
say "To undo:   $SRC/uninstall.sh"
say "To try it: log out and start a Hyprland session, or inside Hyprland run:"
say "  hyprctl reload && qs -c highsierra"
