#!/usr/bin/env python3
# Bandeja del sistema (StatusNotifierItem) para Dynamic Island, solo con busctl + Python estándar.
#   tray.py list
#   tray.py menu  <servicio> <ruta-menu>
#   tray.py act   <servicio> <ruta-item> <Activate|SecondaryActivate|ContextMenu>
#   tray.py click <servicio> <ruta-menu> <id>
import sys, os, re, glob, json, subprocess, hashlib, struct, zlib

def bus(*args, timeout=3):
    try:
        r = subprocess.run(["busctl", "--user", "--json=short", *args], capture_output=True, text=True, timeout=timeout)
        if r.returncode != 0 or not r.stdout.strip():
            return None
        return json.loads(r.stdout)
    except Exception:
        return None

def clean(s):
    return str(s).replace("\t", " ").replace("\n", " ").replace("\r", " ")

def png_from_argb(w, h, data):
    raw = bytearray()
    for y in range(h):
        raw.append(0)
        row = data[y * w * 4:(y + 1) * w * 4]
        for i in range(0, len(row), 4):
            a, r, g, b = row[i], row[i + 1], row[i + 2], row[i + 3]
            raw += bytes((r, g, b, a))
    def chunk(t, d):
        c = struct.pack(">I", len(d)) + t + d
        return c + struct.pack(">I", zlib.crc32(t + d) & 0xffffffff)
    return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)) \
        + chunk(b"IDAT", zlib.compress(bytes(raw), 6)) + chunk(b"IEND", b"")

def cache_dir():
    d = os.path.join(os.environ.get("XDG_RUNTIME_DIR") or "/tmp", "dynamic-island-tray")
    os.makedirs(d, exist_ok=True)
    return d

def pixmap_file(pm):
    # pm: lista de [w, h, [bytes]] -> la más grande
    best = None
    for e in pm or []:
        try:
            w, h, d = e
            if w > 0 and h > 0 and len(d) >= w * h * 4 and (best is None or w * h > best[0] * best[1]):
                best = (w, h, bytes(d))
        except Exception:
            pass
    if not best:
        return ""
    w, h, d = best
    f = os.path.join(cache_dir(), hashlib.md5(d).hexdigest() + ".png")
    if not os.path.exists(f):
        with open(f, "wb") as fh:
            fh.write(png_from_argb(w, h, d))
    return f

def split_item(s):
    if "/" in s:
        i = s.index("/")
        return s[:i], s[i:]
    return s, "/StatusNotifierItem"

def val(props, k, default=""):
    v = props.get(k)
    return v.get("data", default) if isinstance(v, dict) else default

def theme_file(name):
    # la búsqueda recorre carpetas enteras: se hace una vez por icono y sesión
    memo = os.path.join(cache_dir(), "iconos.json")
    try:
        with open(memo) as fh:
            known = json.load(fh)
    except Exception:
        known = {}
    found = known.get(name)
    if found is None or (found and not os.path.exists(found)):
        found = known[name] = search_theme(name)
        try:
            tmp = "%s.%d" % (memo, os.getpid())
            with open(tmp, "w") as fh:
                json.dump(known, fh)
            os.replace(tmp, memo)
        except OSError:
            pass
    return found

def search_theme(name):
    # ruta del icono del tema (se prefiere la variante simbólica, de un solo color)
    home = os.path.expanduser("~")
    roots = [home + "/.local/share/icons", "/usr/share/icons", "/var/lib/flatpak/exports/share/icons",
             home + "/.local/share/flatpak/exports/share/icons"]
    best, score = "", -1
    for want, pts in ((name + "-symbolic", 100000), (name, 0)):
        for root in roots:
            for theme in ("breeze", "hicolor", "Adwaita"):
                base = os.path.join(root, theme)
                for f in glob.glob(base + "/**/" + glob.escape(want) + ".*", recursive=True):
                    if not f.endswith((".svg", ".png")):
                        continue
                    nums = [int(n) for n in re.findall(r"(?<![0-9])([0-9]{2,3})(?![0-9])", f[len(base):])]
                    sc = pts + (999 if f.endswith(".svg") else max(nums or [0])) + (500 if "/status/" in f else 0)
                    if sc > score:
                        best, score = f, sc
        if best:
            return best
    for f in ("/usr/share/pixmaps/%s.png" % name, "/usr/share/pixmaps/%s.svg" % name):
        if os.path.exists(f):
            return f
    return ""

