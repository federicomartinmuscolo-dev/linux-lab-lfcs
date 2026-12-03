#!/usr/bin/env bash
# e2e-aula.sh — estudia una lección completa con el motor real y prueba el candado
# lección → desafío, en un entorno temporal (no toca tu progreso).
# Uso: bash pruebas/e2e-aula.sh
set -uo pipefail

RAIZ=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
export LAB_CONTENEDOR=${LAB_CONTENEDOR:-lab-qa}   # las pruebas nunca tocan tu contenedor lab
TMP=$(mktemp -d /tmp/aula-e2e.XXXXXX)
export ROGUE_SALA=$TMP/sala ROGUE_DATA=$TMP/datos ROGUE_HOME=$TMP/home AULA_DIR=$TMP/aula
trap 'chmod -R u+rwX "$TMP" 2>/dev/null; rm -rf "$TMP"' EXIT
AU="$RAIZ/bin/aula"; RG="$RAIZ/bin/rogue"
P=$TMP/datos/aula.json; E=$TMP/datos/estado.json
SB=$TMP/aula/sandbox
mal=0
ok()  { echo "  ✔ $*"; }
mal() { echo "  ✘ $*"; mal=$(( mal + 1 )); }
espera() { local desc=$1; shift; if "$@"; then ok "$desc"; else mal "$desc"; fi; }
sol() { ( source "$RAIZ/aula/lecciones/comodines.sh"; printf '%s' "${PASO_SOL[$1]}" ); }
tipear() {   # ejecuta la solución del paso en el sandbox y la anota en el historial, como el hook
    local s; s=$(sol "$1")
    ( cd "$SB" && eval "$s" ) >/dev/null 2>&1
    mkdir -p "$TMP/home"
    while IFS= read -r l; do printf '%s\t0\t%s\t%s\n' "$(date +%s)" "$SB" "$l" >> "$TMP/home/historial.log"; done <<< "$s"
}

echo "══ candado: sin lecciones no hay desafíos"
out=$(bash "$RG" kata 2>&1)
espera "rogue kata manda al Aula" grep -q "aula empezar" <<< "$out"
espera "no se armó una kata" [ "$(jq -r '.kata' "$E")" = null ]
out=$(bash "$RG" estado 2>&1)
espera "rogue estado muestra los átomos con candado" grep -q "falta su lección" <<< "$out"

echo "══ aula: mapa y empezar"
# los números del mapa salen de aula/orden.txt (cambian si se agrega una lección)
num_de() { grep -v "^#" "$RAIZ/aula/orden.txt" | grep -nx "$1" | cut -d: -f1; }
NCOM=$(num_de comodines); NENL=$(num_de enlaces); NAWK=$(num_de awk-filtros)
out=$(bash "$AU" mapa 2>&1)
espera "el mapa empieza por primeros pasos y sigue con comodines" bash -c "grep -qE '^ +1\. ○ Primeros pasos' <<< \"\$1\" && grep -qE '^ +$NCOM\. ○ Comodines' <<< \"\$1\"" _ "$out"
espera "el mapa lista todas las lecciones de aula/orden.txt, todas escritas" bash -c "[ \"\$(grep -cE '^ +[0-9]+\. ○' <<< \"\$1\")\" = \"\$(grep -cv '^#' \"\$2\")\" ] && ! grep -q 'en preparación' <<< \"\$1\"" _ "$out" "$RAIZ/aula/orden.txt"
out=$(bash "$AU" empezar 2>&1)
espera "empezar sin id arranca la primera lección del mapa (primeros-pasos)" [ "$(jq -r '.actual.leccion' "$P")" = primeros-pasos ]
bash "$AU" salir >/dev/null 2>&1
out=$(bash "$AU" empezar comodines 2>&1)
espera "empezar comodines arranca esa lección" [ "$(jq -r '.actual.leccion' "$P")" = comodines ]
espera "empezar muestra el índice y la parte 1 de la teoría" bash -c "grep -q 'La teoría tiene' <<< \"\$1\" && grep -q 'Teoría 1/' <<< \"\$1\" && grep -q 'expansión de nombres' <<< \"\$1\"" _ "$out"
out=$(bash "$AU" teoria todo 2>&1)
espera "teoria todo muestra todas las partes y lleva al paso 1" bash -c "grep -q 'Pathname Expansion' <<< \"\$1\" && grep -q 'Paso 1/' <<< \"\$1\"" _ "$out"
espera "el sandbox tiene el escenario" [ -f "$SB/fotos/img10.jpg" ]
espera "se prendió el registro de comandos" [ -e "$TMP/home/aula-activa" ]
out=$(bash "$AU" demo 3 2>&1)
espera "un demo corre y muestra el comando" grep -q '\$ echo logs/app-1\[0-2\].log' <<< "$out"
espera "el demo no tocó el sandbox" [ ! -e "$SB/arbol" ] && [ -d "$TMP/aula/demo/logs" ]

