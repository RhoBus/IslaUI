#!/usr/bin/env python3
# Ocupa el lugar de KRunner en D-Bus: recibe sus atajos y lo que se teclea en el escritorio,
# y se lo entrega a Faro (que espera con la llamada Wait).
import json, time
from gi.repository import Gio, GLib

XML = """<node>
 <interface name="org.freedesktop.Application">
  <method name="Activate"><arg type="a{sv}" direction="in"/></method>
  <method name="Open"><arg type="as" direction="in"/><arg type="a{sv}" direction="in"/></method>
  <method name="ActivateAction"><arg type="s" direction="in"/><arg type="av" direction="in"/><arg type="a{sv}" direction="in"/></method>
 </interface>
 <interface name="org.kde.krunner.App">
  <method name="display"/><method name="toggleDisplay"/><method name="displayWithClipboardContents"/>
  <method name="displaySingleRunner"><arg type="s" direction="in"/></method>
  <method name="query"><arg type="s" direction="in"/></method>
  <method name="querySingleRunner"><arg type="s" direction="in"/><arg type="s" direction="in"/></method>
 </interface>
 <interface name="org.islaui.Spotlight">
  <method name="Assistant"><arg type="s" direction="in"/></method>
  <method name="Wait"><arg type="u" direction="in"/><arg type="u" direction="out"/><arg type="s" direction="out"/></method>
 </interface>
</node>"""

serial, last, when, waiting = 0, {"kind": "", "text": ""}, 0.0, []

def answer(invocation):
    # una orden vieja (p. ej. al reiniciar Plasma) no se repite
    event = last if time.monotonic() - when < 3 else {"kind": "", "text": ""}
    invocation.return_value(GLib.Variant("(us)", (serial, json.dumps(event))))

def publish(kind, text=""):
    global serial, last, when
    serial, last, when = serial + 1, {"kind": kind, "text": text}, time.monotonic()
    while waiting:
        answer(waiting.pop())

def call(con, sender, path, iface, method, params, invocation):
    args = params.unpack()
    if method == "Wait":
        if args[0] != serial:
            answer(invocation)
        else:
            waiting.append(invocation)
        return
    if method == "Assistant":
        publish("assistant", args[0])
    elif method == "ActivateAction":
        if args[0] == "Query" and args[1]:
            publish("query", str(args[1][0]))
        else:
            publish("toggle")
    elif method in ("query", "querySingleRunner"):
        publish("query", args[-1])
    else:
        publish("toggle")
    invocation.return_value(None)

loop = GLib.MainLoop()

def bus(con, name):
    node = Gio.DBusNodeInfo.new_for_xml(XML)
    app, krunner, spot = node.interfaces
    for path, iface in (("/org/kde/krunner", app), ("/App", krunner), ("/org/islaui", spot)):
        con.register_object(path, iface, call, None, None)

Gio.bus_own_name(Gio.BusType.SESSION, "org.kde.krunner", Gio.BusNameOwnerFlags.NONE, bus, None, lambda *a: loop.quit())
loop.run()
