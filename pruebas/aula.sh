#!/usr/bin/env bash
# aula.sh — control de calidad de las lecciones del Aula (no lo necesitás para estudiar).
# Para cada lección:
#   1) teoría, demos y cierre corren sin errores
#   2) cada paso tiene enunciado, explicación y solución
#   3) pasos de estado: el verificador FALLA antes de la solución y PASA después
#   4) pasos de uso: el registro sin el comando falla y con la solución pasa
#   5) pasos de respuesta: la salida de la solución es la respuesta y una respuesta mala falla
# Los pasos se aplican en orden sobre el mismo sandbox, como los haría el operador.
# Uso: bash pruebas/aula.sh [lección]
set -uo pipefail

RAIZ=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
export LAB_CONTENEDOR=${LAB_CONTENEDOR:-lab-qa-aula}   # las pruebas nunca tocan tu contenedor lab
export LAB_DOCKER=${LAB_DOCKER:-lab-qa-docker-aula}
TMP=$(mktemp -d /tmp/aula-qa.XXXXXX)
export ROGUE_DATA=$TMP/datos ROGUE_HOME=$TMP/home AULA_DIR=$TMP/aula
export AULA_SUDO_N=1   # lo que pide sudo se prueba solo con sudo sin contraseña (si no, se omite)
# lo de cron toca tu crontab de verdad: se guarda ahora y se restaura al terminar
CRON_BAK="$TMP.crontab"; command -v crontab >/dev/null && { crontab -l > "$CRON_BAK" 2>/dev/null || : > "$CRON_BAK"; }
restaurar_cron() { [ -f "$CRON_BAK" ] || return 0; if [ -s "$CRON_BAK" ]; then crontab "$CRON_BAK"; else crontab -r 2>/dev/null; fi; rm -f "$CRON_BAK"; }
trap 'restaurar_cron; chmod -R u+rwX "$TMP" 2>/dev/null; rm -rf "$TMP"' EXIT
source "$RAIZ/bin/aula"
mkdir -p "$ROGUE_HOME"
LOG=$ROGUE_HOME/historial.log

SOLO=${1:-}
ok=0; mal=0; avisos=0
reportar() { echo "  ✘ $*"; mal=$(( mal + 1 )); }
avisar() { echo "  · aviso: $*"; avisos=$(( avisos + 1 )); }

# dónde se enseña cada comando: la primera lección (en orden) que lo tiene en LECCION_COMANDOS
declare -A ENSENA ENSENA_ID
n_orden=0
while read -r lid; do
    n_orden=$(( n_orden + 1 ))
    [ -f "$LECCIONES/$lid.sh" ] || continue
    for c in $(leccion_meta "$lid" LECCION_COMANDOS); do
        [[ $c =~ ^[a-z] ]] && [ -z "${ENSENA[$c]:-}" ] && { ENSENA[$c]=$n_orden; ENSENA_ID[$c]=$lid; }
    done
done < <(lecciones_orden)
# comandos_de < TEXTO → el primer comando de cada comando simple (sin lo que va entre comillas simples,
# que suele ser el programa de awk o sed o un texto)
comandos_de() {
    sed -E "s/'[^']*'//g; s/\\\$\(/\n/g; s/[|;&()\`]+/\n/g" | awk '{
        for (i = 1; i <= NF; i++) {
            w = $i
            if (w ~ /^(do|then|else|elif|sudo|time|!|\{|\})$/) continue
            if (w ~ /^[A-Za-z_]+=/) continue
            print w; break
        } }' | grep -E '^[a-z][a-z0-9._-]*$' | sort -u
}
registrar_log() {   # simula el hook: cada línea de la solución como comando tipeado
    local l
    while IFS= read -r l; do
        [ -n "$l" ] && printf '%s\t0\t%s\t%s\n' 100 "$SANDBOX" "$l" >> "$LOG"
    done <<< "$1"
}

