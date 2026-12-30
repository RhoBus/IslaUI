#!/bin/sh
# Espera a que cambie el estado del cargador y lo imprime: 1 = enchufado, 0 = desenchufado, vacío = no se sabe.
# Uso: acwait.sh <estado-anterior> [carpeta]
prev="$1"
# en bash se espera sin lanzar «sleep» (se llamaba cuatro veces por segundo)
if [ -n "$BASH_VERSION" ]; then
    eval 'exec 9<> <(:)'
    pausa() { read -r -t 0.25 -u 9; }
else
    pausa() { sleep 0.25; }
fi
base="${2:-/sys/class/power_supply}"
i=0
while [ $i -lt 240 ]; do
    v=""
    for d in "$base"/*; do
        [ -r "$d/type" ] && [ -r "$d/online" ] || continue
        read -r t < "$d/type"
        [ "$t" = "Mains" ] || continue
        read -r o < "$d/online"
        if [ "$o" = 1 ]; then v=1; else v=${v:-0}; fi
    done
    if [ -n "$v" ] && [ "$v" != "$prev" ]; then break; fi
    pausa
    i=$((i + 1))
done
echo "$v"
