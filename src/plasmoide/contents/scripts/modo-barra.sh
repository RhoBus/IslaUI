#!/bin/sh
# on: quita el panel de Plasma que contiene la isla y la muestra como barra propia.
# off: vuelve a crear un panel arriba con la isla.
set -e
cfg="${XDG_CONFIG_HOME:-$HOME/.config}"
id=org.local.dynamicisland
plasma() { busctl --user call org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell evaluateScript s "$1" >/dev/null; }
case "$1" in
on)
    mkdir -p "$cfg/dynamic-island"
    [ -e "$cfg/dynamic-island/appletsrc.antes" ] || cp "$cfg/plasma-org.kde.plasma.desktop-appletsrc" "$cfg/dynamic-island/appletsrc.antes"
    plasma "var d=desktops()[0]; if (d.widgets('$id').length === 0) d.addWidget('$id');
            if (d.widgets('$id').length > 0) panels().forEach(function(p){ if (p.widgets('$id').length > 0) p.remove() })"
    echo "Barra activada. Copia de tu configuración anterior: $cfg/dynamic-island/appletsrc.antes"
    ;;
off)
    plasma "var p = new Panel; p.location = 'top'; p.addWidget('$id');
            desktops().forEach(function(d){ d.widgets('$id').forEach(function(w){ w.remove() }) })"
    echo "Panel recreado con la isla."
    ;;
*)
    echo "Uso: $0 on | off"; exit 1 ;;
esac
