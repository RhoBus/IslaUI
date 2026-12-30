#!/usr/bin/env python3
"""Convierte imágenes y videos desde el clic derecho (Dolphin y Archivos de Isla).

    convertir.py jpg|png|mp4 archivo…     crea la copia junto al original
    convertir.py menu poner|quitar        pone o quita las opciones del clic derecho

El original nunca se toca ni se sobrescribe nada."""
import os
import select
import shutil
import subprocess
import sys
import tempfile
from urllib.parse import quote

IMAGENES = "image/webp;image/heif;image/heic;image/avif;image/png;image/jpeg;image/bmp;image/tiff;"
VIDEOS = "video/quicktime;video/x-matroska;video/webm;video/x-msvideo;video/x-m4v;video/3gpp;"
DATOS = os.environ.get("XDG_DATA_HOME") or os.path.expanduser("~/.local/share")
MENUS = os.path.join(DATOS, "kio", "servicemenus")


# ── menú del clic derecho
def menu(poner):
    yo = os.path.abspath(__file__)
    for nombre, mimes, formatos in (("imagen", IMAGENES, ("jpg", "png")), ("video", VIDEOS, ("mp4",))):
        ruta = os.path.join(MENUS, "islaui-convertir-%s.desktop" % nombre)
        if not poner:
            if os.path.exists(ruta):
                os.remove(ruta)
            continue
        texto = ["[Desktop Entry]", "Type=Service", "MimeType=" + mimes,
                 "Actions=" + "".join(f + ";" for f in formatos), "X-KDE-Submenu=Convertir", ""]
        for f in formatos:
            texto += ["[Desktop Action %s]" % f, "Name=Convertir a " + f.upper(),
                      "Icon=" + ("image-x-generic" if nombre == "imagen" else "video-x-generic"),
                      'Exec=python3 "%s" %s %%F' % (yo, f), ""]
        os.makedirs(MENUS, exist_ok=True)
        with open(ruta, "w", encoding="utf-8") as fh:
            fh.write("\n".join(texto))
        os.chmod(ruta, 0o755)          # Plasma 6 ignora los menús sin permiso de ejecución


def avisar(titulo, texto, icono="image-x-generic"):
    if shutil.which("notify-send"):
        subprocess.run(["notify-send", "-a", "IslaUI", "-i", icono, "--", titulo, texto], check=False)
    else:
        print(titulo, "-", texto)


# ── progreso: un trabajo de KDE, como al copiar archivos (la isla lo dibuja con su barra y su botón de cancelar)
class Cancelado(Exception):
    pass


class Progreso:
    """Si no hay quien reciba trabajos (no es Plasma), «activo» queda en False y se avisa como siempre."""

    def __init__(self, total):
        self.total, self.hechos, self.ultimo = total, 0, -1
        self.activo = self.cancelado = False
        try:
            from PyQt6.QtCore import QCoreApplication, QObject, pyqtSlot
            from PyQt6.QtDBus import QDBus, QDBusConnection, QDBusMessage
            padre = self

            class Oyente(QObject):
                @pyqtSlot()
                def cancelar(self):
                    padre.cancelado = True

            self.app = QCoreApplication.instance() or QCoreApplication(sys.argv[:1])
            self.bus = QDBusConnection.sessionBus()
            m = QDBusMessage.createMethodCall("org.kde.JobViewServer", "/JobViewServer",
                                              "org.kde.JobViewServerV2", "requestView")
            m.setArguments(["org.islaui.convertir", 1,          # 1: se puede cancelar
                            {"application-display-name": "IslaUI", "application-icon-name": "video-x-generic",
                             "title": "Convirtiendo a MP4"}])
            r = self.bus.call(m, QDBus.CallMode.Block, 3000)
            if r.type() != QDBusMessage.MessageType.ReplyMessage:
                return
            ruta = r.arguments()[0]
            self.ruta = ruta.path() if hasattr(ruta, "path") else str(ruta)
            self.oyente = Oyente()
            self.bus.connect("org.kde.JobViewServer", self.ruta, "org.kde.JobViewV3", "cancelRequested",
                             self.oyente.cancelar)
            self.activo = True
        except Exception:  # noqa  (el progreso es un extra: nunca debe impedir la conversión)
            pass

    def llamar(self, metodo, *args):
        if self.activo:
            from PyQt6.QtDBus import QDBus, QDBusMessage
            m = QDBusMessage.createMethodCall("org.kde.JobViewServer", self.ruta, "org.kde.JobViewV3", metodo)
            m.setArguments(list(args))
            self.bus.call(m, QDBus.CallMode.NoBlock)

    def archivo(self, origen):
        self.llamar("update", {"descriptionLabel1": "Archivo", "descriptionValue1": origen,
                               "destUrl": "file://" + quote(os.path.dirname(origen))})

    def avance(self, parte):
        pct = int((self.hechos + max(0.0, min(0.99, parte))) * 100 / self.total)
        if pct != self.ultimo:
            self.ultimo = pct
            self.llamar("update", {"percent": pct})

    def escuchar(self):
        if self.activo:
            self.app.processEvents()
        if self.cancelado:
            raise Cancelado

    def fin(self, error=""):
        if not self.activo:
            return
        from PyQt6.QtCore import QMetaType
        from PyQt6.QtDBus import QDBusArgument
        codigo = 1 if self.cancelado else (100 if error else 0)     # 1: cancelado por el usuario
        if not codigo:
            self.llamar("update", {"percent": 100})
        self.llamar("terminate", QDBusArgument(codigo, QMetaType.Type.UInt.value), error, {})
        self.app.processEvents()


