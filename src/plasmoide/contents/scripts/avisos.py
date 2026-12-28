#!/usr/bin/env python3
# Avisa con una notificación cuando hay una versión nueva de IslaUI (una vez por versión).
# La isla lo llama cada rato; consulta GitHub como mucho cada 30 minutos.   avisos.py [ya]
import json, os, shutil, subprocess, sys, time
sys.dont_write_bytecode = True
import ajustes

CADA = 30 * 60

def leer():
    try:
        with open(ajustes.MARCA, encoding="utf-8") as f:
            return json.load(f)
    except (OSError, ValueError):
        return {}

def abrir():
    """Aparte de este proceso: al terminar el aviso, lo abierto no se debe cerrar con él."""
    orden = [ajustes.home + "/.local/bin/cristal-settings", "islaupdate"]
    if not os.path.exists(orden[0]):
        return
    if shutil.which("systemd-run"):
        env = ["--setenv=%s=%s" % (k, os.environ[k]) for k in
               ("WAYLAND_DISPLAY", "DISPLAY", "XAUTHORITY", "XDG_CURRENT_DESKTOP") if os.environ.get(k)]
        if subprocess.run(["systemd-run", "--user", "--collect", "--quiet", *env, "--", *orden]).returncode == 0:
            return
    subprocess.Popen(orden, start_new_session=True)

def notificar(tag):
    from gi.repository import Gio, GLib
    nombre, ruta = "org.freedesktop.Notifications", "/org/freedesktop/Notifications"
    bus = Gio.bus_get_sync(Gio.BusType.SESSION)
    bucle = GLib.MainLoop()
    nid = 0

    def senal(_bus, _de, _ruta, _iface, cual, datos):
        if datos.unpack()[0] != nid:
            return
        if cual == "ActionInvoked":
            abrir()
        if cual in ("ActionInvoked", "NotificationClosed"):
            bucle.quit()

    bus.signal_subscribe(None, nombre, None, ruta, None, Gio.DBusSignalFlags.NONE, senal)
    icono = ajustes.data + "/icons/hicolor/scalable/apps/islaui-configuracion.svg"
    if not os.path.exists(icono):
        icono = "system-software-update"
    datos = GLib.Variant("(susssasa{sv}i)", (
        "IslaUI", 0, icono, "Hay una versión nueva de IslaUI",
        "La %s ya está lista. Tócame para actualizar." % tag.lstrip("v"),
        ["default", "Abrir", "ver", "Ver actualización"],
        {"desktop-entry": GLib.Variant("s", "io.github.cristal.settings")}, 0))
    nid = bus.call_sync(nombre, ruta, nombre, "Notify", datos, None, Gio.DBusCallFlags.NONE, 10000, None).unpack()[0]
    GLib.timeout_add_seconds(12 * 3600, bucle.quit)
    bucle.run()

def main(ya):
    o = ajustes.load()
    if not o["repo"] or not (o["avisos"] or ya):
        return
    m = leer()
    if not ya and 0 <= time.time() - m.get("revisado", 0) < CADA:
        return
    tag = ajustes.latest(o["repo"])
    if not tag:                       # sin internet: se reintenta en la siguiente vuelta
        return
    hay = ajustes.newer(tag, ajustes.version())
    avisar = hay and (ya or m.get("avisada") != tag)
    m.update(revisado=time.time(), tag=tag if hay else "")
    if avisar:
        m["avisada"] = tag
    os.makedirs(os.path.dirname(ajustes.MARCA), exist_ok=True)
    with open(ajustes.MARCA, "w", encoding="utf-8") as f:
        json.dump(m, f)
    if avisar:
        notificar(tag)

if __name__ == "__main__":
    main("ya" in sys.argv[1:])
