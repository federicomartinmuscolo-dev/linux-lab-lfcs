# Átomo: awk con cuentas (arrays por clave: sumar y contar; promedio sin el dato faltante; máximo).
# Los campos, filtros y sumas simples están en el átomo awk-campos.
# Spoiler: contiene la solución.

ATOMO_ID="awk-cuentas"
ATOMO_TITULO="awk: agrupar, promediar y el máximo"
ATOMO_ACTO="II"
ATOMO_COMANDOS="awk"
ATOMO_TIEMPO_BASE=540

_CAT=(comida transporte servicios ocio salud)
_DESC=(almuerzo colectivo luz cine farmacia super taxi internet teatro dentista cafe nafta gas recital)

plan() {
    local n i; rnd_entre 12 18; n=$R
    rnd_entre 3 9; UMBRAL=$(( R * 1000 ))
    G_CAT=(); G_DESC=(); G_MONTO=()
    for (( i = 0; i < n; i++ )); do
        elegir "${_CAT[@]}"; G_CAT[i]=$E
        elegir "${_DESC[@]}"; G_DESC[i]=$E
        rnd_entre 150 12000; G_MONTO[i]=$R
    done
    G_MONTO[0]=$UMBRAL                      # exactamente el umbral: "más de" no lo incluye
    rnd_entre $(( UMBRAL + 100 )) 15000; G_MONTO[1]=$R
    NA=$(( NIVEL >= 3 ? 1 : 0 ))
    (( NA )) && { G_MONTO[3]="N/A"; G_MONTO[7]="N/A"; }

    CSV="fecha,categoria,descripcion,monto"$'\n'
    TOTAL=0; local cnt=0 c; CAROS=""; declare -gA PORCAT=()
    for (( i = 0; i < n; i++ )); do
        CSV+="2026-11-$(printf %02d $(( i + 1 ))),${G_CAT[i]},${G_DESC[i]},${G_MONTO[i]}"$'\n'
        [ "${G_MONTO[i]}" = N/A ] && continue
        TOTAL=$(( TOTAL + G_MONTO[i] )); cnt=$(( cnt + 1 ))
        PORCAT[${G_CAT[i]}]=$(( ${PORCAT[${G_CAT[i]}]:-0} + G_MONTO[i] ))
        (( G_MONTO[i] > UMBRAL )) && CAROS+="${G_DESC[i]} ${G_MONTO[i]}"$'\n'
    done
    PROMEDIO=$(awk -v s="$TOTAL" -v c="$cnt" 'BEGIN { printf "%.2f", s / c }')
    CUANTOS=""; local -A cc=(); MAXD=""; local mx=0
    for (( i = 0; i < n; i++ )); do cc[${G_CAT[i]}]=$(( ${cc[${G_CAT[i]}]:-0} + 1 ))
        [ "${G_MONTO[i]}" != N/A ] && (( G_MONTO[i] > mx )) && { mx=${G_MONTO[i]}; MAXD=${G_DESC[i]}; }; done
    for c in "${!cc[@]}"; do CUANTOS+="$c ${cc[$c]}"$'\n'; done
    T_CAT=${G_CAT[0]}; COLUMNA=""
    for (( i = 0; i < n; i++ )); do [ "${G_CAT[i]}" = "$T_CAT" ] && COLUMNA+="${G_DESC[i]}"$'\n'; done
    CATS=""; for c in "${!PORCAT[@]}"; do CATS+="$c ${PORCAT[$c]}"$'\n'; done

    local -a pool=()
    case $NIVEL in
        0) TAREAS=(categorias contar) ;;
        1) TAREAS=(categorias promedio) ;;
        2) TAREAS=(contar promedio maximo) ;;
        *) pool=(categorias contar promedio maximo); tomar pool 3 TAREAS ;;
    esac
    ordenar_tareas categorias contar promedio maximo
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · $n gastos · umbral $UMBRAL$( (( NA )) && echo " · con N/A")"
}

generar() { printf '%s' "$CSV" > gastos.csv; }

