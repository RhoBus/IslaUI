#!/bin/bash
# Espera SIN consumir CPU hasta que cambie el volumen o el brillo (máx. 25 s) y entonces imprime el estado.
# Uso: wait.sh <volumen_normalizado_anterior> <brillo_anterior> <n>
# Escucha: pactl (si existe) y el bus de sesión (señales de brillo y llamadas al servicio OSD de Plasma,
# que es lo que dispara el OSD nativo al pulsar las teclas de volumen/brillo).
v_arg="$1"
b_arg="$2"

norm() { printf %s "$1" | tr -cd 'A-Za-z0-9.'; }
read_state() {
    vol=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null)
    bri=$(cat /sys/class/backlight/*/brightness 2>/dev/null | head -n1)
    bmax=$(cat /sys/class/backlight/*/max_brightness 2>/dev/null | head -n1)
}
print_state() {
    echo "vol=$vol"
    echo "bri=$bri"
    echo "bmax=$bmax"
    echo "evt=$evt"
}
evt=""

# Modo rápido (justo después de un cambio, p. ej. con la tecla pulsada): sin montar escuchas, solo mirar
# cada pocos milisegundos; así el indicador sigue la tecla en vez de avanzar a saltos
if [ "$4" = r ]; then
    for _ in {1..20}; do
        read_state
        { [ "$(norm "$vol")" != "$v_arg" ] || [ "$bri" != "$b_arg" ]; } && break
        sleep 0.025
    done
    print_state
    exit 0
fi

if [ "$(ps -o pgid= -p $$ 2>/dev/null | tr -d ' ')" != "$$" ]; then
    exec setsid -w bash "$0" "$@"
fi
d=$(mktemp -d) || exit 1
trap 'rm -rf "$d"; kill 0 2>/dev/null' EXIT

if command -v pactl >/dev/null 2>&1; then
    grep --line-buffered -m1 -q "on sink #" < <(stdbuf -oL pactl subscribe 2>/dev/null) &
fi
if command -v dbus-monitor >/dev/null 2>&1; then
    grep --line-buffered -m1 -i -E "member=(volumechanged|mediaplayervolumechanged|brightnesschanged|keyboardbrightnesschanged|showtext)" \
        < <(stdbuf -oL dbus-monitor --session \
            "type='method_call',interface='org.kde.osdService'" \
            "type='signal',member='brightnessChanged'" \
            "type='signal',member='BrightnessChanged'" 2>/dev/null) > "$d/dbus" &
fi
sleep 25 &

# Dar un instante a que los escuchas se conecten y comprobar si algo cambió mientras tanto
sleep 0.04
read_state
if [ "$(norm "$vol")" != "$v_arg" ] || [ "$bri" != "$b_arg" ]; then
    print_state
    exit 0
fi

t0=$(date +%s%N)
wait -n
if [ -s "$d/dbus" ]; then
    case "$(tr 'A-Z' 'a-z' < "$d/dbus")" in
        *keyboardbrightnesschanged*) evt=osd ;;
        *volumechanged*)             evt=volume ;;
        *brightnesschanged*)         evt=brightness ;;
        *showtext*)                  evt=osd ;;
    esac
fi
read_state
# Si algo falla y los escuchas terminan al instante, evitar un bucle frenético
if [ -z "$evt" ] && [ "$(norm "$vol")" = "$v_arg" ] && [ "$bri" = "$b_arg" ]; then
    t1=$(date +%s%N)
    [ $(( (t1 - t0) / 1000000 )) -lt 300 ] && sleep 2
fi
print_state