def cmd_list():
    r = bus("get-property", "org.kde.StatusNotifierWatcher", "/StatusNotifierWatcher",
            "org.kde.StatusNotifierWatcher", "RegisteredStatusNotifierItems")
    items = []
    for e in (r or {}).get("data") or []:
        if isinstance(e, list): items += e
        elif isinstance(e, str): items.append(e)
    for it in items:
        svc, path = split_item(it)
        g = bus("call", svc, path, "org.freedesktop.DBus.Properties", "GetAll", "s", "org.kde.StatusNotifierItem")
        if not g:
            g = bus("call", svc, path, "org.freedesktop.DBus.Properties", "GetAll", "s", "org.ayatana.StatusNotifierItem")
        if not g:
            continue
        p = (g.get("data") or [{}])[0]
        if val(p, "Status") == "Passive":
            continue
        name = val(p, "IconName")
        theme = val(p, "IconThemePath")
        ifile = ""
        if name.startswith("/"):
            ifile = name
        else:
            if theme and name:
                for ext in (".svg", ".png"):
                    c = os.path.join(theme, name + ext)
                    if os.path.exists(c):
                        ifile = c
                        break
            if not ifile:
                ifile = pixmap_file(val(p, "IconPixmap", []))
        glyph = (theme_file(name) if name and not name.startswith("/") else "") or ifile
        title = val(p, "Title") or val(p, "Id")
        menu = val(p, "Menu")
        ismenu = "1" if val(p, "ItemIsMenu", False) else "0"
        print("\t".join([clean(svc), clean(path), clean(val(p, "Id")), clean(title), clean(name if not name.startswith("/") else ""),
                         clean(ifile), clean(menu), ismenu, clean(glyph)]))

def walk(node, depth, out):
    # node = [id, {props}, [children variants]]
    try:
        nid, props, kids = node
    except Exception:
        return
    typ = val(props, "type", "standard")
    label = val(props, "label", "")
    visible = val(props, "visible", True)
    if visible is False:
        return
    enabled = val(props, "enabled", True)
    toggle = val(props, "toggle-type", "")
    state = val(props, "toggle-state", 0)
    checked = "1" if (toggle and state == 1) else "0"
    if depth >= 0:
        label = label.replace("__", "\0").replace("_", "").replace("\0", "_")
        out.append("\t".join([str(nid), clean(label), "1" if enabled else "0", typ, checked, str(depth), "1" if kids else "0"]))
    for k in kids:
        sub = k.get("data") if isinstance(k, dict) else k
        walk(sub, depth + 1, out)

def cmd_menu(svc, mpath, parent="0"):
    subprocess.run(["busctl", "--user", "call", svc, mpath, "com.canonical.dbusmenu", "AboutToShow", "i", parent],
                   capture_output=True, timeout=3)
    try:
        pr = subprocess.run(["busctl", "--user", "--json=short", "call", svc, mpath, "com.canonical.dbusmenu",
                             "GetLayout", "iias", parent, "20", "0"], capture_output=True, text=True, timeout=5)
        with open(os.path.join(cache_dir(), "ultimo-menu.txt"), "w") as fh:
            fh.write("servicio=%s menu=%s rc=%s\nstderr=%s\n%s\n" % (svc, mpath, pr.returncode, pr.stderr, pr.stdout))
        r = json.loads(pr.stdout) if pr.returncode == 0 and pr.stdout.strip() else None
    except Exception:
        r = None
    if not r:
        return
    d = r.get("data") or []
    if len(d) == 1 and isinstance(d[0], list):
        d = d[0]
    if len(d) < 2:
        return
    out = []
    walk(d[1], -1, out)
    print("\n".join(out))

def cmd_act(svc, path, method, x="0", y="0"):
    subprocess.run(["busctl", "--user", "call", svc, path, "org.kde.StatusNotifierItem", method, "ii", x, y],
                   capture_output=True, timeout=3)

def cmd_click(svc, mpath, mid):
    subprocess.run(["busctl", "--user", "call", svc, mpath, "com.canonical.dbusmenu", "Event", "isvu",
                    mid, "clicked", "i", "0", "0"], capture_output=True, timeout=3)

if __name__ == "__main__":
    a = sys.argv[1:]
    if a[:1] == ["list"]: cmd_list()
    elif a[:1] == ["menu"] and len(a) in (3, 4): cmd_menu(*a[1:])
    elif a[:1] == ["act"] and len(a) >= 4: cmd_act(*a[1:6])
    elif a[:1] == ["click"] and len(a) == 4: cmd_click(a[1], a[2], a[3])
