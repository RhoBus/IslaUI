#!/bin/sh
# playerctl, pero hablando con el reproductor que de verdad está sonando y no con el primero de la lista.
# Si nada suena, se queda con el último que sonó (para poder reanudarlo).
# Uso: reproductor.sh <orden de playerctl>      reproductor.sh --cual  (solo dice quién es)
memo="${XDG_RUNTIME_DIR:-/tmp}/islaui-reproductor"
antes=$(cat "$memo" 2>/dev/null)
lista=$(playerctl -a status --format '{{playerInstance}} {{status}}' 2>/dev/null)
p=$(printf '%s\n' "$lista" | awk -v antes="$antes" '
    NF < 2 { next }
    primero == "" { primero = $1 }
    $1 == antes { esta = 1; if ($2 == "Playing") suya = 1 }
    $2 == "Playing" && suena == "" { suena = $1 }
    $2 == "Paused" && pausa == "" { pausa = $1 }
    END { print suya ? antes : suena != "" ? suena : esta ? antes : pausa != "" ? pausa : primero }')
[ -n "$p" ] || exit 1
[ "$p" = "$antes" ] || printf '%s' "$p" > "$memo" 2>/dev/null
[ "$1" = "--cual" ] && { printf '%s\n' "$p"; exit 0; }
exec playerctl -p "$p" "$@"
