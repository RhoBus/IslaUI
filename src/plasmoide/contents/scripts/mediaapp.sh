#!/bin/sh
# Qué aplicación está sonando: una línea «pid|nombre|archivo .desktop|nombre visible|servicio»
# (la que reproduce; si ninguna, la que está en pausa)
prop() { busctl --user get-property "org.mpris.MediaPlayer2.$1" /org/mpris/MediaPlayer2 org.mpris.MediaPlayer2 "$2" 2>/dev/null | cut -d'"' -f2; }
for want in Playing Paused; do
    for p in $(sh "$(dirname "$0")/reproductor.sh" --cual) $(playerctl -l 2>/dev/null); do
        [ "$(playerctl -p "$p" status 2>/dev/null)" = "$want" ] || continue
        pid=$(busctl --user status "org.mpris.MediaPlayer2.$p" 2>/dev/null | sed -n 's/^PID=//p' | head -n1)
        printf '%s|%s|%s|%s|%s\n' "$pid" "${p%%.instance*}" "$(prop "$p" DesktopEntry)" "$(prop "$p" Identity)" "$p"
        exit 0
    done
done
