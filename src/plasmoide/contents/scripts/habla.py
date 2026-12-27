# La voz del asistente, siempre cargada: habla.py <socket> <voz-de-piper.onnx> <preferencia>
# Voz: las neuronales de Edge (la frase va a Microsoft) y, si fallan, Piper.
# Cada conexión trae un texto para decir (vacío = callar).
import asyncio, fcntl, hashlib, os, queue, re, socket, subprocess, sys, threading, time

path, model, pref = sys.argv[1:4]
VOICES = {"dalia": "es-MX-DaliaNeural", "jorge": "es-MX-JorgeNeural"}
RUN = os.path.dirname(path)
USED = os.path.join(RUN, "motor.txt")
CACHE = os.path.join(os.environ.get("XDG_CACHE_HOME") or os.path.expanduser("~/.cache"), "islaui", "voz")
lock = open(path + ".lock", "w")
try:
    fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
except OSError:
    sys.exit()                                   # ya hay otro

turn, player, guard = 0, None, threading.Lock()
piper, piper_lock = None, threading.Lock()
PATIENCE = 2.5                                   # segundos que se espera a Edge antes de usar Piper

def log(*a):
    print(time.strftime("%H:%M:%S"), *a, file=sys.stderr, flush=True)

# ---------------- voz ----------------
def local_voice():
    global piper
    with piper_lock:
        if piper is None:
            from piper import PiperVoice
            piper = PiperVoice.load(model)
    return piper

def edge(sentence, voice):
    """Devuelve el audio a trozos según va llegando: empieza a sonar sin esperar a tenerlo entero."""
    import edge_tts, miniaudio
    cached = os.path.join(CACHE, hashlib.sha1((voice + "|" + sentence).encode()).hexdigest() + ".pcm")
    if os.path.exists(cached):
        with open(cached, "rb") as f:
            return iter([f.read()])
    chunks = queue.Queue()
    def fetch():
        async def go():
            async for c in edge_tts.Communicate(sentence, voice, connect_timeout=3, receive_timeout=6).stream():
                if c["type"] == "audio":
                    chunks.put(c["data"])
        try:
            asyncio.run(asyncio.wait_for(go(), 40))
            chunks.put(None)
        except Exception as e:
            chunks.put(e)
    threading.Thread(target=fetch, daemon=True).start()
    try:
        first = chunks.get(timeout=PATIENCE)
    except queue.Empty:
        raise OSError("no contestó en %.1f s" % PATIENCE)
    if not isinstance(first, bytes):
        raise first or OSError("sin audio")

    def decode(mp3):
        return miniaudio.decode(bytes(mp3), output_format=miniaudio.SampleFormat.SIGNED16, nchannels=1, sample_rate=24000).samples.tobytes()

    def pcm():
        mp3, sent, pending, whole = bytearray(first), 0, len(first), True
        while True:
            try:
                item = chunks.get(timeout=8)
            except queue.Empty:
                item = OSError("se cortó")
            if not isinstance(item, bytes):
                whole = item is None
                break
            mp3.extend(item)
            pending += len(item)
            if pending >= 2000:                  # se decodifica lo que hay y suena lo nuevo
                pending = 0
                sound = decode(mp3)
                end = len(sound) - 4608          # los últimos cuadros pueden estar a medias
                if end > sent:
                    yield sound[sent:end]
                    sent = end
        total = decode(mp3)
        yield total[sent:]
        if whole and len(sentence) <= 80:        # las frases cortas se repiten: se guardan
            os.makedirs(CACHE, mode=0o700, exist_ok=True)
            old = sorted((os.path.join(CACHE, f) for f in os.listdir(CACHE)), key=os.path.getmtime)
            for f in old[:-200]:
                os.unlink(f)
            with open(cached, "wb") as f:
                f.write(total)
    return pcm()

def play(mine, pieces, rate, engine, since):
    """Reproduce. False si mientras tanto pidieron callar o decir otra cosa."""
    global player
    current = None
    try:
        for piece in pieces:
            with guard:
                if mine != turn:
                    break
                if current is None:
                    current = player = subprocess.Popen(["paplay", "--raw", "--format=s16le", "--channels=1",
                                                         "--rate=%d" % rate, "--latency-msec=80"], stdin=subprocess.PIPE)
                    log("%s empieza a sonar a los %.1f s" % (engine, time.time() - since))
                    with open(USED, "w") as f:
                        f.write(engine)
            current.stdin.write(piece)
        if current:
            current.stdin.close()
            current.wait()
    except OSError:
        pass
    return mine == turn

def speak(mine, text):
        since = time.time()
        log("decir: %d letras" % len(text))
        try:
            try:
                want = open(pref).read().strip()
            except OSError:
                want = "dalia"
            online = want != "local"
            for sentence in filter(None, re.split(r"(?<=[.!?:])\s+", text.strip())):
                if mine != turn:
                    break
                if online:
                    try:
                        pieces = edge(sentence, VOICES.get(want, VOICES["dalia"]))
                    except Exception as e:
                        log("edge:", type(e).__name__, e)
                        online = False           # sin internet: el resto con Piper
                    else:
                        if not play(mine, pieces, 24000, "Edge", since):
                            break
                        continue
                for chunk in local_voice().synthesize(sentence):
                    if not play(mine, [chunk.audio_int16_bytes], chunk.sample_rate, "Piper", since):
                        break
        except Exception as e:
            log("habla:", type(e).__name__, e)
            with open(USED, "w") as f:
                f.write("error")

def serve(client):
    global turn
    with client:
        data = b""
        while True:
            b = client.recv(4096)
            if not b:
                break
            data += b
    with guard:
        turn += 1
        if player and player.poll() is None:
            player.kill()
        if data:                                 # cada respuesta en su hilo: una vieja no retrasa a la nueva
            threading.Thread(target=speak, args=(turn, data.decode("utf-8", "replace")), daemon=True).start()

try:
    os.unlink(path)
except OSError:
    pass
server = socket.socket(socket.AF_UNIX)
server.bind(path)
server.listen()
server.settimeout(1800)
def preload():                                   # el respaldo queda listo para no tardar cuando haga falta
    try:
        local_voice()
    except Exception as e:
        log("piper:", type(e).__name__, e)

threading.Thread(target=preload, daemon=True).start()
while True:
    try:
        client, _ = server.accept()
    except socket.timeout:
        break
    threading.Thread(target=serve, args=(client,), daemon=True).start()
