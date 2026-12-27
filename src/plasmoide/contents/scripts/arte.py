#!/usr/bin/env python3
# Deja una copia estable de la portada y escribe su ruta. Algunos reproductores dan un archivo
# temporal que borran enseguida, o una dirección que Plasma no puede abrir desde el widget.
import base64, hashlib, os, sys, urllib.parse, urllib.request

def leer(url):
    if url.startswith("file://"):
        with open(urllib.parse.unquote(urllib.parse.urlsplit(url).path), "rb") as f:
            return f.read(8_000_000)
    if url.startswith("data:"):
        cab, _, cuerpo = url.partition(",")
        return base64.b64decode(cuerpo) if cab.endswith(";base64") else urllib.parse.unquote_to_bytes(cuerpo)
    if url.startswith(("http://", "https://")):
        pet = urllib.request.Request(url, headers={"User-Agent": "IslaUI"})
        with urllib.request.urlopen(pet, timeout=8) as r:
            return r.read(8_000_000)
    return b""

def es_imagen(d):
    return d.startswith((b"\xff\xd8", b"\x89PNG", b"GIF8", b"BM")) or (d[:4] == b"RIFF" and d[8:12] == b"WEBP")

def main():
    datos = leer(sys.argv[1])
    if not es_imagen(datos):
        return
    carpeta = os.path.join(os.environ.get("XDG_CACHE_HOME") or os.path.expanduser("~/.cache"), "dynamic-island", "portadas")
    os.makedirs(carpeta, exist_ok=True)
    ruta = os.path.join(carpeta, hashlib.sha1(datos).hexdigest()[:20])
    if not os.path.exists(ruta):
        with open(ruta + ".tmp", "wb") as f:
            f.write(datos)
        os.replace(ruta + ".tmp", ruta)
    os.utime(ruta)
    # solo se guardan las 40 últimas
    viejas = sorted((os.path.join(carpeta, n) for n in os.listdir(carpeta)), key=os.path.getmtime)[:-40]
    for v in viejas:
        os.remove(v)
    print("file://" + urllib.parse.quote(ruta))

try:
    main()
except Exception:
    pass
