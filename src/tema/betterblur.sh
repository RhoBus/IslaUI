#!/bin/bash
# IslaUI ya no instala Better Blur DX. Esto queda para devolver el desenfoque de KDE (apagar) y para
# borrar lo que instalaron versiones anteriores al desinstalar (quitar).
#   betterblur.sh poner | quitar | revisar | apagar | encender
# Solo funciona con la versión de KWin contra la que se compiló: se compila en cada equipo y,
# si deja de cargar, «revisar» vuelve al desenfoque de KDE.
version=v2.6.0
repo=https://github.com/xarblu/kwin-effects-better-blur-dx
data="${XDG_DATA_HOME:-$HOME/.local/share}/islaui"
estado="$data/betterblur"            # activo | pendiente | caido | apagado
lista="$data/betterblur.archivos"

efecto() { busctl --user call org.kde.KWin /Effects org.kde.kwin.Effects "$1" s "$2" 2>/dev/null; }
cargado() { [ "$(efecto isEffectLoaded better_blur_dx)" = "b true" ]; }
plugin() { kwriteconfig6 --file kwinrc --group Plugins --key "$1" "$2"; }
de_kde() {
    efecto unloadEffect better_blur_dx >/dev/null
    plugin better_blur_dxEnabled false; plugin blurEnabled true
    efecto loadEffect blur >/dev/null
}
activar() {
    fuerza=$(kreadconfig6 --file kwinrc --group Effect-better-blur-dx --key BlurStrength)
    if [ -z "$fuerza" ]; then       # la misma intensidad que tenías
        fuerza=$(kreadconfig6 --file kwinrc --group Effect-blur --key BlurStrength)
        kwriteconfig6 --file kwinrc --group Effect-better-blur-dx --key BlurStrength "${fuerza:-10}"
    fi
    efecto unloadEffect blur >/dev/null
    efecto loadEffect better_blur_dx >/dev/null
    if cargado; then
        plugin blurEnabled false; plugin better_blur_dxEnabled true
        echo activo > "$estado"; return 0
    fi
    de_kde; return 1
}
paquetes() {
    if command -v dnf >/dev/null; then
        sudo dnf install -y git cmake extra-cmake-modules gcc-c++ kwin-devel qt6-qtbase-devel qt6-qtbase-private-devel \
            libepoxy-devel wayland-devel libdrm-devel kdecoration-devel kf6-kwindowsystem-devel kf6-kcmutils-devel \
            kf6-kconfigwidgets-devel kf6-ki18n-devel kf6-kcrash-devel kf6-kglobalaccel-devel kf6-kio-devel \
            kf6-knotifications-devel kf6-kguiaddons-devel
    elif command -v apt-get >/dev/null; then
        sudo apt-get install -y git cmake g++ extra-cmake-modules qt6-tools-dev kwin-dev libkf6configwidgets-dev gettext \
            libkf6crash-dev libkf6globalaccel-dev libkf6kio-dev libkf6service-dev libkf6notifications-dev \
            libkf6kcmutils-dev libkdecorations3-dev libxcb-composite0-dev libxcb-randr0-dev libxcb-shm0-dev \
            libxcb-res0-dev libxcb-sync-dev
    elif command -v pacman >/dev/null; then
        sudo pacman -S --needed --noconfirm base-devel git extra-cmake-modules qt6-tools kwin
    elif command -v zypper >/dev/null; then
        sudo zypper --non-interactive install git cmake-full gcc-c++ kf6-extra-cmake-modules kwin6-devel libepoxy-devel \
            "cmake(KF6ConfigWidgets)" "cmake(KF6Crash)" "cmake(KF6GlobalAccel)" "cmake(KF6I18n)" "cmake(KF6KCMUtils)" \
            "cmake(KF6KIO)" "cmake(KF6Notifications)" "cmake(KF6Service)" "cmake(KF6GuiAddons)" "cmake(KF6WindowSystem)"
    else
        return 1
    fi
}

case "$1" in
poner)
    mkdir -p "$data"
    antes=$(cat "$estado" 2>/dev/null)
    paquetes || { echo "No se pudieron instalar los paquetes para compilar"; exit 1; }
    d=$(mktemp -d); trap 'rm -rf "${d:?}"' EXIT
    echo "Descargando Better Blur DX ${version#v}…"
    git clone -q --depth 1 --branch "$version" "$repo" "$d/src" || { echo "No se pudo descargar"; exit 1; }
    echo "Compilando Better Blur DX (en equipos modestos tarda varios minutos)…"
    cmake -S "$d/src" -B "$d/build" -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_BUILD_TYPE=Release >/dev/null \
        && cmake --build "$d/build" -j "$(nproc)" || { echo "No se pudo compilar"; exit 1; }
    sudo cmake --install "$d/build" >/dev/null || { echo "No se pudo instalar"; exit 1; }
    cp "$d/build/install_manifest.txt" "$lista"
    [ "$antes" != apagado ] || exit 0        # lo tenías apagado: se actualiza y sigue apagado
    if ! activar; then
        echo pendiente > "$estado"
        echo "@@AVISO Better Blur DX se activará al volver a iniciar sesión; de momento sigue el desenfoque de KDE"
    fi
    ;;
revisar)
    [ -s "$estado" ] || exit 0
    busctl --user status org.kde.KWin >/dev/null 2>&1 || exit 0
    case "$(cat "$estado")" in
    pendiente) activar || true ;;
    activo)
        # solo si sigue elegido y KWin ya no lo carga (p. ej. tras actualizar Plasma)
        if [ "$(kreadconfig6 --file kwinrc --group Plugins --key better_blur_dxEnabled)" = true ] && ! cargado; then
            de_kde; echo caido > "$estado"
            notify-send -a IslaUI "Desenfoque de KDE restaurado" \
                "Better Blur DX no carga con esta versión de Plasma. Vuelve a ejecutar el instalador para recompilarlo." 2>/dev/null || true
        fi ;;
    esac
    ;;
apagar)          # sigue instalado, pero manda el desenfoque de KDE (equipos modestos)
    [ -s "$estado" ] || exit 0
    de_kde; echo apagado > "$estado"
    ;;
encender)
    [ -s "$estado" ] || exit 0
    activar || echo pendiente > "$estado"
    ;;
quitar)
    [ -e "$estado" ] || [ -e "$lista" ] || exit 0
    de_kde
    if [ -s "$lista" ]; then
        while IFS= read -r f || [ -n "$f" ]; do
            case "$f" in *better_blur_dx*|*better-blur-dx*) sudo rm -f -- "$f" ;; esac
        done < "$lista"
    fi
    rm -f "$estado" "$lista"
    ;;
*) echo "Uso: $0 poner | quitar | revisar | apagar | encender"; exit 1 ;;
esac
