#!/usr/bin/env bash
# e2e.sh — juega una kata completa con el motor real, en un entorno temporal.
# Uso: bash pruebas/e2e.sh
set -uo pipefail

RAIZ=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
export LAB_CONTENEDOR=${LAB_CONTENEDOR:-lab-qa}   # las pruebas nunca tocan tu contenedor lab
export LAB_DOCKER=${LAB_DOCKER:-lab-qa-docker}
TMP=$(mktemp -d /tmp/rogue-e2e.XXXXXX)
export ROGUE_SALA=$TMP/sala ROGUE_DATA=$TMP/datos ROGUE_HOME=$TMP/home ROGUE_KATA=5
export ROGUE_LIBRE=1   # sin candado del Aula: el candado se prueba en e2e-aula.sh
trap 'chmod -R u+rwX "$TMP" 2>/dev/null; rm -rf "$TMP"' EXIT
R="$RAIZ/bin/rogue"
E=$TMP/datos/estado.json
mal=0
ok()  { echo "  ✔ $*"; }
mal() { echo "  ✘ $*"; mal=$(( mal + 1 )); }
espera() { local desc=$1; shift; if "$@"; then ok "$desc"; else mal "$desc"; fi; }

resolver_sala() {   # aplica la solución de referencia a la sala actual
    ( source "$R"
      en_atomo "$(jq -r .kata.sala.atomo "$E")" "$(jq -r .kata.sala.nivel "$E")" \
               "$(jq -r .kata.sala.semilla "$E")" resolver ) >/dev/null 2>&1
}

echo "══ kata"
out=$(bash "$R" kata 2>&1)
espera "kata arma 5 salas" [ "$(jq '.kata.cola | length' "$E")" = 5 ]
espera "3 salas cuentan (átomos nuevos) y 2 son práctica" [ "$(jq '[.kata.cola[] | select(.cuenta)] | length' "$E")" = 3 ]
espera "no hay dos salas seguidas del mismo átomo" \
    [ "$(jq '[.kata.cola as $c | range(1; $c|length) | select($c[.].atomo == $c[.-1].atomo)] | length' "$E")" = 0 ]
espera "la consigna se muestra" grep -q "Sala 1/5" <<< "$out"
espera "se creó la marca de kata activa" [ -e "$TMP/home/activo" ]

echo "══ sala 1: check sin resolver, después resolver"
bash "$R" check >/dev/null 2>&1; rc=$?
espera "check falla con la sala sin resolver (rc=1)" [ $rc = 1 ]
espera "siguiente se niega con la sala abierta" bash -c "! bash '$R' siguiente >/dev/null 2>&1"
espera "dm se niega con la sala abierta (anti-spoiler)" bash -c "! bash '$R' dm >/dev/null 2>&1"
espera "la consigna no muestra la variante (anti-spoiler)" bash -c "! bash '$R' consigna | grep -q 'variante:'"
resolver_sala
out=$(bash "$R" check 2>&1); rc=$?
espera "check pasa tras resolver" [ $rc = 0 ]
out=$(bash "$R" dm 2>&1)
espera "dm muestra el después con la sala cerrada" bash -c "grep -q 'Conceptos, banderas y trampas' <<< \"\$1\" && grep -q 'resultado: limpio' <<< \"\$1\"" _ "$out"
espera "resultado limpio, nivel 0 → 1" [ "$(jq -r '.kata.resultados[0] | "\(.resultado) \(.nivel_antes) \(.nivel_despues)"' "$E")" = "limpio 0 1" ]
espera "el registro guarda la hora de inicio de la sala" bash -c "jq -e '.kata.resultados[0].inicio | numbers' '$E' >/dev/null"
id1=$(jq -r '.kata.cola[0].atomo' "$E")
espera "próximo repaso de $id1 = mañana (intervalo nivel 1)" \
    [ "$(jq -r --arg id "$id1" '.atomos[$id].proximo' "$E")" = "$(date -d tomorrow +%F)" ]
bash "$R" check >/dev/null 2>&1
espera "un segundo check no duplica el registro" [ "$(jq '.kata.resultados | length' "$E")" = 1 ]

