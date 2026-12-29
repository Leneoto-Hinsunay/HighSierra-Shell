#!/usr/bin/env bash
# Checks that need neither Hyprland nor Quickshell:
# Lua syntax, the window manager simulation, the System Preferences / notification checks, shell syntax (+ shellcheck when available),
# Python syntax, the global-menu daemon tests, the headless QML tests and the smoke
# tests of the menu bar. Suites whose tools are missing are skipped, and say so.
set -u
cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 1
# A glob that matches nothing (for example tests/*.lua when there is no tests/ folder) expands to
# nothing instead of staying as a literal name that every tool then fails to open.
shopt -s nullglob

fail=0
ok() { printf 'ok    %s\n' "$1"; }
bad() { printf 'FAIL  %s\n' "$1"; fail=1; }

# Runs one Python test suite (tests/test_*.py) and reports it; skips it when the file is not there.
py_suite() { # script, log file
    local script="$1" log="$2"
    if [ ! -f "$script" ]; then
        echo "skip  $script (not found)"
        return
    fi
    if python3 "$script" >"$log" 2>&1; then
        ok "$script ($(grep -m1 '^Ran' "$log"))"
    else
        bad "$script (see $log)"
        sed 's/^/        /' "$log" | tail -30
    fi
}

luac_bin="$(command -v luac5.4 || command -v luac || true)"
if [ -n "$luac_bin" ]; then
    for f in hypr/hyprland.lua hypr/modules/*.lua scripts/spikes/*.lua tests/*.lua; do
        if "$luac_bin" -p "$f"; then ok "$f"; else bad "$f"; fi
    done
else
    echo "skip  Lua syntax (luac not found)"
fi

lua_bin="$(command -v lua5.4 || command -v lua || true)"
if [ -n "$lua_bin" ]; then
    if [ ! -f tests/window_manager_sim.lua ]; then
        echo "skip  window manager simulation (tests/window_manager_sim.lua not found)"
    elif "$lua_bin" tests/window_manager_sim.lua hypr; then ok "tests/window_manager_sim.lua"; else bad "tests/window_manager_sim.lua"; fi
else
    echo "skip  window manager simulation (lua not found)"
fi

if [ -n "$lua_bin" ]; then
    if [ ! -f tests/binds_check.lua ]; then
        echo "skip  keybinding checks (tests/binds_check.lua not found)"
    elif "$lua_bin" tests/binds_check.lua hypr shell; then ok "tests/binds_check.lua"; else bad "tests/binds_check.lua"; fi
else
    echo "skip  keybinding checks (lua not found)"
fi

for f in install.sh uninstall.sh scripts/*.sh scripts/spikes/*.sh scripts/hs-preferences scripts/hs-screenshot scripts/hs-shell tests/*.sh; do
    if bash -n "$f"; then ok "$f"; else bad "$f"; fi
    if command -v shellcheck >/dev/null 2>&1; then
        if shellcheck "$f"; then ok "shellcheck $f"; else bad "shellcheck $f"; fi
    fi
done

for f in scripts/*.py scripts/spikes/*.py scripts/hs-appmenu tests/*.py tests/smoke/build.py tests/visual/*.py; do
    [ -f "$f" ] || continue # tests/smoke/build.py is named literally, so nullglob does not drop it
    if python3 -c "import ast,sys; ast.parse(open(sys.argv[1]).read())" "$f"; then ok "$f"; else bad "$f"; fi
done

# Global-menu daemon: unit tests always; integration tests need a private D-Bus session.
if [ ! -f tests/test_hs_appmenu.py ]; then
    echo "skip  daemon tests (tests/test_hs_appmenu.py not found)"
elif python3 -c "import gi" >/dev/null 2>&1; then
    if command -v dbus-run-session >/dev/null 2>&1; then
        if dbus-run-session -- python3 tests/test_hs_appmenu.py >/tmp/hs-appmenu-tests.log 2>&1; then
            ok "tests/test_hs_appmenu.py ($(grep -m1 '^Ran' /tmp/hs-appmenu-tests.log))"
        else
            bad "tests/test_hs_appmenu.py (see /tmp/hs-appmenu-tests.log)"
        fi
    elif python3 -m unittest tests.test_hs_appmenu.ConversionTests >/dev/null 2>&1; then
        echo "skip  daemon integration tests (dbus-run-session not found); unit tests ok"
    else
        bad "tests/test_hs_appmenu.py unit tests"
    fi
else
    echo "skip  daemon tests (python-gobject not found)"
fi

# Phase 7: System Preferences isolation, its launcher, and the input override file that the
# real prefs.js writes, loaded by the real hypr/modules/input.lua (needs qmltestrunner and lua).
py_suite tests/test_phase7.py /tmp/hs-phase7-tests.log

# HS_SKIP_RENDER=1 skips the two checks that render pictures (the gallery in test_phase8.py and test_hidpi.py,
# about 45 seconds of the 75): handy while editing, not for a release.
# Phase 8: the design system stays in shell/styles (no literal colours, sizes or durations in
# components), every animation asks reduce-motion, the traffic lights agree between the shell and
# Hyprland, and the gallery (tests/visual/gallery.py) still renders all its pictures.
py_suite tests/test_phase8.py /tmp/hs-phase8-tests.log

# Phase 9: install.sh and uninstall.sh, run for real in a throwaway HOME (install, update,
# uninstall must give the home directory back byte for byte).
py_suite tests/test_install.py /tmp/hs-install-tests.log

# Phase 9: every program, package, Python module and QML module the code uses is accounted for in
# dependencies/packages.txt, and each optional one has a fallback.
py_suite tests/test_dependencies.py /tmp/hs-deps-tests.log

# Phase 9: qmllint over every QML file (against the smoke tests' Quickshell stand-ins): no errors, no
# unresolved types, and no warning of a kind that is not already known to be harmless.
py_suite tests/test_qmllint.py /tmp/hs-qmllint-tests.log

# Phase 9: the layout is the same on a 1x, 1.5x and 2x screen (gallery rendered at each scale's own
# resolution, shrunk to 1x and compared with the 1x picture).
py_suite tests/test_hidpi.py /tmp/hs-hidpi-tests.log

# Phase 9: what can wake the shell when it is idle is the known list, and nothing ticks faster than
# once a second for ever.
py_suite tests/test_idle.py /tmp/hs-idle-tests.log

for suite in tests/run_qml_tests.sh tests/run_smoke_tests.sh; do
    if [ ! -f "$suite" ]; then
        echo "skip  $suite (not found)"
        continue
    fi
    result="$(bash "$suite" 2>&1)"
    code=$?
    if [ "$code" -ne 0 ]; then
        bad "$suite"
        printf '%s\n' "$result" | sed 's/^/        /'
    elif printf '%s' "$result" | grep -q '^skip'; then
        printf '%s\n' "$result"
    else
        ok "$suite ($(printf '%s' "$result" | grep -o 'Totals: [0-9]* passed' | head -1))"
    fi
done

exit "$fail"
