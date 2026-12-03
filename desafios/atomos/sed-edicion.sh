# Átomo: sed (s///g, -i, borrar con /re/d, rangos N,M y /a/,/b/, grupos con -E)
# Spoiler: contiene la solución.

ATOMO_ID="sed-edicion"
ATOMO_TITULO="sed: editar texto"
ATOMO_ACTO="II"
ATOMO_COMANDOS="sed"
ATOMO_TIEMPO_BASE=540

plan() {
    local -a dom=(tienda.com.ar api.local cdn.ejemplo.net blog.sur.org) x
    tomar dom 4 x
    SITIO="# enlaces del sitio"$'\n'"inicio=http://${x[0]}/"$'\n'"api=https://${x[1]}/v2"$'\n'
    SITIO+="espejo=http://${x[2]}/a y http://${x[3]}/b"$'\n'"seguro=https://${x[3]}/login"$'\n'"nota=el protocolo http es viejo"$'\n'
    SITIO_OK="${SITIO//http:\/\//https://}"

    rnd_entre 8000 8099; local p=$R; rnd_entre 9000 9999; NUEVO_PUERTO=$R
    ENV="# PORT=$p es el valor de fábrica"$'\n'"HOST=0.0.0.0"$'\n'"PORT=$p"$'\n'"ADMIN_PORT=$(( p + 1 ))"$'\n'"OTHER_PORT=$p"$'\n'"EXPORT=PORT=$p"$'\n'
    ENV_OK="${ENV/$'\n'PORT=$p$'\n'/$'\n'PORT=$NUEVO_PUERTO$'\n'}"

    local -a niv=(INFO INFO WARN DEBUG DEBUG INFO ERROR DEBUG INFO)
    barajar niv
    LOGT=""; LOG_OK=""; local i m
    for i in "${!niv[@]}"; do
        m="mensaje $i del servicio"
        (( i == 2 )) && m="modo DEBUG desactivado por el operador"
        [ "${niv[i]}" = DEBUG ] && (( i == 2 )) && niv[i]=INFO
        LOGT+="[${niv[i]}] $m"$'\n'
        [ "${niv[i]}" != DEBUG ] && LOG_OK+="[${niv[i]}] $m"$'\n'
    done
    # asegurar que la línea trampa sea INFO y que haya al menos un DEBUG
    LOGT="${LOGT/\[DEBUG\] modo DEBUG/[INFO] modo DEBUG}"
    LOG_OK=""; while IFS= read -r m; do [[ $m == "[DEBUG]"* ]] || LOG_OK+="$m"$'\n'; done <<< "${LOGT%$'\n'}"

    DATOS=""; local -a sec=("[general]" "nombre=lab" "version=3" "" "[db]" "host=10.0.0.20" "puerto=5432" "usuario=app" "" "[cache]" "ttl=60" "" "[log]" "nivel=info")
    for m in "${sec[@]}"; do DATOS+="$m"$'\n'; done
    rnd_entre 2 5; R_INI=$R; rnd_entre $(( R_INI + 2 )) $(( R_INI + 6 )); R_FIN=$R
    RANGO=$(printf '%s' "$DATOS" | sed -n "${R_INI},${R_FIN}p"; printf x); RANGO=${RANGO%x}   # $(…) se comería las líneas vacías finales
    SECCION=$'[db]\nhost=10.0.0.20\npuerto=5432\nusuario=app\n\n[cache]\n'
    POR_SECCION=$(( NIVEL >= 3 ? 1 : 0 ))

    local -a gente=("Gomez, Ana" "Perez, Luis Alberto" "Diaz, Sofia" "Ruiz, Marcos" "De la Fuente, Carla")
    NOMBRES=""; NOMBRES_OK=""
    for m in "${gente[@]}"; do NOMBRES+="$m"$'\n'; NOMBRES_OK+="${m#*, } ${m%%, *}"$'\n'; done

    local -a pool=()
    case $NIVEL in
        0) TAREAS=(puerto borrar) ;;
        1) TAREAS=(http rango) ;;
        2) pool=(http puerto borrar rango grupos); tomar pool 3 TAREAS ;;
        *) TAREAS=(http grupos rango) ;;
    esac
    ordenar_tareas http puerto borrar rango grupos
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]}$( (( POR_SECCION )) && echo " · rango por sección")"
}

