# Átomo: redirecciones y flujos (stdout, stderr, append, pipes, here-docs)
# Spoiler: contiene la solución.

ATOMO_ID="flujos-redireccion"
ATOMO_TITULO="redirecciones y flujos"
ATOMO_ACTO="I"
ATOMO_COMANDOS="bash wc grep cat"
ATOMO_TIEMPO_BASE=480

_SVC=(api web db cache cola auth correo dns pagos busqueda)
_MSG=("tiempo de espera agotado" "conexion rechazada" "certificado vencido" "disco lleno"
      "permiso denegado" "respuesta invalida" "servicio caido")
_PALABRAS=(norte sur produccion staging backup reportes)

# Variables que deja plan():
#   SONDA  L_TIPO[i] (1=stdout 2=stderr)  L_TXT[i]  TOKEN  NERR
#   TAREAS (out err ambos conteo filtro heredoc)  ARCH[tarea]  PREVIO_OUT PREVIO_AMBOS
#   OUT_TXT ERR_TXT ALL_TXT FIL_TXT HD_TXT (contenidos esperados, con \n final)
plan() {
    elegir sonda chequeo monitor; SONDA=$E
    elegir "${_SVC[@]}"; TOKEN=$E

    local n; rnd_entre 8 13; n=$R
    local -a tipos=(1 1 1 2 2 2)
    local i
    for (( i = 6; i < n; i++ )); do elegir 1 2; tipos+=("$E"); done
    barajar tipos
    L_TIPO=("${tipos[@]}"); L_TXT=()
    local otros=() s
    for s in "${_SVC[@]}"; do [ "$s" != "$TOKEN" ] && otros+=("$s"); done
    local outs_token=0 errs_token=0 svc
    NERR=0
    for (( i = 0; i < n; i++ )); do
        elegir "${otros[@]}"; svc=$E
        if (( L_TIPO[i] == 1 && outs_token < 2 )); then svc=$TOKEN; outs_token=$(( outs_token + 1 )); fi
        if (( L_TIPO[i] == 2 && errs_token < 1 )); then svc=$TOKEN; errs_token=1; fi
        if (( L_TIPO[i] == 1 )); then
            rnd_entre 3 950; L_TXT[i]="ok    $svc respondio en $R ms"
        else
            elegir "${_MSG[@]}"; L_TXT[i]="error $svc: $E"; NERR=$(( NERR + 1 ))
        fi
    done

    local -a pool=()
    case $NIVEL in
        0) TAREAS=(out err) ;;
        1) TAREAS=(out ambos) ;;
        2) pool=(out err ambos filtro heredoc); tomar pool 3 TAREAS ;;
        *) pool=(err ambos conteo filtro heredoc); tomar pool 3 TAREAS ;;
    esac
    # orden fijo de presentación
    local -a orden=(out err ambos filtro conteo heredoc) t2=()
    for s in "${orden[@]}"; do [[ " ${TAREAS[*]} " == *" $s "* ]] && t2+=("$s"); done
    TAREAS=("${t2[@]}")

    declare -gA ARCH=()
    elegir salida.txt resultado.txt normal.log;      ARCH[out]=$E
    elegir errores.log fallas.txt stderr.log;        ARCH[err]=$E
    elegir todo.log bitacora.log completo.log;       ARCH[ambos]=$E
    elegir conteo.txt cantidad.txt total-errores.txt; ARCH[conteo]=$E
    ARCH[filtro]="solo-$TOKEN.txt"
    elegir config.ini app.conf ajustes.cfg;          ARCH[heredoc]=$E

    PREVIO_OUT=$(( NIVEL >= 1 ? 1 : 0 ))
    PREVIO_AMBOS=1

    OUT_TXT=""; ERR_TXT=""; ALL_TXT=""; FIL_TXT=""
    for (( i = 0; i < n; i++ )); do
        ALL_TXT+="${L_TXT[i]}"$'\n'
        if (( L_TIPO[i] == 1 )); then
            OUT_TXT+="${L_TXT[i]}"$'\n'
            [[ "${L_TXT[i]}" == *" $TOKEN "* ]] && FIL_TXT+="${L_TXT[i]}"$'\n'
        else
            ERR_TXT+="${L_TXT[i]}"$'\n'
        fi
    done
    AMBOS_PREVIO=$'== registro anterior ==\n2026-01-01 '"$SONDA"$': sin novedades\n'

    elegir "${_PALABRAS[@]}"; local w=$E
    elegir rapido seguro detallado; local modo=$E
    HD_TXT="ruta=\$HOME/datos/$w"$'\n'"generado=\$(date +%F)"$'\n'"modo=$modo"$'\n'

    MUTANTE_APLICA=0
    for s in ambos heredoc conteo filtro; do [[ " ${TAREAS[*]} " == *" $s "* ]] && MUTANTE_APLICA=1; done
    VARIANTE="tareas: ${TAREAS[*]} · $n líneas ($NERR errores)"
}

