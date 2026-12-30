/*
    Basado en el efecto «maximize» de KWin, SPDX-FileCopyrightText: 2012 Martin Gräßlin
    SPDX-License-Identifier: GPL-2.0-or-later
*/
"use strict";
// Maximizar y restaurar con un rebote elástico que no quita el cristal.
// Una sola imagen de la ventana creciendo o encogiéndose: fundir la anterior con la nueva
// (CrossFadePrevious) dejaba ver las dos a la vez, con el texto doble, y parecía un parpadeo

const dura = () => animationTime(460);

// Parte que no dibuja nada: hace que KWin repinte la pantalla entera mientras dura la animación.
// Sin ella, con escalas como 175 % el desenfoque copia el fondo a trozos, quedan líneas de 1 px
// sin copiar y salen franjas negras
const repintar = { type: Effect.Generic };

function parar(w) {
    if (w.islauiForma) {
        cancel(w.islauiForma);
        delete w.islauiForma;
    }
}

function antes(w) {
    if (!w.visible) return;
    w.islauiGeo = Object.assign({}, w.geometry);
    parar(w);
}

function despues(w) {
    const v = w.islauiGeo;
    if (!w.visible || !v) return;
    const n = w.geometry;
    w.setData(Effect.WindowForceBlurRole, true);
    w.islauiForma = animate({
        window: w, duration: dura(),
        animations: [
            { type: Effect.Size, from: { value1: v.width, value2: v.height }, to: { value1: n.width, value2: n.height },
              curve: QEasingCurve.OutBack },
            { type: Effect.Translation, to: { value1: 0, value2: 0 },
              from: { value1: v.x - n.x - (n.width - v.width) / 2, value2: v.y - n.y - (n.height - v.height) / 2 },
              curve: QEasingCurve.OutBack },
            repintar
        ]
    });
}

// si se cambia el tamaño a medio camino, se deja de animar
function movida(w, previa) {
    if (!w.islauiForma || !w.islauiGeo) return;
    const g = w.geometry;
    if (g.width === previa.width && g.height === previa.height) return;
    if (w.islauiGeo.width === previa.width && w.islauiGeo.height === previa.height) return;
    parar(w);
    w.setData(Effect.WindowForceBlurRole, null);
}

function vigilar(w) {
    w.windowFrameGeometryChanged.connect(movida);
    w.windowMaximizedStateAboutToChange.connect(antes);
    w.windowMaximizedStateChanged.connect(despues);
}

effect.animationEnded.connect(w => w.setData(Effect.WindowForceBlurRole, null));
effects.windowAdded.connect(vigilar);
for (const w of effects.stackingOrder) vigilar(w);
