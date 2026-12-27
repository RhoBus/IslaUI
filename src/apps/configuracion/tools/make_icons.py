#!/usr/bin/env python3
"""Genera el set de iconos propio de Configuración (SVG).

c-<id>.svg : azulejo de color con degradado, brillo de vidrio y glifo blanco.
g-<id>.svg : glifo suelto gris neutro para botones y filas.
Todos los glifos se dibujan aquí, sobre una rejilla de 24 px.
"""
import os

OUT = os.path.join(os.path.dirname(__file__), "..", "icons")
os.makedirs(OUT, exist_ok=True)

# (trazos, rellenos, círculos de trazo)  — rejilla 24×24
G = {
    "wifi": ("M3 9.5a13.5 13.5 0 0 1 18 0M6 13a9 9 0 0 1 12 0M9 16.4a4.2 4.2 0 0 1 6 0M12 19.6h.01", "", []),
    "bluetooth": ("M7.5 7.5l9 9L12 21V3l4.5 4.5-9 9", "", []),
    "temas": ("M12 3.5a8.5 8.5 0 1 0 0 17c1.2 0 1.6-.9 1.6-1.6 0-1.1-.9-1.4-.9-2.3 0-.9.7-1.4 1.6-1.4H17a3.5 3.5 0 0 0 3.5-3.5C20.5 7 16.7 3.5 12 3.5ZM7.8 11.2h.01M10 7.8h.01M14.4 7.8h.01", "", []),
    "fondo": ("M4 5.5h16v13H4zM4 15.5l4.5-4.5 4 4 2.5-2.5 5 5", "", [(15.5, 9.3, 1.5)]),
    "efectos": ("", "M10 3.5l1.6 4.4 4.4 1.6-4.4 1.6L10 15.5l-1.6-4.4L4 9.5l4.4-1.6zM17.5 13.5l.9 2.1 2.1.9-2.1.9-.9 2.1-.9-2.1-2.1-.9 2.1-.9z", []),
    "comportamiento": ("M4 7h9M17 7h3M4 12h3M11 12h9M4 17h11M19 17h1", "", [(15, 7, 2), (9, 12, 2), (17, 17, 2)]),
    "ventanas": ("M4 8h12v11H4zM8 5h12v11h-4M4 11.2h12", "", []),
    "escritorios": ("M4 4.5h6.5V11H4zM13.5 4.5H20V11h-6.5zM4 13.5h6.5V20H4zM13.5 13.5H20V20h-6.5z", "", []),
    "bordes": ("M4 9V4h5M15 4h5v5M20 15v5h-5M9 20H4v-5M12 12h.01", "", []),
    "actividades": ("M12 4l8 4.5-8 4.5-8-4.5zM4 12.3l8 4.5 8-4.5M4 15.8l8 4.5 8-4.5", "", []),
    "busqueda": ("M15 15l5 5", "", [(10.5, 10.5, 5.5)]),
    "atajos": ("M3.5 7h17v10h-17zM7 10.5h.01M10.3 10.5h.01M13.7 10.5h.01M17 10.5h.01M8 14h8", "", []),
    "notificaciones": ("M6.5 16v-5a5.5 5.5 0 0 1 11 0v5l1.5 1.5H5zM10 20h4", "", []),
    "sonido": ("M4 9.5h3.5L12 6v12l-4.5-3.5H4zM15.5 9a4 4 0 0 1 0 6M18 6.5a7.5 7.5 0 0 1 0 11", "", []),
    "pantalla": ("M3.5 5h17v11h-17zM9 20h6M12 16v4", "", []),
    "energia": ("", "M13.2 3 5.6 13.4h5.3L9.8 21l8-10.8h-5.4z", []),
    "entrada": ("M8 8.5a4 4 0 0 1 8 0v7a4 4 0 0 1-8 0zM12 4.5v4", "", []),
    "impresoras": ("M7 8V4h10v4M7 17H4.5V9.5A1.5 1.5 0 0 1 6 8h12a1.5 1.5 0 0 1 1.5 1.5V17H17M7 13.5h10V20H7z", "", []),
    "almacenamiento": ("M8.5 3.5h7v5h-7zM6.5 8.5h11V20h-11zM10.5 5.5v1M13.5 5.5v1", "", []),
    "usuarios": ("M4.5 20.5a7.5 7.5 0 0 1 15 0", "", [(12, 8.3, 3.8)]),
    "bloqueo": ("M6 11h12v9H6zM8.5 11V8a3.5 3.5 0 0 1 7 0v3M12 14.3v2.4", "", []),
    "sesion": ("M10 4H5v16h5M14 8l4 4-4 4M9 12h9", "", []),
    "autoinicio": ("M12 3.5v7M7 6.3a7.5 7.5 0 1 0 10 0", "", []),
    "predeterminadas": ("M4 4h6v6H4zM14 4h6v6h-6zM4 14h6v6H4zM14.3 17.2l2 2 3.7-4.2", "", []),
    "accesibilidad": ("M12 7.5h.01M7.5 10l4.5 1 4.5-1M12 11v3.5l-2.2 3.5M12 14.5l2.2 3.5", "", [(12, 12, 8.5)]),
    "acerca": ("M12 11v5.5M12 7.8h.01", "", [(12, 12, 8.5)]),
    "actualizaciones": ("M19.5 12a7.5 7.5 0 1 1-2.2-5.3M19.5 4.5V9H15", "", []),
    "servicios": ("M12 3.5v2.3M12 18.2v2.3M3.5 12h2.3M18.2 12h2.3M6 6l1.6 1.6M16.4 16.4 18 18M6 18l1.6-1.6M16.4 7.6 18 6", "", [(12, 12, 4.6), (12, 12, 1.4)]),
    "todos": ("M6 6h.01M12 6h.01M18 6h.01M6 12h.01M12 12h.01M18 12h.01M6 18h.01M12 18h.01M18 18h.01", "", []),
    # glifos sueltos
    "search": ("M15 15l5 5", "", [(10.5, 10.5, 5.5)]),
    "volume": ("M4 9.5h3.5L12 6v12l-4.5-3.5H4zM15.5 9a4 4 0 0 1 0 6M18 6.5a7.5 7.5 0 0 1 0 11", "", []),
    "mute": ("M4 9.5h3.5L12 6v12l-4.5-3.5H4zM16 9.5l5 5M21 9.5l-5 5", "", []),
    "mic": ("M9 6.5a3 3 0 0 1 6 0V12a3 3 0 0 1-6 0zM6 11.5a6 6 0 0 0 12 0M12 17.5V21", "", []),
    "mic-off": ("M9 6.5a3 3 0 0 1 6 0V12a3 3 0 0 1-6 0zM6 11.5a6 6 0 0 0 12 0M12 17.5V21M4 4l16 16", "", []),
    "trash": ("M5 7h14M9.5 7V4.5h5V7M7 7l1 13h8l1-13", "", []),
    "refresh": ("M19.5 12a7.5 7.5 0 1 1-2.2-5.3M19.5 4.5V9H15", "", []),
    "play": ("", "M9 6.5v11l9-5.5z", [(12, 12, 9)]),
    "check": ("M5 12.5l4.5 4.5L19 7.5", "", []),
    "plug": ("M9 3.5v4M15 3.5v4M6.5 7.5h11v3a5.5 5.5 0 0 1-11 0zM12 16v4.5", "", []),
    "headphones": ("M4.5 15v-3a7.5 7.5 0 0 1 15 0v3M4.5 14.5h3v5h-3zM16.5 14.5h3v5h-3z", "", []),
    "keyboard": ("M3.5 7h17v10h-17zM7 10.5h.01M10.3 10.5h.01M13.7 10.5h.01M17 10.5h.01M8 14h8", "", []),
    "mouse": ("M8 8.5a4 4 0 0 1 8 0v7a4 4 0 0 1-8 0zM12 4.5v4", "", []),
    "phone": ("M8 3h8a1.5 1.5 0 0 1 1.5 1.5v15A1.5 1.5 0 0 1 16 21H8a1.5 1.5 0 0 1-1.5-1.5v-15A1.5 1.5 0 0 1 8 3zM11 18h2", "", []),
    "device": ("M12 4v16M8 8l4-4 4 4", "", []),
    "printer": ("M7 8V4h10v4M7 17H4.5V9.5A1.5 1.5 0 0 1 6 8h12a1.5 1.5 0 0 1 1.5 1.5V17H17M7 13.5h10V20H7z", "", []),
}

