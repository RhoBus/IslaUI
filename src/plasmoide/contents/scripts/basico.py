# Respuestas que no necesitan IA: hora, fecha, clima, volumen, brillo, música, batería, abrir y buscar.
import difflib, glob, json, os, random, re, subprocess, sys, time, unicodedata, urllib.parse

here = os.path.dirname(os.path.abspath(__file__))
DIAS = "lunes martes miércoles jueves viernes sábado domingo".split()
MESES = "enero febrero marzo abril mayo junio julio agosto septiembre octubre noviembre diciembre".split()

def limpio(t):
    t = "".join(c for c in unicodedata.normalize("NFD", t.lower()) if unicodedata.category(c) != "Mn")
    t = re.sub(r"[^a-z0-9% ]+", " ", t)
    return re.sub(r"^(oye |hey )?isla\b|^oye isla\b", "", " ".join(t.split())).strip()

def numero(t):
    m = re.search(r"\b(\d{1,3})\b", t)
    if m:
        return int(m.group(1))
    simples = dict(cero=0, uno=1, cinco=5, diez=10, quince=15, veinte=20, veinticinco=25, treinta=30, cuarenta=40,
                   cincuenta=50, sesenta=60, setenta=70, ochenta=80, noventa=90, cien=100, mitad=50, maximo=100, minimo=5)
    total = None
    for w in t.split():
        if w in simples:
            total = (total or 0) + simples[w]
    return total

REPRODUCTOR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "reproductor.sh")


def sh(*cmd):
    try:
        return subprocess.run(cmd, capture_output=True, text=True, timeout=10)
    except (OSError, subprocess.TimeoutExpired):
        return None

def hecho(r, bien):
    return bien if r is not None and r.returncode == 0 else "No pude hacerlo."

def cielo(c):
    if c == 0: return "despejado"
    if c <= 2: return "parcialmente nublado"
    if c == 3: return "nublado"
    if c in (45, 48): return "con niebla"
    if c >= 95: return "con tormenta"
    if 71 <= c <= 77 or c in (85, 86): return "con nieve"
    return "con lluvia"

def clima(t):
    r = sh(sys.executable, here + "/weather.py")
    try:
        d = json.loads(r.stdout)
        lugar = " en " + d["city"] if d.get("city") else ""
        if "manana" in t:
            m = d["daily"][1]
            return "Mañana%s: %s, entre %d° y %d°, con %d %% de probabilidad de lluvia." % (lugar, cielo(m["c"]), m["min"], m["max"], m["p"])
        hoy = d["daily"][0]
        if "llov" in t or "lluvia" in t:
            return "Hoy%s hay %d %% de probabilidad de lluvia." % (lugar, hoy["p"])
        return "%d° y %s%s. Máxima de %d°, mínima de %d°." % (d["temp"], cielo(d["code"]), lugar, hoy["max"], hoy["min"])
    except Exception:
        return "No pude consultar el clima."

def nivel(t, nombre):
    sube = re.search(r"\b(sube|subir|subele|aumenta|mas)\b", t)
    baja = re.search(r"\b(baja|bajar|bajale|reduce|menos)\b", t)
    n = numero(t)
    if nombre == "volumen":
        base = ["wpctl", "set-volume", "-l", "1.0", "@DEFAULT_AUDIO_SINK@"]
    else:
        base = ["brightnessctl", "set"]
    if n is not None and not (sube or baja) or n is not None and re.search(r"\b(al|a)\b", t):
        n = max(0 if nombre == "volumen" else 1, min(100, n))
        return hecho(sh(*base, "%d%%" % n), "%s al %d %%." % (nombre.capitalize(), n))
    if sube or baja:
        paso = n if n is not None else 10
        arg = ("%d%%+" % paso) if sube else ("%d%%-" % paso)
        if nombre == "brillo" and baja:
            arg = "%d%%-" % paso
        return hecho(sh(*base, arg), "%s %s." % ("Subí" if sube else "Bajé", "el " + nombre))
    return None

