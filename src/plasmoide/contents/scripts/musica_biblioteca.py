# Biblioteca de Música de Isla: lee las etiquetas y portadas de tus canciones sin depender de nada
# más que Python. Todo se queda en tu equipo.
import base64
import hashlib
import json
import os
import struct
from urllib.parse import quote

EXTENSIONES = (".mp3", ".m4a", ".mp4", ".aac", ".flac", ".ogg", ".oga", ".opus", ".wav")
CACHE = os.path.join(os.environ.get("XDG_CACHE_HOME") or os.path.expanduser("~/.cache"), "islaui")
PORTADAS = os.path.join(CACHE, "musica-portadas")
INDICE = os.path.join(CACHE, "musica-indice.json")
DATOS = os.path.join(os.environ.get("XDG_DATA_HOME") or os.path.expanduser("~/.local/share"), "islaui", "musica.json")
TOPE = 24 * 1024 * 1024          # ni una etiqueta ni una portada legítima pasa de esto


def url_de(ruta):
    return "file://" + quote(os.path.abspath(ruta))


# ---------- ID3 (mp3, y algunos aac) ----------
def _sync(b):
    return (b[0] & 127) << 21 | (b[1] & 127) << 14 | (b[2] & 127) << 7 | (b[3] & 127)


def _texto(datos):
    if not datos:
        return ""
    cod = {0: "latin-1", 1: "utf-16", 2: "utf-16-be", 3: "utf-8"}.get(datos[0], "latin-1")
    return datos[1:].decode(cod, "replace").split("\0")[0].strip()


def _apic(datos, viejo):
    cod = datos[0]
    i = 4 if viejo else datos.index(b"\0", 1) + 1     # formato de imagen (v2.2) o tipo MIME
    i += 1                                             # tipo de imagen
    if cod in (1, 2):                                  # descripción en UTF-16: termina en dos ceros
        while i + 1 < len(datos) and datos[i:i + 2] != b"\0\0":
            i += 2
        return datos[i + 2:]
    return datos[datos.index(b"\0", i) + 1:]


def _id3(f, info):
    """Lee la cabecera ID3v2 y devuelve dónde empieza el audio."""
    f.seek(0)
    cab = f.read(10)
    if cab[:3] != b"ID3":
        return 0
    ver, banderas, total = cab[3], cab[5], _sync(cab[6:10])
    cuerpo = f.read(min(total, TOPE))
    if banderas & 0x80 and ver < 4:
        cuerpo = cuerpo.replace(b"\xff\x00", b"\xff")
    i = 0
    if banderas & 0x40 and ver > 2 and len(cuerpo) > 4:
        i = _sync(cuerpo[:4]) if ver == 4 else struct.unpack(">I", cuerpo[:4])[0] + 4
    nombres = {"TIT2": "t", "TPE1": "a", "TALB": "al", "TPE2": "aa", "TRCK": "n",
               "TT2": "t", "TP1": "a", "TAL": "al", "TP2": "aa", "TRK": "n"}
    lc, lt = (3, 3) if ver == 2 else (4, 4)
    cabeza = 6 if ver == 2 else 10
    while i + cabeza <= len(cuerpo):
        nombre = cuerpo[i:i + lc]
        if nombre[:1] == b"\0":
            break
        if ver == 2:
            largo = int.from_bytes(cuerpo[i + 3:i + 6], "big")
        elif ver == 4:
            largo = _sync(cuerpo[i + 4:i + 8])
        else:
            largo = struct.unpack(">I", cuerpo[i + lc:i + lc + lt])[0]
        datos = cuerpo[i + cabeza:i + cabeza + largo]
        i += cabeza + largo
        clave = nombre.decode("latin-1")
        try:
            if clave in nombres:
                info[nombres[clave]] = _texto(datos)
            elif clave in ("APIC", "PIC") and "img" not in info:
                info["img"] = _apic(datos, clave == "PIC")
        except (ValueError, IndexError):
            pass
    return 10 + total + (10 if banderas & 0x10 else 0)


