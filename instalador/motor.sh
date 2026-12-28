#!/bin/bash
# Motor del instalador. Uso: motor.sh instalar <partes…> | motor.sh desinstalar
# Partes: isla apps desenfoque tema bloqueo marca chrome barra panel
export CMAKE_BUILD_PARALLEL_LEVEL="$(nproc 2>/dev/null || echo 2)"   # compilar con todos los núcleos
dir=$(cd "$(dirname "$0")/.." && pwd)
data="${XDG_DATA_HOME:-$HOME/.local/share}"
cfg="${XDG_CONFIG_HOME:-$HOME/.config}"
id=org.local.dynamicisland
plasmoide="$data/plasma/plasmoids/$id"
log="$HOME/islaui-instalador.log"
exec > >(tee -a "$log") 2>&1

# sudo pide la contraseña dentro del instalador: viaja por una tubería privada, no se guarda
tmp=$(mktemp -d); trap 'rm -rf "${tmp:?}"' EXIT
mkfifo -m 600 "$tmp/clave"
cat > "$tmp/pedir" <<EOF
#!/bin/sh
echo "@@CLAVE $tmp/clave" >&2
IFS= read -r r < "$tmp/clave" || exit 1
case "\$r" in s*) printf '%s\\n' "\${r#s}" ;; *) exit 1 ;; esac
EOF
printf '#!/bin/sh\nexec /usr/bin/sudo -A "$@"\n' > "$tmp/sudo"
# actualización sin ventana del instalador: la contraseña la pide el diálogo del sistema
if [ -n "$ISLAUI_SILENCIOSO" ]; then
    printf '#!/bin/sh\nexec kdialog --title IslaUI --password "Para actualizar IslaUI hace falta tu contraseña"\n' > "$tmp/pedir"
fi
chmod +x "$tmp/pedir" "$tmp/sudo"
export SUDO_ASKPASS="$tmp/pedir" PATH="$tmp:$PATH"

n=0; total=1
paso() { n=$((n + 1)); echo "@@PASO $n $total $1"; }
fallo() { echo "@@ERROR $1"; exit 1; }
# al actualizar, un extra que falla no detiene lo demás: se avisa y se queda el anterior
flojo() { [ -n "$ISLAUI_SILENCIOSO" ] || fallo "$1"; ok=; echo "@@AVISO $1: sigue el anterior"; }
esperar_plasma() {
    local i
    for i in $(seq 60); do
        busctl --user call org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell evaluateScript s "1" >/dev/null 2>&1 && return 0
        sleep 1
    done
    return 1
}
plasma() { busctl --user call org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell evaluateScript s "$1" >/dev/null; }

# huella de lo que se compila o copia en cada parte: al actualizar solo se repite lo que cambió
huella() {
    case "$1" in
    desenfoque) set -- src/plasmoide/contents/blur src/plasmoide/contents/scripts/instalar-desenfoque.sh ;;
    tema) set -- src/tema/barra src/tema/colores src/tema/estilo src/tema/gtk src/tema/iconos src/tema/iconos.py \
            src/tema/konsole src/tema/plasma src/tema/qml src/tema/isla.sh ;;
    marca) set -- src/tema/arranque src/tema/marca src/tema/fastfetch src/tema/isla.sh ;;
    bloqueo) set -- src/bloqueo ;;
    chrome) set -- src/tema/isla.sh ;;
    betterblur)     # depende también de la versión de KWin
        { cat "$dir/src/tema/betterblur.sh"; plasmashell --version; } 2>/dev/null | cksum; return ;;
    *) return 1 ;;
    esac
    (cd "$dir" && find "$@" -type f ! -name '*.pyc' | LC_ALL=C sort | xargs cat | cksum)
}
igual() { [ -n "$ISLAUI_SILENCIOSO" ] && h=$(huella "$1") && [ "$(cat "$data/islaui/huellas/$1" 2>/dev/null)" = "$h" ]; }
anotar() { h=$(huella "$1") && mkdir -p "$data/islaui/huellas" && printf '%s\n' "$h" > "$data/islaui/huellas/$1"; }

