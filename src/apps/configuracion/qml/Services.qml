import QtQuick
import QtQuick.Controls.Basic
import Cristal
import CristalBackend

// Módulos de kded6: cargar/descargar en vivo y recordar al iniciar sesión.
Card {
    id: s
    readonly property var names: ({
        "networkmanagement": "Gestión de redes", "bluedevil": "Bluetooth", "freespacenotifier": "Aviso de poco espacio en disco",
        "ktimezoned": "Cambios de zona horaria", "statusnotifierwatcher": "Iconos de la bandeja del sistema",
        "plasma_accentcolor_service": "Acento a partir del fondo", "keyboard": "Distribución del teclado",
        "remotenotifier": "Avisos de carpetas remotas", "smart": "Salud de los discos (SMART)",
        "device_automounter": "Montaje automático", "gtkconfig": "Tema de las aplicaciones GTK", "kded_bolt": "Thunderbolt",
        "solidautoeject": "Expulsión automática", "inotify": "Vigilancia de archivos (KIO)", "printmanager": "Avisos de impresión",
        "baloosearchmodule": "Búsqueda de archivos", "colorcorrectlocationupdater": "Ubicación para la luz nocturna",
        "appmenu": "Menú global", "kameleon": "Color de los LED del teclado", "browserintegrationreminder": "Integración con el navegador",
        "donationmessage": "Recordatorio de donación", "touchpad": "Touchpad", "audioshortcutsservice": "Atajos de audio",
        "kded_kded_accounts": "Cuentas en línea", "proxyscout": "Detección automática de proxy", "wackdeclare": "Detección de fallos"
    })
    readonly property var known: Object.keys(names)
    property var loaded: Backend.dbusCall("org.kde.kded6", "/kded", "org.kde.kded6", "loadedModules") || []
    property var mods: {
        var all = known.slice()
        loaded.forEach(m => { if (all.indexOf(m) < 0) all.push(m) })
        return all.filter(m => loaded.indexOf(m) >= 0 || names[m]).sort((x, y) => (s.names[x] || x).localeCompare(s.names[y] || y))
    }
    function kded(m, args, sig) { return Backend.dbusCall("org.kde.kded6", "/kded", "org.kde.kded6", m, args, sig) }

    Repeater {
        model: s.mods
        delegate: TextRow {
            width: parent.width; first: index === 0
            label: s.names[modelData] || modelData
            sub: modelData
            GSwitch {
                checked: s.loaded.indexOf(modelData) >= 0
                onToggled: {
                    s.kded(checked ? "loadModule" : "unloadModule", [modelData], "s")
                    s.kded("setModuleAutoloading", [modelData, checked], "sb")
                    s.loaded = s.kded("loadedModules") || []
                }
            }
        }
    }
}
