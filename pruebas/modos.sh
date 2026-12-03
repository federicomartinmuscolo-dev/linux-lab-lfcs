#!/usr/bin/env bash
# modos.sh — control de calidad de los modos extra de rogue (cazar e inverso).
#   · inverso: cada reto, con varias semillas, se resuelve con su comando de referencia y una
#     respuesta mala falla; la salida esperada nunca está vacía.
#   · cazar: arma una presa, falla sin usarla, pasa al aparecer en el historial y queda registrada.
# Usa directorios temporales: no toca tu progreso.
# Uso: bash pruebas/modos.sh [semillas por reto]
set -uo pipefail

RAIZ=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
export LAB_CONTENEDOR=${LAB_CONTENEDOR:-lab-qa}   # las pruebas nunca tocan tu contenedor lab
TMP=$(mktemp -d /tmp/rogue-modos.XXXXXX)
trap 'chmod -R u+rwX "$TMP" 2>/dev/null; rm -rf "$TMP"' EXIT
export ROGUE_DATA=$TMP/datos ROGUE_HOME=$TMP/home ROGUE_INVERSO=$TMP/inverso ROGUE_LIBRE=1
mkdir -p "$ROGUE_HOME"
NSEM=${1:-4}
R=$RAIZ/bin/rogue
mal=0; ok=0
reportar() { echo "  ✘ $*"; mal=$(( mal + 1 )); }
jqe() { jq -r "$@" "$ROGUE_DATA/estado.json"; }

echo "══ inverso"
# shellcheck source=../desafios/inverso.sh
source "$RAIZ/desafios/inverso.sh"
for id in "${INV_LISTA[@]}"; do
    for (( k = 1; k <= NSEM; k++ )); do
        ROGUE_INVERSO_ID=$id bash "$R" inverso otro >/dev/null 2>&1
        [ "$(jqe '.inverso.id // empty')" = "$id" ] || { reportar "$id: no salió nunca"; break; }
        [ -s "$ROGUE_HOME/inverso.esperado" ] || reportar "$id: la salida esperada está vacía"
        echo 'echo "esto no es"' > "$ROGUE_INVERSO/respuesta.sh"
        bash "$R" inverso check >/dev/null 2>&1 && reportar "$id: una respuesta mala pasó"
        jqe '.inverso.ref' > "$ROGUE_INVERSO/respuesta.sh"
        if bash "$R" inverso check >/dev/null 2>&1; then ok=$(( ok + 1 )); else reportar "$id: la referencia no pasa ($(jqe '.inverso.ref'))"; fi
        [ "$(jqe '.inverso // empty')" = "" ] || reportar "$id: el reto no se cerró al resolverlo"
    done
done
[ "$(jqe '[.inversos[] | select(.resuelto)] | length')" -ge "$ok" ] || reportar "inverso: no se registran los retos resueltos"

echo "══ cazar"
LOG=$ROGUE_HOME/historial.log
printf '%s\t0\t/tmp\tfind . -name x\n' "$(date +%s)" > "$LOG"   # algo conocido: find
salida=$(bash "$R" cazar 2>&1)
c=$(jqe '.caza.cmd // empty'); b=$(jqe '.caza.bandera // empty')
[ -n "$c" ] && [ -n "$b" ] || reportar "cazar: no armó la presa: $salida"
[ -e "$ROGUE_HOME/activo" ] || reportar "cazar: no prendió el registro de comandos (activo)"
bash "$R" cazar check >/dev/null 2>&1 && reportar "cazar: el check pasó sin usar la bandera"
sleep 1
printf '%s\t0\t/tmp\t%s %s algo\n' "$(date +%s)" "$c" "$b" >> "$LOG"
if bash "$R" cazar check >/dev/null 2>&1; then ok=$(( ok + 1 )); else reportar "cazar: no detectó '$c $b' en el historial"; fi
[ "$(jqe '.cazas | length')" = 1 ] || reportar "cazar: la caza no quedó registrada"
[ -e "$ROGUE_HOME/activo" ] && reportar "cazar: dejó prendido el registro de comandos sin kata"
bash "$R" cazar >/dev/null 2>&1; bash "$R" cazar rendirse >/dev/null 2>&1
[ "$(jqe '.cazas[-1].cazada')" = false ] || reportar "cazar: rendirse no quedó registrado"

echo
echo "Pruebas que pasaron: $ok · problemas: $mal"
[ "$mal" = 0 ]