echo "=== IslaUI $(date) : $*"
accion=$1; shift
# «perfil:ligero» no es una parte: es el rendimiento elegido en el instalador
perfil=""
for a in "$@"; do shift; case "$a" in perfil:*) perfil=${a#perfil:} ;; *) set -- "$@" "$a" ;; esac; done
ajustes="$dir/src/plasmoide/contents/scripts/ajustes.py"
case "$accion" in
instalar)
    total=$#
    for parte in "$@"; do
        if igual "$parte"; then paso "Sin cambios, se deja como está ($parte)"; continue; fi
        ok=1
        case "$parte" in
        isla)
            paso "Dynamic Island: barra, dock y centro de control"
            [ -d "$plasmoide" ] && mv "$plasmoide" "$tmp/anterior"
            if ! kpackagetool6 -t Plasma/Applet -i "$dir/src/plasmoide"; then
                [ -d "$tmp/anterior" ] && { rm -rf "${plasmoide:?}"; mv "$tmp/anterior" "$plasmoide"; }
                fallo "No se pudo instalar Dynamic Island"
            fi
            # el indicador de volumen y brillo de Plasma saldría a la vez que el de la isla
            mkdir -p "$cfg/dynamic-island"
            [ -e "$cfg/dynamic-island/osd.antes" ] || kreadconfig6 --file plasmarc --group OSD --key Enabled > "$cfg/dynamic-island/osd.antes"
            kwriteconfig6 --notify --file plasmarc --group OSD --key Enabled false
            sh "$dir/src/plasmoide/contents/scripts/cargador.sh" poner || true
            sh "$dir/src/plasmoide/contents/scripts/spotlight-atajo.sh" poner || echo "@@AVISO No se pudo poner Faro en lugar de KRunner"
            sh "$dir/src/plasmoide/contents/scripts/voz.sh" motor || echo "@@AVISO No se pudo preparar la voz del asistente"
            ;;
        apps)
            paso "Configuración y Archivos de Isla (se compila)"
            sh "$dir/src/apps/apps.sh" poner || echo "@@AVISO Configuración o Archivos de Isla no se pudieron instalar (detalles en el registro)"
            ;;
        desenfoque)
            paso "Desenfoque de cristal (se compila)"
            sh "$plasmoide/contents/scripts/instalar-desenfoque.sh" || flojo "No se pudo compilar el desenfoque"
            ;;
        tema)
            paso "Tema Isla para las aplicaciones (tarda un par de minutos)"
            if ! bash "$dir/src/tema/isla.sh" activar; then
                [ -n "$ISLAUI_SILENCIOSO" ] || fallo "No se pudo instalar el tema"
                ok=; echo "@@AVISO El tema no se actualizó (¿cancelaste la contraseña?): sigue el anterior"
            fi
            ;;
        marca)
            paso "Marca IslaUI y pantalla de inicio"
            bash "$dir/src/tema/isla.sh" marca || flojo "No se pudo aplicar la marca"
            ;;
        betterblur)
            paso "Better Blur DX: descarga y compilación (tarda unos minutos)"
            bash "$dir/src/tema/betterblur.sh" poner || { ok=; echo "@@AVISO Better Blur DX no se instaló: sigue el desenfoque de KDE"; }
            cp "$dir/src/tema/betterblur.sh" "$data/islaui/betterblur.sh" 2>/dev/null || true
            ;;
        bloqueo)
            paso "Pantalla de bloqueo y menú de apagado"
            bash "$dir/src/bloqueo/bloqueo.sh" poner || { ok=; echo "@@AVISO No se pudo poner el bloqueo: sigue el de Plasma"; }
            ;;
        chrome)
            paso "Google Chrome con semáforo"
            bash "$dir/src/tema/isla.sh" chrome || ok=
            [ -n "$ok" ] || echo "@@AVISO Chrome no se cambió (¿estaba abierto?). Vuelve a ejecutar el instalador con Chrome cerrado."
            ;;
        barra)
            paso "Colocando la barra y el dock"
            mkdir -p "$cfg/dynamic-island"
            f="$cfg/plasma-org.kde.plasma.desktop-appletsrc"
            [ -e "$cfg/dynamic-island/appletsrc.antes" ] || { [ -e "$f" ] && cp "$f" "$cfg/dynamic-island/appletsrc.antes"; }
            systemctl --user reset-failed plasma-plasmashell 2>/dev/null
            systemctl --user restart plasma-plasmashell; esperar_plasma || fallo "Plasma no respondió"
            plasma "var d=desktops()[0]; if (d.widgets('$id').length === 0) d.addWidget('$id')" || fallo "No se pudo añadir la barra"
            sh "$dir/src/plasmoide/contents/scripts/una-sola.sh" || true
            ;;
        panel)
            paso "Retirando el panel de Plasma (queda una copia)"
            plasma "panels().forEach(function(p){ p.remove() })" || fallo "No se pudo retirar el panel"
            ;;
        esac
        [ -z "$ok" ] || anotar "$parte" || true
    done
    # lo instalado queda apuntado para las actualizaciones (colocar la barra y quitar el panel son de una sola vez)
    mkdir -p "$data/islaui"
    { cat "$data/islaui/partes" 2>/dev/null; printf '%s\n' "$@"; } | grep -vxE 'barra|panel' | awk '!v[$0]++' > "$tmp/partes"
    cp "$tmp/partes" "$data/islaui/partes"
    [ -z "$perfil" ] || python3 -B "$ajustes" perfil "$perfil" >/dev/null || echo "@@AVISO No se pudo aplicar el perfil de rendimiento"
    # si lo marcaste a mano aun en Ligero, se respeta
    case " $* " in *" betterblur "*) [ "$perfil" != ligero ] || python3 -B "$ajustes" betterblur 1 >/dev/null || true ;; esac
    systemctl --user reset-failed plasma-plasmashell 2>/dev/null
    systemctl --user restart plasma-plasmashell
    ;;
