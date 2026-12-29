#!/usr/bin/env bash
# Sets the LibreOffice icon style, for toolbar icons that come out black on a dark window.
#   ./scripts/fix-libreoffice.sh             first dark style that is installed (breeze_dark, then colibre_dark)
#   ./scripts/fix-libreoffice.sh --list      show the icon styles installed
#   ./scripts/fix-libreoffice.sh --light     light style (breeze or colibre), for a light theme
#   ./scripts/fix-libreoffice.sh --style X   any installed style name (colibre_dark_svg, sukapura_dark, ...)
# Close LibreOffice first: it rewrites its settings when it quits and would undo the change.
# The old settings file is saved next to it as registrymodifications.xcu.bak-<time>.
set -eu

# A style "foo" is the file images_foo.zip in LibreOffice's share/config directory.
installed_styles() {
    local dir
    for dir in /usr/lib/libreoffice /usr/lib64/libreoffice /usr/local/lib/libreoffice /opt/libreoffice* /usr/lib/libreoffice-*; do
        [ -d "$dir/share/config" ] || continue
        find "$dir/share/config" -maxdepth 1 -name 'images_*.zip' -printf '%f\n' 2>/dev/null
    done | sed 's/^images_//; s/\.zip$//' | sort -u
}

has_style() { installed_styles | grep -qx "$1"; }

want="dark"
style=""
while [ $# -gt 0 ]; do
    case "$1" in
        --light) want="light" ;;
        --list)
            echo "Installed LibreOffice icon styles:"
            installed_styles | sed 's/^/  /'
            exit 0
            ;;
        --style) style="${2:?--style needs a name}"; shift ;;
        -h | --help) sed -n '2,9p' "$0"; exit 0 ;;
        *) echo "unknown option: $1" >&2; exit 2 ;;
    esac
    shift
done

if [ -z "$style" ]; then
    if [ "$want" = "dark" ]; then candidates="breeze_dark colibre_dark colibre_dark_svg"; else candidates="breeze colibre colibre_svg"; fi
    if [ -z "$(installed_styles)" ]; then
        # LibreOffice's own files were not found: colibre ships with every LibreOffice.
        style="colibre_dark"; [ "$want" = "light" ] && style="colibre"
    else
        for c in $candidates; do
            if has_style "$c"; then style="$c"; break; fi
        done
        if [ -z "$style" ]; then
            echo "None of these styles is installed: $candidates" >&2
            echo "Installed styles: $(installed_styles | tr '\n' ' ')" >&2
            echo "Pick one with --style NAME." >&2
            exit 1
        fi
    fi
elif [ -n "$(installed_styles)" ] && ! has_style "$style"; then
    echo "Style '$style' is not installed. Installed styles: $(installed_styles | tr '\n' ' ')" >&2
    exit 1
fi

if pgrep -x soffice.bin >/dev/null 2>&1; then
    echo "LibreOffice is running. Close every LibreOffice window, then run this again." >&2
    exit 1
fi

xcu="${XDG_CONFIG_HOME:-$HOME/.config}/libreoffice/4/user/registrymodifications.xcu"
if [ ! -f "$xcu" ]; then
    echo "No LibreOffice profile yet ($xcu). Start LibreOffice once, close it, and run this again." >&2
    exit 1
fi

cp -a "$xcu" "$xcu.bak-$(date +%Y%m%d-%H%M%S)"

STYLE="$style" XCU="$xcu" python3 - <<'PY'
import os
import re

path, style = os.environ["XCU"], os.environ["STYLE"]
text = open(path, encoding="utf-8").read()

# Remove an existing SymbolStyle entry, then add ours before the closing tag.
text = re.sub(
    r'<item oor:path="/org\.openoffice\.Office\.Common/Misc"><prop oor:name="SymbolStyle"[^>]*>\s*<value>[^<]*</value>\s*</prop></item>\s*',
    "",
    text,
)
entry = (
    '<item oor:path="/org.openoffice.Office.Common/Misc">'
    '<prop oor:name="SymbolStyle" oor:op="fuse"><value>%s</value></prop></item>\n' % style
)
if "</oor:items>" not in text:
    raise SystemExit("unexpected file format: no </oor:items> in " + path)
text = text.replace("</oor:items>", entry + "</oor:items>", 1)
tmp = path + ".hs-new"
with open(tmp, "w", encoding="utf-8") as handle:
    handle.write(text)
    handle.flush()
    os.fsync(handle.fileno())
os.replace(tmp, path)
PY

echo "LibreOffice icon style set to: $style"
echo "Start LibreOffice again. If the icons are still black, pick the style by hand:"
echo "  Tools > Options > LibreOffice > Appearance > Icon style"
