# -*- coding: utf-8 -*-
"""Cristal de Terminal Isla: desenfoque de KWin, igual que Configuración y Archivos de Isla."""
import configparser
import ctypes
import ctypes.util
import os
import re
import time

from PyQt6 import sip
from PyQt6.QtCore import QLibraryInfo, QRect, QRectF
from PyQt6.QtGui import QGuiApplication, QPainterPath, QRegion

try:
    from PyQt6.QtDBus import QDBusConnection, QDBusInterface, QDBusMessage
    HAVE_DBUS = True
except ImportError:
    HAVE_DBUS = False

XDG_CONFIG = os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config")


class KWinGlass:
    """Desenfoque real detrás de la ventana, igual que Configuración (cristal-settings):
    KWindowEffects::enableBlurBehind + enableBackgroundContrast(1.0, 1.0, 1.6) sobre una
    región redondeada 1 px por dentro del borde. Se llama a libKF6WindowSystem con ctypes."""

    def __init__(self):
        self.ok = False
        self.reason = ""
        self._blur = self._contrast = None
        self._fx = (0.0, None)
        self.dbus_error = ""
        try:
            self._load()
            self.ok = True
        except Exception as e:  # noqa
            self.reason = str(e)

    @staticmethod
    def _lib_file(name):
        for line in open("/proc/self/maps", encoding="utf-8", errors="ignore"):
            if name in line and "/" in line:
                return line[line.index("/"):].strip()
        return None

    def _load(self):
        libdir = QLibraryInfo.path(QLibraryInfo.LibraryPath.LibrariesPath)
        if not libdir.startswith(("/usr/lib", "/usr/lib64")):
            raise RuntimeError("PyQt6 no usa las Qt del sistema: instálalo con «sudo dnf install python3-pyqt6».")
        if QGuiApplication.platformName() not in ("wayland", "xcb"):
            raise RuntimeError(f"Plataforma «{QGuiApplication.platformName()}» sin desenfoque.")
        name = ctypes.util.find_library("KF6WindowSystem") or "libKF6WindowSystem.so.6"
        try:
            lib = ctypes.CDLL(name)
        except OSError:
            raise RuntimeError("Falta KF6 WindowSystem: instálalo con «sudo dnf install kf6-kwindowsystem».")
        path = self._lib_file("libKF6WindowSystem")
        data = open(path, "rb").read() if path else b""
        mb = re.search(rb"_ZN14KWindowEffects16enableBlurBehindEP7QWindowbRK7QRegion", data)
        mc = re.search(rb"_ZN14KWindowEffects24enableBackgroundContrastEP7QWindowbd+RK7QRegion", data)
        bname = (mb.group() if mb else b"_ZN14KWindowEffects16enableBlurBehindEP7QWindowbRK7QRegion").decode()
        self._blur = getattr(lib, bname)
        self._blur.argtypes = [ctypes.c_void_p, ctypes.c_bool, ctypes.c_void_p]
        self._blur.restype = None
        cname = (mc.group() if mc else b"_ZN14KWindowEffects24enableBackgroundContrastEP7QWindowbdddRK7QRegion").decode()
        try:
            self._contrast = getattr(lib, cname)
            nd = len(re.search(r"QWindowb(d+)RK7", cname).group(1))
            if nd != 3:
                raise AttributeError(cname)
            self._contrast.argtypes = [ctypes.c_void_p, ctypes.c_bool] + [ctypes.c_double] * nd + [ctypes.c_void_p]
            self._contrast.restype = None
        except AttributeError:
            self._contrast = None

    def effects(self):
        """Efectos cargados en KWin (caché de 3 s). None si no se puede preguntar."""
        t, fx = self._fx
        if time.monotonic() - t < 3:
            return fx
        fx = None
        if HAVE_DBUS:
            try:
                bus = QDBusConnection.sessionBus()
                props = QDBusInterface("org.kde.KWin", "/Effects", "org.freedesktop.DBus.Properties", bus)
                props.setTimeout(1500)
                msg = props.call("Get", "org.kde.kwin.Effects", "loadedEffects")
                if msg.type() == QDBusMessage.MessageType.ReplyMessage and msg.arguments():
                    v = msg.arguments()[0]
                    if hasattr(v, "variant"):
                        v = v.variant()
                    if isinstance(v, (list, tuple)):
                        fx = [str(x) for x in v]
                if fx is None:
                    eff = QDBusInterface("org.kde.KWin", "/Effects", "org.kde.kwin.Effects", bus)
                    eff.setTimeout(1500)
                    found = []
                    for name in ("blur", "forceblur", "better_blur", "kwin_better_blur", "contrast"):
                        r = eff.call("isEffectLoaded", name)
                        if r.type() == QDBusMessage.MessageType.ReplyMessage and r.arguments() and r.arguments()[0] is True:
                            found.append(name)
                    if r.type() == QDBusMessage.MessageType.ReplyMessage:
                        fx = found
                    else:
                        self.dbus_error = r.errorMessage()
            except Exception as e:  # noqa
                self.dbus_error = str(e)
                fx = None
        self._fx = (time.monotonic(), fx)
        return fx

    def blur_loaded(self):
        fx = self.effects()
        if fx is None:  # sin D-Bus: mirar kwinrc
            return self.kwinrc_blur()
        return any("blur" in e.lower() for e in fx)

    @staticmethod
    def kwinrc_blur():
        """Sin D-Bus: «Desenfoque» viene activo salvo blurEnabled=false; también cuenta
        cualquier desenfoque de terceros (Better Blur, Force Blur…) activado en [Plugins]."""
        cp = configparser.ConfigParser(strict=False, interpolation=None)
        try:
            cp.read(os.path.join(XDG_CONFIG, "kwinrc"), encoding="utf-8")
        except Exception:
            return True
        if not cp.has_section("Plugins"):
            return True
        if cp.get("Plugins", "blurEnabled", fallback="true").strip().lower() != "false":
            return True
        return any("blur" in k and k.endswith("enabled") and v.strip().lower() == "true"
                   for k, v in cp.items("Plugins"))

    def available(self):
        return self.ok and self.blur_loaded()

    def apply(self, window, rect, radius, enabled=True):
        """window: QWindow; rect: zona del marco en coordenadas de la ventana."""
        if not self.ok or window is None:
            return
        inset = 1
        r = QRect(rect).adjusted(inset, inset, -inset, -inset)
        if radius > 0:
            path = QPainterPath()
            path.addRoundedRect(QRectF(r), radius - inset, radius - inset)
            region = QRegion(path.toFillPolygon().toPolygon()).intersected(QRegion(r))
        else:
            region = QRegion(r)
        try:
            wp = sip.unwrapinstance(window)
            rp = sip.unwrapinstance(region)
            self._blur(wp, bool(enabled), rp)
            if self._contrast is not None:
                fx = self.effects()
                contrast = enabled and (fx is None or "contrast" in fx)
                self._contrast(wp, bool(contrast), 1.0, 1.0, 1.6, rp)
        except Exception as e:  # noqa
            self.reason = str(e)


def cristal_glass_default():
    """Usa la misma opacidad de vidrio que Configuración si está guardada."""
    cp = configparser.ConfigParser(strict=False, interpolation=None)
    try:
        cp.read(os.path.join(XDG_CONFIG, "cristalsettingsrc"), encoding="utf-8")
        return max(20, min(100, int(cp.get("General", "glass", fallback="62"))))
    except Exception:
        return 62
