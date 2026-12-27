#!/bin/sh
# Perfil de energía por D-Bus (power-profiles-daemon o tuned-ppd):  perfil.sh get | set <perfil>
for n in org.freedesktop.UPower.PowerProfiles net.hadess.PowerProfiles; do
    ruta="/$(echo $n | tr . /)"
    if [ "$1" = set ]; then
        busctl --system set-property $n $ruta $n ActiveProfile s "$2" 2>/dev/null && exit 0
    else
        p=$(timeout 3 busctl --system get-property $n $ruta $n ActiveProfile 2>/dev/null | cut -d'"' -f2)
        [ -n "$p" ] && { echo "$p"; exit 0; }
    fi
done
# último recurso: la herramienta de siempre
if [ "$1" = set ]; then powerprofilesctl set "$2"; else timeout 2 powerprofilesctl get 2>/dev/null; fi