echo "══ sala 2: pista 2 y resolver"
bash "$R" siguiente >/dev/null 2>&1
out=$(bash "$R" pista 2 2>&1)
espera "pista 2 se muestra" grep -q "Pista 2/3" <<< "$out"
espera "pista 1 después no baja el máximo" bash -c "bash '$R' pista 1 >/dev/null 2>&1; [ \"\$(jq .kata.sala.pista '$E')\" = 2 ]"
espera "pista 4 no existe" bash -c "! bash '$R' pista 4 >/dev/null 2>&1"
resolver_sala; bash "$R" check >/dev/null 2>&1
espera "resultado pista2 en nivel 0 → 1" [ "$(jq -r '.kata.resultados[1] | "\(.resultado) \(.nivel_despues)"' "$E")" = "pista2 1" ]

echo "══ sala 3: rendirse"
bash "$R" siguiente >/dev/null 2>&1
out=$(bash "$R" rendirse 2>&1)
espera "rendirse muestra la solución" grep -qE "Una (solución|forma)" <<< "$out"
espera "rendido deja el nivel en 0" [ "$(jq -r '.kata.resultados[2] | "\(.resultado) \(.nivel_despues)"' "$E")" = "rendido 0" ]

echo "══ salas 4 y 5: práctica"
for k in 4 5; do
    bash "$R" siguiente >/dev/null 2>&1
    antes=$(jq -r --arg id "$(jq -r .kata.sala.atomo "$E")" '.atomos[$id].nivel // 0' "$E")
    resolver_sala; bash "$R" check >/dev/null 2>&1
    espera "sala $k de práctica no mueve el nivel ($antes)" [ "$(jq -r ".kata.resultados[$((k - 1))] | .nivel_despues" "$E")" = "$antes" ]
done
out=$(bash "$R" siguiente 2>&1)
espera "la kata termina" grep -q "Kata completa" <<< "$out"
espera "la marca de kata activa se borró" [ ! -e "$TMP/home/activo" ]
espera "la kata quedó en el historial" [ "$(jq '.katas | length' "$E")" = 1 ]

echo "══ kata del mismo día, otra vez"
bash "$R" kata >/dev/null 2>&1
espera "nada vence hoy: la nueva kata es toda práctica" [ "$(jq '[.kata.cola[] | select(.cuenta)] | length' "$E")" = 0 ]
bash "$R" abandonar >/dev/null 2>&1

echo "══ estado, historial y banderas"
espera "estado corre" bash -c "bash '$R' estado | grep -q 'Mapa de átomos'"
mkdir -p "$TMP/home"
t=$(date +%s)
printf '%s\t0\t%s\t%s\n' \
    "$t" "$HOME/rogue/sala" "find almacen -type f -size +2048c -print0 | xargs -0 mv -t cuarentena/" \
    "$t" "$HOME/rogue/sala" "ls -la && tar -czf x.tar.gz -C proyecto src" \
    "$t" "$HOME/rogue/sala" "./sonda >> todo.log 2>&1" > "$TMP/home/historial.log"
out=$(bash "$R" banderas find 2>&1)
espera "banderas detecta find -type/-size/-print0" bash -c "grep -q '✔ -type' <<< \"\$1\" && grep -q '✔ -size' <<< \"\$1\" && grep -q '✔ -print0' <<< \"\$1\"" _ "$out"
espera "banderas no inventa -exec" bash -c "! grep -q '✔ -exec' <<< \"\$1\"" _ "$out"
out=$(bash "$R" banderas tar 2>&1)
espera "banderas separa -czf en -c -z -f y ve -C" bash -c "for b in -c -z -f -C; do grep -q \"✔ \$b \" <<< \"\$1\" || exit 1; done" _ "$out"
out=$(bash "$R" banderas bash 2>&1)
espera "banderas ve >> y 2>&1" bash -c "grep -q '✔ >> ' <<< \"\$1\" && grep -q '✔ 2>&1' <<< \"\$1\"" _ "$out"
out=$(bash "$R" banderas ls 2>&1)
espera "banderas separa ls -la" bash -c "grep -q '✔ -l ' <<< \"\$1\" && grep -q '✔ -a ' <<< \"\$1\"" _ "$out"
out=$(bash "$R" historial --todo 2>&1)
espera "historial muestra los comandos" grep -q 'xargs -0' <<< "$out"

echo
echo "Problemas: $mal"
[ "$mal" -eq 0 ]
