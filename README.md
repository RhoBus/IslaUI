<p align="center"><img src="instalador/islaui.svg" width="140" alt="Logo de IslaUI"></p>

# IslaUI

**Tu escritorio Plasma, de cristal líquido.** Creado por **Julian G**.

IslaUI es una interfaz para KDE Plasma 6 con una Dynamic Island, dock propio, centro de control y un tema de cristal para las aplicaciones.

## Instalar

1. **[⬇ Descarga instalador.sh](https://github.com/Yulian7G/IslaUI/releases/latest/download/instalador.sh)**
2. Abre tu carpeta de Descargas, haz clic derecho en un espacio vacío → **Abrir terminal aquí**.
3. Escribe `bash instalador.sh`, pulsa Intro y sigue las instrucciones del instalador.

Para actualizar: **Configuración de Isla → Actualizaciones de IslaUI → Descargar e instalar**. Se actualiza ahí mismo, sin abrir el instalador; si la versión trae funciones nuevas, al terminar verás una pantalla de bienvenida que las enseña.

Todo IslaUI viene dentro de ese archivo. Necesita internet para bajar los paquetes que le falten a tu sistema y la voz del asistente.

![El escritorio de IslaUI: barra, widgets y dock](docs/escritorio.jpg)

![Bienvenida del instalador](docs/bienvenida.png)

## Qué trae

| Novedad | Ventaja |
|---|---|
| **Dynamic Island** | Música, avisos y copias de archivos en una píldora, sin abrir ventanas |
| **Centro de control** | Wi‑Fi, Bluetooth, brillo (pantalla y teclado), volumen y batería a un clic |
| **Dock propio** | Rebote, ampliación, papelera, arrastrar para ordenar y minimizar al icono |
| **Cristal líquido** | El mismo material con desenfoque en barra, menús y ventanas |
| **Aplicaciones a juego** | Semáforo a la izquierda, controles redondeados e iconos propios (KDE, GTK y Chrome) |
| **Configuración de Isla** | Los ajustes reales de Plasma en una ventana de cristal |
| **Archivos de Isla** | Gestor de archivos con pestañas, vista previa y terminal |
| **Terminal Isla** | Terminal de cristal con pestañas, colores a elegir, cursor animado y barra de estado |
| **Identidad propia** | Logo, pantalla de arranque animada y «Acerca de este sistema» con el nombre de tu distro |

![Novedades](docs/novedades.png)

**Faro, el buscador de Isla:** sustituye a KRunner. Pulsa **Alt+Espacio** o teclea en el escritorio para ver tus apps por categorías y buscar, al estilo macOS Tahoe. Necesita la Isla dinámica; al desinstalar vuelve KRunner.

**Asistente (Beta):** pulsa **Meta+Mayús+Espacio**, el botón ✦ de Faro o **Ctrl+Intro** en él. Es solo por texto: escribes y contesta hablando. No abre el micrófono. Abre apps y webs y ajusta volumen, brillo y música. La hora, el clima, el volumen, el brillo, la música y abrir apps funcionan sin IA. Responde en voz alta con las voces neuronales de Edge (la frase de cada respuesta se envía a Microsoft mediante [edge-tts](https://github.com/rany2/edge-tts), no oficial) y con [Piper](https://github.com/OHF-Voice/piper1-gpl) en el equipo si no hay internet. Di «voz de hombre», «voz de mujer», «voz local» o «no hables». La IA solo se usa si la nombras («pregúntale a la IA…», que usa ChatGPT; «pregúntale a Gemini…») o tocas el botón; para eso necesita tu clave de [Gemini](https://aistudio.google.com/apikey) o de la [API de OpenAI](https://platform.openai.com/api-keys) (se paga aparte de ChatGPT Plus). Di o escribe «usa ChatGPT» o «usa Gemini» para cambiar. También tiene icono en el dock.

**Música:** «pon Blinding Lights», «pon música de Zoé» o «pon el álbum Un verano sin ti» reproducen en [Cider](https://cider.sh) a través de su API local (actívala en Ajustes → Conectividad; si pide token, `python3 ~/.local/share/plasma/plasmoids/org.local.dynamicisland/contents/scripts/gemini.py setkey cider`). Sin Cider se abre YouTube Music.

**Bloqueo y apagado:** pantalla de bloqueo y menú de apagado de cristal. Se ponen desde el instalador. No cambian tu configuración; si fallan al cargar, Plasma usa los suyos.

**Ajustes de IslaUI:** en Configuración de Isla, apartado IslaUI. Apariencia de las aplicaciones (oscura, clara en Beta o automática por hora), color de acento, opacidad, tamaño y ampliación del dock, concentración con temporizador y aviso de versiones nuevas desde tu repositorio de GitHub.

**Temporizadores:** escribe `timer 10` (o `temporizador 90 s`, `timer 1 h`) en Faro. La cuenta va en la píldora; tócala para pausar o cancelar.

**IslaDrop:** envía archivos a tu teléfono. Ábrelo desde el Centro de control, desde la app **IslaDrop** o soltando un archivo sobre la píldora. Necesita KDE Connect en el equipo y en el teléfono. Tiene su propio sonido al abrir, al terminar de enviar y cuando el envío falla o se cancela.

**Portapapeles:** el botón junto a la búsqueda de Faro muestra el texto copiado (no imágenes).

**Capturas:** Win + Impr Pant captura la pantalla completa. Como en macOS Tahoe, la imagen se encoge hasta la esquina y queda flotando: arrástrala, deslízala a la derecha para quitarla, o usa Anotar, IslaDrop o Borrar. Se activa el guardado automático de Spectacle; al desactivarlo en Ajustes vuelve como estaba.

**Editor:** toca la miniatura para anotar (lápiz, resaltador, flechas, figuras, texto), pixelar o recortar. Guarda una copia «(editada)» y no toca el original. Copiar al portapapeles necesita `wl-clipboard`.

**Fotos de Isla:** biblioteca por años, meses o todas, favoritas, videos, capturas, álbumes (tus carpetas) y eliminadas con restaurar. Permite seleccionar varias, buscar, ver en presentación, editar y enviar con IslaDrop. Los videos se ven en la misma app (QtMultimedia) y para sus miniaturas usa `ffmpeg`.

**Widgets:** reloj, calendario, clima, batería, música, sistema, fotos y progreso, con varios estilos cada uno. El escritorio empieza vacío. Abre la app **Widgets** (o Ajustes de IslaUI) para añadirlos, moverlos, cambiar su tamaño o quitarlos; mantener pulsado uno también entra a editar. En el de Fotos, «Elegir fotos» permite usar todas, Favoritas, una carpeta o fotos sueltas.

**Esquinas activas:** se eligen en Configuración de Isla → IslaUI → Escritorio. Si KWin ya usa una esquina, quítale ahí su acción en Preferencias del sistema.

**IslaStage:** el interruptor del Centro de control, **Meta+Mayús+E** o Configuración de Isla. La app que usas queda al centro y las demás se guardan en miniaturas a la izquierda; un clic las intercambia.

**Mission Control:** asígnalo a una esquina activa en Configuración de Isla → IslaUI → Escritorio. Las ventanas del escritorio salen en miniatura y en vivo, sin encimarse; arriba cambias, creas o quitas escritorios, y puedes arrastrar una ventana a otro.

## Así se ve

![La isla con música y el centro de control](docs/isla-y-centro.jpg)

| Configuración de Isla | Terminal Isla |
|---|---|
| ![Configuración de Isla](docs/configuracion.jpg) | ![Terminal Isla](docs/terminal.jpg) |
| **Archivos de Isla** | **Faro, el buscador de Isla** |
| ![Archivos de Isla](docs/archivos.jpg) | ![Faro, el buscador de Isla](docs/faro.jpg) |

## Requisitos

- **KDE Plasma 6.3 o más nuevo** en sesión Wayland
- Una distro con `dnf`, `apt`, `pacman` o `zypper`
- Conexión a internet la primera vez, para instalar paquetes
- Tu contraseña, para el tema de las aplicaciones

| Distro | Estado |
|---|---|
| Fedora KDE | Desarrollado y usado aquí (Plasma 6.8, Qt 6.12); probado también en Plasma 6.7 |
| Kubuntu 25.04+, KDE neon, Debian 13 | Admitida, **sin probar** |
| Arch y derivadas | Admitida, **sin probar** |
| openSUSE Tumbleweed | Admitida, **sin probar** |
| Kinoite, Bazzite, SteamOS y otros sistemas inmutables | No compatible todavía |

Si la pruebas en otra distro, abre un *issue* contando cómo te fue.

> [!WARNING]
> IslaUI se ha usado en **solo dos equipos** (ASUS Zenbook 2880×1800 y Lenovo Ideapad 1366×768). Modifica tu escritorio: haz una copia de lo importante antes de instalar.

## Sobre el instalador

Necesita KDE Plasma 6.3 o más nuevo. Puedes elegir cada parte por separado y antes de instalar paquetes se te pregunta. El registro queda en `~/islaui-instalador.log`.

Para revisar el código sin instalar nada: `bash instalador.sh --extraer IslaUI-src`

![Opciones del instalador](docs/opciones.png)

## Desinstalar

Abre de nuevo el instalador y pulsa **«Desinstalar IslaUI»**. Devuelve tus ajustes de tema y recupera la copia del escritorio hecha antes de colocar la barra (los cambios de paneles y widgets posteriores se pierden). Los paquetes instalados se quedan.

## Actualizaciones de Plasma

El estilo y la barra de ventana se compilan contra tu versión de Qt y KDE. Después de una actualización grande, ejecuta el instalador otra vez.

## Pantalla de arranque

![Pantalla de arranque](docs/arranque.png)

La de Plasma se cierra en un segundo, así que IslaUI pone la suya (unos 5 segundos, un clic la salta). Para verla sin cerrar sesión:

```bash
~/.local/share/islaui/arranque/islaui-arranque
```

## Better Blur DX

El instalador puede reemplazar el desenfoque de KDE por [Better Blur DX](https://github.com/xarblu/kwin-effects-better-blur-dx) (GPL, proyecto de terceros): descarga la versión 2.6.0 desde GitHub y la compila en tu equipo. Si una actualización de Plasma hace que deje de cargar, vuelve solo el desenfoque de KDE; ejecuta el instalador otra vez para recompilarlo. En equipos modestos (perfil Ligero) viene desmarcado, y elegir Ligero lo apaga si ya estaba puesto.

## Rendimiento

El instalador recomienda un perfil según tu equipo (**Completo**, **Equilibrado** o **Ligero**). Se cambia cuando quieras en **Configuración de Isla → IslaUI → Rendimiento**, también opción por opción.

## Privacidad

El widget del clima usa servicios de terceros:

- **Ubicación automática:** primero GeoClue; si no responde, envía los identificadores (BSSID) y la señal de las **redes Wi‑Fi cercanas** a [beaconDB](https://beacondb.net); como último recurso, usa tu IP con [ipwho.is](https://ipwho.is).
- **Asistente:** lo básico no sale de tu equipo; las preguntas libres se envían, como texto, a Google o a OpenAI. Con una clave gratuita, Google puede usarlas para mejorar sus productos y personas pueden revisarlas; no le cuentes nada sensible. La clave se guarda en `~/.config/islaui/gemini.key`.
- **Clima y búsqueda de ciudades:** [Open-Meteo](https://open-meteo.com).
- **Nombre del lugar:** [Nominatim / OpenStreetMap](https://nominatim.org) o [BigDataCloud](https://www.bigdatacloud.com).

Si eliges una ciudad a mano, deja de detectar tu ubicación. IslaUI no tiene servidores propios ni telemetría. Para avisarte de versiones nuevas consulta GitHub cada 30 minutos y al abrir la página de actualizaciones; se apaga en **Actualizaciones de IslaUI → Avisarme de versiones nuevas**.

## Problemas conocidos

- En Chrome con «Usar GTK», algunos interruptores se ven de un azul apagado.
- Una aplicación Flatpak que se cierre al abrir se puede corregir con:
  `flatpak override --user --env=QT_QUICK_CONTROLS_STYLE=org.kde.desktop ID_DE_LA_APP`

## Compilar el instalador

```bash
bash construir.sh   # genera instalador.sh
```

## Licencia y marcas

[GPL-2.0-or-later](LICENSE). © 2026 Julian G.

Archivos de Isla y Terminal Isla usan [pyte](https://github.com/selectel/pyte) (LGPL-3.0) y [wcwidth](https://github.com/jquast/wcwidth) (MIT); sus licencias están en `src/apps/archivos/vendor/licencias`.

IslaUI es un proyecto independiente, inspirado en el diseño de otros sistemas. No está afiliado ni respaldado por Apple, KDE, Fedora ni Google; sus nombres y marcas pertenecen a sus dueños.
