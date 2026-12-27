#!/bin/sh
# Lectura ligera de volumen y brillo (para el OSD de la isla)
echo "vol=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null)"
echo "bri=$(cat /sys/class/backlight/*/brightness 2>/dev/null | head -n1)"
echo "bmax=$(cat /sys/class/backlight/*/max_brightness 2>/dev/null | head -n1)"
