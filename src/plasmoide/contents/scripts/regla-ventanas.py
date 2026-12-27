#!/usr/bin/env python3
# Las ventanas de IslaUI las crea plasmashell y el dock las mostraba como «Plasma».
# Esta regla de KWin les da su propia identidad (nombre e icono):  regla-ventanas.py poner | quitar
import configparser, os, subprocess, sys

PATH = (os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config")) + "/kwinrulesrc"
REGLAS = {"islaui-fotos": ("Fotos de Isla", "org.islaui.galeria")}

ini = configparser.RawConfigParser(strict=False, delimiters=("=",), comment_prefixes=("#",))
ini.optionxform = str
ini.read(PATH, encoding="utf-8")
if not ini.has_section("General"):
    ini.add_section("General")
ids = [i for i in ini.get("General", "rules", fallback="").split(",") if i and i not in REGLAS]
for rid, (titulo, app) in REGLAS.items():
    ini.remove_section(rid)
    if sys.argv[1:] != ["quitar"]:
        ini.add_section(rid)
        for k, v in (("Description", "IslaUI: " + titulo), ("title", titulo), ("titlematch", "2"),
                     ("wmclass", "plasmashell"), ("wmclassmatch", "2"),
                     ("desktopfile", app), ("desktopfilerule", "2")):
            ini.set(rid, k, v)
        ids.append(rid)
ini.set("General", "rules", ",".join(ids))
ini.set("General", "count", str(len(ids)))
os.makedirs(os.path.dirname(PATH), exist_ok=True)
with open(PATH + ".nuevo", "w", encoding="utf-8") as f:
    ini.write(f, space_around_delimiters=False)
os.replace(PATH + ".nuevo", PATH)
subprocess.run(["busctl", "--user", "call", "org.kde.KWin", "/KWin", "org.kde.KWin", "reconfigure"], capture_output=True)
