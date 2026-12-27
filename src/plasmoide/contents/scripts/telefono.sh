#!/bin/sh
# Enviar al teléfono con KDE Connect:  telefono.sh lista | enviar <id> <nombre> <archivo>...
if ! command -v kdeconnect-cli >/dev/null 2>&1; then echo "@falta"; exit 0; fi
case "$1" in
lista) kdeconnect-cli -a --id-name-only 2>/dev/null ;;
enviar)
    id=$2; nombre=$3; shift 3; n=0
    # si el equipo se desconectó mientras tanto, no se da por enviado
    if kdeconnect-cli -a --id-only 2>/dev/null | grep -qxF -- "$id"; then
        for f in "$@"; do kdeconnect-cli -d "$id" --share "$f" >/dev/null 2>&1 && n=$((n + 1)); done
    fi
    if [ "$n" -eq "$#" ] && [ "$n" -gt 0 ]; then echo "@ok $n"
    else echo "@fallo $n $#"; notify-send -a IslaUI -i smartphone "No se pudo enviar a $nombre" "$n de $# archivo(s)"; fi ;;
esac
