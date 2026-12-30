/*
    Basado en el efecto «squash» de KWin, SPDX-FileCopyrightText: 2018 Vlad Zahorodnii
    SPDX-License-Identifier: GPL-2.0-or-later
*/
"use strict";
// La ventana vuela a su icono del dock y vuelve, con el cristal puesto todo el camino.

// Parte que no dibuja nada: hace que KWin repinte la pantalla entera mientras dura la animación.
// Sin ella, con escalas como 175 % el desenfoque copia el fondo a trozos, quedan líneas de 1 px
// sin copiar y salen franjas negras
const repintar = { type: Effect.Generic };

// destino: el icono que publica el dock; sin icono, el centro de abajo de la propia ventana
function icono(w) {
    const i = w.iconGeometry, g = w.geometry;
    if (i.width && i.height) return i;
    return { x: g.x + g.width / 2, y: g.y + g.height, width: 1, height: 1 };
}

// Como en un teléfono: al guardar se encoge frenando y se funde en el icono; al volver sale de él.
// Todo empieza y termina A LA VEZ: con una parte retrasada KWin recorta la ventana mientras espera,
// y al acabar una parte se suelta el desenfoque
function mover(w, guardar, esconder) {
    const g = w.geometry, i = icono(w);
    const dura = animationTime(esconder ? 340 : 400);
    const curva = QEasingCurve.OutCubic;
    const tam = [{ value1: g.width, value2: g.height }, { value1: i.width, value2: i.height }];
    const pos = [{ value1: 0, value2: 0 },
                 { value1: i.x - g.x - (g.width - i.width) / 2, value2: i.y - g.y - (g.height - i.height) / 2 }];
    const de = esconder ? 0 : 1, a = 1 - de;
    const partes = [
        { type: Effect.Size, from: tam[de], to: tam[a], curve: curva },
        { type: Effect.Translation, from: pos[de], to: pos[a], curve: curva },
        // al guardar se desvanece al final, ya sobre el icono; al volver aparece enseguida
        { type: Effect.Opacity, from: esconder ? 1 : 0, to: esconder ? 0 : 1,
          curve: esconder ? QEasingCurve.InCubic : QEasingCurve.OutCubic },
        repintar
    ];
    w.setData(Effect.WindowForceBlurRole, true);
    w[guardar] = animate({ window: w, duration: dura, keepAlive: false, animations: partes });
}

function cambiar(w) {
    if (effects.hasActiveFullScreenEffect) return;
    const esconder = w.minimized;
    const antes = esconder ? "islauiVuelve" : "islauiSeVa", ahora = esconder ? "islauiSeVa" : "islauiVuelve";
    w.setData(Effect.WindowForceBlurRole, true);
    // si se arrepiente a medio camino, se da la vuelta desde donde está
    if (w[antes]) {
        if (redirect(w[antes], Effect.Backward)) return;
        cancel(w[antes]);
        delete w[antes];
    }
    if (w[ahora]) {
        if (redirect(w[ahora], Effect.Forward)) return;
        cancel(w[ahora]);
    }
    mover(w, ahora, esconder);
}

function vigilar(w) { w.minimizedChanged.connect(() => cambiar(w)); }

effect.animationEnded.connect(w => w.setData(Effect.WindowForceBlurRole, null));
effects.windowAdded.connect(vigilar);
for (const w of effects.stackingOrder) vigilar(w);
