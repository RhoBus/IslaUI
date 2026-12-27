#!/usr/bin/env python3
# Espera a que aparezca una captura nueva en la carpeta de Spectacle y escribe su dirección.
#   vigia.py <desde>   (segundos; sin avisos ni sondeos: usa inotify)
import ctypes, os, select, struct, subprocess, sys, time, urllib.parse

# Qt (Spectacle) suele crear el archivo ya escrito, sin nombre hasta el final: eso solo avisa como
# "creado", así que hay que escuchar también IN_CREATE
CERRADO, MOVIDO, CREADO = 0x008, 0x080, 0x100

def vale(nombre):
    bajo = nombre.lower()
    return (not nombre.startswith(".") and bajo.endswith((".png", ".jpg", ".jpeg", ".webp"))
            and not bajo.rsplit(".", 1)[0].endswith("(editada)"))

def completo(ruta):
    """Espera a que termine de escribirse (hasta 3 s)."""
    antes = -1
    for _ in range(100):
        ahora = os.path.getsize(ruta)
        if ahora > 0:
            if ruta.lower().endswith(".png"):
                with open(ruta, "rb") as f:
                    f.seek(max(0, ahora - 12))
                    if b"IEND" in f.read():
                        return True
            elif ahora == antes:
                return True
        antes = ahora
        time.sleep(0.03)
    return antes > 0

def main():
    desde = float(sys.argv[1]) if len(sys.argv) > 1 else time.time()
    aqui = os.path.dirname(os.path.abspath(__file__))
    carpeta = subprocess.run([sys.executable, os.path.join(aqui, "capturas.py"), "dir"],
                             capture_output=True, text=True, timeout=10).stdout.strip()
    libc = ctypes.CDLL(None, use_errno=True)
    fd = libc.inotify_init()
    if fd < 0 or libc.inotify_add_watch(fd, os.fsencode(carpeta), CERRADO | MOVIDO | CREADO) < 0:
        time.sleep(30)
        return

    def dar(ruta):
        if os.stat(ruta).st_mtime <= desde or not completo(ruta):
            return False
        st = os.stat(ruta)
        if st.st_mtime > desde:
            print(repr(st.st_mtime), "file://" + urllib.parse.quote(ruta), flush=True)
            return True
        return False

    # lo que se guardó mientras no se estaba mirando
    nuevos = sorted((e for e in os.scandir(carpeta) if e.is_file() and vale(e.name) and e.stat().st_mtime > desde),
                    key=lambda e: e.stat().st_mtime, reverse=True)
    if nuevos and dar(nuevos[0].path):
        return
    fin = time.time() + 60
    while time.time() < fin:
        if not select.select([fd], [], [], fin - time.time())[0]:
            break
        datos, i = os.read(fd, 8192), 0
        while i + 16 <= len(datos):
            _, _, _, largo = struct.unpack_from("iIII", datos, i)
            nombre = os.fsdecode(datos[i + 16:i + 16 + largo].split(b"\0")[0])
            i += 16 + largo
            if vale(nombre):
                try:
                    if dar(os.path.join(carpeta, nombre)):
                        return
                except OSError:
                    pass

try:
    main()
except Exception:
    time.sleep(5)        # que un fallo no lo relance sin parar