pos=0
# la lista entra por el descriptor 3: si algo de una lección lee la entrada estándar (lxc exec en un
# verificador, por ejemplo), no se come las lecciones que faltan
while read -r id <&3; do
    pos=$(( pos + 1 ))
    [ -n "$SOLO" ] && [ "$id" != "$SOLO" ] && continue
    [ -f "$LECCIONES/$id.sh" ] || continue
    faltan=$(leccion_faltan "$id"); if [ -n "$faltan" ]; then echo "══ $id  (omitida en esta máquina: falta $faltan)"; continue; fi
    echo "══ $id"
    : > "$LOG"
    for v in LECCION_TITULO LECCION_MINUTOS LECCION_COMANDOS; do
        [ -n "$(leccion_meta "$id" "$v")" ] || reportar "falta $v"
    done
    # las cápsulas (v4) de una serie pueden no desbloquear nada: el desafío lo desbloquea la última
    a=$(leccion_meta "$id" LECCION_ATOMO)
    if [ -n "$a" ]; then [ -f "$RAIZ/desafios/atomos/$a.sh" ] || reportar "LECCION_ATOMO=$a no es un átomo de desafios/atomos"
    elif [ "$(leccion_meta "$id" LECCION_VERSION)" != 4 ]; then reportar "falta LECCION_ATOMO"; fi

    preparar_dir "$SANDBOX" "$id" 2>"$TMP/err" || reportar "preparar falló: $(cat "$TMP/err")"
    version=$(leccion_meta "$id" LECCION_VERSION); version=${version:-1}
    nparts=$(teoria_partes "$id")
    fns=(cierre)
    if [ "$nparts" -gt 0 ]; then for (( p = 1; p <= nparts; p++ )); do fns+=("teoria_$p"); done; else fns+=(teoria); fi
    for fn in "${fns[@]}"; do
        err=$(en_leccion "$id" "$SANDBOX" "$fn" 2>&1 >/dev/null); rc=$?
        { [ $rc -ne 0 ] || [ -n "$err" ]; } && reportar "$fn terminó con rc=$rc ${err:+· $err}"
    done
    if [ "$nparts" -gt 0 ]; then
        tot=0
        for (( p = 1; p <= nparts; p++ )); do
            nl=$(en_leccion "$id" "$SANDBOX" "teoria_$p" | grep -c .)
            [ "$nl" -ge 8 ] || reportar "la parte $p de la teoría es demasiado corta ($nl líneas)"
            [ -n "$( (source "$LECCIONES/$id.sh"; printf '%s' "${TEORIA_TIT[p]:-}") )" ] || reportar "la parte $p no tiene título (TEORIA_TIT)"
            tot=$(( tot + nl ))
        done
    else
        tot=$(en_leccion "$id" "$SANDBOX" teoria | grep -c .)
        [ "$tot" -ge 10 ] || reportar "la teoría es demasiado corta"
    fi
    if [ "$version" = 2 ]; then   # el estándar de las lecciones completas
        [ "$nparts" -ge 3 ] || reportar "v2: la teoría tiene $nparts partes (mínimo 3)"
        [ "$tot" -ge 100 ] || reportar "v2: la teoría tiene $tot líneas (mínimo 100)"
        en_leccion "$id" "$SANDBOX" "teoria_$nparts" | grep -q 'man ' || reportar "v2: la última parte de la teoría no dice dónde leerlo en man"
    fi
    if [ "$version" = 3 ]; then   # la lección corta: ~30 minutos, poca cosa nueva por vez
        { [ "$nparts" -ge 3 ] && [ "$nparts" -le 5 ]; } || reportar "v3: la teoría tiene $nparts partes (de 3 a 5)"
        { [ "$tot" -ge 60 ] && [ "$tot" -le 130 ]; } || reportar "v3: la teoría tiene $tot líneas (de 60 a 130)"
        en_leccion "$id" "$SANDBOX" "teoria_$nparts" | grep -q 'man ' || reportar "v3: la última parte de la teoría no dice dónde leerlo en man"
        [ "$(leccion_meta "$id" LECCION_MINUTOS)" -le 35 ] || reportar "v3: LECCION_MINUTOS pasa de 35"
    fi
    if [ "$version" = 4 ]; then   # la cápsula: un solo tema, ~20 minutos, como mucho 5 cosas nuevas
        { [ "$nparts" -ge 2 ] && [ "$nparts" -le 4 ]; } || reportar "v4: la teoría tiene $nparts partes (de 2 a 4)"
        { [ "$tot" -ge 35 ] && [ "$tot" -le 90 ]; } || reportar "v4: la teoría tiene $tot líneas (de 35 a 90)"
        en_leccion "$id" "$SANDBOX" "teoria_$nparts" | grep -q 'man ' || reportar "v4: la última parte de la teoría no dice dónde leerlo en man"
        [ "$(leccion_meta "$id" LECCION_MINUTOS)" -le 25 ] || reportar "v4: LECCION_MINUTOS pasa de 25"
        apr=$(leccion_meta "$id" LECCION_APRENDES)
        napr=$(tr ';' '
' <<< "$apr" | grep -c '[^[:space:]]')
        { [ "$napr" -ge 2 ] && [ "$napr" -le 5 ]; } || reportar "v4: LECCION_APRENDES tiene $napr cosas nuevas (de 2 a 5, separadas por ;)"
    fi
    if [ "$version" -ge 3 ]; then
        anchas=$(for (( p = 1; p <= nparts; p++ )); do en_leccion "$id" "$SANDBOX" "teoria_$p"; done \
                 | (LC_ALL=C.UTF-8; n=0; while IFS= read -r x; do [ ${#x} -gt 100 ] && n=$(( n + 1 )); done; echo $n))
        [ "$anchas" = 0 ] || reportar "v3: $anchas líneas de teoría pasan de 100 columnas"
    fi
    # adelantos: un comando que se enseña en una lección POSTERIOR. En v3 es un problema (salvo que
    # la lección lo declare en LECCION_ADELANTA y lo explique); en las otras, un aviso.
    permitidos=" $(leccion_meta "$id" LECCION_ADELANTA) "
    while read -r c; do
        [ -n "$c" ] && [ -n "${ENSENA[$c]:-}" ] && [ "${ENSENA[$c]}" -gt "$pos" ] || continue
        [[ $permitidos == *" $c "* ]] && continue
        msg="usa $c, que se enseña después (lección de ${ENSENA_ID[$c]})"
        if [ "$version" -ge 3 ]; then reportar "$msg"; else avisar "$msg"; fi
    done < <( (source "$LECCIONES/$id.sh"; printf '%s\n' "${PASO_SOL[@]}" "${DEMO_CMD[@]}") | comandos_de )

    # demos: cada uno en una copia fresca, sin "command not found"
    ndemos=$( (source "$LECCIONES/$id.sh"; echo "${#DEMO_CMD[@]}") )
    [ "$ndemos" -ge 2 ] || reportar "tiene $ndemos demos (mínimo 2)"
    for (( d = 1; d <= ndemos; d++ )); do
        preparar_dir "$DEMO" "$id"
        out=$( (source "$LECCIONES/$id.sh"; cd "$DEMO" || exit 99
               if [ "${DEMO_UNO[d]:-0}" = 1 ]; then bash -c "${DEMO_CMD[d]}" 2>&1
               else while IFS= read -r l; do
                        [ -n "$l" ] || continue
                        o=$(bash -c "$l" 2>&1); r=$?; [ -n "$o" ] && printf '%s\n' "$o"
                        # una línea que falla sin mostrar nada engaña: el operador la copia y no ve nada
                        # (salvo que termine escribiendo a un archivo: ahí el silencio es esperable)
                        [ "$r" -ne 0 ] && [ -z "$o" ] && ! [[ $l =~ \>[[:space:]]*[^\&[:space:]/][^[:space:]]*[[:space:]]*$ ]] && printf '@@MUDA@@ %s\n' "$l"
                    done <<< "${DEMO_CMD[d]}"; fi) )
        grep -q '^@@MUDA@@' <<< "$out" && reportar "demo $d: una línea falla sin mostrar nada: $(grep -m1 '^@@MUDA@@' <<< "$out" | cut -c10-)"
        # DEMO_ERROR_OK[d]=1: la demo muestra un error de sintaxis a propósito (sudoers roto, por ejemplo)
        errok=$( (source "$LECCIONES/$id.sh"; printf '%s' "${DEMO_ERROR_OK[d]:-0}") )
        grep -qiE "command not found|orden no encontrada$( [ "$errok" = 1 ] || echo '|syntax error')" <<< "$out" && reportar "demo $d: $(grep -m1 -iE 'not found|syntax' <<< "$out")"
        [ -n "$out" ] || reportar "demo $d no muestra nada"
        [ -n "$( (source "$LECCIONES/$id.sh"; printf '%s' "${DEMO_TIT[d]:-}${DEMO_TXT[d]:-}") )" ] || reportar "demo $d sin título o explicación"
    done

    total=$(total_pasos "$id")
    if [ "$version" = 4 ]; then
        { [ "$total" -ge 4 ] && [ "$total" -le 7 ]; } || reportar "v4: tiene $total pasos (de 4 a 7)"
    else
        [ "$total" -ge 6 ] || reportar "tiene $total pasos (mínimo 6)"
    fi
    [ "$version" = 3 ] && [ "$total" -gt 9 ] && reportar "v3: tiene $total pasos (máximo 9)"
    eslxd=$(leccion_meta "$id" LECCION_LXD)
    # la lección lxd arma el contenedor desde cero: en las pruebas, uno descartable
    [ "$id" = lxd ] && [[ $LAB == lab-qa* ]] && lxc delete -f "$LAB" >/dev/null 2>&1
    [ "$id" = docker ] && [[ $DOCKER == lab-qa* ]] && lxc delete -f "$DOCKER" >/dev/null 2>&1
    preparar_dir "$SANDBOX" "$id"
    for (( k = 1; k <= total; k++ )); do
        datos=$( (source "$LECCIONES/$id.sh"
                  printf '%s\x1f%s\x1f%s\x1f%s\x1f%s' "${PASO_TIPO[k]:-estado}" "${PASO_TXT[k]:-}" "${PASO_AYUDA[k]:-}" "${PASO_SOL[k]:-}" "${PASO_RC_LIBRE[k]:-0}") )
        IFS=$'\x1f' read -r -d '' tipo txt ayuda sol rclibre <<< "$datos"
        rclibre=${rclibre%$'\n'}
        tag="paso $k ($tipo)"
        { [ -n "$txt" ] && [ -n "$ayuda" ] && [ -n "$sol" ]; } || { reportar "$tag: falta enunciado, explicación o solución"; continue; }
        if [ "$version" -ge 2 ]; then
            v2=$( (source "$LECCIONES/$id.sh"; printf '%s\x1f%s' "${PASO_AYUDA2[k]:-}" "$(printf '%s\n' "${PASO_OK[k]:-}" | grep -c .)") )
            IFS=$'\x1f' read -r -d '' ayuda2 lineas_ok <<< "$v2"; lineas_ok=${lineas_ok%$'\n'}
            [ -n "$ayuda2" ] || reportar "$tag: v2 sin PASO_AYUDA2 (la pista de 'por dentro')"
            [ "${lineas_ok:-0}" -ge 3 ] || reportar "$tag: v2 con un PASO_OK de ${lineas_ok:-0} líneas (mínimo 3: qué pasó, por qué y qué habría pasado si no)"
        fi

        res=$( (source "$LECCIONES/$id.sh"; cd "$SANDBOX"; AULA_DESDE=0 RESPUESTA="respuesta-incorrecta-xyz"; _evaluar "$k") 2>&1 )
        f=$(fallas_de "$res")
        [ -n "$f" ] && [ "$f" -gt 0 ] || reportar "$tag: ANTES de la solución el verificador no falla (fail=${f:-?})"

        # sin stdin: si no, lxc launch lee como YAML lo que quede en la entrada (la lista de lecciones)
        if [ "$eslxd" = 1 ]; then salida=$( (lxc exec "$LAB" -- bash -c "$sol") </dev/null 2>"$TMP/err" )
        else salida=$( (cd "$SANDBOX" && eval "$sol") </dev/null 2>"$TMP/err" ); fi
        if [ "$rclibre" != 1 ] && [ -s "$TMP/err" ]; then reportar "$tag: la solución escribió en stderr: $(head -2 "$TMP/err")"; fi
        registrar_log "$sol"
        resp=$(printf '%s' "$salida" | tr '\n' ' ')

        res=$( (source "$LECCIONES/$id.sh"; cd "$SANDBOX"; AULA_DESDE=0 RESPUESTA="$resp"; _evaluar "$k") 2>&1 )
        f=$(fallas_de "$res")
        if [ "$f" = 0 ] && grep -q '^\[PASS\]' <<< "$res"; then
            ok=$(( ok + 1 ))
        else
            reportar "$tag: DESPUÉS de la solución el verificador no pasa"
            grep -E '^\[FAIL\]|^ {7}' <<< "$res" | sed 's/^/      /'
        fi
    done
done 3< <(lecciones_orden)

# cada desafío de desafios/atomos/orden.txt lo desbloquea alguna lección del Aula
if [ -z "$SOLO" ]; then
    declare -A DESBLOQUEA
    while read -r lid; do
        [ -f "$LECCIONES/$lid.sh" ] && a=$(leccion_meta "$lid" LECCION_ATOMO) && [ -n "$a" ] && DESBLOQUEA[$a]=$lid
    done < <(lecciones_orden)
    while read -r a; do
        [ -n "${DESBLOQUEA[$a]:-}" ] || reportar "el desafío $a no lo desbloquea ninguna lección"
    done < <(grep -v -E '^s*(#|$)' "$RAIZ/desafios/atomos/orden.txt")
fi

echo
echo "Pasos verificados: $ok · problemas: $mal · avisos de adelantos (lecciones v2): $avisos"
[ "$mal" -eq 0 ]
