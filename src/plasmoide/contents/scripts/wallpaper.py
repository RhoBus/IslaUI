#!/usr/bin/env python3
# Imprime la ruta de la imagen de fondo del escritorio (o nada si no es una imagen).
import json, os, subprocess, glob, urllib.parse
js = 'var d=desktops()[0]; d.currentConfigGroup=["Wallpaper",d.wallpaperPlugin,"General"]; print(d.readConfig("Image"))'
try:
    out = subprocess.run(["busctl", "--user", "--json=short", "call", "org.kde.plasmashell", "/PlasmaShell",
                          "org.kde.PlasmaShell", "evaluateScript", "s", js], capture_output=True, text=True, timeout=5).stdout
    p = json.loads(out)["data"][0].strip()
except Exception:
    raise SystemExit
if p.startswith("file://"):
    p = urllib.parse.unquote(p[7:])
if os.path.isdir(p):                      # paquete de fondo de KDE
    files = []
    for sub in ("contents/images", "contents/images_dark"):
        files = [f for f in glob.glob(os.path.join(p, sub, "*")) if os.path.isfile(f)]
        if files:
            break
    p = max(files, key=os.path.getsize) if files else ""
if os.path.isfile(p):
    print(p)
