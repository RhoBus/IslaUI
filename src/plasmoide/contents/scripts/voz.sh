#!/bin/sh
# Voz del asistente (Beta, solo habla; no escucha): voz.sh motor | quitar
data="${XDG_DATA_HOME:-$HOME/.local/share}/islaui"
unit="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user/islaui-voz.service"
venv="$data/voz"

# versiones anteriores dejaban el micrófono escuchando «Oye Isla»: se apaga
if [ -e "$unit" ]; then
    systemctl --user disable --now islaui-voz.service >/dev/null 2>&1
    rm -f "$unit" "$data/wake.py"
    systemctl --user daemon-reload
    echo "«Oye Isla» desactivado."
fi
if [ "$1" = quitar ]; then
    rm -rf "${venv:?}"
    exit 0
fi
# los reconocedores de voz ya no se usan: se libera su espacio
rm -rf "${venv:?}/whisper" "${venv:?}/vosk-model-small-es-0.42"
mkdir -p "$data"
[ -x "$venv/bin/pip" ] || python3 -m venv "$venv" || { echo "No se pudo crear el entorno (en Debian/Ubuntu instala python3-venv)"; exit 1; }
# la voz que responde: Edge (natural, por internet) y Piper de respaldo (en el equipo)
voice="es_MX-claude-high"
habla="$venv/habla"
if ! "$habla/bin/python" -c 'import edge_tts, miniaudio, piper, onnxruntime' >/dev/null 2>&1 || [ ! -s "$venv/$voice.onnx" ] || [ ! -s "$venv/$voice.onnx.json" ]; then
    echo "Instalando la voz del asistente…"
    # usa su propio Python 3.13: Piper aún no existe para los más nuevos
    url="https://huggingface.co/rhasspy/piper-voices/resolve/main/es/es_MX/claude/high/$voice"
    get() { [ -s "$venv/$1" ] || { curl -fsSL --retry 2 -o "$venv/$1.part" "$url${1#$voice}" && mv "$venv/$1.part" "$venv/$1"; }; }
    if "$venv/bin/pip" install --quiet uv \
        && { [ -x "$habla/bin/python" ] || "$venv/bin/uv" venv --quiet --python 3.13 "$habla"; } \
        && "$venv/bin/uv" pip install --quiet --python "$habla/bin/python" edge-tts miniaudio; then
        echo "Voz natural instalada."
        echo "Descargando la voz de respaldo (puede tardar unos minutos)…"
        "$venv/bin/uv" pip install --quiet --python "$habla/bin/python" piper-tts \
            && get "$voice.onnx.json" && get "$voice.onnx" \
            && echo "Voz de respaldo instalada." || echo "No se pudo instalar la voz de respaldo."
    else
        echo "No se pudo instalar la voz; se usará la del sistema."
    fi
fi