def reservar(origen, ext):
    """Archivo temporal junto al original; se publica al final con un nombre libre."""
    fd, tmp = tempfile.mkstemp(prefix=".islaui-", suffix="." + ext, dir=os.path.dirname(origen))
    os.close(fd)
    return tmp


def publicar(tmp, origen, ext):
    base = os.path.splitext(origen)[0]
    destino, n = "%s.%s" % (base, ext), 2
    while os.path.lexists(destino):
        destino, n = "%s %d.%s" % (base, n, ext), n + 1
    mascara = os.umask(0)
    os.umask(mascara)
    os.chmod(tmp, 0o666 & ~mascara)    # mkstemp crea solo para ti: permisos normales
    os.rename(tmp, destino)
    return destino


def correr(orden):
    try:
        return subprocess.run(orden, stdin=subprocess.DEVNULL, capture_output=True).returncode == 0
    except OSError:
        return False


# ── imágenes
def imagen(origen, ext):
    from PyQt6.QtCore import Qt
    from PyQt6.QtGui import QImage, QImageReader, QPainter

    def leer(ruta):
        lector = QImageReader(ruta)
        lector.setAutoTransform(True)          # las fotos del móvil vienen giradas por metadatos
        lector.setDecideFormatFromContent(True)
        return lector.read()

    img = leer(origen)
    if img.isNull():                           # sin soporte en Qt (p. ej. HEIC): se intenta con otras
        with tempfile.TemporaryDirectory() as d:
            paso = os.path.join(d, "paso.png")
            for orden in (["heif-convert", origen, paso], ["heif-dec", origen, paso],
                          ["magick", origen + "[0]", "-auto-orient", paso]):
                if shutil.which(orden[0]) and correr(orden) and os.path.exists(paso):
                    img = leer(paso)
                    break
    if img.isNull():
        raise RuntimeError("Falta soporte para este formato"
                           + (" (HEIC: instala libheif)" if origen.lower().endswith((".heic", ".heif")) else ""))
    if ext == "jpg" and img.hasAlphaChannel():  # JPG no tiene transparencia: fondo blanco
        fondo = QImage(img.size(), QImage.Format.Format_RGB32)
        fondo.fill(Qt.GlobalColor.white)
        p = QPainter(fondo)
        p.drawImage(0, 0, img)
        p.end()
        img = fondo
    tmp = reservar(origen, ext)
    try:
        if not img.save(tmp, "JPEG" if ext == "jpg" else "PNG", 92 if ext == "jpg" else -1):
            raise RuntimeError("No se pudo guardar")
        return publicar(tmp, origen, ext)
    finally:
        if os.path.exists(tmp):
            os.remove(tmp)


# ── videos
def codec(origen, pista):
    r = subprocess.run(["ffprobe", "-v", "error", "-select_streams", pista, "-show_entries", "stream=codec_name",
                        "-of", "csv=p=0", "file:" + origen], capture_output=True, text=True)
    return r.stdout.strip().split("\n")[0].strip(",")


def duracion(origen):
    r = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0",
                        "file:" + origen], capture_output=True, text=True)
    try:
        return float(r.stdout.strip())
    except ValueError:
        return 0.0