consigna() {
    echo "gastos.csv tiene cabecera (fecha,categoria,descripcion,monto) y montos enteros en pesos."
    (( NA )) && echo "Algunos montos dicen N/A (no se cargaron): no cuentan para ninguna cuenta."
    echo
    local t k=1
    for t in "${TAREAS[@]}"; do
        case $t in
            total) echo "$k. Escribí en total.txt solo la suma de todos los montos." ;;
            filtro) echo "$k. Guardá en caros.txt los gastos de MÁS de $UMBRAL pesos, cada uno como 'descripcion monto'"
                    echo "   (separados por un espacio), en el orden del archivo." ;;
            categorias) echo "$k. Guardá en por-categoria.txt el total de cada categoría, una por línea: 'categoria total'." ;;
            promedio) echo "$k. Escribí en promedio.txt solo el monto promedio, con 2 decimales (ej.: 1234.50)." ;;
            columna) echo "$k. Guardá en descripciones.txt las descripciones de los gastos de la categoría $T_CAT, en orden." ;;
            contar) echo "$k. Guardá en cuantos.txt cuántos gastos hay de cada categoría, una por línea: 'categoria cantidad'." ;;
            maximo) echo "$k. Escribí en maximo.txt solo la descripción del gasto más caro." ;;
        esac
        k=$(( k + 1 ))
    done
}

verificar() {
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            total) inciso "total.txt"; check_numero "total.txt tiene la suma de los montos" total.txt "$TOTAL" ;;
            filtro) inciso "caros.txt"; check_contenido "caros.txt tiene los gastos de más de $UMBRAL" caros.txt "$CAROS" ;;
            categorias) inciso "por-categoria.txt"
                        if [ ! -f por-categoria.txt ]; then fail "existe por-categoria.txt"; continue; fi
                        check_conjunto_txt "por-categoria.txt tiene el total correcto de cada categoría" \
                            "$(sed -E 's/^[[:space:]]+//; s/[[:space:]]+/ /g' por-categoria.txt)" "$CATS" ;;
            promedio) inciso "promedio.txt"; check_numero "promedio.txt tiene el promedio con 2 decimales" promedio.txt "$PROMEDIO" ;;
            columna) inciso "descripciones.txt"; check_contenido "descripciones.txt tiene las de $T_CAT, en orden" descripciones.txt "$COLUMNA" ;;
            contar) inciso "cuantos.txt"
                    if [ ! -f cuantos.txt ]; then fail "existe cuantos.txt"; continue; fi
                    check_conjunto_txt "cuantos.txt tiene la cantidad de cada categoría" "$(sed -E 's/^[[:space:]]+//; s/[[:space:]]+/ /g' cuantos.txt)" "$CUANTOS" ;;
            maximo) inciso "maximo.txt"; check_eq "maximo.txt tiene la descripción del más caro" "$MAXD" "$( [ -f maximo.txt ] && tr -d ' \r' < maximo.txt | head -n1)" ;;
        esac
    done
}

_resolver_impl() {
    local roto=$1 t
    for t in "${TAREAS[@]}"; do
        case $t in
            total) if [ "$roto" = total ]; then awk -F, '{ s += $3 } END { print s }' gastos.csv > total.txt
                   else awk -F, 'NR > 1 && $4 != "N/A" { s += $4 } END { print s }' gastos.csv > total.txt; fi ;;
            filtro) if [ "$roto" = filtro ]; then awk -F, 'NR > 1 && $4 >= '"$UMBRAL"' { print $3, $4 }' gastos.csv > caros.txt
                    else awk -F, -v u="$UMBRAL" 'NR > 1 && $4 != "N/A" && $4 + 0 > u { print $3, $4 }' gastos.csv > caros.txt; fi ;;
            categorias) if [ "$roto" = categorias ]; then awk -F, 'NR > 1 { c[$2]++ } END { for (k in c) print k, c[k] }' gastos.csv > por-categoria.txt
                        else awk -F, 'NR > 1 && $4 != "N/A" { c[$2] += $4 } END { for (k in c) print k, c[k] }' gastos.csv > por-categoria.txt; fi ;;
            promedio) if [ "$roto" = promedio ]; then awk -F, '{ s += $4 } END { printf "%.2f\n", s / NR }' gastos.csv > promedio.txt
                      else awk -F, 'NR > 1 && $4 != "N/A" { s += $4; n++ } END { printf "%.2f\n", s / n }' gastos.csv > promedio.txt; fi ;;
            columna) if [ "$roto" = columna ]; then awk -F, -v c="$T_CAT" '$2 == c { print $2 }' gastos.csv > descripciones.txt
                     else awk -F, -v c="$T_CAT" '$2 == c { print $3 }' gastos.csv > descripciones.txt; fi ;;
            contar) if [ "$roto" = contar ]; then awk -F, '{ c[$2]++ } END { for (k in c) print k, c[k] }' gastos.csv > cuantos.txt
                    else awk -F, 'NR > 1 { c[$2]++ } END { for (k in c) print k, c[k] }' gastos.csv > cuantos.txt; fi ;;
            maximo) if [ "$roto" = maximo ]; then awk -F, '$4 > max { max = $4; d = $3 } END { print d }' gastos.csv > maximo.txt
                    else awk -F, 'NR > 1 && $4 != "N/A" && $4+0 > max { max = $4+0; d = $3 } END { print d }' gastos.csv > maximo.txt; fi ;;
        esac
    done
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

