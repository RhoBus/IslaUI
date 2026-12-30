"use strict";
// Ventanas de IslaUI: se abren creciendo con un pequeño rebote y se cierran con impulso, encogiéndose.

// Ni menús, ni avisos, ni las piezas de la isla (tienen sus propias animaciones), ni la pantalla de salida
function animable(w) {
    const clase = w.windowClass;
    if (/ksmserver|ksplashqml/.test(clase)) return false;
    if (clase === "plasmashell plasmashell" || clase === "plasmashell org.kde.plasmashell") {
        // Fotos, Ajustes y Acerca de no tienen marco, pero son ventanas como cualquier otra
        return w.hasDecoration || (w.normalWindow && /^(Fotos de Isla|Ajustes de IslaUI|Acerca de este equipo)/.test(w.caption));
    }
    if (/spectacle/.test(clase) && !w.hasDecoration) return false;
    if (w.hasDecoration) return true;
    if (w.popupWindow || w.lockScreen || w.outline || !w.managed) return false;
    return w.normalWindow || w.dialog;
}

// Las partes Effect.Generic no dibujan nada: hace que KWin repinte la pantalla entera mientras dura la animación.
// Sin ellas, con escalas como 175 % el desenfoque copia el fondo a trozos, quedan líneas de 1 px
// sin copiar y salen franjas negras

// el desenfoque del cristal se mantiene mientras la ventana se mueve
function cristal(w, poner) {
    w.setData(Effect.WindowForceBlurRole, poner ? true : null);
    w.setData(Effect.WindowForceBackgroundContrastRole, poner ? true : null);
}

effect.animationEnded.connect(w => cristal(w, false));

effects.windowAdded.connect(w => {
    if (effects.hasActiveFullScreenEffect || !w.visible || !animable(w) || effect.isGrabbed(w, Effect.WindowAddedGrabRole)) return;
    cristal(w, true);
    // las dos partes duran LO MISMO: al terminar una se suelta el desenfoque, y si la otra
    // siguiera moviéndose, el cristal desaparecería un instante
    const dura = animationTime(380);
    w.islauiEntrada = [
        animate({ window: w, type: Effect.Scale, from: 0.88, duration: dura, curve: QEasingCurve.OutBack }),
        animate({ window: w, type: Effect.Opacity, from: 0, duration: dura, curve: QEasingCurve.OutQuint }),
        animate({ window: w, type: Effect.Generic, duration: dura })
    ];
});

effects.windowClosed.connect(w => {
    if (effects.hasActiveFullScreenEffect || !w.visible || w.skipsCloseAnimation || !animable(w)
            || effect.isGrabbed(w, Effect.WindowClosedGrabRole)) return;
    if (w.islauiEntrada) {
        w.islauiEntrada.forEach(a => cancel(a));
        delete w.islauiEntrada;
    }
    cristal(w, true);
    // se despide como en un teléfono: toma impulso, se encoge y cae un poco. El fundido llega
    // al final porque KWin apaga el cristal al cuadrado de la opacidad: antes se perdía enseguida
    animate({
        window: w, duration: animationTime(320),
        animations: [
            { type: Effect.Scale, to: 0.72, curve: QEasingCurve.InBack },
            { type: Effect.Translation, to: { value1: 0, value2: 28 }, curve: QEasingCurve.InCubic },
            { type: Effect.Opacity, to: 0, curve: QEasingCurve.InExpo },
            { type: Effect.Generic }
        ]
    });
});
