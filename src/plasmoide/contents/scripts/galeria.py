#!/usr/bin/env python3
# Fotos para «Fotos de Isla» y los widgets.
#   lista | fotos <origen en base64> | favorita <ruta en base64>
#   miniaturas | papelera | restaurar <ruta en la papelera, en base64>
import base64, hashlib, json, os, random, shutil, subprocess, sys, time, urllib.parse

HOME = os.path.expanduser("~")
CFG = (os.environ.get("XDG_CONFIG_HOME") or HOME + "/.config") + "/islaui"
FAV = CFG + "/favoritas.json"
EXT = (".jpg", ".jpeg", ".png", ".webp", ".gif")
VID = (".mp4", ".mkv", ".webm", ".mov", ".m4v")
MINI = (os.environ.get("XDG_CACHE_HOME") or HOME + "/.cache") + "/islaui/miniaturas"
TRASH = (os.environ.get("XDG_DATA_HOME") or HOME + "/.local/share") + "/Trash"


def pictures():
    try:
        d = subprocess.run(["xdg-user-dir", "PICTURES"], capture_output=True, text=True).stdout.strip()
    except OSError:
        d = ""
    if not d or os.path.realpath(d) == os.path.realpath(HOME):
        d = HOME + "/Pictures"
    return d


def videos():
    try:
        d = subprocess.run(["xdg-user-dir", "VIDEOS"], capture_output=True, text=True).stdout.strip()
    except OSError:
        d = ""
    if not d or os.path.realpath(d) == os.path.realpath(HOME):
        d = HOME + "/Videos"
    return d


def mini(path, mtime):
    return MINI + "/" + hashlib.sha1(("%s|%d" % (path, mtime)).encode()).hexdigest() + ".jpg"


def walk(root, depth=4, limit=4000, ext=EXT):
    n = 0
    for base, dirs, files in os.walk(root):
        dirs[:] = [] if base[len(root):].count(os.sep) >= depth else sorted(d for d in dirs if not d.startswith("."))
        for f in files:
            if f.lower().endswith(ext) and not f.startswith("."):
                yield os.path.join(base, f)
                n += 1
                if n >= limit:
                    return


def shot(path):
    low = path.lower()
    return "captura" in low or "screenshot" in low


def favs():
    try:
        with open(FAV) as f:
            return [p for p in json.load(f) if os.path.exists(p)]
    except (OSError, ValueError):
        return []


def library():
    """Fotos y videos, sin repetir; cada uno con la carpeta (álbum) donde está."""
    fav, seen, items = set(favs()), set(), []
    for root, ext in ((pictures(), EXT + VID), (videos(), VID)):
        for p in walk(root, ext=ext):
            try:
                st = os.stat(p)
            except OSError:
                continue
            key = os.path.realpath(p)
            if key in seen:
                continue
            seen.add(key)
            rel = os.path.relpath(os.path.dirname(p), root)
            v = p.lower().endswith(VID)
            item = {"p": p, "m": int(st.st_mtime), "s": st.st_size, "a": "" if rel == "." else rel,
                    "c": shot(p), "f": p in fav, "v": v}
            if v:
                m = mini(p, int(st.st_mtime))
                item["t"] = m if os.path.exists(m) else ""
            items.append(item)
    items.sort(key=lambda x: -x["m"])
    return items


def thumbnails(limit=80):
    """Saca un cuadro de cada video que aún no tiene miniatura; devuelve cuántas hizo."""
    tool = shutil.which("ffmpegthumbnailer") or shutil.which("ffmpeg")
    if not tool:
        return 0
    os.makedirs(MINI, exist_ok=True)
    made, end = 0, time.time() + 60
    for x in library():
        if not x["v"] or x["t"]:
            continue
        if made >= limit or time.time() > end:
            break
        out = mini(x["p"], x["m"])
        if tool.endswith("ffmpegthumbnailer"):
            cmd = [tool, "-i", x["p"], "-o", out, "-s", "512"]
        else:
            cmd = [tool, "-v", "error", "-y", "-i", x["p"], "-frames:v", "1", "-vf", "scale=512:-2", out]
        try:
            subprocess.run(cmd, capture_output=True, timeout=20)
        except (OSError, subprocess.TimeoutExpired):
            continue
        made += os.path.exists(out)
    return made


def trashed():
    """Lo que hay en la papelera y salió de Imágenes o Videos."""
    roots = tuple(os.path.join(r, "") for r in (pictures(), videos()))
    items = []
    try:
        names = os.listdir(TRASH + "/info")
    except OSError:
        return items
    for n in names:
        if not n.endswith(".trashinfo"):
            continue
        p = TRASH + "/files/" + n[:-len(".trashinfo")]
        where, when = "", ""
        try:
            with open(TRASH + "/info/" + n, errors="replace") as f:
                for line in f:
                    if line.startswith("Path="):
                        where = urllib.parse.unquote(line[5:].strip())
                    elif line.startswith("DeletionDate="):
                        when = line[13:].strip()
            st = os.stat(p)
        except OSError:
            continue
        if not where.startswith(roots) or not where.lower().endswith(EXT + VID):
            continue
        try:
            t = int(time.mktime(time.strptime(when, "%Y-%m-%dT%H:%M:%S")))
        except ValueError:
            t = int(st.st_mtime)
        v = where.lower().endswith(VID)
        item = {"p": p, "m": t, "s": st.st_size, "a": "", "c": False, "f": False, "v": v}
        if v:
            m = mini(where, int(st.st_mtime))
            item["t"] = m if os.path.exists(m) else ""
        items.append(item)
    items.sort(key=lambda x: x["m"], reverse=True)
    return items


def restore(path):
    """Devuelve un archivo de la papelera a su sitio, sin pisar nada."""
    if os.path.dirname(path) != TRASH + "/files":
        return
    info = TRASH + "/info/" + os.path.basename(path) + ".trashinfo"
    try:
        with open(info, errors="replace") as f:
            where = next(urllib.parse.unquote(l[5:].strip()) for l in f if l.startswith("Path="))
    except (OSError, StopIteration):
        return
    base, ext = os.path.splitext(where)
    n = 1
    while os.path.lexists(where):
        n += 1
        where = "%s (restaurada %d)%s" % (base, n, ext)
    os.makedirs(os.path.dirname(where), exist_ok=True)
    shutil.move(path, where)
    os.remove(info)


def arg(i):
    return base64.b64decode(sys.argv[i]).decode() if len(sys.argv) > i else ""


cmd = sys.argv[1] if len(sys.argv) > 1 else "lista"
if cmd == "lista":
    print(json.dumps(library()))
elif cmd == "miniaturas":
    print(thumbnails())
elif cmd == "papelera":
    print(json.dumps(trashed()))
elif cmd == "restaurar":
    restore(arg(2))
elif cmd == "fotos":
    src = arg(2)
    if src == "fav":
        found = favs()
    elif src.startswith("dir:"):
        found = list(walk(src[4:], 2, 600)) if os.path.realpath(src[4:]) != os.path.realpath(HOME) else []
    elif src.startswith("files:"):
        found = [p for p in src[6:].split("\n") if os.path.exists(p)]
    else:
        found = [p for p in walk(pictures()) if not shot(p)]
    random.shuffle(found)
    print(json.dumps(found[:200]))
elif cmd == "favorita":
    p, fav = arg(2), favs()
    fav.remove(p) if p in fav else fav.append(p)
    os.makedirs(CFG, exist_ok=True)
    with open(FAV + ".nuevo", "w") as f:
        json.dump(fav, f)
    os.replace(FAV + ".nuevo", FAV)
