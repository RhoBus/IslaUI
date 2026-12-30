#!/bin/sh
# «Notas»: Notas de Isla, o Google Keep u OneNote en su propia ventana. En las dos últimas la sesión
# la inicia el usuario en su navegador; IslaUI no ve ni guarda ninguna contraseña.
#   notas.sh poner | quitar | abrir [isla|keep|onenote|elegir] | guardar isla|keep|onenote
yo=$(readlink -f "$0")
aqui=$(dirname "$yo")
datos=${XDG_DATA_HOME:-$HOME/.local/share}
cfg=${XDG_CONFIG_HOME:-$HOME/.config}/islaui
entrada="$datos/applications/org.islaui.notas.desktop"
icono="$datos/icons/hicolor/scalable/apps/islaui-notas.svg"

direccion() { case "$1" in onenote) echo "https://www.onenote.com/notebooks" ;; *) echo "https://keep.google.com/" ;; esac; }
# vacío si todavía no se ha elegido
elegido() { case "$(cat "$cfg/notas" 2>/dev/null)" in isla) echo isla ;; keep) echo keep ;; onenote) echo onenote ;; esac; }

# la app propia (y la ventana para elegir); sin PyQt6 se avisa y queda Google Keep
propia() {
    python3 -c "import PyQt6.QtQml, PyQt6.QtNetwork" 2>/dev/null && exec python3 "$aqui/notas_isla.py" "$@"
    notify-send -a IslaUI -i islaui-notas "Notas" "Para Notas de Isla instala el paquete python3-pyqt6." 2>/dev/null
}

# solo los navegadores basados en Chromium saben abrir una web como aplicación; primero el predeterminado
navegador() {
    pref=$(xdg-settings get default-web-browser 2>/dev/null)
    case "$pref" in
    *[Bb]rave*) primero="brave-browser brave" ;;
    *[Cc]hromium*) primero="chromium chromium-browser" ;;
    *[Ee]dge*) primero="microsoft-edge-stable microsoft-edge" ;;
    *[Vv]ivaldi*) primero="vivaldi-stable vivaldi" ;;
    *) primero="" ;;
    esac
    for n in $primero google-chrome-stable google-chrome chromium chromium-browser brave-browser brave \
             microsoft-edge-stable microsoft-edge vivaldi-stable vivaldi; do
        command -v "$n" >/dev/null 2>&1 && { echo "$n"; return; }
    done
    for f in com.google.Chrome org.chromium.Chromium com.brave.Browser com.microsoft.Edge; do
        flatpak info "$f" >/dev/null 2>&1 && { echo "flatpak run $f"; return; }
    done
}

# nombre que KWin da a la ventana, para que salga con el icono de Notas en el dock
clase() {
    case "$(navegador)" in
    *brave*|*Brave*) pre=brave ;;
    *edge*|*Edge*) pre=msedge ;;
    *vivaldi*) pre=vivaldi ;;
    *) pre=chrome ;;
    esac
    case "$1" in onenote) echo "$pre-www.onenote.com__notebooks-Default" ;; *) echo "$pre-keep.google.com__-Default" ;; esac
}

# al elegir app se cierran las ventanas web que ya había; solo KWin puede cerrar la del navegador
cerrar_web() {
    js="${XDG_RUNTIME_DIR:-/tmp}/islaui-cerrar-notas.js"
    cat > "$js" <<'FIN'
var lista = workspace.windowList();
for (var i = 0; i < lista.length; i++)
    if (/^(chrome|chromium|brave|msedge|vivaldi)-(keep\.google\.com|www\.onenote\.com)__/.test(String(lista[i].resourceClass)))
        lista[i].closeWindow();
FIN
    kwin() { busctl --user call org.kde.KWin /Scripting org.kde.kwin.Scripting "$@" >/dev/null 2>&1; }
    kwin unloadScript s islaui-cerrar-notas
    kwin loadScript ss "$js" islaui-cerrar-notas && kwin start && sleep 0.5
    kwin unloadScript s islaui-cerrar-notas
}

escribir() {
    mkdir -p "$datos/applications"
    cat > "$entrada" <<FIN
[Desktop Entry]
Type=Application
Name=Notas
Comment=Notas de Isla, Google Keep u OneNote
Exec=sh "$yo" abrir
Icon=islaui-notas
Categories=Utility;Office;
StartupWMClass=$(case "$(elegido)" in keep|onenote) clase "$(elegido)" ;; *) echo org.islaui.notas ;; esac)
Actions=isla;keep;onenote;elegir;

[Desktop Action isla]
Name=Usar Notas de Isla
Exec=sh "$yo" abrir isla

[Desktop Action keep]
Name=Usar Google Keep
Exec=sh "$yo" abrir keep

[Desktop Action onenote]
Name=Usar OneNote
Exec=sh "$yo" abrir onenote

[Desktop Action elegir]
Name=Cambiar de aplicación…
Exec=sh "$yo" abrir elegir
FIN
}

# en el dock de IslaUI, una sola vez: si la quitas, no vuelve al actualizar
anclar() {
    d=${XDG_CONFIG_HOME:-$HOME/.config}/dynamic-island
    mkdir -p "$d"
    [ -e "$d/notas-en-dock" ] && return 0
    sh "$aqui/dock.sh" get >/dev/null
    lista=$(head -n1 "$d/dock-launchers")
    case "$lista" in
    *applications:org.islaui.notas.desktop*) ;;
    *) sh "$aqui/dock.sh" set "${lista:+$lista,}applications:org.islaui.notas.desktop" ;;
    esac
    : > "$d/notas-en-dock"
}

desanclar() {
    d=${XDG_CONFIG_HOME:-$HOME/.config}/dynamic-island
    rm -f "$d/notas-en-dock"
    [ -e "$d/dock-launchers" ] && sed -i 's/,\{0,1\}applications:org\.islaui\.notas\.desktop//g; s/^,//' "$d/dock-launchers"
}

case "$1" in
poner)
    mkdir -p "$(dirname "$icono")"
    cp "$aqui/notas.svg" "$icono"
    escribir
    anclar
    python3 -B "$aqui/regla-ventanas.py" poner || true
    kbuildsycoca6 >/dev/null 2>&1 || true ;;
quitar)
    rm -f "$entrada" "$icono" "$cfg/notas"
    desanclar
    python3 -B "$aqui/regla-ventanas.py" quitar notas || true
    kbuildsycoca6 >/dev/null 2>&1 || true ;;
guardar)
    case "$2" in
    isla|keep|onenote) mkdir -p "$cfg"; echo "$2" > "$cfg/notas"; escribir; cerrar_web ;;
    esac ;;
abrir)
    case "$(elegido)$2" in *keep*|*onenote*) python3 -B "$aqui/regla-ventanas.py" poner || true ;; esac
    case "$2" in
    isla|keep|onenote) mkdir -p "$cfg"; echo "$2" > "$cfg/notas"; escribir; cerrar_web ;;
    elegir) propia --elegir ;;
    esac
    case "$(elegido)" in
    "") propia --elegir ;;
    isla) propia ;;
    esac
    url=$(direccion "$(elegido)")
    nav=$(navegador)
    if [ -n "$nav" ]; then
        # shellcheck disable=SC2086  (puede ser «flatpak run …»)
        exec $nav "--app=$url"
    fi
    notify-send -a IslaUI -i islaui-notas "Notas" "Para verlas en su propia ventana instala Chrome o Chromium." 2>/dev/null
    exec xdg-open "$url" ;;
*) echo "Uso: notas.sh poner | quitar | abrir [isla|keep|onenote|elegir]"; exit 2 ;;
esac
