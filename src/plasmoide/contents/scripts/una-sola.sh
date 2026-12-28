#!/bin/sh
# IslaUI va una sola vez: con dos copias, cada ventana (Fotos, widgets, asistente…) se abre doble y
# cada una guarda su propio estado. Se queda la del escritorio de la pantalla principal (si no hay
# ninguna en el escritorio, la primera de un panel). Solo mira la actividad actual.
js='var id = "org.local.dynamicisland", copias = [];
var ds = desktopsForActivity(currentActivity()).slice();
ds.sort(function (a, b) { return (a.screen < 0 ? 99 : a.screen) - (b.screen < 0 ? 99 : b.screen) });
ds.concat(panels()).forEach(function (c) { c.widgets(id).forEach(function (w) { copias.push(w) }) });
for (var i = 1; i < copias.length; i++) copias[i].remove();'
busctl --user call org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell evaluateScript s "$js" >/dev/null 2>&1
