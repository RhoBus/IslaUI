#!/usr/bin/env bash
PREFIX="${XDG_DATA_HOME:-$HOME/.local/share}"
rm -rf "$PREFIX/tahoe-files"
rm -f "$PREFIX/dbus-1/services/org.freedesktop.FileManager1.service" "$HOME/.local/bin/tahoe-files" \
       "$PREFIX/applications/tahoe-files.desktop" "$PREFIX/icons/hicolor/scalable/apps/islaui-archivos.svg"
if [ "$(xdg-mime query default inode/directory)" = "tahoe-files.desktop" ]; then
    xdg-mime default org.kde.dolphin.desktop inode/directory
fi
update-desktop-database "$PREFIX/applications" 2>/dev/null || true
echo "Archivos se ha desinstalado (tu configuración sigue en ~/.config/tahoe-files)."
