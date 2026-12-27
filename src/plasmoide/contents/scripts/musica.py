# Poner música en Cider por su API local (http://localhost:10767). Solo habla con tu equipo.
import json, os, time, urllib.error, urllib.parse, urllib.request

BASE = os.environ.get("CIDER_API_BASE") or "http://127.0.0.1:10767"
KEY = os.path.join(os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config"), "islaui", "cider.key")
TIPOS = {"album": ("albums", "el álbum"), "disco": ("albums", "el álbum"), "playlist": ("playlists", "la lista"),
         "lista": ("playlists", "la lista")}

def call(path, body=None):
    headers = {"Content-Type": "application/json"}
    try:
        headers["apptoken"] = open(KEY).read().strip()
    except OSError:
        pass
    r = urllib.request.Request(BASE + path, data=None if body is None else json.dumps(body).encode(), headers=headers)
    with urllib.request.urlopen(r, timeout=8) as f:
        raw = f.read()
    return json.loads(raw) if raw.strip() else {}

def find(node, key):
    """La respuesta de Apple Music viene envuelta: busca la primera «key»."""
    if isinstance(node, dict):
        if key in node:
            return node[key]
        node = list(node.values())
    if isinstance(node, list):
        for x in node:
            r = find(x, key)
            if r is not None:
                return r
    return None

def amapi(path):
    return call("/api/v1/amapi/run-v3", {"path": path})

def running():
    try:
        call("/api/v1/playback/active")
        return True
    except urllib.error.HTTPError:
        return True                              # responde, aunque pida el token
    except OSError:
        return False

def play(kind, item):
    call("/api/v1/playback/play-item", {"type": kind, "id": str(item)})

def poner(que, pedido, abrir):
    """que: «canciones», «album», «playlist», «cancion» o «». pedido: lo que se quiere oír. abrir(): abre Cider."""
    if not running():
        if not abrir():
            return None
        for _ in range(30):
            time.sleep(0.5)
            if running():
                time.sleep(2)                    # que termine de iniciar sesión
                break
        else:
            return "Abrí Cider, pero no responde. Activa su API en Ajustes, Conectividad."
    try:
        try:
            store = find(amapi("/v1/me/storefront"), "data")[0]["id"]
        except (urllib.error.HTTPError, TypeError, KeyError, IndexError):
            store = "mx"
        kind, label = TIPOS.get(que, ("songs", ""))
        query = urllib.parse.urlencode({"term": pedido, "types": kind, "limit": 15})
        found = ((find(amapi("/v1/catalog/%s/search?%s" % (store, query)), "results") or {}).get(kind) or {}).get("data") or []
        if not found:
            return "No encontré «%s» en Apple Music." % pedido
        first = found[0]["attributes"]
        play(kind, found[0]["id"])
        if kind != "songs":
            return "Reproduciendo %s %s." % (label, first["name"])
        if que == "canciones":                   # «música de…»: se encolan más canciones
            for song in found[1:10]:
                call("/api/v1/playback/play-later", {"type": "songs", "id": str(song["id"])})
            return "Poniendo música de %s." % first.get("artistName", pedido)
        return "Reproduciendo %s, de %s." % (first["name"], first.get("artistName", ""))
    except urllib.error.HTTPError as e:
        if e.code in (401, 403):
            return "Cider pide un token. En Cider: Ajustes, Conectividad, acceso de aplicaciones externas. Luego ejecuta: python3 ~/.local/share/plasma/plasmoids/org.local.dynamicisland/contents/scripts/gemini.py setkey cider"
        return "Cider respondió con error %d." % e.code
    except (OSError, ValueError, KeyError):
        return "No pude hablar con Cider. Revisa que su API esté activada."
