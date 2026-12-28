#!/bin/bash
# Genera instalador.sh a partir de src/ e instalador/
set -e
cd "$(dirname "$0")"
[ ! -f verificar.sh ] || bash verificar.sh
out=instalador.sh
{ cat instalador/arranque.sh; echo 'exit 0'; echo '__CARGA__'; tar cz --owner=0 --group=0 --exclude=__pycache__ src instalador; } > "$out"
chmod +x "$out"
echo "Listo: $out ($(du -h "$out" | cut -f1))"
[ -f instalador/rapido.sh ] || exit 0
# rapido.sh (solo para desarrollo, no se publica): lo mismo sin ventana
{ cat instalador/rapido.sh; echo 'exit 0'; echo '__CARGA__'; tar cz --owner=0 --group=0 --exclude=__pycache__ src; } > rapido.sh
chmod +x rapido.sh
echo "Listo: rapido.sh"
