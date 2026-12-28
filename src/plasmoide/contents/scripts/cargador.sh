#!/bin/sh
# La isla pone su sonido al conectar el cargador: se callan los de Plasma al enchufar y desenchufar.
# Uso: cargador.sh poner|quitar
cfg="${XDG_CONFIG_HOME:-$HOME/.config}"
rc="$cfg/powerdevil.notifyrc"
antes="$cfg/dynamic-island/cargador.antes"
# el grupo se llama «Event/pluggedin», con la barra dentro del nombre
clave() { kwriteconfig6 --notify --file powerdevil.notifyrc --group "Event/$1" --key Action "${2-None}"; }
# el servicio de energía ya tiene leída su configuración: hay que reiniciarlo para que la vea
recargar() { systemctl --user try-restart plasma-powerdevil.service 2>/dev/null || true; }
case "$1" in
poner)
    mkdir -p "$cfg/dynamic-island"
    [ -e "$antes" ] || cp "$rc" "$antes" 2>/dev/null || : > "$antes"
    for e in pluggedin unplugged; do
        clave "$e"
        kwriteconfig6 --file powerdevil.notifyrc --group Event --group "$e" --key Action --delete   # lo que escribían versiones anteriores
    done
    recargar ;;
quitar)
    [ -e "$antes" ] || exit 0
    for e in pluggedin unplugged; do
        if v=$(awk -v g="[Event/$e]" '$0==g{d=1;next} /^\[/{d=0} d && /^Action=/{sub(/^Action=/,""); print; f=1} END{exit !f}' "$antes"); then
            clave "$e" "$v"
        else
            clave "$e" --delete
        fi
    done
    rm -f "$antes"
    recargar ;;
esac