TILE = {
    "wifi": "#2f7cf6", "bluetooth": "#2f7cf6", "temas": ("#ff7a59", "#8b5cf6"), "fondo": "#1fb0e6",
    "efectos": "#6d5dfc", "comportamiento": "#8a8a93", "ventanas": "#2f7cf6", "escritorios": "#14b8a6",
    "bordes": "#64748b", "actividades": "#f59e0b", "busqueda": "#8a8a93", "atajos": "#8a8a93",
    "notificaciones": "#ff3b30", "sonido": "#ff2d55", "pantalla": "#2f7cf6", "energia": "#30c45a",
    "entrada": "#8a8a93", "impresoras": "#8a8a93", "almacenamiento": "#64748b", "usuarios": "#2f7cf6",
    "bloqueo": "#475569", "sesion": "#5e5ce6", "autoinicio": "#ff9500", "predeterminadas": "#0ea5e9",
    "accesibilidad": "#0a84ff", "acerca": "#8a8a93", "actualizaciones": "#8a8a93", "servicios": "#8a8a93", "todos": ("#9aa4b8", "#5b6478"),
}


def mix(hexc, t):
    """Aclara (t>0) u oscurece (t<0) un color."""
    r, g, b = (int(hexc[i:i + 2], 16) for i in (1, 3, 5))
    f = (lambda c: c + (255 - c) * t) if t > 0 else (lambda c: c * (1 + t))
    return "#%02x%02x%02x" % tuple(int(max(0, min(255, f(c)))) for c in (r, g, b))


