#!/bin/bash
# Resuelve el icono real de una aplicación a una ruta de archivo.
# Uso: appicon.sh <desktopEntry> <nombreApp> <pistaIcono> <id>
entry="$1"; app="$2"; hint="$3"

apps_dirs=(/usr/share/applications /usr/local/share/applications "$HOME/.local/share/applications"
           /var/lib/flatpak/exports/share/applications "$HOME/.local/share/flatpak/exports/share/applications"
           /var/lib/snapd/desktop/applications)
icon_dirs=("$HOME/.local/share/icons" /usr/share/icons /usr/local/share/icons
           /var/lib/flatpak/exports/share/icons "$HOME/.local/share/flatpak/exports/share/icons" /usr/share/pixmaps)

resolve_icon() {
    local n="$1" f
    [ -n "$n" ] || return 1
    if [ "${n#/}" != "$n" ]; then [ -f "$n" ] && { echo "$n"; return 0; }; return 1; fi
    f=$(find "${icon_dirs[@]}" -maxdepth 7 \( -name "$n.svg" -o -name "$n.svgz" -o -name "$n.png" -o -name "$n.xpm" \) 2>/dev/null | sort -V | tail -n1)
    [ -n "$f" ] && { echo "$f"; return 0; }
    return 1
}

desktop_icon() {
    local n="$1" d f
    [ -n "$n" ] || return 1
    for d in "${apps_dirs[@]}"; do
        [ -d "$d" ] || continue
        f="$d/$n.desktop"
        [ -f "$f" ] || f=$(find "$d" -maxdepth 1 -iname "*$n*.desktop" 2>/dev/null | head -n1)
        if [ -n "$f" ] && [ -f "$f" ]; then
            grep -m1 '^Icon=' "$f" | cut -d= -f2-
            return 0
        fi
    done
    return 1
}

low() { printf %s "$1" | tr 'A-Z' 'a-z'; }

for cand in "$hint" "$(desktop_icon "$entry")" "$(desktop_icon "$app")" "$(low "$entry")" "$(low "$app")"; do
    if r=$(resolve_icon "$cand") && [ -n "$r" ]; then echo "$r"; exit 0; fi
done
exit 0
