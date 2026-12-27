#!/bin/sh
# Estado del dock propio.  dock.sh get  |  dock.sh set <lista>  |  dock.sh off  |  dock.sh on
cfg="${XDG_CONFIG_HOME:-$HOME/.config}"
data="${XDG_DATA_HOME:-$HOME/.local/share}"
d="$cfg/dynamic-island"
mkdir -p "$d"
case "$1" in
set) printf '%s\n' "$2" > "$d/dock-launchers" ;;
off) : > "$d/dock-off" ;;
on)  rm -f "$d/dock-off" ;;
get)
    if [ ! -e "$d/dock-launchers" ]; then
        # primera vez: las apps fijadas en el dock de Plasma que ya se usaba
        l=$(grep -h '^launchers=' "$cfg/plasma-org.kde.plasma.desktop-appletsrc" 2>/dev/null | head -n1 | cut -d= -f2-)
        [ -n "$l" ] || l="preferred://filemanager,preferred://browser,applications:org.kde.konsole.desktop,applications:org.kde.discover.desktop,applications:systemsettings.desktop"
        printf '%s\n' "$l" > "$d/dock-launchers"
    fi
    [ -e "$d/dock-off" ] && echo off || echo on
    [ -n "$(ls -A "$data/Trash/files" 2>/dev/null | head -n1)" ] && echo 1 || echo 0
    head -n1 "$d/dock-launchers"
    ;;
esac
