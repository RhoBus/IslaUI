#!/usr/bin/env python3
"""En modo GTK, Chrome tiñe sus páginas con un color guardado en el perfil. Aquí se deja neutro.
Uso: chrome-color.py poner|quitar   (con Chrome cerrado)"""
import glob, json, os, sys
cfg = os.environ.get('XDG_CONFIG_HOME') or os.path.expanduser('~/.config')
nuevo = {'user_color2': -16033840, 'color_variant2': 2}   # azul de Chrome, variante neutra
for pref in glob.glob(os.path.join(cfg, 'google-chrome', '*', 'Preferences')):
    bak = pref + '.isla-color'
    with open(pref, encoding='utf-8') as f:
        data = json.load(f)
    theme = data.setdefault('browser', {}).setdefault('theme', {})
    if sys.argv[1] == 'poner':
        if not os.path.exists(bak):
            with open(bak, 'w') as f:
                json.dump({k: theme.get(k) for k in nuevo}, f)
        theme.update(nuevo)
    else:
        if not os.path.exists(bak):
            continue
        with open(bak) as f:
            for k, v in json.load(f).items():
                if v is None:
                    theme.pop(k, None)
                else:
                    theme[k] = v
        os.remove(bak)
    with open(pref + '.tmp', 'w', encoding='utf-8') as f:
        json.dump(data, f, separators=(',', ':'), ensure_ascii=False)
    os.replace(pref + '.tmp', pref)
    print('Color ajustado en', os.path.basename(os.path.dirname(pref)))
