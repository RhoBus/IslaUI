#!/usr/bin/env python3
# Se anuncia como "anfitrión" de la bandeja: sin panel de Plasma, algunas apps no muestran su icono si no hay ninguno.
import os, sys
try:
    from gi.repository import Gio, GLib
except Exception:
    sys.exit(0)

name = "org.kde.StatusNotifierHost-%d" % os.getpid()
loop = GLib.MainLoop()

def register(con, *a):
    con.call("org.kde.StatusNotifierWatcher", "/StatusNotifierWatcher", "org.kde.StatusNotifierWatcher",
             "RegisterStatusNotifierHost", GLib.Variant("(s)", (name,)), None, Gio.DBusCallFlags.NONE, 3000, None, None)

def acquired(con, n):
    Gio.bus_watch_name_on_connection(con, "org.kde.StatusNotifierWatcher", Gio.BusNameWatcherFlags.NONE, register, None)

def gone():
    if os.getppid() == 1:
        loop.quit()
    return True

Gio.bus_own_name(Gio.BusType.SESSION, name, Gio.BusNameOwnerFlags.NONE, None, acquired, lambda *a: loop.quit())
# Menú global (opcional): si existe el archivo, KDE entrega los menús de sus apps a la barra.
# Ojo: esas apps quitan entonces su barra de menús de la ventana.
if os.path.exists(os.path.expanduser("~/.config/dynamic-island/menu-global")):
    Gio.bus_own_name(Gio.BusType.SESSION, "org.kde.kappmenuview", Gio.BusNameOwnerFlags.NONE, None, None, None)
GLib.timeout_add_seconds(5, gone)
loop.run()
