#!/usr/bin/env python3
# Nombre del usuario y los últimos archivos abiertos, para el menú de KDE.
import os, pwd
from urllib.parse import urlparse, unquote
import xml.etree.ElementTree as ET

u = pwd.getpwuid(os.getuid())
print("user\t" + (u.pw_gecos.split(",")[0] or u.pw_name))
base = os.environ.get("XDG_DATA_HOME") or os.path.expanduser("~/.local/share")
items = []
try:
    for b in ET.parse(os.path.join(base, "recently-used.xbel")).getroot().findall("bookmark"):
        url = urlparse(b.get("href", ""))
        path = unquote(url.path)
        if url.scheme == "file" and os.path.isfile(path) and "\t" not in path and "\n" not in path:
            items.append((b.get("modified") or b.get("visited") or "", path))
except Exception:
    pass
for _, path in sorted(items, reverse=True)[:6]:
    print("rec\t%s\t%s" % (path, os.path.basename(path)))
