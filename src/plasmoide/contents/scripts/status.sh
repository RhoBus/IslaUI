#!/bin/sh
# respuestas en inglés (con nmcli en español llegaba "sí" / "conectado" y no se reconocía)
export LC_ALL=C.UTF-8 LANGUAGE=C
echo "wifi=$(timeout 2 nmcli -t radio wifi 2>/dev/null)"
echo "ssid=$(timeout 3 nmcli -t -f ACTIVE,SSID dev wifi 2>/dev/null | grep '^yes' | head -n1 | cut -d: -f2-)"
echo "bt=$(timeout 2 bluetoothctl show 2>/dev/null | grep -c 'Powered: yes')"
echo "btn=$(timeout 2 bluetoothctl devices Connected 2>/dev/null | grep -c '^Device')"
echo "btnames=$(timeout 2 bluetoothctl devices Connected 2>/dev/null | sed -n 's/^Device [^ ]* //p' | paste -sd, - | sed 's/,/, /g')"
echo "vol=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null)"
echo "bri=$(brightnessctl -m 2>/dev/null | head -n1 | cut -d, -f4 | tr -d '%')"
echo "bat=$(cat /sys/class/power_supply/BAT*/capacity 2>/dev/null | head -n1)"
echo "bats=$(cat /sys/class/power_supply/BAT*/status 2>/dev/null | head -n1)"
echo "caff=$(pgrep -f 'who=DynamicIsland' >/dev/null 2>&1 && echo 1 || echo 0)"
echo "prof=$(sh "$(dirname "$0")/perfil.sh" get)"
for d in /sys/class/leds/*kbd_backlight*; do
  [ -r "$d/brightness" ] && { echo "kbd=$(cat "$d/brightness")/$(cat "$d/max_brightness")"; break; }
done
