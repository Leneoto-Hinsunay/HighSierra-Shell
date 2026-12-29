#!/usr/bin/env bash
# SPIKE 4: can configuration be changed live under the Lua config, and does it
# survive a reload? This decides how the System Preferences app applies settings.
#
# Run inside a running Hyprland session:  ./04-runtime-config.sh
# It temporarily changes decoration.rounding and restores it afterwards.
set -u

if [ -z "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
    echo "Not inside a Hyprland session (HYPRLAND_INSTANCE_SIGNATURE is unset)." >&2
    exit 2
fi

get() { hyprctl repl 'return hl.get_config("decoration.rounding")' 2>&1 | tr -d '[:space:]'; }
pass=0
fail=0
check() { # name, expected, actual
    if [ "$2" = "$3" ]; then echo "PASS  $1 (got $3)"; pass=$((pass + 1)); else echo "FAIL  $1 (expected $2, got $3)"; fail=$((fail + 1)); fi
}

original="$(get)"
echo "original decoration.rounding: $original"

hyprctl eval 'hl.config({ decoration = { rounding = 13 } })' >/dev/null
check "hl.config via hyprctl eval applies immediately" 13 "$(get)"

hyprctl eval 'hl.config({ ["decoration.rounding"] = 14 })' >/dev/null
check "dotted-path form also works" 14 "$(get)"

hyprctl reload >/dev/null
sleep 0.5
check "a reload restores the value from the config files" "$original" "$(get)"

hyprctl eval 'hl.config({ decoration = { rounding = 13 } })' >/dev/null
hyprctl reload >/dev/null
sleep 0.5
echo "INFO  after set + reload the value is $(get): settings must be written to a file AND applied live"

hyprctl eval "hl.config({ decoration = { rounding = ${original:-5} } })" >/dev/null
echo "restored to $(get)"
echo "result: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
