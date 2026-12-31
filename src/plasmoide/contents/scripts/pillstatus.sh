#!/bin/sh
# respuestas en inglés (con nmcli en español llegaba "sí" / "conectado" y no se reconocía)
export LC_ALL=C.UTF-8 LANGUAGE=C
# Estado ligero para los iconos de la píldora (wifi, ethernet, bluetooth, volumen, batería)
# Se ejecuta cada pocos segundos: el texto se recorta con el propio intérprete, sin lanzar awk, grep ni cut.
devs=$(timeout 2 nmcli -t -f DEVICE,TYPE,STATE,CONNECTION dev 2>/dev/null)
defdev=""
ruta=$(ip -4 route show default 2>/dev/null)
case "$ruta" in
    *" dev "*) defdev=${ruta#* dev }; defdev=${defdev%% *} ;;
esac
whw=""; wst=""; ehw=""; econn=""; ename=""; edisp=""; deftype=""
while IFS=: read -r dev tipo estado conexion; do
    [ -n "$dev" ] || continue
    [ "$dev" = "$defdev" ] && deftype=$tipo
    case "$tipo" in
    wifi)
        [ -n "$whw" ] || { whw=1; wst=$estado; } ;;
    ethernet)
        [ "$estado" != unmanaged ] || continue
        ehw=1
        [ -n "$edisp" ] || edisp=$dev
        if [ "$estado" = connected ] && [ -z "$econn" ]; then econn=$dev; ename=$conexion; fi ;;
    esac
done <<FIN
$devs
FIN
case "$ename" in *\\*) ename=$(printf '%s\n' "$ename" | sed 's/\\:/:/g') ;; esac
edev=${econn:-$edisp}
if [ "$deftype" = "ethernet" ] || [ "$deftype" = "wifi" ]; then
    netprimary=$deftype
elif [ -n "$econn" ] && [ "$wst" != "connected" ]; then
    netprimary=ethernet
elif [ "$wst" = "connected" ]; then
    netprimary=wifi
elif [ "${whw:-0}" = "1" ]; then
    netprimary=wifi
elif [ "${ehw:-0}" = "1" ]; then
    netprimary=ethernet
else
    netprimary=wifi
fi
echo "whw=${whw:-0}"
echo "wifi=$(timeout 2 nmcli -t radio wifi 2>/dev/null)"
echo "wst=$wst"
echo "ehw=${ehw:-0}"
if [ -n "$econn" ]; then echo "est=connected"; else echo "est=disconnected"; fi
echo "eth=$edev"
printf '%s\n' "ename=$ename"
echo "netprimary=$netprimary"
# señal del Wi-Fi: la primera tarjeta de /proc/net/wireless (dos líneas de cabecera)
dbm=""
if [ -r /proc/net/wireless ]; then
    { read -r _; read -r _; read -r _ _ _ dbm _; } < /proc/net/wireless
    dbm=${dbm%.}
fi
echo "wdbm=$dbm"
if [ -z "$dbm" ] && [ "$whw" = 1 ]; then
    pct=""
    while IFS=: read -r uso senal; do
        [ "$uso" = "*" ] && { pct=$senal; break; }
    done <<FIN
$(timeout 2 nmcli -t -f IN-USE,SIGNAL dev wifi 2>/dev/null)
FIN
    echo "wpct=$pct"
elif [ -z "$dbm" ]; then
    echo "wpct="
fi
case "$(timeout 2 bluetoothctl show 2>/dev/null)" in *"Powered: yes"*) echo "bt=1" ;; *) echo "bt=0" ;; esac
n=0
while IFS= read -r linea; do [ -n "$linea" ] && n=$((n + 1)); done <<FIN
$(timeout 2 bluetoothctl devices Connected 2>/dev/null)
FIN
echo "btn=$n"
[ "$1" = n ] || echo "vol=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null)"
bat=""; bats=""; nombre=""
for d in /sys/class/power_supply/BAT*; do
    [ -r "$d/capacity" ] || continue
    read -r bat < "$d/capacity"
    [ -r "$d/status" ] && read -r bats < "$d/status"
    nombre=${d##*/}
    break
done
echo "bat=$bat"
echo "bats=$bats"
tt=""
if [ -n "$nombre" ]; then
    while read -r linea; do       # read quita los espacios del principio
        case "$linea" in "time to empty"*|"time to full"*) tt=$linea; break ;; esac
    done <<FIN
$(upower -i "/org/freedesktop/UPower/devices/battery_$nombre" 2>/dev/null)
FIN
fi
echo "tt=$tt"
perfil() { busctl --system get-property "$1" "/$2" "$1" ActiveProfile 2>/dev/null; }
p=$(perfil org.freedesktop.UPower.PowerProfiles org/freedesktop/UPower/PowerProfiles)
[ -n "$p" ] || p=$(perfil net.hadess.PowerProfiles net/hadess/PowerProfiles)
case "$p" in *'"'*) p=${p#*\"}; p=${p%%\"*} ;; *) p="" ;; esac
[ -n "$p" ] || p=$(timeout 4 powerprofilesctl get 2>/dev/null)
echo "prof=$p"
sink=""; sinkbt=0
while IFS= read -r linea; do
    case "$linea" in
    *node.description*) [ -n "$sink" ] || { sink=${linea#*\"}; sink=${sink%%\"*}; } ;;
    esac
    case "$linea" in *bluez*|*'device.api = "bluez5"'*) sinkbt=$((sinkbt + 1)) ;; esac
done <<FIN
$(wpctl inspect @DEFAULT_AUDIO_SINK@ 2>/dev/null)
FIN
printf '%s\n' "sink=$sink"
echo "sinkbt=$sinkbt"
# el nombre del equipo casi nunca cambia y preguntarlo despierta un servicio del sistema: se guarda
guardado="${XDG_RUNTIME_DIR:-/tmp}/islaui-equipo"
h=""
[ -r "$guardado" ] && IFS= read -r h < "$guardado"
if [ -z "$h" ]; then
    h=$(hostnamectl --pretty 2>/dev/null); [ -n "$h" ] || h=$(hostname 2>/dev/null)
    printf '%s\n' "$h" > "$guardado" 2>/dev/null
fi
printf '%s\n' "host=$h"