def _duracion_mp3(f, inicio, tam):
    f.seek(inicio)
    b = f.read(8192)
    for i in range(len(b) - 4):
        if b[i] != 0xFF or b[i + 1] & 0xE0 != 0xE0:
            continue
        ver, capa = (b[i + 1] >> 3) & 3, (b[i + 1] >> 1) & 3
        br, sr = b[i + 2] >> 4, (b[i + 2] >> 2) & 3
        if ver == 1 or capa != 1 or br in (0, 15) or sr == 3:
            continue
        mpeg1 = ver == 3
        kbps = ((32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320) if mpeg1
                else (8, 16, 24, 32, 40, 48, 56, 64, 80, 96, 112, 128, 144, 160))[br - 1]
        hz = (44100, 48000, 32000)[sr] // {3: 1, 2: 2, 0: 4}[ver]
        muestras = 1152 if mpeg1 else 576
        for marca in (b"Xing", b"Info"):
            x = b.find(marca, i, i + 64)
            if x >= 0 and b[x + 7] & 1:
                return int(struct.unpack(">I", b[x + 8:x + 12])[0] * muestras * 1000 / hz)
        return int((tam - inicio - i) * 8 / kbps)
    return 0


# ---------- Vorbis (flac, ogg, opus) ----------
def _vorbis(datos, info):
    nombres = {"title": "t", "artist": "a", "album": "al", "albumartist": "aa", "tracknumber": "n"}
    i = 4 + struct.unpack("<I", datos[:4])[0]
    cuantos = struct.unpack("<I", datos[i:i + 4])[0]
    i += 4
    for _ in range(min(cuantos, 500)):
        largo = struct.unpack("<I", datos[i:i + 4])[0]
        linea = datos[i + 4:i + 4 + largo]
        i += 4 + largo
        clave, _igual, valor = linea.partition(b"=")
        clave = clave.decode("ascii", "replace").lower()
        if clave in nombres:
            info.setdefault(nombres[clave], valor.decode("utf-8", "replace").strip())
        elif clave == "metadata_block_picture" and "img" not in info:
            info["img"] = _imagen_flac(base64.b64decode(valor))


def _imagen_flac(d):
    i = 4
    i += 4 + struct.unpack(">I", d[i:i + 4])[0]        # tipo MIME
    i += 4 + struct.unpack(">I", d[i:i + 4])[0]        # descripción
    i += 16                                            # tamaño y colores
    largo = struct.unpack(">I", d[i:i + 4])[0]
    return d[i + 4:i + 4 + largo]


def _flac(f, info):
    inicio = _id3(f, info)
    f.seek(inicio)
    if f.read(4) != b"fLaC":
        return
    while True:
        cab = f.read(4)
        if len(cab) < 4:
            return
        tipo, largo = cab[0] & 127, int.from_bytes(cab[1:], "big")
        if tipo == 0:
            d = f.read(largo)
            v = int.from_bytes(d[10:18], "big")
            hz, total = v >> 44, v & (1 << 36) - 1
            if hz:
                info["d"] = total * 1000 // hz
        elif tipo == 4:
            _vorbis(f.read(largo), info)
        elif tipo == 6 and "img" not in info:
            info["img"] = _imagen_flac(f.read(largo))
        else:
            f.seek(largo, 1)
        if cab[0] & 128:
            return


def _ogg(f, info, tam):
    paquetes, actual, leido = [], b"", 0
    while len(paquetes) < 2 and leido < TOPE:
        cab = f.read(27)
        if len(cab) < 27 or cab[:4] != b"OggS":
            break
        tabla = f.read(cab[26])
        for n in tabla:
            actual += f.read(n)
            leido += n
            if n < 255:
                paquetes.append(actual)
                actual = b""
    if len(paquetes) < 2:
        return
    hz, salto = 0, 0
    if paquetes[0][:7] == b"\x01vorbis":
        hz = struct.unpack("<I", paquetes[0][12:16])[0]
        _vorbis(paquetes[1][7:], info)
    elif paquetes[0][:8] == b"OpusHead":
        hz, salto = 48000, struct.unpack("<H", paquetes[0][10:12])[0]
        _vorbis(paquetes[1][8:], info)
    f.seek(max(0, tam - 65536))
    cola = f.read()
    x = cola.rfind(b"OggS")
    if hz and x >= 0 and x + 14 <= len(cola):
        info["d"] = max(0, struct.unpack("<q", cola[x + 6:x + 14])[0] - salto) * 1000 // hz


# ---------- MP4 (m4a) ----------
def _cajas(f, fin):
    while f.tell() + 8 <= fin:
        ini = f.tell()
        largo, tipo = struct.unpack(">I4s", f.read(8))
        if largo == 1:
            largo = struct.unpack(">Q", f.read(8))[0]
        elif largo == 0:
            largo = fin - ini
        if largo < 8:
            return
        yield tipo, f.tell(), ini + largo
        f.seek(ini + largo)


