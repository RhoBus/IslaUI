#!/bin/sh
# respuestas en inglés (con nmcli en español llegaba "sí" / "conectado" y no se reconocía)
export LC_ALL=C.UTF-8 LANGUAGE=C
# Estado ligero para los iconos de la píldora (wifi, bluetooth, volumen, batería)
echo "wifi=$(timeout 2 nmcli -t radio wifi 2>/dev/null)"
echo "wst=$(timeout 2 nmcli -t -f TYPE,STATE dev 2>/dev/null | grep '^wifi:' | head -n1 | cut -d: -f2)"
dbm=$(awk 'NR>2{gsub(/\./,"",$4);print $4;exit}' /proc/net/wireless 2>/dev/null)
echo "wdbm=$dbm"
if [ -z "$dbm" ]; then
    echo "wpct=$(timeout 2 nmcli -t -f IN-USE,SIGNAL dev wifi 2>/dev/null | grep '^\*' | head -n1 | cut -d: -f2)"
fi
echo "bt=$(timeout 2 bluetoothctl show 2>/dev/null | grep -c 'Powered: yes')"
echo "btn=$(timeout 2 bluetoothctl devices Connected 2>/dev/null | wc -l)"
[ "$1" = n ] || echo "vol=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null)"
echo "bat=$(cat /sys/class/power_supply/BAT*/capacity 2>/dev/null | head -n1)"
echo "bats=$(cat /sys/class/power_supply/BAT*/status 2>/dev/null | head -n1)"
echo "tt=$(upower -i "$(upower -e 2>/dev/null | grep -i bat | head -n1)" 2>/dev/null | grep -E 'time to (empty|full)' | head -n1 | sed 's/^ *//')"
p=$(busctl --system get-property org.freedesktop.UPower.PowerProfiles /org/freedesktop/UPower/PowerProfiles org.freedesktop.UPower.PowerProfiles ActiveProfile 2>/dev/null | cut -d'"' -f2)
[ -n "$p" ] || p=$(busctl --system get-property net.hadess.PowerProfiles /net/hadess/PowerProfiles net.hadess.PowerProfiles ActiveProfile 2>/dev/null | cut -d'"' -f2)
[ -n "$p" ] || p=$(timeout 4 powerprofilesctl get 2>/dev/null)
echo "prof=$p"
si=$(wpctl inspect @DEFAULT_AUDIO_SINK@ 2>/dev/null)
echo "sink=$(echo "$si" | grep -m1 'node.description' | cut -d'"' -f2)"
echo "sinkbt=$(echo "$si" | grep -c -E 'bluez|device.api = "bluez5"')"
h=$(hostnamectl --pretty 2>/dev/null); [ -n "$h" ] || h=$(hostname 2>/dev/null)
echo "host=$h"