desinstalar)
    total=3
    paso "Devolviendo tu tema anterior"
    python3 -B "$ajustes" perfil completo >/dev/null 2>&1 || true      # desenfoque y animaciones como estaban
    bash "$dir/src/tema/isla.sh" quitar || fallo "No se pudo quitar el tema"
    paso "Quitando Dynamic Island"
    bash "$dir/src/bloqueo/bloqueo.sh" quitar || true
    bash "$dir/src/tema/betterblur.sh" quitar || true
    if [ -e "$cfg/dynamic-island/osd.antes" ]; then
        antes=$(cat "$cfg/dynamic-island/osd.antes")
        if [ -n "$antes" ]; then kwriteconfig6 --notify --file plasmarc --group OSD --key Enabled "$antes"
        else kwriteconfig6 --notify --file plasmarc --group OSD --key Enabled --delete; fi
        rm -f "$cfg/dynamic-island/osd.antes"
    fi
    sh "$dir/src/plasmoide/contents/scripts/cargador.sh" quitar || true
    sh "$dir/src/plasmoide/contents/scripts/spotlight-atajo.sh" quitar || true
    sh "$dir/src/plasmoide/contents/scripts/voz.sh" quitar || true
    sh "$dir/src/apps/apps.sh" quitar || true
    plasma "desktops().forEach(function(d){ d.widgets('$id').forEach(function(w){ w.remove() }) })" || true
    kpackagetool6 -t Plasma/Applet -r $id || true
    rm -rf "$data/dynamic-island/blur"
    rm -f "$data/applications/org.islaui.instalador.desktop"
    paso "Recuperando tu panel"
    copia="$cfg/dynamic-island/appletsrc.antes"
    if [ -e "$copia" ]; then
        systemctl --user stop plasma-plasmashell
        cp "$copia" "$cfg/plasma-org.kde.plasma.desktop-appletsrc" && rm -f "$copia"
        systemctl --user reset-failed plasma-plasmashell 2>/dev/null
        systemctl --user start plasma-plasmashell
    else
        systemctl --user reset-failed plasma-plasmashell 2>/dev/null
        systemctl --user restart plasma-plasmashell
    fi
    ;;
*) fallo "Acción desconocida" ;;
esac
echo "@@LISTO"
