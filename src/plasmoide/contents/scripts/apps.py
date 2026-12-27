#!/usr/bin/env python3
# Faro: "apps.py" lista las aplicaciones; "apps.py run <archivo.desktop>" la abre y la recuerda.
import os, sys, json, locale, subprocess
home = os.path.expanduser("~")
data = os.environ.get("XDG_DATA_HOME") or home + "/.local/share"
hist = data + "/islaui/spotlight-recientes.json"

def recientes():
    try:
        return [x for x in json.load(open(hist)) if isinstance(x, str)]
    except Exception:
        return []

if len(sys.argv) > 2 and sys.argv[1] == "run":
    path = sys.argv[2]
    os.makedirs(os.path.dirname(hist), exist_ok=True)
    json.dump(([path] + [p for p in recientes() if p != path])[:10], open(hist, "w"))
    for cmd in (["kioclient", "exec", path], ["gio", "launch", path]):
        try:
            subprocess.Popen(cmd, start_new_session=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            break
        except FileNotFoundError:
            pass
    sys.exit()

lang = (os.environ.get("LC_ALL") or os.environ.get("LC_MESSAGES") or os.environ.get("LANG") or "").split(".")[0]
dirs = [data] + (os.environ.get("XDG_DATA_DIRS") or "/usr/local/share:/usr/share").split(":")
dirs += [data + "/flatpak/exports/share", "/var/lib/flatpak/exports/share"]
grupos = [("Productividad", ("Office", "Calendar")), ("Creatividad", ("Graphics",)), ("Multimedia", ("AudioVideo", "Audio", "Video")),
          ("Internet", ("Network",)), ("Juegos", ("Game",)), ("Desarrollo", ("Development",)), ("Utilidades", ("Utility", "System", "Settings"))]
seen, apps = set(), []
for d in dirs:
    base = os.path.join(d, "applications")
    for root, _, files in os.walk(base):
        for f in files:
            ident = os.path.relpath(os.path.join(root, f), base).replace("/", "-")
            if not f.endswith(".desktop") or ident in seen:
                continue
            seen.add(ident)
            e, main = {}, False
            try:
                for line in open(os.path.join(root, f), encoding="utf-8", errors="replace"):
                    line = line.strip()
                    if line.startswith("["):
                        main = line == "[Desktop Entry]"
                    elif main and "=" in line:
                        k, v = line.split("=", 1)
                        e[k.strip()] = v.strip()
            except OSError:
                continue
            listed = lambda k: [x for x in e.get(k, "").split(";") if x]
            if e.get("Type") != "Application" or e.get("NoDisplay") == "true" or e.get("Hidden") == "true":
                continue
            if "KDE" in listed("NotShowIn") or (listed("OnlyShowIn") and "KDE" not in listed("OnlyShowIn")):
                continue
            name = e.get("Name[%s]" % lang) or e.get("Name[%s]" % lang.split("_")[0]) or e.get("Name") or f[:-8]
            cats = listed("Categories")
            group = next((g for g, keys in grupos if any(k in cats for k in keys)), "Otras")
            apps.append({"name": name, "icon": e.get("Icon", ""), "path": os.path.join(root, f), "id": ident, "group": group})
apps.sort(key=lambda a: a["name"].lower())
by = {a["path"]: a for a in apps}
top = [by[p] for p in recientes() if p in by]
for want in ("org.kde.dolphin", "google-chrome", "org.mozilla.firefox", "org.kde.konsole", "systemsettings", "org.kde.discover", "org.kde.kate"):
    top += [a for a in apps if a["id"] == want + ".desktop" and a not in top]
out = [{"title": "Sugerencias", "apps": top[:5]}] if top else []
for g, _ in grupos + [("Otras", ())]:
    items = [a for a in apps if a["group"] == g]
    if items:
        out.append({"title": g, "apps": items})
print(json.dumps(out))