generar() {
    printf '%s' "$SITIO" > sitio.conf
    printf '%s' "$ENV" > app.env
    printf '%s' "$LOGT" > app.log
    printf '%s' "$DATOS" > datos.ini
    printf '%s' "$NOMBRES" > personas.txt
}

consigna() {
    local t k=1
    for t in "${TAREAS[@]}"; do
        case $t in
            http) echo "$k. En sitio.conf (editándolo en el lugar), cambiá todas las direcciones http:// por https://."
                  echo "   Las que ya son https:// quedan igual, y la palabra http suelta también." ;;
            puerto) echo "$k. En app.env (editándolo en el lugar), cambiá el valor de la variable PORT a $NUEVO_PUERTO."
                    echo "   Solo la variable PORT: ni ADMIN_PORT, ni OTHER_PORT, ni EXPORT, ni el comentario." ;;
            borrar) echo "$k. Generá sin-debug.log con el contenido de app.log SIN las líneas de nivel [DEBUG]."
                    echo "   app.log queda igual." ;;
            rango) if (( POR_SECCION )); then
                       echo "$k. Guardá en seccion.txt las líneas de datos.ini desde la que dice [db] hasta la que dice [cache],"
                       echo "   las dos incluidas."
                   else
                       echo "$k. Guardá en seccion.txt las líneas $R_INI a $R_FIN (incluidas) de datos.ini."
                   fi ;;
            grupos) echo "$k. personas.txt tiene 'Apellido, Nombre'. Guardá en invertido.txt cada persona como"
                    echo "   'Nombre Apellido' (sin coma), en el mismo orden." ;;
        esac
        k=$(( k + 1 ))
    done
}

verificar() {
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            http) inciso "sitio.conf"; check_contenido "sitio.conf tiene https:// en todas las direcciones" sitio.conf "$SITIO_OK" ;;
            puerto) inciso "app.env"; check_contenido "app.env cambió solo PORT" app.env "$ENV_OK" ;;
            borrar) inciso "sin-debug.log"; check_contenido "sin-debug.log no tiene las líneas [DEBUG] (y conserva las demás)" sin-debug.log "$LOG_OK"
                    check_contenido "app.log quedó igual" app.log "$LOGT" ;;
            rango) inciso "seccion.txt"
                   if (( POR_SECCION )); then check_contenido "seccion.txt va de [db] a [cache]" seccion.txt "$SECCION"
                   else check_contenido "seccion.txt tiene las líneas $R_INI a $R_FIN" seccion.txt "$RANGO"; fi ;;
            grupos) inciso "invertido.txt"; check_contenido "invertido.txt tiene 'Nombre Apellido'" invertido.txt "$NOMBRES_OK" ;;
        esac
    done
}

_resolver_impl() {
    local roto=$1 t
    for t in "${TAREAS[@]}"; do
        case $t in
            http) if [ "$roto" = http ]; then sed -i 's/http/https/' sitio.conf; else sed -i 's#http://#https://#g' sitio.conf; fi ;;
            puerto) if [ "$roto" = puerto ]; then sed -i "s/PORT=[0-9]*/PORT=$NUEVO_PUERTO/" app.env; else sed -i "s/^PORT=.*/PORT=$NUEVO_PUERTO/" app.env; fi ;;
            borrar) if [ "$roto" = borrar ]; then sed '/DEBUG/d' app.log > sin-debug.log; else sed '/^\[DEBUG\]/d' app.log > sin-debug.log; fi ;;
            rango)
                if [ "$roto" = rango ]; then sed "${R_INI},${R_FIN}p" datos.ini > seccion.txt
                elif (( POR_SECCION )); then sed -n '/^\[db\]/,/^\[cache\]/p' datos.ini > seccion.txt
                else sed -n "${R_INI},${R_FIN}p" datos.ini > seccion.txt; fi ;;
            grupos) if [ "$roto" = grupos ]; then sed -E 's/^(.+), (.+)$/\1 \2/' personas.txt > invertido.txt
                    else sed -E 's/^([^,]+), (.+)$/\2 \1/' personas.txt > invertido.txt; fi ;;
        esac
    done
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