_sonda_texto() {
    local i
    echo '#!/usr/bin/env bash'
    echo "# $SONDA: chequea servicios. No la edites: ejecutala con ./$SONDA"
    for i in "${!L_TXT[@]}"; do
        if (( L_TIPO[i] == 1 )); then echo "echo '${L_TXT[i]}'"; else echo "echo '${L_TXT[i]}' >&2"; fi
    done
}

generar() {
    _sonda_texto > "$SONDA"
    chmod +x "$SONDA"
    if [[ " ${TAREAS[*]} " == *" out "* ]] && (( PREVIO_OUT )); then
        printf 'CONTENIDO VIEJO: esto tiene que desaparecer\n' > "${ARCH[out]}"
    fi
    [[ " ${TAREAS[*]} " == *" ambos "* ]] && printf '%s' "$AMBOS_PREVIO" > "${ARCH[ambos]}"
    return 0
}

consigna() {
    echo "En la sala está ./$SONDA, un script que chequea servicios: escribe resultados"
    echo "por la salida normal y fallas por la salida de errores. No lo modifiques."
    echo
    local t k=1
    for t in "${TAREAS[@]}"; do
        case $t in
            out)    echo "$k. Guardá SOLO la salida normal de ./$SONDA en ${ARCH[out]}."
                    (( PREVIO_OUT )) && echo "   ${ARCH[out]} ya existe: su contenido viejo tiene que desaparecer." ;;
            err)    echo "$k. Guardá SOLO los mensajes de error de ./$SONDA en ${ARCH[err]}." ;;
            ambos)  echo "$k. Agregá TODA la salida de ./$SONDA (normal y errores, en el orden en que salen)"
                    echo "   al final de ${ARCH[ambos]}, sin borrar lo que ese archivo ya tiene." ;;
            conteo) echo "$k. Escribí en ${ARCH[conteo]} solo el número de líneas de error que emite ./$SONDA"
                    echo "   (el archivo tiene que contener únicamente ese número)." ;;
            filtro) echo "$k. Guardá en ${ARCH[filtro]} solo las líneas de la salida NORMAL que mencionan al servicio $TOKEN."
                    echo "   Ojo: los errores no van." ;;
            heredoc) echo "$k. Creá ${ARCH[heredoc]} con exactamente estas tres líneas, tal cual (con los \$ y todo):"
                     echo
                     printf '%s' "$HD_TXT" | sed 's/^/      /'
                     echo ;;
        esac
        k=$(( k + 1 ))
    done
}

