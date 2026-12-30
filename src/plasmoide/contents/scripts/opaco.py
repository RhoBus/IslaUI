"""Le dice a KWin qué parte de una ventana es opaca. Con eso deja de pintar (y de desenfocar) lo que
queda detrás, sin cambiar nada de lo que se ve. Qt no lo hace solo en ventanas con transparencia.
Si algo no está disponible, no hace nada."""
import ctypes

from PyQt6 import sip
from PyQt6.QtCore import QByteArray
from PyQt6.QtGui import QGuiApplication


def _cargada(nombre):
    with open("/proc/self/maps", encoding="utf-8", errors="ignore") as f:
        for linea in f:
            if nombre in linea and "/" in linea:
                return ctypes.CDLL(linea[linea.index("/"):].strip())
    raise OSError(nombre)


class Opaco:
    def __init__(self):
        self._listo = None

    def _preparar(self):
        if self._listo is None:
            self._listo = False
            if QGuiApplication.platformName().startswith("wayland"):
                try:
                    gui, qtwl, wl = _cargada("libQt6Gui."), _cargada("libQt6WaylandClient."), _cargada("libwayland-client.")
                    interfaz = gui._ZN15QGuiApplication23platformNativeInterfaceEv
                    interfaz.restype, interfaz.argtypes = ctypes.c_void_p, []
                    self._recurso = qtwl._ZN15QtWaylandClient23QWaylandNativeInterface23nativeResourceForWindowERK10QByteArrayP7QWindow
                    self._recurso.restype, self._recurso.argtypes = ctypes.c_void_p, [ctypes.c_void_p] * 3
                    self._interfaz = interfaz()
                    self._version = wl.wl_proxy_get_version
                    self._version.restype, self._version.argtypes = ctypes.c_uint32, [ctypes.c_void_p]
                    # variádica: se declaran solo los argumentos fijos
                    self._enviar = wl.wl_proxy_marshal_flags
                    self._enviar.restype = ctypes.c_void_p
                    self._enviar.argtypes = [ctypes.c_void_p, ctypes.c_uint32, ctypes.c_void_p, ctypes.c_uint32, ctypes.c_uint32]
                    self._region = ctypes.c_void_p.in_dll(wl, "wl_region_interface")
                    self._listo = bool(self._interfaz)
                except (OSError, AttributeError, ValueError):
                    pass
        return self._listo

    def aplicar(self, ventana, ancho, alto, radio, opaca):
        """Toda la ventana menos las esquinas redondeadas; con opaca=False, nada."""
        if ventana is None or not ventana.isVisible() or not self._preparar():
            return False
        nombre_s, nombre_c = QByteArray(b"surface"), QByteArray(b"compositor")
        w = sip.unwrapinstance(ventana)
        superficie = self._recurso(self._interfaz, sip.unwrapinstance(nombre_s), w)
        compositor = self._recurso(self._interfaz, sip.unwrapinstance(nombre_c), w)
        if not superficie or not compositor:
            return False
        region = None
        if opaca and ancho > 2 * radio and alto > 2 * radio:
            v = self._version(compositor)
            # wl_compositor.create_region (1) y wl_region.add (1)
            region = self._enviar(compositor, 1, ctypes.addressof(self._region), v, 0, ctypes.c_void_p(None))
            if not region:
                return False
            for x, y, an, al in ((radio, 0, ancho - 2 * radio, alto), (0, radio, ancho, alto - 2 * radio)):
                self._enviar(region, 1, None, v, 0, ctypes.c_int32(x), ctypes.c_int32(y), ctypes.c_int32(an), ctypes.c_int32(al))
        # wl_surface.set_opaque_region (4); vale desde el siguiente fotograma
        self._enviar(superficie, 4, None, self._version(superficie), 0, ctypes.c_void_p(region))
        if region:
            self._enviar(region, 0, None, self._version(region), 1)       # wl_region.destroy
        return True
