#!/usr/bin/env python3
"""La ventana del modo rescate. Sale 0 solo si se pulsa «Restaurar» con el ratón (o el panel táctil).
Si estabas escribiendo cuando apareció, el teclado no la acepta: ningún botón toma el foco."""
import sys
from PyQt6.QtCore import Qt, QTimer
from PyQt6.QtWidgets import QApplication, QDialog, QHBoxLayout, QLabel, QPushButton, QVBoxLayout


def ventana():
    d = QDialog()
    d.setWindowTitle("IslaUI")
    d.setWindowFlag(Qt.WindowType.WindowStaysOnTopHint)
    caja = QVBoxLayout(d)
    caja.setContentsMargins(28, 24, 28, 20)
    caja.setSpacing(12)
    for texto, estilo in (("La isla dejó de responder", "font-size: 17pt; font-weight: 600"),
                          ("Te pusimos un panel para que sigas usando tu equipo.\n¿Quieres restaurar IslaUI?", "")):
        e = QLabel(texto)
        e.setStyleSheet(estilo)
        e.setAlignment(Qt.AlignmentFlag.AlignCenter)
        caja.addWidget(e)
    fila = QHBoxLayout()
    botones = []
    for texto, accion in (("Ahora no", d.reject), ("Restaurar", d.accept)):
        b = QPushButton(texto)
        b.setFocusPolicy(Qt.FocusPolicy.NoFocus)
        b.setAutoDefault(False)
        b.setDefault(False)
        b.setMinimumHeight(36)
        b.setEnabled(False)                 # un instante apagados: evita el clic que ya venía en camino
        b.clicked.connect(accion)
        fila.addWidget(b)
        botones.append(b)
    caja.addLayout(fila)
    QTimer.singleShot(1200, lambda: [b.setEnabled(True) for b in botones])
    return d


if __name__ == "__main__":
    app = QApplication(sys.argv)
    app.setDesktopFileName("org.islaui.restaurar")
    sys.exit(0 if ventana().exec() == QDialog.DialogCode.Accepted else 1)
