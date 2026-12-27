#!/bin/bash
# Gestión de Wi-Fi para el centro de control.
# Uso: wifi.sh list | rescan | connect <ssid> [clave] | disconnect | forget <ssid>
cmd="$1"; shift
case "$cmd" in
list)
    # K|nombre            -> conexiones guardadas
    # N|activa|señal|seguridad|ssid
    nmcli -t -f NAME,TYPE connection show 2>/dev/null | while IFS= read -r l; do
        t="${l##*:}"; n="${l%:*}"
        [ "$t" = "802-11-wireless" ] && echo "K|${n//\\:/:}"
    done
    declare -A best act sec
    while IFS= read -r l; do
        # IN-USE:SIGNAL:SECURITY:SSID (el SSID puede contener ":")
        IFS=: read -r inuse signal security ssid <<< "$l"
        ssid="${ssid//\\:/:}"
        [ -n "$ssid" ] || continue
        [ "$inuse" = "*" ] && act["$ssid"]=1
        if [ -z "${best[$ssid]}" ] || [ "${signal:-0}" -gt "${best[$ssid]}" ] 2>/dev/null; then
            best["$ssid"]="${signal:-0}"; sec["$ssid"]="$security"
        fi
    done < <(nmcli -t -f IN-USE,SIGNAL,SECURITY,SSID dev wifi list 2>/dev/null)
    for s in "${!best[@]}"; do
        echo "N|${act[$s]:-0}|${best[$s]}|${sec[$s]}|$s"
    done
    ;;
rescan)
    nmcli dev wifi rescan 2>/dev/null
    ;;
connect)
    ssid="$1"; pw="$2"
    if [ -n "$pw" ]; then
        timeout 30 nmcli dev wifi connect "$ssid" password "$pw" 2>&1
    else
        timeout 30 nmcli dev wifi connect "$ssid" 2>&1
    fi
    ;;
disconnect)
    dev=$(nmcli -t -f DEVICE,TYPE dev 2>/dev/null | awk -F: '$2=="wifi"{print $1; exit}')
    [ -n "$dev" ] && nmcli dev disconnect "$dev" 2>&1
    ;;
forget)
    nmcli connection delete id "$1" 2>&1
    ;;
esac
