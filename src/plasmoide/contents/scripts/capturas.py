#!/usr/bin/env python3
# Capturas con Spectacle.  dir | on | off (imprime la carpeta) · pantalla [aviso] (captura completa)
import configparser, os, subprocess, sys, time, urllib.parse
home = os.path.expanduser("~")
cfg = os.environ.get("XDG_CONFIG_HOME") or home + "/.config"
mark = cfg + "/islaui/spectacle-antes"

def out(*cmd):
    try:
        return subprocess.run(cmd, capture_output=True, text=True, timeout=10).stdout.strip()
    except (OSError, subprocess.TimeoutExpired):
        return ""

def folder():
    ini = configparser.ConfigParser(interpolation=None, strict=False)
    try:
        ini.read(cfg + "/spectaclerc")
        where = ini.get("ImageSave", "imageSaveLocation", fallback="")
    except configparser.Error:
        where = ""
    if where.startswith("file://"):
        where = urllib.parse.unquote(where[7:])
    where = where.replace("$HOME", home)
    if not where.startswith("/"):
        where = (out("xdg-user-dir", "PICTURES") or home + "/Pictures") + "/Screenshots"
    os.makedirs(where, exist_ok=True)
    return where.rstrip("/")

def spectacle(*args):
    return ("--file", "spectaclerc", "--group", "General", "--key", "autoSaveImage") + args

what = sys.argv[1] if len(sys.argv) > 1 else "dir"
if what == "pantalla":
    if "ya" not in sys.argv[2:]:
        time.sleep(0.9)              # que el centro de control termine de cerrarse
    shot = folder() + "/Captura de pantalla_" + time.strftime("%Y%m%d_%H%M%S") + ".png"
    # con miniatura sobra el aviso (la marca existe mientras la miniatura está activada)
    quiet = ["-n"] if os.path.exists(mark) and "aviso" not in sys.argv[2:] else []
    out("spectacle", "-b", *quiet, "-f", "-o", shot)
    sys.exit()
if what == "on" and not os.path.exists(mark):
    os.makedirs(os.path.dirname(mark), exist_ok=True)
    with open(mark, "w") as f:
        f.write(out("kreadconfig6", *spectacle()))
    out("kwriteconfig6", *spectacle("true"))
elif what == "off" and os.path.exists(mark):
    with open(mark) as f:
        before = f.read().strip()
    out("kwriteconfig6", *spectacle(before if before else "--delete"))
    os.remove(mark)
print(folder())