def _mp4(f, info, fin):
    for tipo, cuerpo, hasta in _cajas(f, fin):
        if tipo in (b"moov", b"udta", b"ilst"):
            _mp4(f, info, hasta)
        elif tipo == b"meta":
            f.seek(cuerpo + 4)
            _mp4(f, info, hasta)
        elif tipo == b"mvhd":
            d = f.read(32)
            esc, dur = struct.unpack(">IQ", d[20:32]) if d[0] == 1 else struct.unpack(">II", d[12:20])
            if esc:
                info["d"] = dur * 1000 // esc
        elif tipo in (b"\xa9nam", b"\xa9ART", b"\xa9alb", b"aART", b"trkn", b"covr") and hasta - cuerpo < TOPE:
            d = f.read(hasta - cuerpo)[16:]            # cabecera de la caja «data»
            if tipo == b"covr":
                info["img"] = d
            elif tipo == b"trkn" and len(d) >= 4:
                info["n"] = str(struct.unpack(">H", d[2:4])[0])
            else:
                clave = {b"\xa9nam": "t", b"\xa9ART": "a", b"\xa9alb": "al", b"aART": "aa"}.get(tipo)
                if clave:
                    info[clave] = d.decode("utf-8", "replace").strip()


def etiquetas(ruta):
    """{t, a, al, aa, n, d(ms), img(bytes)}: solo lo que se pueda leer."""
    info = {}
    ext = os.path.splitext(ruta)[1].lower()
    try:
        tam = os.path.getsize(ruta)
        with open(ruta, "rb") as f:
            if ext in (".mp3", ".aac"):
                inicio = _id3(f, info)
                if ext == ".mp3":
                    info["d"] = _duracion_mp3(f, inicio, tam)
            elif ext == ".flac":
                _flac(f, info)
            elif ext in (".ogg", ".oga", ".opus"):
                _ogg(f, info, tam)
            elif ext in (".m4a", ".mp4"):
                _mp4(f, info, tam)
            elif ext == ".wav" and f.read(12)[8:] == b"WAVE":
                bps = 0
                while True:
                    cab = f.read(8)
                    if len(cab) < 8:
                        break
                    largo = struct.unpack("<I", cab[4:])[0]
                    if cab[:4] == b"fmt ":
                        bps = struct.unpack("<I", f.read(largo)[8:12])[0]
                    elif cab[:4] == b"data":
                        info["d"] = largo * 1000 // bps if bps else 0
                        break
                    else:
                        f.seek(largo + largo % 2, 1)
    except (OSError, ValueError, IndexError, struct.error, KeyError, RecursionError):
        pass                                            # un archivo raro se queda con su nombre
    return info


def _portada(img):
    if not img or len(img) < 32:
        return ""
    ext = ".png" if img[:4] == b"\x89PNG" else ".gif" if img[:4] == b"GIF8" else ".jpg"
    ruta = os.path.join(PORTADAS, hashlib.sha1(img).hexdigest() + ext)
    if not os.path.exists(ruta):
        os.makedirs(PORTADAS, exist_ok=True)
        with open(ruta, "wb") as f:
            f.write(img)
    return url_de(ruta)


def _portada_de_carpeta(carpeta, vistas):
    if carpeta not in vistas:
        vistas[carpeta] = ""
        try:
            for n in sorted(os.listdir(carpeta)):
                base, ext = os.path.splitext(n.lower())
                if base in ("cover", "folder", "front", "portada", "album") and ext in (".jpg", ".jpeg", ".png", ".webp"):
                    vistas[carpeta] = url_de(os.path.join(carpeta, n))
                    break
        except OSError:
            pass
    return vistas[carpeta]


CARATULAS = ("animada", "cover", "folder", "front", "portada", "album")


def animada(ruta):
    """La carátula en movimiento que hayas puesto junto a la canción: «canción».gif/.webp/.webm,
    o en su carpeta «cover» (también animada, folder, portada…) .gif/.webp/.mp4/.webm/.mov."""
    carpeta = os.path.dirname(ruta)
    propio = os.path.splitext(os.path.basename(ruta))[0].lower()
    try:
        nombres = {n.lower(): n for n in os.listdir(carpeta)}
    except OSError:
        return ""
    for base, extensiones in [(propio, (".gif", ".webp", ".webm"))] + [(c, (".mp4", ".webm", ".mov", ".gif", ".webp")) for c in CARATULAS]:
        for ext in extensiones:
            if base + ext in nombres:
                return url_de(os.path.join(carpeta, nombres[base + ext]))
    return ""


