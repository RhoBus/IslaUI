#!/usr/bin/env python3
"""Actualiza IslaUI sin abrir el instalador y va anotando el avance para Configuración.
Uso: silencioso.py <carpeta extraída> <partes…>"""
import json
import os
import re
import subprocess
import sys

CACHE = os.path.join(os.environ.get("XDG_CACHE_HOME") or os.path.expanduser("~/.cache"), "islaui")
DATOS = os.environ.get("XDG_DATA_HOME") or os.path.expanduser("~/.local/share")
ESTADO = os.path.join(CACHE, "actualizacion.json")
PENDIENTES = os.path.join(DATOS, "islaui", "novedades-pendientes.json")


def guardar(ruta, datos):
    os.makedirs(os.path.dirname(ruta), exist_ok=True)
    with open(ruta + ".tmp", "w", encoding="utf-8") as f:
        json.dump(datos, f, ensure_ascii=False)
    os.replace(ruta + ".tmp", ruta)


def leer(ruta, defecto):
    try:
        with open(ruta, encoding="utf-8") as f:
            return json.load(f)
    except (OSError, ValueError):
        return defecto


def numeros(v):
    return [int(n) for n in re.findall(r"\d+", str(v))]


def version(metadata):
    return leer(metadata, {}).get("KPlugin", {}).get("Version", "0")


def novedades(carpeta, antes, despues, sale_de_beta=False):
    """Lo nuevo de todas las versiones entre la que tenías y la que acabas de poner."""
    cosas = []
    for v in leer(os.path.join(carpeta, "src", "novedades.json"), []):
        # de la beta a la final el número no cambia: también se presenta lo de esa versión
        if numeros(antes) < numeros(v.get("version")) <= numeros(despues) or (
                sale_de_beta and numeros(v.get("version")) == numeros(despues)):
            cosas += v.get("novedades", [])
    return cosas


def main():
    carpeta, partes = sys.argv[1], sys.argv[2:]
    instalado = os.path.join(DATOS, "plasma/plasmoids/org.local.dynamicisland/metadata.json")
    antes = version(instalado)
    era_beta = bool(leer(instalado, {}).get("X-IslaUI-Beta"))      # antes de que se reemplace
    despues = version(os.path.join(carpeta, "src/plasmoide/metadata.json"))
    estado = {"estado": "instalando", "pid": os.getpid(), "paso": 0, "total": len(partes),
              "texto": "Preparando…", "avisos": [], "version": despues}
    guardar(ESTADO, estado)
    env = dict(os.environ, ISLAUI_SILENCIOSO="1")
    error = ""
    proc = subprocess.Popen(["nice", "-n", "10", "bash", os.path.join(carpeta, "instalador", "motor.sh"), "instalar", *partes],
                            stdout=subprocess.PIPE, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL,
                            env=env, text=True, errors="replace")
    listo = False
    for linea in proc.stdout:
        linea = linea.strip()
        if linea.startswith("@@PASO "):
            _, n, total, texto = linea.split(" ", 3)
            estado.update(paso=int(n), total=int(total), texto=texto)
        elif linea.startswith("@@AVISO "):
            estado["avisos"].append(linea[8:])
        elif linea.startswith("@@ERROR "):
            error = linea[8:]
        elif linea == "@@LISTO":
            listo = True
            break
        else:
            continue
        guardar(ESTADO, estado)
    if listo and not error:
        beta = bool(leer(os.path.join(carpeta, "src/plasmoide/metadata.json"), {}).get("X-IslaUI-Beta"))
        cosas = novedades(carpeta, antes, despues, era_beta and not beta)
        if cosas:
            guardar(PENDIENTES, {"version": despues, "novedades": cosas, "beta": beta})
        estado.update(estado="listo", paso=estado["total"], texto="Actualizado", novedades=bool(cosas))
    else:
        estado.update(estado="error", texto=error or "La actualización no terminó. Revisa ~/islaui-instalador.log")
    guardar(ESTADO, estado)
    for resto in proc.stdout:      # deja que el motor acabe sin cortarle la salida
        pass
    proc.wait()


main()
