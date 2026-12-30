#!/bin/bash
# Se queda esperando (sin gastar CPU) hasta que el reproductor cambie de estado o de canción
# y entonces termina, para que la isla lo lea al instante en vez de esperar al sondeo.
if [ "$(ps -o pgid= -p $$ 2>/dev/null | tr -d ' ')" != "$$" ]; then
    exec setsid -w bash "$0" "$@"
fi
trap 'trap "" TERM; kill 0 2>/dev/null' EXIT
t0=$(date +%s)
{
    # lo primero que llega es cómo está cada reproductor ahora; lo nuevo después de eso es un cambio
    visto=$'\n'
    while IFS= read -r -t 1 line; do visto+="$line"$'\n'; done
    while IFS= read -r -t 30 line; do
        [[ "$visto" != *$'\n'"$line"$'\n'* ]] && break
    done
} < <(exec timeout 30 playerctl -a --follow metadata --format '{{playerInstance}}@@{{status}}@@{{title}}@@{{mpris:artUrl}}' 2>/dev/null)
# si playerctl falla al instante, no entrar en un bucle frenético
[ $(($(date +%s) - t0)) -lt 1 ] && sleep 2
echo ok