def cancion(ruta, vistas):
    e = etiquetas(ruta)
    nombre = os.path.splitext(os.path.basename(ruta))[0]
    num = str(e.get("n", "")).split("/")[0]
    return {"p": ruta, "u": url_de(ruta),
            "t": e.get("t") or nombre,
            "a": e.get("a") or "Artista desconocido",
            "al": e.get("al") or os.path.basename(os.path.dirname(ruta)),
            "aa": e.get("aa") or e.get("a") or "Artista desconocido",
            "n": int(num) if num.isdigit() else 0,
            "d": e.get("d", 0),
            "c": _portada(e.get("img")) or _portada_de_carpeta(os.path.dirname(ruta), vistas)}


def firma(carpetas):
    """Huella barata (nombres, tamaños y fechas) para notar canciones nuevas, borradas o a medio copiar."""
    todo = []
    for carpeta in carpetas:
        for raiz, subs, archivos in os.walk(carpeta):
            subs[:] = [s for s in subs if not s.startswith(".")]
            for n in archivos:
                if n.lower().endswith(EXTENSIONES) and not n.startswith("."):
                    try:
                        st = os.stat(os.path.join(raiz, n))
                    except OSError:
                        continue
                    todo.append((raiz, n, st.st_size, st.st_mtime_ns))
    return hash(tuple(sorted(todo)))


def escanear(carpetas, sueltas=()):
    """Lista de canciones de las carpetas. Lo que no cambió no se vuelve a leer."""
    try:
        with open(INDICE, encoding="utf-8") as f:
            antes = json.load(f)
    except (OSError, ValueError):
        antes = {}
    rutas, hechas = [], set()
    for carpeta in carpetas:
        for raiz, subs, archivos in os.walk(carpeta):
            subs[:] = [s for s in subs if not s.startswith(".")]
            rutas += [os.path.join(raiz, n) for n in archivos
                      if n.lower().endswith(EXTENSIONES) and not n.startswith(".")
                      and os.path.splitext(n.lower())[0] not in CARATULAS[:5]]   # «cover.mp4» no es canción
    despues, salida, vistas = {}, [], {}
    for ruta in rutas + list(sueltas):
        if ruta in hechas:
            continue
        hechas.add(ruta)
        try:
            st = os.stat(ruta)
        except OSError:
            continue
        sello = [int(st.st_mtime), st.st_size]
        v = antes.get(ruta)
        c = v[1] if v and v[0] == sello else None
        if c is None or (c["c"].startswith("file://" + quote(PORTADAS)) and not os.path.isdir(PORTADAS)):
            c = cancion(ruta, vistas)
        despues[ruta] = [sello, c]
        salida.append(c)
    try:
        os.makedirs(CACHE, exist_ok=True)
        with open(INDICE + ".tmp", "w", encoding="utf-8") as f:
            json.dump(despues, f, ensure_ascii=False)
        os.replace(INDICE + ".tmp", INDICE)
    except OSError:
        pass
    salida.sort(key=lambda c: (c["t"].casefold(), c["p"]))
    return salida


# ---------- lo tuyo: carpetas, favoritos, listas y por dónde ibas ----------
def leer_datos(carpeta_musica):
    base = {"carpetas": [carpeta_musica], "sueltas": [], "favoritos": [], "listas": {}, "volumen": 0.8,
            "aleatorio": False, "repetir": 0, "ultima": "", "vista_grande": "inmersiva"}
    try:
        with open(DATOS, encoding="utf-8") as f:
            d = json.load(f)
        base.update({k: v for k, v in d.items() if k in base and isinstance(v, type(base[k])) or k == "volumen"})
    except FileNotFoundError:
        pass
    except (OSError, ValueError, AttributeError):
        try:
            os.replace(DATOS, DATOS + ".dañado")        # nunca se pisan tus listas
        except OSError:
            pass
    return base


def guardar_datos(d):
    os.makedirs(os.path.dirname(DATOS), exist_ok=True)
    with open(DATOS + ".tmp", "w", encoding="utf-8") as f:
        json.dump(d, f, ensure_ascii=False, indent=1)
    os.replace(DATOS + ".tmp", DATOS)