echo "══ pasos"
bash "$AU" check >/dev/null 2>&1; rc=$?
espera "paso 1 (uso): check falla sin el comando (rc=1)" [ $rc = 1 ]
tipear 1
espera "paso 1: check pasa después de tipearlo" bash "$AU" check >/dev/null 2>&1
espera "avanzó al paso 2" [ "$(jq '.actual.paso' "$P")" = 2 ]
espera "paso 2 (respuesta): check se niega a verificar una pregunta" bash -c "! bash '$AU' check >/dev/null 2>&1"
espera "paso 2: una respuesta mala no pasa" bash -c "! bash '$AU' responder 7 >/dev/null 2>&1"
espera "paso 2: la respuesta correcta pasa" bash "$AU" responder 3 >/dev/null 2>&1
out=$(bash "$AU" pista 2>&1)
espera "pista explica el paso 3" grep -q "un carácter" <<< "$out"
out=$(bash "$AU" ver 2>&1)
espera "ver muestra la solución del paso 3" grep -q 'img?' <<< "$out"
espera "pista y ver quedan anotadas" [ "$(jq -c '[.actual.pistas, .actual.vistos]' "$P")" = '[[3],[3]]' ]
bash "$AU" responder " 3 " >/dev/null 2>&1
espera "las respuestas se normalizan (espacios)" [ "$(jq '.actual.paso' "$P")" = 4 ]

echo "══ paso 4 (estado), reset y tutor"
bash "$AU" check >/dev/null 2>&1; rc=$?
espera "paso 4: check falla sin resolver" [ $rc = 1 ]
out=$(bash "$AU" tutor 2>&1)
espera "tutor muestra enunciado, solución y verificador" bash -c "grep -q '## Enunciado' <<< \"\$1\" && grep -q 'mkdir logs/q4' <<< \"\$1\" && grep -q 'FAIL' <<< \"\$1\"" _ "$out"
rm -rf "$SB/fotos"
bash "$AU" reset >/dev/null 2>&1
espera "reset regenera el sandbox roto" [ -f "$SB/fotos/img1.jpg" ]
tipear 4
espera "paso 4: check pasa" bash "$AU" check >/dev/null 2>&1
espera "cerrar se niega con pasos pendientes" bash -c "! bash '$AU' cerrar >/dev/null 2>&1"

echo "══ el resto de los pasos y cerrar"
total=$(jq '.actual.total' "$P")
for (( k = 5; k <= total; k++ )); do
    tipo=$( (source "$RAIZ/aula/lecciones/comodines.sh"; printf '%s' "${PASO_TIPO[k]:-estado}") )
    if [ "$tipo" = respuesta ]; then
        r=$( (source "$RAIZ/aula/lecciones/comodines.sh"; printf '%s' "${PASO_RESP[k]%%|*}") )
        bash "$AU" responder "$r" >/dev/null 2>&1 || mal "paso $k: la respuesta $r no pasó"
    else
        tipear "$k"
        bash "$AU" check >/dev/null 2>&1 || mal "paso $k: check no pasó"
    fi
done
out=$(bash "$AU" paso 2>&1)
espera "después del último paso pide cerrar" grep -q "aula cerrar" <<< "$out"
out=$(bash "$AU" cerrar 2>&1)
espera "cerrar aprueba la lección" [ "$(jq -r '.lecciones.comodines.estado' "$P")" = aprobada ]
espera "cerrar anota qué desbloquea (la parte 1 de una serie: nada)" [ "$(jq -r '.lecciones.comodines.desbloquea' "$P")" = "" ]
espera "cerrar muestra las preguntas de cierre" grep -q '\[10-12\]' <<< "$out"
espera "cerrar apaga el registro" [ ! -e "$TMP/home/aula-activa" ]
espera "no queda lección en curso" [ "$(jq -r '.actual' "$P")" = null ]
out=$(bash "$AU" mapa 2>&1)
espera "el mapa marca la lección aprobada y propone la siguiente" bash -c "grep -q 'aprobada el' <<< \"\$1\" && grep -q 'crear-copiar' <<< \"\$1\"" _ "$out"
espera "el mapa muestra el id de cada lección" bash -c "grep -qE '^ +$NAWK\. ○ .*awk-filtros' <<< \"\$1\" && grep -qE '✔ .*comodines .*aprobada el' <<< \"\$1\"" _ "$(sed 's/\x1b\[[0-9;]*m//g' <<< "$out")"
bash "$AU" empezar "$NENL" >/dev/null 2>&1
espera "empezar acepta el número del mapa ($NENL = enlaces)" [ "$(jq -r '.actual.leccion' "$P")" = enlaces ]
espera "empezar con un número inexistente falla sin cambiar la lección" bash -c "! bash '$AU' empezar 999 >/dev/null 2>&1 && [ \"\$(jq -r '.actual.leccion' '$P')\" = enlaces ]"
bash "$AU" empezar comodines >/dev/null 2>&1
espera "se puede rehacer una lección aprobada por su id" bash -c "[ \"\$(jq -r '.actual.leccion' '$P')\" = comodines ] && [ \"\$(jq -r '.lecciones.comodines.estado' '$P')\" = aprobada ]"