pista1() {
    cat <<EOF
sed lee línea por línea y aplica comandos: s/viejo/nuevo/ reemplaza, /patrón/d borra,
p imprime. Para cada tarea preguntate: ¿el patrón coincide SOLO con lo que quiero tocar?
¿Tiene que ser al principio de la línea? ¿Puede aparecer dos veces en la misma línea?
EOF
    { tiene http || tiene puerto; } && echo "Editar 'en el lugar' significa modificar el archivo, no imprimir el resultado. sed tiene una opción para eso."
    tiene rango && echo "Rango: por defecto sed imprime TODAS las líneas. ¿Cómo hacés para que imprima solo las que pedís?"
    tiene grupos && echo "Invertir: los paréntesis en una regex 'capturan' partes que después podés reusar en el reemplazo."
    return 0
}

pista2() {
    echo "Dónde leer, en 'man sed' (y más completo: info sed):"
    echo "  /-i   (in-place)   /-n   (no imprimir automáticamente)   /-E   (regex extendidas)"
    echo "  /s\\/regexp   el comando s y la bandera g    ·   /^ *d  y  /^ *p   (comandos d y p)"
    echo "  /Addresses   (N,M  y  /regexp/,/regexp/)"
    tiene grupos && echo "  En el reemplazo, \\1 \\2 son los grupos capturados con ( )."
    echo "Tip: probá SIN -i primero; cuando la salida está bien, recién agregás -i."
    return 0
}

pista3() {
    echo "Del manual (man sed):"
    echo
    man_opcion sed -i 6
    man_opcion sed -n 4
    man_opcion sed -E 6
    man_extracto sed '^ {7}s/regexp/replacement/' '^ {7}[a-z]' 8
    man_extracto sed '^ {7}first~step' '^ {7}addr1,~N' 12
    return 0
}

solucion() {
    echo "Una solución (hay otras):"
    echo
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            http) echo "  sed -i 's#http://#https://#g' sitio.conf     # incluir :// evita httpss; g = todas las de la línea" ;;
            puerto) echo "  sed -i 's/^PORT=.*/PORT=$NUEVO_PUERTO/' app.env      # ^ = solo si la línea EMPIEZA con PORT=" ;;
            borrar) echo "  sed '/^\\[DEBUG\\]/d' app.log > sin-debug.log    # anclado: no borra 'modo DEBUG desactivado'" ;;
            rango) if (( POR_SECCION )); then echo "  sed -n '/^\\[db\\]/,/^\\[cache\\]/p' datos.ini > seccion.txt"
                   else echo "  sed -n '${R_INI},${R_FIN}p' datos.ini > seccion.txt              # -n + p = solo esas"; fi ;;
            grupos) echo "  sed -E 's/^([^,]+), (.+)\$/\\2 \\1/' personas.txt > invertido.txt" ;;
        esac
    done
}

despues() {
    cat <<EOF
- s/A/B/ reemplaza la PRIMERA coincidencia de cada línea; s/A/B/g todas. El separador puede ser otro: s#A#B#.
- -i edita el archivo (GNU: -i.bak deja una copia). Probá sin -i primero.
- -n apaga la impresión automática: 'sed -n 5,9p' = solo esas líneas. '/re/d' borra; '/re/!d' borra lo que NO coincide.
- Direcciones: N · N,M · \$ (última) · /re/ · /a/,/b/ (desde a hasta b, incluidas) · N~2 (cada 2).
- -E: grupos ( ) y + ? sin barras. En el reemplazo: \\1 \\2 los grupos, & la coincidencia entera.
- Anclá siempre que puedas (^ y \$): 's/PORT=/' también toca ADMIN_PORT=.
Para explorar: sed -i.bak, '/re/a texto', '/re/i texto', '/re/c texto', 'y/abc/xyz/', sed -s, '0,/re/'.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué 's/http/https/' convierte https:// en httpss://? ¿Cómo lo evitás?
¿Qué cambia entre 's/x/y/' y 's/x/y/g'?
¿Por qué 'sed 5,9p' sin -n imprime todo el archivo y repite esas líneas?
¿Por qué conviene anclar con ^ al cambiar PORT= en un archivo de variables?
EOF
}
