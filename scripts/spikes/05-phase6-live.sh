#!/usr/bin/env bash
# SPIKE 5 (Phase 6): do the Launchpad, Mission Control and the Application Switcher
# work against a real Hyprland and Quickshell? Checks what a script can check and
# prints the rest as a checklist (typing and key releases need a person).
#
# Run inside a Hyprland session with the shell running (qs -c highsierra):
#   ./05-phase6-live.sh
# It opens and closes the overlays; it changes no settings and writes no files.
set -u

if [ -z "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
    echo "Not inside a Hyprland session (HYPRLAND_INSTANCE_SIGNATURE is unset)." >&2
    exit 2
fi
for tool in hyprctl qs; do
    command -v "$tool" >/dev/null 2>&1 || { echo "$tool not found" >&2; exit 2; }
done

pass=0
fail=0
ok() { echo "PASS  $1"; pass=$((pass + 1)); }
bad() { echo "FAIL  $1"; fail=$((fail + 1)); }

layers() { hyprctl layers 2>&1; }
has_layer() { layers | grep -q "$1"; }
ipc() { qs -c highsierra ipc call "$@" >/dev/null 2>&1; }

# Wait up to ~2 seconds for a layer to appear (or vanish).
wait_layer() { # name, present|absent
    local tries=10
    while [ "$tries" -gt 0 ]; do
        if has_layer "$1"; then
            [ "$2" = present ] && return 0
        else
            [ "$2" = absent ] && return 0
        fi
        sleep 0.2
        tries=$((tries - 1))
    done
    return 1
}

expect_layer() { # label, name, present|absent
    if wait_layer "$2" "$3"; then ok "$1"; else bad "$1 (layer $2 is not $3)"; fi
}

if ! qs -c highsierra ipc show >/dev/null 2>&1; then
    echo "The shell is not running (qs -c highsierra ipc show failed). Start it with: qs -c highsierra" >&2
    exit 2
fi

echo "== Shortcuts Hyprland knows about"
shortcuts="$(hyprctl globalshortcuts 2>&1)"
for name in launchpad mission_control app_switcher_next app_switcher_previous; do
    if printf '%s' "$shortcuts" | grep -q "highsierra:$name"; then
        ok "highsierra:$name is registered"
    else
        bad "highsierra:$name is not registered (hyprctl globalshortcuts)"
    fi
done

echo "== The Application Switcher's idle surface"
expect_layer "hs-switcher is mapped while idle (one per screen)" "hs-switcher" present

echo "== Launchpad"
ipc launchpad open
expect_layer "opens through IPC" "hs-launchpad" present
ipc launchpad close
expect_layer "closes through IPC" "hs-launchpad" absent
hyprctl dispatch 'hl.dsp.global("highsierra:launchpad")' >/dev/null 2>&1
expect_layer "opens through the Hyprland global shortcut" "hs-launchpad" present
hyprctl dispatch 'hl.dsp.global("highsierra:launchpad")' >/dev/null 2>&1
expect_layer "the same shortcut closes it" "hs-launchpad" absent

echo "== Mission Control"
ipc missioncontrol open
expect_layer "opens through IPC" "hs-mission-control" present
ipc missioncontrol close
expect_layer "closes through IPC" "hs-mission-control" absent
hyprctl dispatch 'hl.dsp.global("highsierra:mission_control")' >/dev/null 2>&1
expect_layer "opens through the Hyprland global shortcut" "hs-mission-control" present
hyprctl dispatch 'hl.dsp.global("highsierra:mission_control")' >/dev/null 2>&1
expect_layer "the same shortcut closes it" "hs-mission-control" absent

echo "== Only one overlay at a time"
ipc launchpad open
wait_layer "hs-launchpad" present
ipc missioncontrol open
expect_layer "Mission Control replaces the Launchpad" "hs-launchpad" absent
ipc missioncontrol close

echo "== Application Switcher (needs two or more applications with windows)"
ipc switcher next
sleep 0.4
ipc switcher cancel
ok "next and cancel ran without an error (look at the screen: did a panel appear and vanish?)"

echo
echo "$pass passed, $fail failed"
cat <<'CHECKLIST'

Things only a person can check (see docs/PHASE6.md for the full list):
  1. Hold SUPER, press Tab: the panel appears after a moment, the previous app is selected.
     Press Tab again (still holding SUPER): the selection moves on. Let go of SUPER: that app comes forward.
  2. Tap SUPER+Tab quickly: you switch to the previous app and the panel never flashes.
     (If the switcher stays open after a quick tap, the key release was missed: tell me.)
  3. SUPER+SHIFT+Tab goes backwards. Escape cancels. Clicking outside the panel cancels.
  4. While the switcher is open nothing you type reaches the application behind it,
     and after it closes the keyboard works again at once.
  5. Mission Control: the pictures of the windows are real (not just icons); clicking one
     brings it forward; dragging one onto a Space in the strip moves it there.
CHECKLIST
[ "$fail" -eq 0 ]
