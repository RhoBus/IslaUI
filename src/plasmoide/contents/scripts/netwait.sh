#!/bin/bash
# Espera SIN consumir CPU a que la red cambie (cable puesto o quitado, Wi-Fi…) y entonces avisa.
command -v nmcli >/dev/null 2>&1 || { sleep 60; exit 0; }
export LC_ALL=C.UTF-8 LANGUAGE=C
exec 3< <(exec nmcli monitor 2>/dev/null)
monitor=$!
trap 'kill "$monitor" 2>/dev/null' EXIT
while true; do
    read -r -t 60 -u 3 linea
    r=$?
    if [ $r -ne 0 ]; then
        [ $r -le 128 ] && sleep 10      # el monitor se cerró: no reintentar a lo loco
        exit 0
    fi
    case "$linea" in
        *": connected"*|*": disconnected"*|*": unavailable"*|*": device removed"*|*"primary connection"*)
            date +%s%N; exit 0 ;;
    esac
done
