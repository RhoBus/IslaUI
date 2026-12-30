#!/bin/sh
# Música de Isla: el reproductor de IslaUI para la música de tu equipo.
#   musica.sh poner | quitar | abrir [archivos…]
yo=$(readlink -f "$0")
aqui=$(dirname "$yo")
datos=${XDG_DATA_HOME:-$HOME/.local/share}
cfg=${XDG_CONFIG_HOME:-$HOME/.config}
entrada="$datos/applications/org.islaui.musica.desktop"
icono="$datos/icons/hicolor/scalable/apps/islaui-musica.svg"

# en el dock de IslaUI, una sola vez: si la quitas, no vuelve al actualizar
anclar() {
    d=$cfg/dynamic-island
    mkdir -p "$d"
    [ -e "$d/musica-en-dock" ] && return 0
    sh "$aqui/dock.sh" get >/dev/null
    lista=$(head -n1 "$d/dock-launchers")
    case "$lista" in
    *applications:org.islaui.musica.desktop*) ;;
    *) sh "$aqui/dock.sh" set "${lista:+$lista,}applications:org.islaui.musica.desktop" ;;
    esac
    : > "$d/musica-en-dock"
}

case "$1" in
poner)
    mkdir -p "$datos/applications" "$(dirname "$icono")"
    cp "$aqui/musica.svg" "$icono"
    cat > "$entrada" <<EOF
[Desktop Entry]
Type=Application
Name=Música
Comment=Tu música, con el aspecto de IslaUI
Exec=sh "$yo" abrir %F
Icon=islaui-musica
Categories=AudioVideo;Audio;Player;
MimeType=audio/mpeg;audio/mp4;audio/aac;audio/flac;audio/ogg;audio/x-vorbis+ogg;audio/x-opus+ogg;audio/x-wav;audio/vnd.wave;
StartupWMClass=org.islaui.musica
EOF
    anclar
    python3 -B "$aqui/regla-ventanas.py" poner || true
    kbuildsycoca6 >/dev/null 2>&1 || true ;;
quitar)
    # tus listas y favoritos se conservan
    rm -f "$entrada" "$icono" "$cfg/dynamic-island/musica-en-dock"
    [ -e "$cfg/dynamic-island/dock-launchers" ] && sed -i 's/,\{0,1\}applications:org\.islaui\.musica\.desktop//g; s/^,//' "$cfg/dynamic-island/dock-launchers"
    kbuildsycoca6 >/dev/null 2>&1 || true ;;
abrir)
    shift
    python3 -c "import PyQt6.QtQml, PyQt6.QtNetwork, PyQt6.QtDBus" 2>/dev/null && exec python3 -B "$aqui/musica_isla.py" "$@"
    notify-send -a IslaUI -i islaui-musica "Música" "Para Música de Isla instala el paquete python3-pyqt6." 2>/dev/null
    exit 1 ;;
*) echo "Uso: musica.sh poner | quitar | abrir [archivos]"; exit 2 ;;
esac