verificar() {
    local t
    inciso "la sonda"
    if [ "$(cat "$SONDA" 2>/dev/null)" = "$(_sonda_texto)" ]; then pass "./$SONDA está intacta"
    else fail "./$SONDA está intacta" "el script original" "fue modificado o borrado"; fi
    for t in "${TAREAS[@]}"; do
        inciso "${ARCH[$t]}"
        case $t in
            out)     check_contenido "${ARCH[out]} tiene solo la salida normal, completa" "${ARCH[out]}" "$OUT_TXT" ;;
            err)     check_contenido "${ARCH[err]} tiene solo los errores, completos" "${ARCH[err]}" "$ERR_TXT" ;;
            ambos)   check_contenido "${ARCH[ambos]} conserva lo anterior y suma toda la salida en orden" "${ARCH[ambos]}" "$AMBOS_PREVIO$ALL_TXT" ;;
            filtro)  check_contenido "${ARCH[filtro]} tiene solo las líneas normales de $TOKEN" "${ARCH[filtro]}" "$FIL_TXT" ;;
            heredoc) check_contenido "${ARCH[heredoc]} tiene las tres líneas literales" "${ARCH[heredoc]}" "$HD_TXT" ;;
            conteo)
                if [ ! -f "${ARCH[conteo]}" ]; then fail "existe ${ARCH[conteo]}"; continue; fi
                local c; c=$(tr -d ' \t\n' < "${ARCH[conteo]}")
                check_eq "${ARCH[conteo]} contiene solo el número de errores" "$NERR" "$c" ;;
        esac
    done
}

_resolver_impl() {   # $1 = tarea a resolver MAL a propósito (mutante) o vacío
    local roto=$1 t
    for t in "${TAREAS[@]}"; do
        case $t in
            out) ./"$SONDA" > "${ARCH[out]}" 2>/dev/null ;;
            err) ./"$SONDA" 2> "${ARCH[err]}" >/dev/null ;;
            ambos)
                if [ "$roto" = ambos ]; then ./"$SONDA" 2>&1 >> "${ARCH[ambos]}" | cat >/dev/null
                else ./"$SONDA" >> "${ARCH[ambos]}" 2>&1; fi ;;
            filtro)
                if [ "$roto" = filtro ]; then ./"$SONDA" 2>&1 | grep -w "$TOKEN" > "${ARCH[filtro]}"
                else ./"$SONDA" 2>/dev/null | grep -w "$TOKEN" > "${ARCH[filtro]}"; fi ;;
            conteo)
                if [ "$roto" = conteo ]; then ./"$SONDA" 2>&1 | wc -l > "${ARCH[conteo]}"
                else ./"$SONDA" 2>&1 >/dev/null | wc -l > "${ARCH[conteo]}"; fi ;;
            heredoc)
                if [ "$roto" = heredoc ]; then printf '%s\n' "ruta=$HOME/datos/x" "generado=$(date +%F)" "modo=x" > "${ARCH[heredoc]}"
                else printf '%s' "$HD_TXT" > "${ARCH[heredoc]}"; fi ;;
        esac
    done
}
resolver() { _resolver_impl ""; }
mutante() {
    local s
    for s in ambos heredoc conteo filtro; do
        [[ " ${TAREAS[*]} " == *" $s "* ]] && { _resolver_impl "$s"; return; }
    done
}

pista1() {
    cat <<EOF
Todo programa tiene dos canales de salida distintos, y cada uno tiene un número.
¿Cuáles son esos números? Para cada tarea respondé tres preguntas antes de tipear:
  ¿qué canal quiero guardar?  ¿sobrescribo o agrego?  ¿y adónde va el otro canal?
EOF
    [[ " ${TAREAS[*]} " == *" heredoc "* ]] && echo "Para el archivo con \$: ¿qué hace el shell con \$HOME cuando lo escribís sin protegerlo?"
    [[ " ${TAREAS[*]} " == *" conteo "* || " ${TAREAS[*]} " == *" filtro "* ]] && echo "Para contar o filtrar: ¿qué canal pasa por un | (pipe)? ¿Cómo hacés pasar el otro?"
    return 0
}