ALIAS = {"navegador": ["google chrome", "chrome", "firefox"], "internet": ["google chrome", "firefox"],
         "archivos": ["dolphin"], "carpetas": ["dolphin"], "explorador de archivos": ["dolphin"],
         "terminal": ["konsole"], "consola": ["konsole"], "consol": ["konsole"],
         "musica": ["cider", "elisa", "spotify"], "sider": ["cider"], "saider": ["cider"], "cidre": ["cider"], "sidor": ["cider"], "silver": ["cider"],
         "dolfin": ["dolphin"], "delfin": ["dolphin"], "el fin": ["dolphin"], "fin": ["dolphin"],
         "configuracion": ["preferencias del sistema", "system settings"], "ajustes": ["preferencias del sistema", "system settings"],
         "preferencias": ["preferencias del sistema", "system settings"], "tienda": ["discover"], "calculadora": ["kcalc"],
         "editor de texto": ["kate", "kwrite"], "bloc de notas": ["kwrite", "kate"], "capturas": ["spectacle"]}

ABRIR = (r"(?:(?:puedes|podrias|me puedes|quiero que|necesito que|por favor|porfa|oye|ahora)\s+)*"
         r"(?:me\s+)?(?:abre|abres|abras|abrir|abreme|abrirme|abri|inicia|iniciar|ejecuta|ejecutar|lanza|lanzar)\s+(.+?)"
         r"(?:\s+(?:por favor|porfa|porfavor))?")

def buscar_app(apps, nombre):
    nombres = {limpio(a["name"]): a for a in apps}
    for want in ALIAS.get(nombre, []) + [nombre]:
        if want in nombres:
            return nombres[want]
        for n, a in sorted(nombres.items(), key=lambda x: len(x[0])):
            if len(want) > 2 and re.search(r"\b" + re.escape(want), n):
                return a
    parecido = difflib.get_close_matches(nombre, list(nombres), 1, 0.72 if len(nombre) > 4 else 0.86)     # «disco ver», «dolfin»
    if not parecido:
        juntos = {n.replace(" ", ""): n for n in nombres}
        parecido = [juntos[m] for m in difflib.get_close_matches(nombre.replace(" ", ""), list(juntos), 1, 0.72)]
    return nombres[parecido[0]] if parecido else None

def abrir(pedido):
    """«cider», «la terminal y el navegador»… Devuelve la respuesta."""
    r = sh(sys.executable, here + "/apps.py")
    try:
        apps = [a for g in json.loads(r.stdout) for a in g["apps"]]
    except Exception:
        return "No pude leer la lista de aplicaciones."
    abiertas, faltan = [], []
    for nombre in re.split(r"\s+(?:y|e|tambien)\s+", pedido):
        nombre = re.sub(r"^(?:(?:el|la|los|las|mi|un|una)\s+)?(?:(?:app|aplicacion|programa)\s+(?:de\s+)?)?", "", nombre).strip()
        app = buscar_app(apps, nombre) if nombre else None
        if app:
            sh(sys.executable, here + "/apps.py", "run", app["path"])
            abiertas.append(app["name"])
        elif nombre:
            faltan.append(nombre)
    partes = []
    if abiertas:
        partes.append("Abriendo %s." % " y ".join(abiertas))
    if faltan:
        partes.append("No encontré ninguna aplicación llamada %s." % " ni ".join(faltan))
    return " ".join(partes) or None

PONER = (r"(?:(?:puedes|podrias|me puedes|quiero|quisiera|por favor|porfa|ahora)\s+)*"
         r"(?:pon|ponme|poner|ponerme|pones|reproduce|reproducir|reproduceme|toca|tocar|tocame|escuchar|oir)\s+"
         r"(?:(?:la |el |una |un )?(cancion|canciones|musica|rolas?|temas?|album|disco|playlist|lista)\s+(?:(?:de|del|llamad[ao])\s+)?)?"
         r"(.+?)(?:\s+en (?:cider|apple music))?(?:\s+(?:por favor|porfa))?")

def musica_pedida(t):
    m = re.fullmatch(PONER, t)
    if not m or re.search(r"^(un |una |el |la )?(temporizador|alarma|recordatorio|modo|pantalla)\b", m.group(2)):
        return None
    que, pedido = m.group(1) or "", m.group(2)
    que = {"musica": "canciones", "rolas": "canciones", "temas": "canciones", "tema": "cancion", "rola": "cancion"}.get(que, que)
    if pedido in ("musica", "algo", "algo de musica", "la musica"):
        return hecho(sh("sh", REPRODUCTOR, "play"), "Reproduciendo.")
    import musica
    r = musica.poner(que, pedido, lambda: (abrir("cider") or "").startswith("Abriendo"))
    if r is None:                                # sin Cider: YouTube Music en el navegador
        return hecho(sh("xdg-open", "https://music.youtube.com/search?q=" + urllib.parse.quote(pedido)), "Busco «%s» en YouTube Music." % pedido)
    return r

