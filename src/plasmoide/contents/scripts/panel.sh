#!/bin/sh
# Mantiene visible un panel con ocultación automática mientras el centro de control está abierto.
# Uso: panel.sh open | close
cache="${XDG_CACHE_HOME:-$HOME/.cache}/dynamic-island"
mkdir -p "$cache"
state="$cache/panel-hiding"
rc="${XDG_CONFIG_HOME:-$HOME/.config}/plasma-org.kde.plasma.desktop-appletsrc"

set_hiding() {
    busctl --user call org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell evaluateScript s "panelById($1).hiding = \"$2\";" >/dev/null 2>&1
}

case "$1" in
open)
    id=$(awk '
        /^\[Containments\]\[[0-9]+\]\[Applets\]\[[0-9]+\]$/ { sec=$0 }
        /^plugin=org\.local\.dynamicisland$/ { print sec; exit }
    ' "$rc" 2>/dev/null | sed -E 's/^\[Containments\]\[([0-9]+)\].*/\1/')
    [ -n "$id" ] || exit 0
    v=$(kreadconfig6 --file plasmashellrc --group PlasmaViews --group "Panel $id" --key panelVisibility 2>/dev/null)
    case "$v" in
        1) name=autohide ;;
        2) name=windowscover ;;
        3) name=windowsbelow ;;
        *) exit 0 ;;
    esac
    echo "$id $name" > "$state"
    set_hiding "$id" none
    ;;
close)
    [ -s "$state" ] || exit 0
    read id name < "$state"
    set_hiding "$id" "$name"
    rm -f "$state"
    ;;
esac