def glyph(name, color, width):
    d, fill, circles = G[name]
    if name == "todos":
        width = width * 1.9
    out = ""
    if d:
        out += f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{width}" stroke-linecap="round" stroke-linejoin="round"/>'
    if fill:
        out += f'<path d="{fill}" fill="{color}"/>'
    for cx, cy, r in circles:
        out += f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="{color}" stroke-width="{width}"/>'
    return out


def tile(name):
    c = TILE[name]
    top, bot = (c if isinstance(c, tuple) else (mix(c, 0.28), mix(c, -0.06)))
    return f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" width="64" height="64">
<defs>
<linearGradient id="bg" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{top}"/><stop offset="1" stop-color="{bot}"/></linearGradient>
<linearGradient id="gl" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff" stop-opacity=".38"/><stop offset=".5" stop-color="#fff" stop-opacity=".06"/><stop offset=".5" stop-color="#fff" stop-opacity="0"/></linearGradient>
<linearGradient id="rim" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff" stop-opacity=".7"/><stop offset=".45" stop-color="#fff" stop-opacity=".1"/><stop offset="1" stop-color="#fff" stop-opacity=".25"/></linearGradient>
</defs>
<rect x="3" y="3" width="58" height="58" rx="15" fill="url(#bg)"/>
<rect x="3" y="3" width="58" height="58" rx="15" fill="url(#gl)"/>
<rect x="3.6" y="3.6" width="56.8" height="56.8" rx="14.4" fill="none" stroke="url(#rim)" stroke-width="1.2"/>
<g transform="translate(14 14) scale(1.5)" opacity=".97">{glyph(name, "#ffffff", 2)}</g>
</svg>'''


def loose(name, color="#8e8e93"):
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24">{glyph(name, color, 1.8)}</svg>'


def wifi_level(n, locked):
    arcs = ["M9 16.4a4.2 4.2 0 0 1 6 0", "M6 13a9 9 0 0 1 12 0", "M3 9.5a13.5 13.5 0 0 1 18 0"]
    body = '<path d="M12 19.6h.01" stroke="#8e8e93" stroke-width="2.4" stroke-linecap="round"/>'
    for i, a in enumerate(arcs):
        op = "1" if i < n - 1 else ".28"
        body += f'<path d="{a}" fill="none" stroke="#8e8e93" stroke-opacity="{op}" stroke-width="1.8" stroke-linecap="round"/>'
    if locked:
        body += '<rect x="16" y="15.5" width="6" height="5" rx="1" fill="#8e8e93"/><path d="M17.3 15.5v-1.3a1.7 1.7 0 0 1 3.4 0v1.3" fill="none" stroke="#8e8e93" stroke-width="1.2"/>'
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24">{body}</svg>'


for n in TILE:
    open(os.path.join(OUT, f"c-{n}.svg"), "w").write(tile(n))
for n in G:
    open(os.path.join(OUT, f"g-{n}.svg"), "w").write(loose(n))
for lvl in range(1, 5):
    for lk in (False, True):
        open(os.path.join(OUT, f"g-wifi-{lvl}{'-lock' if lk else ''}.svg"), "w").write(wifi_level(lvl, lk))
print(len(os.listdir(OUT)), "iconos")