echo "══ lección v2: teoría por partes y pista en dos niveles"
out=$(bash "$AU" empezar tee-entrada 2>&1)
espera "empezar v2 muestra el índice y la parte 1, sin el paso todavía" bash -c "grep -q 'La teoría tiene 4 partes' <<< \"\$1\" && grep -q 'Teoría 1/4' <<< \"\$1\" && ! grep -q 'Paso 1/' <<< \"\$1\"" _ "$out"
espera "queda anotada la parte 1 como leída" [ "$(jq '.actual.teoria' "$P")" = 1 ]
out=$(bash "$AU" teoria 2>&1)
espera "teoria sin número muestra la parte siguiente" grep -q 'Teoría 2/4' <<< "$out"
bash "$AU" teoria 1 >/dev/null 2>&1
espera "releer una parte anterior no retrocede lo leído" [ "$(jq '.actual.teoria' "$P")" = 2 ]
espera "una parte inexistente da error" bash -c "! bash '$AU' teoria 9 >/dev/null 2>&1"
out=$(bash "$AU" teoria 4 2>&1)
espera "la última parte lleva a los demos y al paso 1" bash -c "grep -q 'Terminaste la teoría' <<< \"\$1\" && grep -q 'Paso 1/6' <<< \"\$1\"" _ "$out"
out=$(bash "$AU" pista 2>&1)
espera "la primera pista es el nivel 1 y ofrece el 2" bash -c "grep -q 'Explicación del paso 1' <<< \"\$1\" && grep -q 'por dentro' <<< \"\$1\"" _ "$out"
out=$(bash "$AU" pista 2>&1)
espera "la segunda pista es el nivel 2 (por dentro)" grep -q 'Por dentro · paso 1' <<< "$out"
out=$(bash "$AU" pista 1 2>&1)
espera "pista 1 vuelve al nivel 1" grep -q 'Explicación del paso 1' <<< "$out"
out=$(bash "$AU" tutor 2>&1)
espera "tutor muestra la pista de nivel 2 y la teoría leída" bash -c "grep -q 'Por dentro (pista nivel 2)' <<< \"\$1\" && grep -q 'teoría leída: 4 de 4' <<< \"\$1\"" _ "$out"

echo "══ salir sin aprobar"
out=$(bash "$AU" cerrar 2>&1)
espera "cerrar con pasos pendientes sugiere aula salir" grep -q 'aula salir' <<< "$out"
out=$(bash "$AU" salir 2>&1)
espera "salir deja la lección sin aprobar" bash -c "[ \"\$(jq -r '.actual' '$P')\" = null ] && [ \"\$(jq -r '.lecciones[\"tee-entrada\"].estado // \"\"' '$P')\" = '' ]"
espera "salir apaga el registro y avisa que sigue pendiente" bash -c "[ ! -e '$TMP/home/aula-activa' ] && grep -q 'Sigue pendiente' <<< \"\$1\"" _ "$out"
bash "$AU" empezar comodines >/dev/null 2>&1
out=$(bash "$AU" salir 2>&1)
espera "salir de una lección ya aprobada la deja aprobada" bash -c "[ \"\$(jq -r '.lecciones.comodines.estado' '$P')\" = aprobada ] && grep -q 'sigue aprobada' <<< \"\$1\"" _ "$out"
espera "salir sin lección en curso no falla" bash "$AU" salir

