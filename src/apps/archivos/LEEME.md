# Archivos de Isla — gestor de archivos para Fedora KDE

## Instalación

```bash
unzip tahoe-files.zip && cd tahoe-files
./install.sh            # instala solo para tu usuario, en ~/.local
./install.sh --default  # además lo hace el gestor de archivos predeterminado
```

El instalador **no instala ni actualiza paquetes del sistema**: solo comprueba que estén y, si falta algo, te dice qué comando usar. En Fedora KDE necesita `python3-pyqt6` y `kf6-kwindowsystem`. Si falta alguno, actualiza primero todo el sistema y luego instálalo:

```bash
sudo dnf upgrade --refresh && sudo dnf install python3-pyqt6 kf6-kwindowsystem
```

Opcional, para miniaturas de vídeo y PDF: `sudo dnf install ffmpegthumbnailer poppler-utils`.

Para desinstalar: `./uninstall.sh` (si era el predeterminado, vuelve a Dolphin).

Para comprobar el efecto de vidrio: `tahoe-files --diagnostico`.

## Qué incluye

- **Aspecto Tahoe**: barra lateral flotante, botones de cápsula de vidrio, semáforos de ventana, carpetas azules con símbolos, selección redondeada, modo claro/oscuro automático (sigue a KDE) y colores de acento de macOS.
- **Vistas**: iconos (con control deslizante de tamaño), lista con triángulos desplegables y columnas con previsualización.
- **Funciones de Dolphin**: pestañas, vista dividida (F3), panel de previsualización (F11), terminal (F4), filtro mientras escribes, búsqueda recursiva (Intro en el buscador), deshacer (Ctrl+Z) y clic central para abrir en una pestaña.
- **Archivos**: copiar, cortar y pegar (compatible con el portapapeles de Dolphin), arrastrar y soltar, papelera con restauración, comprimir/extraer, duplicar, enlaces, renombrar varios a la vez, «Abrir con», permisos y «Obtener información».
- **Vista rápida** con Espacio: imágenes, PDF, texto, vídeo y audio.
- **Etiquetas de color** compatibles con KDE (`user.xdg.tags`) y búsquedas por etiqueta y recientes.
- **Unidades**: montar y expulsar USB y discos (udisks2).
- **Miniaturas** compartidas con Dolphin (`~/.cache/thumbnails`).

Pulsa **Ctrl+Mayús+/** dentro de la app para ver todos los atajos.


## Funciones de Dolphin (versión 1.3)

- **Carpetas de red y teléfonos** (`smb://`, `sftp://`, `ftp://`, `webdav://`, `mtp:/`…). Usan **kio-fuse**, el mismo sistema de KDE (KIO) que Dolphin. Para conectarte, usa Ctrl+K («Conectar al servidor»), escribe la dirección en Ctrl+L o elígela en la sección «Red» de la barra lateral. Si el servidor pide contraseña, KDE te la pregunta con su diálogo de siempre. Necesita `kio-fuse` (`sudo dnf install kio-fuse`).
- **Menú «Acciones»** con los *service menus* de KDE, los mismos que ve Dolphin. También incluye «Enviar con KDE Connect» y «Comprimir/Extraer con Ark».
- **Terminal integrada (F4)**: es un panel bajo las carpetas. Sigue la carpeta que estás viendo y, si haces `cd` en la terminal, Archivos cambia de carpeta. Con Mayús+F4 se abre la app Terminal aparte.
- **Búsqueda por contenido** con Baloo, si tienes activado el indexado de archivos en KDE. Primero salen los resultados por contenido y luego los que coinciden por nombre.
- **Gestor predeterminado completo**: con `./install.sh --default` (o el botón de Preferencias), Archivos también responde a «Mostrar en carpeta» de otras apps aunque esté cerrado.

## Notas

- La ventana usa su propia barra de título (estilo Finder). Si prefieres la de KWin: Preferencias (Ctrl+,) → «Usar la barra de título del sistema».
- **Vidrio:** igual que la app Configuración, pide a KWin el desenfoque real detrás de la ventana (`KWindowEffects::enableBlurBehind` + `enableBackgroundContrast`, saturación 1.6). Usa la misma opacidad de vidrio que Configuración (`cristalsettingsrc`) y se puede cambiar en Preferencias (Ctrl+,). Necesita el efecto «Desenfoque» de KWin activo; si está apagado, la ventana se vuelve opaca sola.
- El vidrio requiere el PyQt6 de Fedora (`python3-pyqt6`). Un PyQt6 instalado con pip trae sus propias Qt y no puede hablar con KWin; en ese caso la app funciona igual pero opaca.
- La configuración se guarda en `~/.config/tahoe-files/config.json`.

## Menús de vidrio (versión 1.3.2)

Los menús del clic derecho tienen el mismo efecto de transparencia y desenfoque que la ventana (si el desenfoque de KWin está activo), con las esquinas redondeadas y el mismo contenido de siempre.

## Modo administrador, Actividades y Git (versión 1.4)

- **Abrir como administrador**: está en el menú de las carpetas y del fondo, y también puedes escribir `admin:/etc` en Ctrl+L. Funciona como en Dolphin, con **kio-admin**: Archivos sigue ejecutándose como tu usuario y cada cambio (crear, renombrar, copiar, mover, borrar) pasa por KIO, que pide la contraseña con el diálogo de KDE (polkit). Los archivos se abren como `admin:/…`, así que Kate y las demás apps de KDE pueden guardarlos. Mientras estás en ese modo sale una barra roja con el botón «Salir». En este modo no hay papelera: borrar es permanente y siempre pide confirmación. Las carpetas que solo root puede leer (como /root) no se pueden mostrar; Archivos ofrece abrirlas en Dolphin. Necesita `kio-admin` y `kde-cli-tools`.
- **Actividades**: es un submenú para vincular archivos y carpetas a tus actividades de Plasma.
- **Git**: en las carpetas de un repositorio, los iconos llevan un punto naranja si están modificados, verde si están añadidos al índice, gris si no tienen seguimiento y rojo si hay conflicto. El submenú «Git» permite añadir o quitar del índice, descartar cambios, hacer commit, pull, push y ver el historial.
