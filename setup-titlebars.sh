#!/usr/bin/env bash
# Optional: set up window title bars with macOS-style traffic lights.
#
# Uses the hyprbars plugin from hyprland-plugins, installed through hyprpm. That
# means downloading the plugin source from GitHub and compiling it against your
# Hyprland version, so it needs network access, build tools and a few minutes.
# After every Hyprland upgrade the plugin must be rebuilt: run this script with --update.
#
# Nothing here uses sudo. Use --dry-run to see the commands without running them.
set -euo pipefail

CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
FLAG="$CONFIG_HOME/highsierra/titlebars"
REPO="https://github.com/hyprwm/hyprland-plugins"

MODE=install
DRY_RUN=0
ASSUME_YES=0

usage() {
    cat <<USAGE
Usage: ./scripts/setup-titlebars.sh [options]

  (no option)  Install and enable the hyprbars plugin, then turn title bars on.
  --update     Rebuild the plugins (run this after upgrading Hyprland).
  --remove     Disable the plugin and turn title bars off.
  --dry-run    Print the commands; change nothing.
  --yes        Do not ask for confirmation.
  -h, --help   Show this help.
USAGE
}

while [ $# -gt 0 ]; do
    case "$1" in
        --update) MODE=update ;;
        --remove) MODE=remove ;;
        --dry-run) DRY_RUN=1 ;;
        --yes) ASSUME_YES=1 ;;
        -h | --help) usage; exit 0 ;;
        *) echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
    esac
    shift
done

die() { printf 'error: %s\n' "$*" >&2; exit 1; }
say() { printf '%s\n' "$*"; }

run() {
    if [ "$DRY_RUN" -eq 1 ]; then
        printf '  would run: %s\n' "$*"
    else
        printf '  running:   %s\n' "$*"
        "$@"
    fi
}

[ "$(id -u)" -ne 0 ] || die "do not run as root."
command -v hyprpm >/dev/null 2>&1 || die "hyprpm not found. It is part of the hyprland package (there is no package called hyprpm): sudo pacman -S hyprland"

if [ "$MODE" != "remove" ]; then
    missing=()
    for tool in git cmake meson cpio gcc; do
        command -v "$tool" >/dev/null 2>&1 || missing+=("$tool")
    done
    if [ "${#missing[@]}" -gt 0 ]; then
        say "Missing build tools: ${missing[*]}"
        say "Install them yourself, then run this script again:"
        say "  sudo pacman -S ${missing[*]}"
        exit 1
    fi
fi

case "$MODE" in
    install)
        say "This will download $REPO, build the hyprbars plugin for your Hyprland,"
        say "enable it, and create $FLAG so it loads at every login."
        ;;
    update) say "This will rebuild the installed Hyprland plugins for your current Hyprland." ;;
    remove) say "This will disable hyprbars and remove $FLAG." ;;
esac

if [ "$DRY_RUN" -eq 0 ] && [ "$ASSUME_YES" -eq 0 ]; then
    printf 'Continue? [y/N] '
    read -r answer
    case "$answer" in
        y | Y | yes | YES) ;;
        *) say "Aborted."; exit 1 ;;
    esac
fi

in_session=0
[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && in_session=1

case "$MODE" in
    install)
        run hyprpm update
        added_list=""
        if [ "$DRY_RUN" -eq 0 ]; then
            added_list="$(hyprpm list 2>/dev/null || true)"
        fi
        if [ "$DRY_RUN" -eq 1 ] || ! grep -q "hyprland-plugins" <<<"$added_list"; then
            run hyprpm add "$REPO"
        else
            say "  hyprland-plugins is already added; skipping 'hyprpm add'."
        fi
        run hyprpm enable hyprbars
        run mkdir -p "$(dirname "$FLAG")"
        run touch "$FLAG"
        ;;
    update)
        run hyprpm update
        ;;
    remove)
        run hyprpm disable hyprbars || say "  (hyprbars was not enabled; continuing)"
        run rm -f "$FLAG"
        ;;
esac

if [ "$in_session" -eq 1 ]; then
    if [ "$MODE" = "remove" ]; then
        # Unload the plugin that was just disabled; a reload alone leaves it loaded until the next login.
        run hyprpm reload -n || say "  (could not unload hyprbars now; it is gone at your next login)"
        run hyprctl reload
    else
        run hyprpm reload -n
        run hyprctl reload
    fi
else
    say "Not inside a Hyprland session: the change takes effect at your next login."
fi
say "Done."