def convertir_video(orden, segundos, progreso):
    """Ejecuta ffmpeg leyendo cuánto lleva; se puede cancelar en cualquier momento."""
    orden = orden[:1] + ["-progress", "pipe:1", "-nostats"] + orden[1:]
    try:
        p = subprocess.Popen(orden, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
    except OSError:
        return False
    resto = b""
    try:
        while True:
            progreso.escuchar()
            if not select.select([p.stdout], [], [], 0.2)[0]:
                continue
            trozo = os.read(p.stdout.fileno(), 4096)
            if not trozo:
                break
            *lineas, resto = (resto + trozo).split(b"\n")
            for linea in lineas:
                clave, _, valor = linea.partition(b"=")
                if clave == b"out_time_us" and segundos > 0 and valor.isdigit():
                    progreso.avance(int(valor) / 1e6 / segundos)
        return p.wait() == 0
    finally:
        if p.poll() is None:
            p.kill()
        p.wait()
        p.stdout.close()


def video(origen, progreso):
    if not shutil.which("ffmpeg") or not shutil.which("ffprobe"):
        raise RuntimeError("Falta ffmpeg: instálalo desde tu distribución")
    v, a = codec(origen, "v:0"), codec(origen, "a:0")
    if not v:
        raise RuntimeError("No parece un video")
    progreso.archivo(origen)
    segundos = duracion(origen)
    tmp = reservar(origen, "mp4")
    base = ["ffmpeg", "-nostdin", "-v", "error", "-y", "-i", "file:" + origen,
            "-map", "0:v:0", "-map", "0:a:0?", "-map_metadata", "0", "-movflags", "+faststart"]
    audio = ["-c:a", "copy"] if a in ("aac", "mp3", "") else ["-c:a", "aac", "-b:a", "160k"]
    try:
        # ya viene en H.264: solo se cambia el envoltorio (al instante y sin perder calidad)
        intentos = [(["-c:v", "copy"], "")] if v == "h264" else []
        lista = subprocess.run(["ffmpeg", "-hide_banner", "-encoders"], capture_output=True, text=True).stdout
        for nombre, opciones in (("libx264", ["-preset", "veryfast", "-crf", "21"]), ("libopenh264", ["-b:v", "8M"])):
            if " %s " % nombre in lista:
                intentos.append((["-c:v", nombre, "-pix_fmt", "yuv420p"] + opciones, ""))
        if v == "hevc":                        # sin códec para rehacerlo: se copia tal cual
            intentos.append((["-c:v", "copy", "-tag:v", "hvc1"], "sigue en HEVC, sin recodificar"))
        for opciones, nota in intentos:
            if convertir_video(base + opciones + audio + [tmp], segundos, progreso):
                return publicar(tmp, origen, "mp4"), nota
        raise RuntimeError("A tu ffmpeg le faltan códecs para este video")
    finally:
        if os.path.exists(tmp):
            os.remove(tmp)


def main(args):
    if args[:1] == ["menu"] and args[1:2] in (["poner"], ["quitar"]):
        menu(args[1] == "poner")
        return 0
    if len(args) < 2 or args[0] not in ("jpg", "png", "mp4"):
        print(__doc__)
        return 2
    ext, rutas = args[0], [os.path.abspath(r) for r in args[1:]]
    es_video = ext == "mp4"
    icono = "video-x-generic" if es_video else "image-x-generic"
    ya = {"jpg": (".jpg", ".jpeg"), "png": (".png",), "mp4": (".mp4",)}[ext]
    progreso = None
    if es_video:
        pendientes = sum(not r.lower().endswith(ya) for r in rutas)
        if pendientes:
            progreso = Progreso(pendientes)
            if not progreso.activo:
                avisar("Convirtiendo a MP4", "Te aviso cuando termine.", icono)
    else:
        os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
        from PyQt6.QtGui import QGuiApplication
        app = QGuiApplication(sys.argv[:1])   # noqa: F841  (carga los lectores de imagen)
    hechos, fallos, notas, iguales = [], [], [], 0
    for ruta in rutas:
        if ruta.lower().endswith(ya):
            iguales += 1
            continue
        try:
            if es_video:
                destino, nota = video(ruta, progreso)
                if nota:
                    notas.append(nota)
            else:
                destino = imagen(ruta, ext)
            hechos.append(destino)
        except Cancelado:
            break
        except Exception as e:  # noqa  (un archivo malo no detiene a los demás)
            fallos.append("%s: %s" % (os.path.basename(ruta), e))
        if progreso:
            progreso.hechos += 1
    if progreso:
        progreso.fin(fallos[0] if fallos and not hechos else "")
        if progreso.cancelado:
            return 1
    if hechos:
        texto = os.path.basename(hechos[0]) if len(hechos) == 1 else "%d archivos" % len(hechos)
        if notas:
            texto += " (%s)" % notas[0]
        avisar("Convertido a " + ext.upper(), texto, icono)
    if fallos:
        avisar("No se pudo convertir" if not hechos else "Algunos no se convirtieron", "\n".join(fallos[:3]), "dialog-warning")
    if iguales and not hechos and not fallos:
        avisar("No hizo falta", "Ya está en " + ext.upper() + ".", icono)
    return 1 if fallos else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
