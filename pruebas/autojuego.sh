#!/usr/bin/env bash
# autojuego.sh — control de calidad de los átomos (no lo necesitás para jugar).
# Para cada átomo, nivel 0–5 y varias semillas:
#   1) la sala recién generada tiene que FALLAR
#   2) la solución de referencia (resolver) tiene que PASAR
#   3) el error típico (mutante) tiene que FALLAR, si el átomo dice que aplica
#   4) consigna, pistas, solución, despues y preguntas no pueden tirar errores
# Uso: bash pruebas/autojuego.sh [átomo] [semillas]
set -uo pipefail

RAIZ=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
export LAB_CONTENEDOR=${LAB_CONTENEDOR:-lab-qa}   # las pruebas nunca tocan tu contenedor lab
export LAB_DOCKER=${LAB_DOCKER:-lab-qa-docker}
TMP=$(mktemp -d /tmp/rogue-qa.XXXXXX)
export ROGUE_SALA=$TMP/sala ROGUE_DATA=$TMP/datos ROGUE_HOME=$TMP/home
export AULA_SUDO_N=1   # lo que pide sudo se prueba solo con sudo sin contraseña (si no, se omite)
# lo de cron toca tu crontab de verdad: se guarda ahora y se restaura al terminar
CRON_BAK="$TMP.crontab"; command -v crontab >/dev/null && { crontab -l > "$CRON_BAK" 2>/dev/null || : > "$CRON_BAK"; }
restaurar_cron() { [ -f "$CRON_BAK" ] || return 0; if [ -s "$CRON_BAK" ]; then crontab "$CRON_BAK"; else crontab -r 2>/dev/null; fi; rm -f "$CRON_BAK"; }
trap 'restaurar_cron; chmod -R u+rwX "$TMP" 2>/dev/null; rm -rf "$TMP"' EXIT
source "$RAIZ/bin/rogue"

SOLO=${1:-}
NSEM=${2:-6}
ok=0; mal=0

reportar() { echo "  ✘ $*"; mal=$(( mal + 1 )); }
fallas() { sed -n 's/^\[RESUMEN\] pass=[0-9]* fail=\([0-9]*\)$/\1/p' <<< "$1"; }

while read -r id; do
    [ -n "$SOLO" ] && [ "$id" != "$SOLO" ] && continue
    faltan=$(atomo_faltan "$id" 2>/dev/null); if [ -n "$faltan" ]; then echo "══ $id  (omitido en esta máquina: falta $faltan)"; continue; fi
    echo "══ $id"
    for nivel in 0 1 2 3 4 5; do
        for (( k = 1; k <= NSEM; k++ )); do
            s=$(( (k * 7919 + nivel * 104729) % 1000000 ))
            tag="nivel $nivel semilla $s"

            preparar_sala
            err=$(en_atomo "$id" "$nivel" "$s" generar 2>&1 >/dev/null) || { reportar "$tag: generar falló: $err"; continue; }
            [ -n "$err" ] && reportar "$tag: generar escribió en stderr: $err"

            out=$(en_atomo "$id" "$nivel" "$s" _verificar 2>&1)
            f=$(fallas "$out")
            [ -n "$f" ] && [ "$f" -gt 0 ] || reportar "$tag: la sala recién generada no falla (fail=${f:-?})"

            err=$(en_atomo "$id" "$nivel" "$s" resolver 2>&1 >/dev/null)
            [ -n "$err" ] && reportar "$tag: resolver escribió en stderr: $err"
            out=$(ROGUE_DETALLE=1 en_atomo "$id" "$nivel" "$s" _verificar 2>&1)
            f=$(fallas "$out")
            if [ "$f" != 0 ]; then
                reportar "$tag: la solución de referencia no pasa"
                echo "$out" | grep -E '^\[FAIL\]|^ {7}' | sed 's/^/      /'
            else
                ok=$(( ok + 1 ))
            fi

            aplica=$( (source "$(atomo_archivo "$id")"; NIVEL=$nivel; SEMILLA=$s; RANDOM=$s; plan; echo "${MUTANTE_APLICA:-0}") )
            if [ "$aplica" = 1 ]; then
                preparar_sala
                en_atomo "$id" "$nivel" "$s" generar >/dev/null 2>&1
                en_atomo "$id" "$nivel" "$s" mutante >/dev/null 2>&1
                out=$(en_atomo "$id" "$nivel" "$s" _verificar 2>&1)
                f=$(fallas "$out")
                [ -n "$f" ] && [ "$f" -gt 0 ] || reportar "$tag: el mutante NO fue detectado"
            fi

            # la pista 3 tiene que traer texto real del manual (ojo: uutils vs GNU tienen otro formato)
            if [ "$k" = 1 ]; then
                p3=$(en_atomo "$id" "$nivel" "$s" pista3 2>/dev/null)
                if [ "$(grep -cv '^[[:space:]]*$' <<< "$p3")" -lt 4 ] || grep -q 'no encontré' <<< "$p3"; then
                    reportar "$tag: pista3 no trae el manual: $(grep -m1 'no encontré' <<< "$p3")"
                fi
            fi

            for fn in consigna pista1 pista2 pista3 solucion despues preguntas; do
                err=$(en_atomo "$id" "$nivel" "$s" "$fn" 2>&1 >/dev/null)
                rc=$?
                { [ $rc -ne 0 ] || [ -n "$err" ]; } && reportar "$tag: $fn terminó con rc=$rc ${err:+· $err}"
            done
        done
    done
    # lo que el átomo deja fuera de la sala (unidades de systemd, procesos)
    ( source "$(atomo_archivo "$id")"; declare -F limpiar >/dev/null && cd "$SALA" && limpiar ) >/dev/null 2>&1
done < <(atomos_orden)

echo
echo "Salas resueltas por la referencia: $ok · problemas: $mal"
[ "$mal" -eq 0 ]
