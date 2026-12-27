#!/bin/bash
# Gestión de Bluetooth para el centro de control.
# Uso: bt.sh list | scan | connect <MAC> | disconnect <MAC> | pair <MAC>
cmd="$1"; shift
case "$cmd" in
list)
    conn=$(timeout 3 bluetoothctl devices Connected 2>/dev/null)
    pair=$(timeout 3 bluetoothctl devices Paired 2>/dev/null)
    timeout 3 bluetoothctl devices 2>/dev/null | while read -r _ mac name; do
        [ -n "$mac" ] || continue
        c=0; p=0
        grep -q "$mac" <<< "$conn" && c=1
        grep -q "$mac" <<< "$pair" && p=1
        echo "D|$mac|$c|$p|$name"
    done
    ;;
scan)
    timeout 12 bluetoothctl --timeout 8 scan on >/dev/null 2>&1
    ;;
connect)
    timeout 15 bluetoothctl connect "$1" 2>&1
    ;;
disconnect)
    timeout 10 bluetoothctl disconnect "$1" 2>&1
    ;;
pair)
    timeout 25 bluetoothctl pair "$1" 2>&1 && bluetoothctl trust "$1" >/dev/null 2>&1 && timeout 15 bluetoothctl connect "$1" 2>&1
    ;;
esac