pista2() {
    echo "Abrí 'man bash' y buscá /^REDIRECTION. Dentro de esa sección leé:"
    echo "  Redirecting Output · Appending Redirected Output"
    echo "  Redirecting Standard Output and Standard Error · Appending Standard Output and Standard Error"
    [[ " ${TAREAS[*]} " == *" heredoc "* ]] && echo "  Here Documents (fijate qué cambia si la palabra final va entre comillas)"
    [[ " ${TAREAS[*]} " == *" conteo "* ]] && echo "Además: 'man wc' (/-l) y en man bash el párrafo sobre el ORDEN de las redirecciones (/order)."
    [[ " ${TAREAS[*]} " == *" filtro "* ]] && echo "Además: 'man grep' (/-w) y en man bash /^ *Pipelines."
    return 0
}

pista3() {
    echo "Del manual (man bash):"
    echo
    man_extracto bash '^ {3}Redirecting Output' '^ {3}[A-Z]|^[A-Z]'
    man_extracto bash '^ {3}Appending Redirected Output' '^ {3}[A-Z]|^[A-Z]'
    if [[ " ${TAREAS[*]} " == *" ambos "* || " ${TAREAS[*]} " == *" conteo "* ]]; then
        man_extracto bash '^ {3}Redirecting Standard Output and Standard Error' '^ {3}[A-Z]|^[A-Z]'
        man_extracto bash '^ {3}Appending Standard Output and Standard Error' '^ {3}[A-Z]|^[A-Z]'
        man_extracto bash '^ {7}Note that the order of redirections' '^ *$'
    fi
    [[ " ${TAREAS[*]} " == *" heredoc "* ]] && man_extracto bash '^ {3}Here Documents' '^ {3}[A-Z]|^[A-Z]'
    return 0
}

solucion() {
    echo "Una solución (hay otras):"
    echo
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            out)    echo "  ./$SONDA > ${ARCH[out]}                 # > sobrescribe; los errores siguen yendo a la pantalla" ;;
            err)    echo "  ./$SONDA 2> ${ARCH[err]}                # 2 es stderr" ;;
            ambos)  echo "  ./$SONDA >> ${ARCH[ambos]} 2>&1           # el orden importa: primero >>, después 2>&1 (o: &>>)" ;;
            conteo) echo "  ./$SONDA 2>&1 >/dev/null | wc -l > ${ARCH[conteo]}   # stderr al pipe, stdout a la basura" ;;
            filtro) echo "  ./$SONDA 2>/dev/null | grep -w $TOKEN > ${ARCH[filtro]}   # por el pipe solo pasa stdout" ;;
            heredoc)
                echo "  cat > ${ARCH[heredoc]} << 'EOF'          # comillas en EOF = nada se expande"
                printf '%s' "$HD_TXT" | sed 's/^/  /'
                echo "  EOF" ;;
        esac
    done
}

despues() {
    cat <<EOF
- 0 = stdin, 1 = stdout, 2 = stderr. '>' es '1>'.
- '>' trunca (borra y escribe); '>>' agrega al final.
- Las redirecciones se procesan de izquierda a derecha: 'cmd > f 2>&1' manda ambas a f;
  'cmd 2>&1 > f' manda stderr adonde estaba stdout ANTES (la pantalla o el pipe) y solo stdout a f.
- '&>' y '&>>' son atajos de bash para "las dos salidas".
- Un pipe '|' solo transporta stdout. Para pasar stderr: '2>&1 |' (o '|&').
- Here-doc: << EOF expande \$variables y \$(comandos); << 'EOF' deja todo literal.
- 'wc -l archivo' imprime "N archivo"; 'wc -l < archivo' o por pipe imprime solo N.
Para explorar después: tee y tee -a, /dev/null, <<< (here-string), set -o noclobber y >|, exec 3> archivo.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué 'cmd 2>&1 > archivo' no guarda los errores en el archivo, pero 'cmd > archivo 2>&1' sí?
¿Qué diferencia hay entre > y >>? ¿Qué pasa con el archivo si el comando falla en cada caso?
¿Por qué un pipe no transporta los mensajes de error, y cómo hacés para que sí?
¿Qué cambia entre << EOF y << 'EOF' en un here-document?
EOF
}
