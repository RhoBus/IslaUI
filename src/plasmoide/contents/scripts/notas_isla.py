#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Notas de Isla, y la ventana para elegir entre ella, Google Keep u OneNote.

Uso: notas_isla.py [--elegir]
Las notas viven en ~/.local/share/islaui/notas-isla.json; no salen de tu equipo.
"""
import hashlib
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

from PyQt6.QtCore import Q_ARG, QMetaObject, QEvent, QLockFile, QObject, QRect, QStandardPaths, QTimer, QUrl, pyqtSlot  # noqa: E402
from PyQt6.QtGui import QContextMenuEvent, QGuiApplication, QIcon  # noqa: E402
from PyQt6.QtNetwork import QLocalServer, QLocalSocket  # noqa: E402
from PyQt6.QtQml import QQmlApplicationEngine  # noqa: E402

from cristal import XDG_CONFIG, KWinGlass, cristal_glass_default  # noqa: E402

DATOS = os.environ.get("XDG_DATA_HOME") or os.path.expanduser("~/.local/share")
CARPETA = os.path.join(DATOS, "islaui")
NOTAS = os.path.join(CARPETA, "notas-isla.json")


def leer_notas(ruta=NOTAS):
    """Lista de notas. Un archivo dañado nunca se pisa: se aparta y se usa la copia anterior."""
    for n, candidata in enumerate((ruta, ruta + ".bak")):
        try:
            with open(candidata, encoding="utf-8") as f:
                datos = json.load(f)
            if isinstance(datos, list):
                return [x for x in datos if isinstance(x, dict)]
            raise ValueError("formato")
        except FileNotFoundError:
            continue
        except (OSError, ValueError):
            if n == 0:
                try:
                    os.replace(ruta, ruta + ".dañado")
                except OSError:
                    pass
    return []


def guardar_notas(notas, ruta=NOTAS):
    os.makedirs(os.path.dirname(ruta), exist_ok=True)
    tmp = ruta + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(notas, f, ensure_ascii=False, indent=1)
        f.flush()
        os.fsync(f.fileno())
    if os.path.exists(ruta):
        os.replace(ruta, ruta + ".bak")
    os.replace(tmp, ruta)


LETRA = os.path.join(CARPETA, "notas-isla-letra")
MAXIMO = 1024 * 1024          # un archivo más grande que esto no es una nota


def leer_texto(ruta):
    """{titulo, texto} de un archivo de texto, o {error}."""
    try:
        with open(ruta, "rb") as f:
            crudo = f.read(MAXIMO + 1)
    except OSError:
        return {"error": "No se pudo abrir el archivo."}
    if len(crudo) > MAXIMO:
        return {"error": "Ese archivo es demasiado grande (más de 1 MB)."}
    if b"\0" in crudo:
        return {"error": "Ese archivo no es de texto."}
    try:
        texto = crudo.decode("utf-8-sig")
    except UnicodeDecodeError:
        texto = crudo.decode("cp1252", "replace")
    titulo = os.path.splitext(os.path.basename(ruta))[0]
    texto = texto.replace("\r\n", "\n").replace("\r", "\n")
    for cabecera in (titulo + "\n\n", "# " + titulo + "\n\n"):
        if texto.startswith(cabecera):
            texto = texto[len(cabecera):]
            break
    return {"titulo": titulo, "texto": texto}


def escribir_texto(ruta, titulo, texto):
    if titulo:
        texto = ("# %s\n\n" if ruta.lower().endswith(".md") else "%s\n\n") % titulo + texto
    tmp = ruta + ".islaui-tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        f.write(texto if texto.endswith("\n") else texto + "\n")
    os.replace(tmp, ruta)


# ---------- notas guardadas como archivos en Documentos/Notas ----------
INDICE = os.path.join(CARPETA, "notas-isla-archivos.json")   # id de nota -> archivo que escribimos


def carpeta_notas():
    docs = QStandardPaths.writableLocation(QStandardPaths.StandardLocation.DocumentsLocation)
    return os.path.join(docs or os.path.expanduser("~/Documentos"), "Notas")


def nombre_de(titulo, texto=""):
    base = titulo.strip() or (texto.strip().splitlines() or [""])[0]
    base = "".join(c for c in base if c.isprintable() and c not in '/\\:*?"<>|')
    base = base.strip(" .")
    while len(base.encode("utf-8")) > 150:       # el sistema limita los nombres por bytes
        base = base[:-1]
    return base.rstrip(" .") or "Nota"


def huella(ruta):
    try:
        with open(ruta, "rb") as f:
            return hashlib.sha1(f.read()).hexdigest()
    except OSError:
        return ""


def leer_indice():
    try:
        with open(INDICE, encoding="utf-8") as f:
            datos = json.load(f)
        return datos if isinstance(datos, dict) else {}
    except (OSError, ValueError):
        return {}


def guardar_indice(indice):
    os.makedirs(CARPETA, exist_ok=True)
    with open(INDICE + ".tmp", "w", encoding="utf-8") as f:
        json.dump(indice, f, ensure_ascii=False)
    os.replace(INDICE + ".tmp", INDICE)


def escribir_nota(nota, previo, carpeta):
    """Escribe la nota en la carpeta y devuelve su entrada del índice.

    Nunca pisa un archivo ajeno: solo reemplaza o renombra el que escribimos
    nosotros y nadie tocó después."""
    titulo, texto = nota.get("titulo", ""), nota.get("texto", "")
    firma = hashlib.sha1((titulo + "\0" + texto).encode("utf-8")).hexdigest()
    viejo = previo.get("ruta", "") if previo else ""
    propio = bool(viejo) and huella(viejo) == previo.get("huella")
    if propio and previo.get("firma") == firma:
        return previo
    os.makedirs(carpeta, exist_ok=True)
    base = nombre_de(titulo, texto)
    ruta, n = os.path.join(carpeta, base + ".txt"), 1
    while os.path.lexists(ruta) and not (propio and ruta == viejo):
        n += 1
        ruta = os.path.join(carpeta, "%s (%d).txt" % (base, n))
    escribir_texto(ruta, titulo, texto)
    if propio and viejo != ruta:
        try:
            os.remove(viejo)                     # cambió el título: es un cambio de nombre
        except OSError:
            pass
    return {"ruta": ruta, "huella": huella(ruta), "firma": firma}


def sincronizar(notas, carpeta):
    """Mantiene al día los archivos de las notas que ya se guardaron una vez."""
    indice = leer_indice()
    antes = dict(indice)
    bien = True
    for nota in notas:
        previo = indice.get(nota.get("id"))
        if not previo:
            continue
        if not os.path.exists(previo.get("ruta", "")):
            del indice[nota["id"]]               # lo movieron o borraron: no se vuelve a crear solo
            continue
        try:
            indice[nota["id"]] = escribir_nota(nota, previo, carpeta)
        except OSError:
            bien = False
    if indice != antes:
        guardar_indice(indice)
    return bien


def enviar_isladrop(nota):
    """Deja la nota en un .txt temporal y se lo pasa a la isla. Devuelve True si la recibió."""
    carpeta = os.path.join(os.environ.get("XDG_CACHE_HOME") or os.path.expanduser("~/.cache"), "islaui", "compartir")
    os.makedirs(carpeta, mode=0o700, exist_ok=True)
    titulo, texto = nota.get("titulo", ""), nota.get("texto", "")
    ruta = os.path.join(carpeta, nombre_de(titulo, texto) + ".txt")
    escribir_texto(ruta, titulo, texto)
    r = subprocess.run(["busctl", "--user", "--timeout=5", "call", "org.kde.krunner", "/org/islaui",
                        "org.islaui.Spotlight", "Assistant", "s", "@isladrop:" + ruta],
                       capture_output=True, timeout=8)
    return r.returncode == 0


class Puente(QObject):
    def __init__(self):
        super().__init__()
        self.kwin = KWinGlass()

    @pyqtSlot(result=str)
    def cargar(self):
        return json.dumps(leer_notas())

    @pyqtSlot(str, result=bool)
    def guardar(self, texto):
        try:
            notas = json.loads(texto)
            guardar_notas(notas)
            return sincronizar(notas, carpeta_notas())
        except (OSError, ValueError):
            return False

    @pyqtSlot(str, result=bool)
    def compartir(self, texto_json):
        try:
            return enviar_isladrop(json.loads(texto_json))
        except (OSError, ValueError, subprocess.SubprocessError):
            return False

    @pyqtSlot(str, result=str)
    def guardarArchivo(self, texto_json):
        """Guarda una nota en Documentos/Notas. Devuelve el nombre del archivo, o nada."""
        try:
            nota = json.loads(texto_json)
            indice = leer_indice()
            indice[nota["id"]] = escribir_nota(nota, indice.get(nota["id"]), carpeta_notas())
            guardar_indice(indice)
        except (OSError, ValueError, KeyError):
            return ""
        return os.path.basename(indice[nota["id"]]["ruta"])

    @pyqtSlot(QUrl, result=str)
    def abrirArchivo(self, url):
        return json.dumps(leer_texto(url.toLocalFile()))

    @pyqtSlot(QUrl, str, str, result=str)
    def exportar(self, url, titulo, texto):
        """Devuelve el nombre del archivo escrito, o nada si falló."""
        ruta = url.toLocalFile()
        try:
            escribir_texto(ruta, titulo, texto)
        except OSError:
            return ""
        return os.path.basename(ruta)

    @pyqtSlot(str, result=QUrl)
    def sugerido(self, titulo):
        limpio = "".join(c for c in titulo if c not in '/\\:*?"<>|\n').strip()[:60] or "Nota"
        carpeta = QStandardPaths.writableLocation(QStandardPaths.StandardLocation.DocumentsLocation)
        return QUrl.fromLocalFile(os.path.join(carpeta or os.path.expanduser("~"), limpio + ".txt"))

    @pyqtSlot(result=int)
    def letra(self):
        try:
            with open(LETRA, encoding="utf-8") as f:
                return max(11, min(34, int(f.read())))
        except (OSError, ValueError):
            return 15

    @pyqtSlot(int)
    def guardarLetra(self, n):
        try:
            os.makedirs(CARPETA, exist_ok=True)
            with open(LETRA, "w", encoding="utf-8") as f:
                f.write(str(n))
        except OSError:
            pass

    @pyqtSlot(result=str)
    def elegido(self):
        try:
            with open(os.path.join(XDG_CONFIG, "islaui", "notas"), encoding="utf-8") as f:
                return f.read().strip()
        except OSError:
            return ""

    @pyqtSlot(str)
    def elegir(self, cual):
        if cual not in ("keep", "onenote", "isla"):
            return
        orden = "guardar" if cual == "isla" else "abrir"
        subprocess.Popen(["sh", os.path.join(HERE, "notas.sh"), orden, cual], start_new_session=True)

    @pyqtSlot(result=int)
    def vidrio(self):
        return cristal_glass_default()

    @pyqtSlot(result=bool)
    def botonesDerecha(self):
        try:
            with open(os.path.join(XDG_CONFIG, "islaui", "botones"), encoding="utf-8") as f:
                return f.read().startswith("derecha")
        except OSError:
            return False

    @pyqtSlot(QObject, int, int, int)
    def desenfocar(self, ventana, ancho, alto, radio):
        if ventana is None:
            return
        self.kwin.apply(ventana, QRect(0, 0, ancho, alto), radio, True)
        ventana.requestUpdate()      # en Wayland la zona nueva entra con el siguiente dibujo


class MenuTexto(QObject):
    """El menú contextual de Qt es genérico: se intercepta y se abre el de Isla."""

    def eventFilter(self, ventana, ev):
        if ev.type() != QEvent.Type.ContextMenu:
            return False
        pos = ev.pos()
        QMetaObject.invokeMethod(ventana, "menuEn", Q_ARG("QVariant", pos.x()), Q_ARG("QVariant", pos.y()),
                                 Q_ARG("QVariant", ev.reason() == QContextMenuEvent.Reason.Keyboard))
        return True     # el de Qt no llega a salir


def main():
    app = QGuiApplication(sys.argv)
    app.setApplicationName("Notas")
    app.setDesktopFileName("org.islaui.notas")
    app.setWindowIcon(QIcon.fromTheme("islaui-notas"))
    elegir = "--elegir" in sys.argv[1:]

    # una sola ventana: dos a la vez se pisarían las notas
    canal = "islaui-notas-%d" % os.getuid()
    candado = QLockFile(os.path.join(os.environ.get("XDG_RUNTIME_DIR") or "/tmp", canal + ".lock"))
    candado.setStaleLockTime(0)
    if not candado.tryLock(300):
        s = QLocalSocket()
        s.connectToServer(canal)
        if s.waitForConnected(1500):
            s.write(b"elegir" if elegir else b"mostrar")
            s.waitForBytesWritten(1000)
        return 0
    QLocalServer.removeServer(canal)
    servidor = QLocalServer()
    servidor.listen(canal)

    puente = Puente()
    motor = QQmlApplicationEngine()
    motor.rootContext().setContextProperty("Puente", puente)
    motor.rootContext().setContextProperty("empezarEligiendo", elegir)
    motor.load(QUrl.fromLocalFile(os.path.join(HERE, "notas_isla.qml")))
    if not motor.rootObjects():
        return 1
    ventana = motor.rootObjects()[0]
    menu = MenuTexto(ventana)
    ventana.installEventFilter(menu)

    def otro():
        s = servidor.nextPendingConnection()

        def atender():
            if bytes(s.readAll()) == b"elegir":
                ventana.setProperty("eligiendo", True)
            ventana.show()
            ventana.raise_()
            ventana.requestActivate()
        s.readyRead.connect(atender)
    servidor.newConnection.connect(otro)
    app.aboutToQuit.connect(lambda: ventana.metaObject().invokeMethod(ventana, "guardarYa"))
    QTimer.singleShot(80, lambda: ventana.metaObject().invokeMethod(ventana, "cristal"))
    return app.exec()


if __name__ == "__main__":
    sys.exit(main())