pista1() {
    cat <<EOF
awk lee cada línea, la parte en CAMPOS (\$1, \$2, …) y ejecuta 'condición { acción }'.
Un bloque END { } corre una sola vez al final: ahí se imprimen los totales.
¿Cuál es el separador de campos de este archivo? ¿Qué número de campo es el monto?
¿Qué pasa con la primera línea (la cabecera) si no la salteás?
EOF
    tiene categorias && echo "Por categoría: awk tiene arrays asociativos (con texto como índice), ideales para acumular."
    tiene promedio && echo "Promedio: suma / cantidad. ¿Cuántas líneas cuentan de verdad? (NR cuenta TODAS, cabecera incluida)"
    (( NA )) && echo "N/A: ¿cómo excluís esas líneas con una condición?"
    return 0
}

pista2() {
    echo "Dónde leer, en 'man awk' (es gawk):"
    echo "  /-F   (separador)   /-v   (pasar variables)"
    echo "  /Patterns and Actions   ·   /BEGIN   ·   /END   ·   /Built-in Variables (NR, NF)"
    tiene categorias && echo "  /Arrays   y el bucle 'for (k in arr)'"
    tiene promedio && echo "  /printf   (formato %.2f)"
    return 0
}

pista3() {
    echo "Del manual (man awk):"
    echo
    man_opcion awk -F 4
    man_extracto awk '^ {3}Patterns$' '^ {3}[A-Z]' 18
    tiene promedio && man_extracto awk '^ {7}NR {2,}' '^ {7}[A-Z]{2,} ' 4
    tiene categorias && man_extracto awk '^ {3}Arrays$' '^ {7}If the expression' 14
    return 0
}

solucion() {
    echo "Una solución (hay otras):"
    echo
    local t f='NR > 1'; (( NA )) && f='NR > 1 && $4 != "N/A"'
    for t in "${TAREAS[@]}"; do
        case $t in
            total) echo "  awk -F, '$f { s += \$4 } END { print s }' gastos.csv > total.txt" ;;
            filtro) echo "  awk -F, '$f && \$4 > $UMBRAL { print \$3, \$4 }' gastos.csv > caros.txt   # > estricto: $UMBRAL no entra" ;;
            categorias) echo "  awk -F, '$f { c[\$2] += \$4 } END { for (k in c) print k, c[k] }' gastos.csv > por-categoria.txt" ;;
            promedio) echo "  awk -F, '$f { s += \$4; n++ } END { printf \"%.2f\\n\", s / n }' gastos.csv > promedio.txt"
                      echo "  # NO s/NR: NR también cuenta la cabecera$( (( NA )) && echo " y las líneas N/A")" ;;
            columna) echo "  awk -F, '\$2 == \"$T_CAT\" { print \$3 }' gastos.csv > descripciones.txt     # == compara (= asigna)" ;;
            contar) echo "  awk -F, 'NR > 1 { c[\$2]++ } END { for (k in c) print k, c[k] }' gastos.csv > cuantos.txt" ;;
            maximo) echo "  awk -F, '$f && \$4+0 > max { max = \$4+0; d = \$3 } END { print d }' gastos.csv > maximo.txt" ;;
        esac
    done
}

despues() {
    cat <<EOF
- awk 'condición { acción }': sin condición = todas las líneas; sin acción = imprimir la línea.
- -F, separador; \$0 la línea, \$1… los campos, NF cantidad de campos, \$NF el último, NR número de línea.
- 'print a, b' separa con OFS (espacio por defecto); printf da formato exacto (%.2f, %-10s, %d).
- Las variables arrancan en 0 o "": 's += \$4' no necesita inicializar. 'NR > 1' saltea la cabecera.
- Arrays asociativos: c[\$2] += \$4 acumula por clave; 'for (k in c)' recorre (en orden no garantizado: | sort).
- Texto comparado con número: "N/A" + 0 vale 0. Filtrá antes lo que no es número.
Para explorar: BEGIN { FS=","; OFS=";" }, -v var=valor, \$NF, NF, length(), substr(), split(), toupper(), gsub().
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué dividir la suma por NR da un promedio incorrecto en un archivo con cabecera?
¿Qué hace el bloque END y por qué los totales se imprimen ahí?
¿Cómo funciona c[$2] += $4? ¿Qué guarda c al final?
¿Qué pasa en awk si sumás un campo que dice N/A? ¿Por qué es peligroso para un promedio?
EOF
}
