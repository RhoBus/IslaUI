#!/usr/bin/env python3
# Win + Impr Pant: captura de la pantalla completa.   atajo-captura.py poner | quitar
import json, os, subprocess, sys, time

META_IMPR = 0x10000000 + 0x01000009                       # Meta + Print, como los numera Qt
NUESTRO = ["org.islaui.captura.desktop", "_launch", "Captura de pantalla", "Captura de pantalla"]
casa = os.path.expanduser("~")
datos = os.environ.get("XDG_DATA_HOME") or casa + "/.local/share"
cfg = os.environ.get("XDG_CONFIG_HOME") or casa + "/.config"
entrada = datos + "/applications/org.islaui.captura.desktop"
antes = cfg + "/islaui/meta-impr-antes"

def orden(*cmd):
    try:
        subprocess.run(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=30)
    except (OSError, subprocess.TimeoutExpired):
        pass

def llamar(metodo, tipo, valor):
    from gi.repository import Gio, GLib
    bus = Gio.bus_get_sync(Gio.BusType.SESSION, None)
    r = bus.call_sync("org.kde.kglobalaccel", "/kglobalaccel", "org.kde.KGlobalAccel", metodo,
                      GLib.Variant(tipo, valor), None, Gio.DBusCallFlags.NONE, 5000, None)
    return r.unpack()

# una combinación SIEMPRE son 4 números: con menos, kglobalaccel (y KWin) se cierran
def combinacion(tecla):
    return ([tecla, 0, 0, 0],)

def dueno():
    r = llamar("actionList", "((ai))", (combinacion(META_IMPR),))
    return list(r[0]) if r and r[0] else []

def asignar(accion, teclas):
    llamar("setForeignShortcutKeys", "(asa(ai))", (accion, [combinacion(t) for t in teclas]))

def clave(componente, accion, valor):
    base = ["kwriteconfig6", "--file", "kglobalshortcutsrc", "--group", "services", "--group", componente, "--key", accion]
    orden(*base, *([valor] if valor else ["--delete"]))

def poner():
    guion = datos + "/plasma/plasmoids/org.local.dynamicisland/contents/scripts/capturas.py"
    os.makedirs(os.path.dirname(entrada), exist_ok=True)
    with open(entrada, "w") as f:
        f.write("[Desktop Entry]\nType=Application\nName=Captura de pantalla\nComment=Toda la pantalla (IslaUI)\n"
                "Icon=spectacle\nNoDisplay=true\nStartupNotify=false\nX-KDE-Shortcuts=Meta+Print\n"
                'Exec=python3 "%s" pantalla ya\n' % guion)
    try:                                                   # primero se libera la tecla
        otro = dueno()
        if otro and otro[0] != NUESTRO[0]:
            os.makedirs(os.path.dirname(antes), exist_ok=True)
            with open(antes, "w") as f:
                json.dump(otro, f)
            asignar(otro, [])
            if otro[0].endswith(".desktop"):
                clave(otro[0], otro[1], "none")
    except Exception as e:
        print("Win+Impr: no se pudo consultar el atajo actual:", e)
        clave("org.kde.spectacle.desktop", "ActiveWindowScreenShot", "none")
    clave(NUESTRO[0], "_launch", "Meta+Print")
    orden("kbuildsycoca6")
    try:
        for _ in range(10):
            asignar(NUESTRO, [META_IMPR])
            if dueno()[:1] == NUESTRO[:1]:
                print("Win+Impr Pant: captura de pantalla completa")
                return
            time.sleep(0.3)
        print("Win+Impr Pant: quedará activo al cerrar sesión y volver a entrar")
    except Exception as e:
        print("Win+Impr Pant quedará activo al cerrar sesión y volver a entrar:", e)

def quitar():
    if os.path.exists(entrada):
        os.remove(entrada)
    clave(NUESTRO[0], "_launch", "")
    otro = []
    try:
        with open(antes) as f:
            otro = json.load(f)
        os.remove(antes)
    except (OSError, ValueError):
        pass
    try:
        asignar(NUESTRO, [])
        if otro:
            asignar(otro, [META_IMPR])
    except Exception:
        pass
    if otro and otro[0].endswith(".desktop"):
        clave(otro[0], otro[1], "")                        # vuelve al valor de fábrica
    else:
        clave("org.kde.spectacle.desktop", "ActiveWindowScreenShot", "")

quitar() if sys.argv[1:] == ["quitar"] else poner()
