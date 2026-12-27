#!/bin/sh
# Compila el complemento de desenfoque y lo instala en ~/.local/share/dynamic-island/blur (sin sudo).
set -e
src=$(cd "$(dirname "$0")/../blur" && pwd)
dest="${XDG_DATA_HOME:-$HOME/.local/share}/dynamic-island/blur"
if ! command -v cmake >/dev/null || ! command -v g++ >/dev/null; then
    echo "Faltan herramientas para compilar (cmake, g++ y los paquetes de desarrollo de Qt 6 y KWindowSystem)."
    exit 1
fi
build=$(mktemp -d)
cmake -S "$src" -B "$build" -DCMAKE_BUILD_TYPE=Release >/dev/null
cmake --build "$build"
mkdir -p "$dest"
rm -f "$dest/libislablur.so"
cp "$build/libislablur.so" "$src/qmldir" "$src/BlurImpl.qml" "$dest/"
rm -rf "${build:?}"
echo "Desenfoque instalado. Reinicia:  systemctl --user restart plasma-plasmashell"
