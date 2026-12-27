#!/bin/sh
# Panel sin fondo (estilo barra de menús): crea una COPIA del estilo de Plasma actual con el fondo del panel transparente.
# Uso: panel-transparent.sh on | off       No modifica el estilo original y no necesita sudo.
set -e
data="${XDG_DATA_HOME:-$HOME/.local/share}"
cfg="${XDG_CONFIG_HOME:-$HOME/.config}/dynamic-island"
name=isla-clear
dest="$data/plasma/desktoptheme/$name"
cur=$(kreadconfig6 --file plasmarc --group Theme --key name)
[ -n "$cur" ] || cur=default

case "$1" in
on)
    [ "$cur" = "$name" ] && cur=$(cat "$cfg/tema-anterior" 2>/dev/null || echo default)
    src="$data/plasma/desktoptheme/$cur"
    [ -d "$src" ] || src="/usr/share/plasma/desktoptheme/$cur"
    [ -d "$src" ] || { echo "No encuentro el estilo de Plasma '$cur'"; exit 1; }
    mkdir -p "$cfg" "$data/plasma/desktoptheme"
    echo "$cur" > "$cfg/tema-anterior"
    rm -rf "${dest:?}"
    cp -rL "$src" "$dest"
    chmod -R u+w "$dest"
    rm -f "$dest/metadata.desktop"
    printf '{ "KPlugin": { "Id": "%s", "Name": "Isla (panel transparente)" }, "X-Plasma-API-Minimum-Version": "6.0" }\n' "$name" > "$dest/metadata.json"
    for d in "" translucent/ solid/ opaque/; do
        mkdir -p "$dest/${d}widgets"
        rm -f "$dest/${d}widgets/panel-background.svg" "$dest/${d}widgets/panel-background.svgz"
        cat > "$dest/${d}widgets/panel-background.svg" <<'SVG'
<?xml version="1.0" encoding="UTF-8"?>
<svg xmlns="http://www.w3.org/2000/svg" width="40" height="40">
 <g fill="#000000" fill-opacity="0">
  <rect id="topleft" x="0" y="0" width="6" height="6"/>
  <rect id="top" x="6" y="0" width="20" height="6"/>
  <rect id="topright" x="26" y="0" width="6" height="6"/>
  <rect id="left" x="0" y="6" width="6" height="20"/>
  <rect id="center" x="6" y="6" width="20" height="20"/>
  <rect id="right" x="26" y="6" width="6" height="20"/>
  <rect id="bottomleft" x="0" y="26" width="6" height="6"/>
  <rect id="bottom" x="6" y="26" width="20" height="6"/>
  <rect id="bottomright" x="26" y="26" width="6" height="6"/>
 </g>
</svg>
SVG
    done
    plasma-apply-desktoptheme "$name"
    echo "Listo. Reinicia el panel:  systemctl --user restart plasma-plasmashell"
    ;;
off)
    prev=$(cat "$cfg/tema-anterior" 2>/dev/null || echo default)
    plasma-apply-desktoptheme "$prev"
    rm -rf "${dest:?}"
    echo "Restaurado el estilo '$prev'. Reinicia el panel:  systemctl --user restart plasma-plasmashell"
    ;;
*)
    echo "Uso: $0 on | off"; exit 1 ;;
esac