# Conversación sencilla: (patrón de la frase completa, respuestas posibles)
CHARLA = [
    (r"(hola |oye |y )?(como estas|como te va|como andas|que tal( estas)?|como te encuentras|que onda|que hay)( hoy)?",
     ["Muy bien, gracias por preguntar. ¿Y tú?", "Todo en orden por aquí. ¿Cómo estás tú?", "¡Bien! Listo para ayudarte."]),
    (r"(estoy )?(muy )?(bien|excelente|genial|de maravilla)( gracias)?( y tu)?", ["¡Me alegra! ¿En qué te ayudo?", "Qué gusto. Aquí estoy si necesitas algo."]),
    (r"(estoy |me siento )?(muy )?(mal|triste|cansado|cansada|estresado|estresada|aburrido|aburrida)",
     ["Lo siento. Si quieres, pongo algo de música o te acompaño con un chiste.", "Vaya, ánimo. ¿Te ayudo en algo para que el día pese menos?"]),
    (r"hola( isla)?|que tal|saludos|hey", ["¡Hola! ¿En qué te ayudo?", "Hola, dime.", "¡Qué gusto oírte! ¿Qué necesitas?"]),
    (r"buenos dias( isla)?", ["¡Buenos días! ¿En qué te ayudo?"]),
    (r"buenas tardes( isla)?", ["¡Buenas tardes! Dime."]),
    (r"buenas noches( isla)?", ["¡Buenas noches! ¿Necesitas algo antes de descansar?"]),
    (r"(muchas |mil )?gracias( isla)?|te lo agradezco", ["De nada.", "Con gusto.", "Para eso estoy."]),
    (r"(adios|hasta luego|hasta manana|nos vemos|bye|chao)( isla)?", ["¡Hasta luego!", "Nos vemos."]),
    (r"(que haces|que estas haciendo|estas ahi|me escuchas|me oyes)", ["Aquí estoy, atento.", "Te escucho. ¿Qué necesitas?"]),
    (r".*\bfeliz navidad\b.*", ["¡Feliz Navidad! Que la pases muy bien."]),
    (r".*\bfeliz ano( nuevo)?\b.*", ["¡Feliz año nuevo! Que venga lleno de cosas buenas."]),
    (r"(eres (genial|increible|el mejor|la mejor)|te quiero|me caes bien|buen trabajo)", ["¡Qué amable! A mí me gusta ayudarte.", "Gracias, eso me anima."]),
    (r"(cuentame|dime|sabes) (un |otro )?chiste|otro chiste", [
        "¿Por qué el libro de matemáticas estaba triste? Porque tenía muchos problemas.",
        "¿Qué le dice un bit a otro? Nos vemos en el bus.",
        "¿Cuál es el colmo de un electricista? Que su esposa se llame Luz y sus hijos le sigan la corriente.",
        "¿Por qué los pájaros no usan internet? Porque ya tienen Twitter."]),
    (r"(quien te (creo|hizo|programo)|quien es tu creador)", ["Me hicieron para IslaUI, el proyecto de Julián."]),
]

def charla(t):
    for patron, respuestas in CHARLA:
        if re.fullmatch(patron, t):
            return random.choice(respuestas)
    return None

CANCION = r"(cancion|rola|pista|musica|tema)"
CONTROLES = [
    ("next", "Siguiente.", r"(la )?siguiente( " + CANCION + r")?|(pon|pasa a) la siguiente( " + CANCION + r")?|"
        r"(cambia|cambiar|cambiale|pasa|pasar|salta|saltar|adelanta)(le)?( de| a)?( la| esta| otra)?( " + CANCION + r")?|"
        r"(pon|ponme|quiero) otra( " + CANCION + r")?|otra " + CANCION + r"|la que sigue|no me gusta (esta|esa)( " + CANCION + r")?"),
    ("previous", "Anterior.", r"(la )?(anterior|pasada)( " + CANCION + r")?|(pon|regresa|vuelve)( a)? la (anterior|pasada)( " + CANCION + r")?|"
        r"(regresa|regresale|devuelve|repite)( de| a)?( la| esta)?( " + CANCION + r")?"),
    ("pause", "En pausa.", r"(pausa|pausar|pausalo|pausala|detente|alto|stop)( (la |esta )?" + CANCION + r")?|"
        r"(para|deten|quita|apaga|pausa) (la |esta )?" + CANCION),
    ("play", "Reproduciendo.", r"(reproduce|reproducir|continua|continuar|reanuda|reanudar|sigue|play|dale play|quita la pausa)( (con )?(la )?" + CANCION + r")?|"
        r"(pon|ponme) (la )?musica( otra vez| de nuevo)?"),
]

