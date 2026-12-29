#!/usr/bin/env bash
# Puts your system back the way it was before HighSierra-Shell touched it: removes what was
# installed and restores the files that install.sh backed up.
#
# install.sh keeps one backup per run (so installing again to update is safe). By default this
# script goes all the way back: for every path, the state it had when the project first touched
# it (since the last full rollback). That is what you want after "install, update, uninstall".
#   --last       undo only the most recent install (go back one step, not all the way)
#   --backup DIR restore exactly one recorded install
set -euo pipefail

CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"
BACKUP_ROOT="$STATE_HOME/highsierra/backups"
BACKUP_DIR=""
MODE=original
DRY_RUN=0
ASSUME_YES=0

usage() {
    cat <<USAGE
Usage: ./uninstall.sh [options]

  (no option)     Go back to how things were before the first install: every path gets the
                  state it had when this project first touched it.
  --last          Undo only the most recent install.
  --backup DIR    Restore exactly one recorded install (a directory under $BACKUP_ROOT).
  --dry-run       Show what would happen; change nothing.
  --yes           Do not ask for confirmation.
  -h, --help      Show this help.

Kept after an uninstall: the backups ($BACKUP_ROOT), your settings in
~/.config/highsierra, the preview pictures of video wallpapers in ~/.cache/highsierra, and the logs
in ~/.local/state/highsierra. They are yours to delete.
USAGE
}

while [ $# -gt 0 ]; do
    case "$1" in
        --backup) BACKUP_DIR="${2:?--backup needs a directory}"; MODE=single; shift ;;
        --last) MODE=last ;;
        --dry-run) DRY_RUN=1 ;;
        --yes) ASSUME_YES=1 ;;
        -h | --help) usage; exit 0 ;;
        *) echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
    esac
    shift
done

die() { printf 'error: %s\n' "$*" >&2; exit 1; }
say() { printf '%s\n' "$*"; }

[ "$(id -u)" -ne 0 ] || die "do not run as root."

# Only ever touch the exact paths this project installs. They are the same ones install.sh lists:
# under the XDG directories (which may be outside $HOME), or the default places under $HOME.
is_allowed_target() {
    local base
    for base in "$CONFIG_HOME" "$HOME/.config"; do
        case "$1" in
            "$base/hypr/hyprland.lua" | "$base/hypr/modules" | "$base/quickshell/highsierra" \
                | "$base/xdg-desktop-portal/hyprland-portals.conf") return 0 ;;
            *) ;;
        esac
    done
    for base in "$DATA_HOME" "$HOME/.local/share"; do
        case "$1" in
            "$base/highsierra/wallpapers" \
                | "$base/highsierra/bin/hs-appmenu" | "$base/highsierra/bin/hs-preferences" \
                | "$base/highsierra/bin/hs-screenshot" | "$base/highsierra/bin/hs-shell" \
                | "$base/applications/org.highsierra.SystemPreferences.desktop" \
                | "$base/icons/hicolor/scalable/apps/highsierra-system-preferences.svg") return 0 ;;
            *) ;;
        esac
    done
    return 1
}

# Install records, oldest first, that have not been rolled back yet.
open_records() {
    local dir
    for dir in "$BACKUP_ROOT"/*/; do
        dir="${dir%/}"
        [ -L "$dir" ] && continue
        [ -f "$dir/manifest.tsv" ] || continue
        [ -e "$dir/rolled-back" ] && continue
        printf '%s\n' "$dir"
    done | sort
}

# DEST<TAB>BACKUP lines to apply, and the record directories they came from.
PLAN=()
USED_DIRS=()
case "$MODE" in
    single)
        [ -f "$BACKUP_DIR/manifest.tsv" ] || die "manifest not found: $BACKUP_DIR/manifest.tsv"
        USED_DIRS=("$BACKUP_DIR")
        while IFS=$'\t' read -r dest backup; do PLAN+=("$dest"$'\t'"$backup"); done <"$BACKUP_DIR/manifest.tsv"
        ;;
    last)
        [ -L "$BACKUP_ROOT/latest" ] || die "no installation record found in $BACKUP_ROOT"
        BACKUP_DIR="$(readlink -f "$BACKUP_ROOT/latest")"
        [ -f "$BACKUP_DIR/manifest.tsv" ] || die "manifest not found: $BACKUP_DIR/manifest.tsv"
        USED_DIRS=("$BACKUP_DIR")
        while IFS=$'\t' read -r dest backup; do PLAN+=("$dest"$'\t'"$backup"); done <"$BACKUP_DIR/manifest.tsv"
        ;;
    original)
        declare -A seen=()
        while IFS= read -r dir; do
            USED_DIRS+=("$dir")
            while IFS=$'\t' read -r dest backup; do
                [ -n "${seen[$dest]:-}" ] && continue   # an older record of this path wins
                seen[$dest]=1
                PLAN+=("$dest"$'\t'"$backup")
            done <"$dir/manifest.tsv"
        done < <(open_records)
        [ "${#USED_DIRS[@]}" -gt 0 ] || die "no installation record found in $BACKUP_ROOT"
        ;;
    *) die "internal error: unknown mode $MODE" ;;
esac

say "Restoring ($MODE): ${#USED_DIRS[@]} install record(s) in $BACKUP_ROOT"
for line in "${PLAN[@]}"; do
    dest="${line%%$'\t'*}"
    backup="${line#*$'\t'}"
    is_allowed_target "$dest" || die "refusing to touch unexpected path: $dest"
    if [ "$backup" = "-" ]; then
        say "  remove   $dest   (did not exist before)"
    else
        [ -e "$backup" ] || [ -L "$backup" ] || die "backup missing: $backup"
        say "  restore  $dest   from $backup"
    fi
done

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

for line in "${PLAN[@]}"; do
    dest="${line%%$'\t'*}"
    backup="${line#*$'\t'}"
    rm -rf "$dest"
    if [ "$backup" != "-" ]; then
        mkdir -p "$(dirname "$dest")"
        cp -a "$backup" "$dest"
    fi
done

# Remove the directories the installer had to create and that are now empty (rmdir never removes
# a directory that holds anything). Stops at the XDG base directories and $HOME.
for line in "${PLAN[@]}"; do
    dest="${line%%$'\t'*}"
    backup="${line#*$'\t'}"
    [ "$backup" = "-" ] || continue
    parent="$(dirname "$dest")"
    while [ "$parent" != "$CONFIG_HOME" ] && [ "$parent" != "$DATA_HOME" ] && [ "$parent" != "$HOME" ] && [ "$parent" != "/" ]; do
        rmdir "$parent" 2>/dev/null || break
        parent="$(dirname "$parent")"
    done
done

# These records are used up. Marking them keeps a later install, which starts a new history, from
# being rolled back to something older than what you had when you ran it.
for dir in "${USED_DIRS[@]}"; do
    : >"$dir/rolled-back"
done
rm -f "$BACKUP_ROOT/latest"
newest="$(open_records | tail -n 1)"
if [ -n "$newest" ]; then
    ln -sfn "$newest" "$BACKUP_ROOT/latest"
fi

say "Done. Backups are kept in $BACKUP_ROOT"
