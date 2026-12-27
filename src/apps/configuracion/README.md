# Configuración de Isla

App de configuración para **KDE Plasma 6.8 en Fedora 45** (Wayland). La ventana es de vidrio translúcido y KWin desenfoca de verdad lo que hay detrás. Los ajustes cambian la configuración real de Plasma: no es una maqueta.

## Instalar

La instala IslaUI en tu usuario (`~/.local`), sin contraseña.

Para abrir directo en una sección: `cristal-settings pantalla` (también `wifi`, `temas`, `efectos`, `energia`, `atajos`…).

## Cómo aplica cada cambio

| Área | Mecanismo |
|---|---|
| Tema global, claro/oscuro | `plasma-apply-lookandfeel -a` |
| Esquema de color y acento | `plasma-apply-colorscheme` / `--accent-color` |
| Iconos, cursores, tema de Plasma | `plasma-changeicons`, `plasma-apply-cursortheme`, `plasma-apply-desktoptheme` |
| Fondo de pantalla | `plasma-apply-wallpaperimage` + `kscreenlockerrc` |
| Efectos de KWin | `kwinrc [Plugins]` + D-Bus `org.kde.kwin.Effects` (cargar/descargar en vivo) |
| Ventanas, bordes, luz nocturna | `kwinrc` + `org.kde.KWin.reconfigure` |
| Escritorios virtuales | D-Bus `org.kde.KWin.VirtualDesktopManager` |
| Actividades | D-Bus `org.kde.ActivityManager` |
| Ratón y touchpad | D-Bus `org.kde.KWin.InputDevice` (en vivo) + `kcminputrc [Libinput]` |
| Pantallas, HDR, VRR, escala, brillo | `kscreen-doctor` |
| Energía | `powerdevilrc` + `reparseConfiguration`; perfiles por D-Bus de PowerDevil (como el widget de batería) |
| Sonido | `pactl` (PipeWire) |
| Wi‑Fi / Bluetooth | `nmcli` / `bluetoothctl` |
| Notificaciones, KRunner, bloqueo, sesión | `plasmanotifyrc`, `krunnerrc`, `kscreenlockerrc`, `ksmserverrc` |
| Servicios en segundo plano | D-Bus `org.kde.kded6` |
| Acerca de | `kinfo` |

Todo se escribe con KConfig usando la marca *Notify*, así que Plasma y las apps abiertas se enteran al momento. Para lo que no tiene sentido duplicar (SDDM, reglas de ventanas, editar atajos, perfiles de color, límite de carga de la batería), cada página abre el módulo oficial de KDE como proceso aparte con `kcmshell6 <kcm>`, para que se vea con tu tema. La configuración de cada efecto de KWin sí se abre en una ventana propia de la app.

## Notas

- **Desenfoque:** usa `KWindowEffects::enableBlurBehind` y `enableBackgroundContrast`. El efecto «Desenfoque» de KWin tiene que estar activo; se puede activar desde la propia app, en Efectos de escritorio. La opacidad del vidrio se ajusta en esa misma página.
- **Fuentes y estilo de aplicaciones:** algunas apps abiertas tienen que reiniciarse para tomar el cambio.
- **Wi‑Fi:** al conectarte a una red nueva, la contraseña se pasa a `nmcli` como argumento.
- **Revisar antes de usar:** las claves de configuración siguen Plasma 6.x. Si una opción no surte efecto en tu equipo, el módulo oficial de esa sección sigue a un clic.

## Estructura

```
src/backend.cpp   KConfig, D-Bus, procesos, /sys y desenfoque
src/main.cpp      arranque y proveedor de iconos (image://icon/…)
icons/            set de iconos propio en SVG (c-* azulejos, g-* glifos)
tools/make_icons.py  genera ese set: edita colores o trazos y vuelve a ejecutarlo
qml/Pages.js      todas las páginas y filas: archivo/grupo/clave de cada ajuste
qml/Sys.qml       lectura/escritura y acciones especiales
qml/*.qml         ventana, barra lateral, controles y páginas propias
```

Para añadir un ajuste basta con una línea en `Pages.js`, por ejemplo:

```js
sw("Ventanas tambaleantes", ["kwinrc", "Plugins", "wobblywindowsEnabled"], false, { apply: "kwin" })
```
