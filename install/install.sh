#!/bin/sh
set -eu

usage() { printf 'Usage: sh install/install.sh [REAPER_RESOURCE_PATH]\n'; }

case "${1-}" in
    -h|--help) usage; exit 0 ;;
esac
if [ "$#" -gt 1 ]; then
    usage >&2
    exit 2
fi

installer_dir=$(CDPATH='' cd "$(dirname "$0")" && pwd)
repository=$(dirname "$installer_dir")
if [ "$#" -eq 1 ]; then
    resource=$1
else
    case "$(uname -s)" in
        Darwin) resource="$HOME/Library/Application Support/REAPER" ;;
        Linux) resource="${XDG_CONFIG_HOME:-$HOME/.config}/REAPER" ;;
        *) printf 'Pass the REAPER resource directory as an argument.\n' >&2; exit 2 ;;
    esac
fi
if [ ! -d "$resource" ]; then
    printf 'REAPER resource directory not found: %s\nOpen REAPER once or pass its resource directory explicitly.\n' "$resource" >&2
    exit 1
fi
case "$resource" in
    /*) ;;
    *) resource="$PWD/$resource" ;;
esac
resource=$(CDPATH='' cd "$resource" && pwd)
effects="$resource/Effects/Pitch Guide"
scripts="$resource/Scripts/Pitch Guide"
startup="$resource/Scripts/__startup.lua"
mkdir -p "$effects" "$scripts"
cp "$repository/Effects/Pitch Guide/Pitch Guide.jsfx" "$effects/"
cp "$repository/Scripts/Pitch Guide/"*.lua "$scripts/"

original="$startup"
[ -f "$startup" ] || original=/dev/null
updated=$(mktemp "$resource/Scripts/.pitch-guide-startup.XXXXXXXX")
trap 'rm -f "$updated"' 0
trap 'exit 1' HUP INT TERM
if [ -f "$startup" ]; then
    cp -p "$startup" "$updated"
fi

# Merge only the marked block. Keep an optional UTF-8 BOM and shebang at the top.
LC_ALL=C awk -v bom="$(printf '\357\273\277')" '
    function emit_hook(    i) {
        for (i = 1; i <= hook_count; i++) print hook[i]
    }
    NR == FNR { hook[++hook_count] = $0; next }
    FNR == 1 && substr($0, 1, 3) == bom {
        has_bom = 1
        $0 = substr($0, 4)
    }
    {
        lines[++count] = $0
        sub(/\r$/, "")
        if (!first && $0 == "-- Pitch Guide startup begin") first = count
        if (first && !last && $0 == "-- Pitch Guide startup end") last = count
    }
    END {
        if (has_bom) printf "%s", bom
        i = 1
        if (!last) {
            if (substr(lines[1], 1, 2) == "#!") print lines[i++]
            emit_hook()
            if (count >= i) print ""
        }
        for (; i <= count; i++) {
            if (last && i == first) {
                emit_hook()
                i = last
            } else print lines[i]
        }
    }
' "$installer_dir/startup.lua" "$original" > "$updated"

if [ "$(cat "$original")" != "$(cat "$updated")" ]; then
    if [ -L "$startup" ]; then
        cat "$updated" > "$startup"
    else
        mv -f "$updated" "$startup"
    fi
fi
printf 'Pitch Guide installed in %s. Restart REAPER.\n' "$resource"