echo "══ la última parte de la serie desbloquea el desafío"
# comodines (parte 1) no desbloquea nada; comodines-reglas (parte 2) desbloquea el átomo comodines
solr() { ( source "$RAIZ/aula/lecciones/comodines-reglas.sh"; eval "printf '%s' \"\${$1[$2]:-}\"" ); }
bash "$AU" empezar comodines-reglas >/dev/null 2>&1
total=$(jq '.actual.total' "$P")
for (( k = 1; k <= total; k++ )); do
    if [ "$(solr PASO_TIPO "$k")" = respuesta ]; then
        r=$(solr PASO_RESP "$k"); bash "$AU" responder "${r%%|*}" >/dev/null 2>&1 || mal "comodines-reglas paso $k: la respuesta no pasó"
    else
        s=$(solr PASO_SOL "$k"); ( cd "$SB" && eval "$s" ) >/dev/null 2>&1
        while IFS= read -r l; do printf '%s\t0\t%s\t%s\n' "$(date +%s)" "$SB" "$l" >> "$TMP/home/historial.log"; done <<< "$s"
        bash "$AU" check >/dev/null 2>&1 || mal "comodines-reglas paso $k: check no pasó"
    fi
done
out=$(bash "$AU" cerrar 2>&1)
espera "cerrar la última parte desbloquea el desafío de la serie" bash -c "[ \"\$(jq -r '.lecciones[\"comodines-reglas\"].desbloquea' '$P')\" = comodines ] && grep -q \"Desbloqueaste el desafío 'comodines'\" <<< \"\$1\"" _ "$out"

echo "══ candado abierto: la kata trae el átomo desbloqueado"
out=$(bash "$RG" kata 2>&1)
espera "la kata cuenta solo el átomo desbloqueado" [ "$(jq -c '[.kata.cola[] | select(.cuenta) | .atomo]' "$E")" = '["comodines"]' ]
espera "las salas de relleno son del mismo átomo (lo único que estudiaste)" [ "$(jq -c '[.kata.cola[].atomo] | unique' "$E")" = '["comodines"]' ]
espera "la kata avisa cuál es el próximo átomo con candado" grep -q "Próximo átomo nuevo: primeros-pasos" <<< "$out"
bash "$RG" abandonar >/dev/null 2>&1

echo "══ un átomo ya jugado sigue en el repaso aunque no tenga lección"
jq --arg h "$(date +%F)" '.atomos.enlaces = {nivel:1, proximo:$h, ultimo:$h, repeticiones:1, registros:[{fecha:"2026-01-01"}]} | .kata = null' "$E" > "$TMP/e" && cat "$TMP/e" > "$E"
bash "$RG" kata >/dev/null 2>&1
espera "enlaces (vence hoy) entra a la kata sin lección aprobada" bash -c "jq -e '[.kata.cola[] | select(.cuenta) | .atomo] | index(\"enlaces\")' '$E' >/dev/null"
bash "$RG" abandonar >/dev/null 2>&1

echo "══ bitácora"
export AULA_BITACORA=$TMP/bitacora
HOY=$(date +%F)
out=$(bash "$AU" bitacora < /dev/null 2>&1)
B=$AULA_BITACORA/$HOY.md
espera "aula bitacora crea el archivo del día" [ -f "$B" ]
espera "con la fecha puesta y la sección de preguntas" bash -c "grep -q '^# Bitácora · $HOY' '$B' && grep -q '^## Preguntas de hoy' '$B' && grep -q '^## La trampa del día' '$B'"
espera "cerrar guardó en qué pasos pediste ayuda" [ "$(jq -c '.lecciones.comodines | [.con_pista, .con_solucion]' "$P")" = '[[3],[3]]' ]
espera "pregunta por el paso donde miraste la solución, con su enunciado" bash -c "grep -q 'paso 3\*\*: miraste la solución' '$B' && grep -q 'img?' '$B'"
espera "si sobra lugar, suma una pregunta de cierre de la lección" grep -qF 'app-[10-12].log' "$B"
espera "siempre cierra con explicar algo que salió bien" grep -q 'te salió BIEN' "$B"
espera "como mucho 5 preguntas" [ "$(grep -cE '^[0-9]+\. ' "$B")" -le 5 ]
espera "sin terminal no abre el editor y dice cómo abrirla" grep -q 'nano' <<< "$out"
echo "mi respuesta" >> "$B"
bash "$AU" bitacora < /dev/null >/dev/null 2>&1
espera "si ya existe, no la pisa" grep -q 'mi respuesta' "$B"
espera "bitacora ver la muestra" bash -c "bash '$AU' bitacora ver | grep -q 'mi respuesta'"
espera "una fecha mal escrita da error" bash -c "! bash '$AU' bitacora 26-11-2026 >/dev/null 2>&1"

echo
echo "Problemas: $mal"
[ "$mal" -eq 0 ]
