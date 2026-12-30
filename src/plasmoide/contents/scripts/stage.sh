#!/bin/sh
# Pone o quita IslaStage en KWin (guion y animaciones):  stage.sh on | off
aqui=$(cd "$(dirname "$0")" && pwd)
previos="${XDG_RUNTIME_DIR:-/tmp}/islaui-stage-efectos"
kwin() { busctl --user call org.kde.KWin /Scripting org.kde.kwin.Scripting "$@" >/dev/null 2>&1; }
efectos() { busctl --user call org.kde.KWin /Effects org.kde.kwin.Effects "$@" 2>/dev/null; }
kwin unloadScript s islaui-stage
efectos unloadEffect s islaui_stage >/dev/null
if [ "$1" = on ]; then
    dir="${XDG_DATA_HOME:-$HOME/.local/share}/kwin/effects/islaui_stage"
    rm -rf "${dir:?}"; mkdir -p "$dir" && cp -r "$aqui/../stage-efecto/." "$dir/"
    efectos loadEffect s islaui_stage >/dev/null
    # la animación normal de minimizar solo se aparta si la nuestra cargó de verdad
    if [ "$(efectos isEffectLoaded s islaui_stage)" = "b true" ]; then
        for e in squash magiclamp islaui_minimizar; do
            if [ "$(efectos isEffectLoaded s $e)" = "b true" ]; then
                efectos unloadEffect s $e >/dev/null
                grep -qx $e "$previos" 2>/dev/null || echo $e >> "$previos"
            fi
        done
    fi
    kwin loadScript ss "$aqui/stage.js" islaui-stage && kwin start
elif [ -f "$previos" ]; then
    while read -r e; do efectos loadEffect s "$e" >/dev/null; done < "$previos"
    rm -f "$previos"
fi