def control(t):
    """Controles de la música y del volumen dichos de muchas maneras."""
    t = re.sub(r"^(?:(?:por favor|porfa|puedes|podrias|oye|ahora) )+|(?: (?:por favor|porfa))+$", "", t)
    if re.search(r"\bque (cancion|rola|musica) (es|suena|esta sonando)\b|\bcomo se llama (esta|la) (cancion|rola)\b|^que (suena|esta sonando)$", t):
        r = sh("sh", REPRODUCTOR, "metadata", "--format", "{{title}}, de {{artist}}")
        return "Suena %s." % r.stdout.strip() if r and r.returncode == 0 and r.stdout.strip() else "No hay nada sonando."
    for orden, respuesta, patron in CONTROLES:
        if re.fullmatch(patron, t):
            return hecho(sh("sh", REPRODUCTOR, orden), respuesta)
    m = re.fullmatch(r"(subele|sube|mas fuerte|mas alto|bajale|baja|mas bajo|mas bajito)( (un poco|mas))?( a la (musica|cancion))?", t)
    if m:
        sube = m.group(1) in ("subele", "sube", "mas fuerte", "mas alto")
        return hecho(sh("wpctl", "set-volume", "-l", "1.0", "@DEFAULT_AUDIO_SINK@", "10%+" if sube else "10%-"),
                     "Subí el volumen." if sube else "Bajé el volumen.")
    return None

def answer(texto):
    """Devuelve la respuesta, o None si la pregunta es para la IA."""
    t = limpio(texto)
    if not t or len(t.split()) > 14:
        return None
    if re.search(r"\bque version\b|^version$", t):
        try:
            return "IslaUI, versión %s." % json.load(open(here + "/../../metadata.json"))["KPlugin"]["Version"]
        except Exception:
            return None
    if re.search(r"\bcomo te llamas\b|\bquien eres\b", t):
        return "Soy el asistente de IslaUI."
    if re.search(r"\bque horas?\b|\bdime la hora\b|^(la )?hora$", t):
        h = time.localtime()
        return "%s %d:%02d." % ("Es la" if h.tm_hour % 12 == 1 else "Son las", h.tm_hour % 12 or 12, h.tm_min) 
    if re.search(r"\bque (dia|fecha)\b|\bfecha de hoy\b|^fecha$", t):
        h = time.localtime()
        return "Hoy es %s %d de %s de %d." % (DIAS[h.tm_wday], h.tm_mday, MESES[h.tm_mon - 1], h.tm_year)
    if re.search(r"\bclima\b|\btemperatura\b|\bllover\b|\bllovera\b|\btiempo (hace|hara)\b|\bva a llover\b", t):
        return clima(t)
    if "volumen" in t:
        r = nivel(t, "volumen")
        if r: return r
    if "brillo" in t:
        r = nivel(t, "brillo")
        if r: return r
    if re.search(r"\bsilencia(r|lo)?\b|\bsilencio\b|\bmute\b", t):
        quitar = re.search(r"\bquita|\bdesactiva", t)
        return hecho(sh("wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "0" if quitar else "1"), "Sonido activado." if quitar else "Silenciado.")
    r = control(t)
    if r:
        return r
    if re.search(r"\bbateria\b", t):
        caps = glob.glob("/sys/class/power_supply/BAT*/capacity")
        if caps:
            estado = open(os.path.dirname(caps[0]) + "/status").read().strip()
            return "Tienes %s %% de batería%s." % (open(caps[0]).read().strip(), ", cargando" if estado == "Charging" else "")
        return "Este equipo no informa de batería."
    r = musica_pedida(t)
    if r:
        return r
    m = re.fullmatch(ABRIR, t)
    if m:
        return abrir(m.group(1))
    m = re.match(r"busca(?:r)? (.+?)(?: en (?:google|internet))?$", t)
    if m:
        return hecho(sh("xdg-open", "https://www.google.com/search?q=" + urllib.parse.quote(m.group(1))), "Buscando «%s»." % m.group(1))
    r = charla(t)
    if r:
        return r
    if re.search(r"\bque puedes hacer\b|^ayuda$", t):
        return "Te digo la hora, la fecha, el clima y la batería; cambio volumen y brillo, pongo canciones en Cider, abro apps y busco en Google. Para otras preguntas, di «pregúntale a la IA» o «pregúntale a ChatGPT»."
    return None
