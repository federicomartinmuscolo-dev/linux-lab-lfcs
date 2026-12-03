# Átomo: sort y uniq (orden numérico, por columna, conteos y duplicados)
# Spoiler: contiene la solución.

ATOMO_ID="sort-uniq"
ATOMO_TITULO="sort y uniq"
ATOMO_ACTO="II"
ATOMO_COMANDOS="sort uniq cut head tail"
ATOMO_TIEMPO_BASE=480

_VEND=(ana luis sofia marcos julieta)
_PROD=(teclado monitor mouse parlante webcam auricular)

plan() {
    # ventas: cantidades por vendedor distintas entre sí (sin empates)
    local -a cuantas=(7 5 4 2 1) vend=("${_VEND[@]}")
    barajar vend
    local -a filas=() i j
    MONTOS=()
    local m=0
    for i in "${!vend[@]}"; do
        for (( j = 0; j < cuantas[i]; j++ )); do
            elegir "${_PROD[@]}"; local p=$E
            rnd_entre 1 9; local c=$R
            # montos únicos y con distinta cantidad de dígitos (trampa del orden de texto)
            rnd_entre 1 9; m=$(( m + R )); local monto
            case $(( (i + j) % 3 )) in 0) monto=$(( m * 7 )) ;; 1) monto=$(( m * 113 )) ;; 2) monto=$(( m * 1031 )) ;; esac
            filas+=("2026-11-$(printf %02d $(( (i * 3 + j) % 28 + 1 ))),${vend[i]},$p,$c,$monto")
        done
    done
    barajar filas
    CAB="fecha,vendedor,producto,cantidad,monto"
    VENTAS="$CAB"$'\n'"$(printf '%s\n' "${filas[@]}")"$'\n'
    TOP="$(printf '%s %s\n' 7 "${vend[0]}" 5 "${vend[1]}" 4 "${vend[2]}")"$'\n'
    POR_MONTO=$(printf '%s\n' "${filas[@]}" | sort -t, -k5,5n)$'\n'
    PRODUCTOS=$(printf '%s\n' "${filas[@]}" | cut -d, -f3 | LC_ALL=C sort -u)

    # números de distinta cantidad de dígitos
    local -a nums=()
    for (( i = 0; i < 10; i++ )); do
        case $(( i % 4 )) in 0) rnd_entre 1 9 ;; 1) rnd_entre 10 99 ;; 2) rnd_entre 100 999 ;; 3) rnd_entre 1000 9999 ;; esac
        nums+=("$R")
    done
    barajar nums
    NUMS=$(printf '%s\n' "${nums[@]}")$'\n'
    ORDEN_NUM=$(printf '%s\n' "${nums[@]}" | sort -rn)$'\n'

    # emails con repetidos (separados, para que un uniq sin sort no alcance)
    local -a us=(carla diego elena fabio gina hugo ines juan) rep
    tomar us 3 rep
    local -a lista=("${us[@]}" "${rep[@]}" "${rep[0]}")
    barajar lista
    local x; for x in "${rep[@]}"; do :; done
    # asegurar que ningún repetido quede pegado a su copia
    for (( i = 1; i < ${#lista[@]}; i++ )); do
        if [ "${lista[i]}" = "${lista[i-1]}" ]; then x=${lista[i]}; lista[i]=${lista[0]}; lista[0]=$x; fi
    done
    MAILS=$(printf '%s@empresa.com\n' "${lista[@]}")$'\n'
    REPETIDOS=$(printf '%s@empresa.com\n' "${rep[@]}")

    local -a pool=()
    case $NIVEL in
        0) TAREAS=(numerico unicos) ;;
        1) TAREAS=(top numerico) ;;
        2) pool=(top numerico columna unicos repetidos); tomar pool 3 TAREAS ;;
        *) TAREAS=(top columna repetidos) ;;
    esac
    ordenar_tareas top numerico columna unicos repetidos
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · ${#filas[@]} ventas"
}

generar() {
    printf '%s' "$VENTAS" > ventas.csv
    printf '%s' "$NUMS" > numeros.txt
    printf '%s' "$MAILS" > suscriptos.txt
}

consigna() {
    echo "Datos: ventas.csv (con cabecera: $CAB), numeros.txt y suscriptos.txt. No los modifiques."
    echo
    local t k=1
    for t in "${TAREAS[@]}"; do
        case $t in
            top) echo "$k. Guardá en top.txt los 3 vendedores con MÁS ventas (cantidad de líneas en ventas.csv),"
                 echo "   de mayor a menor, cada línea con la cantidad y el nombre (por ejemplo: '7 ana')." ;;
            numerico) echo "$k. Guardá en ordenados.txt los números de numeros.txt de MAYOR a MENOR." ;;
            columna) echo "$k. Guardá en por-monto.csv las ventas SIN la cabecera, ordenadas por monto (columna 5)"
                     echo "   de menor a mayor." ;;
            unicos) echo "$k. Guardá en productos.txt los productos distintos que aparecen en ventas.csv,"
                    echo "   uno por línea, sin repetir." ;;
            repetidos) echo "$k. Guardá en repetidos.txt las direcciones de suscriptos.txt que aparecen MÁS DE UNA VEZ"
                       echo "   (cada una una sola vez)." ;;
        esac
        k=$(( k + 1 ))
    done
}

verificar() {
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            top) inciso "top.txt"
                 if [ ! -f top.txt ]; then fail "existe top.txt"; continue; fi
                 check_eq "top.txt tiene los 3 primeros con su cantidad, en orden" "$(printf '%s' "$TOP" | tr '\n' '|')" \
                     "$(sed -E 's/^[[:space:]]+//; s/[[:space:]]+/ /g; s/ $//' top.txt | grep -v '^$' | tr '\n' '|')" ;;
            numerico) inciso "ordenados.txt"; check_contenido "ordenados.txt va de mayor a menor (como números)" ordenados.txt "$ORDEN_NUM" ;;
            columna) inciso "por-monto.csv"; check_contenido "por-monto.csv: sin cabecera y por monto ascendente" por-monto.csv "$POR_MONTO" ;;
            unicos) inciso "productos.txt"; check_conjunto "productos.txt tiene cada producto una vez" productos.txt "$PRODUCTOS"
                    [ -f productos.txt ] && check_eq "productos.txt no repite" 0 "$(sort productos.txt | uniq -d | wc -l)" ;;
            repetidos) inciso "repetidos.txt"; check_conjunto "repetidos.txt tiene exactamente las direcciones repetidas" repetidos.txt "$REPETIDOS"
                       [ -f repetidos.txt ] && check_eq "repetidos.txt no repite" 0 "$(sort repetidos.txt | uniq -d | wc -l)" ;;
        esac
    done
}

_resolver_impl() {
    local roto=$1 t
    for t in "${TAREAS[@]}"; do
        case $t in
            top) if [ "$roto" = top ]; then tail -n +2 ventas.csv | cut -d, -f2 | uniq -c | sort -rn | head -3 > top.txt
                 else tail -n +2 ventas.csv | cut -d, -f2 | sort | uniq -c | sort -rn | head -3 > top.txt; fi ;;
            numerico) if [ "$roto" = numerico ]; then sort -r numeros.txt > ordenados.txt; else sort -rn numeros.txt > ordenados.txt; fi ;;
            columna) if [ "$roto" = columna ]; then tail -n +2 ventas.csv | sort -t, -k5 > por-monto.csv
                     else tail -n +2 ventas.csv | sort -t, -k5,5n > por-monto.csv; fi ;;
            unicos) tail -n +2 ventas.csv | cut -d, -f3 | sort -u > productos.txt ;;
            repetidos) if [ "$roto" = repetidos ]; then uniq -d suscriptos.txt > repetidos.txt; else sort suscriptos.txt | uniq -d > repetidos.txt; fi ;;
        esac
    done
}
resolver() { _resolver_impl ""; }
mutante() { local t; for t in top numerico columna repetidos; do tiene "$t" && { _resolver_impl "$t"; return; }; done; }

pista1() {
    cat <<EOF
sort ordena líneas COMO TEXTO, carácter por carácter, salvo que le digas otra cosa.
¿En qué orden quedan "9" y "100" si los comparás como texto? ¿Y como números?
uniq solo junta líneas iguales que están UNA AL LADO DE LA OTRA. ¿Qué hay que hacer antes?
EOF
    tiene columna && echo "Columna: sort puede ordenar por un campo si le decís cuál es el separador y qué campo usar."
    { tiene top || tiene columna || tiene unicos; } && echo "La cabecera también es una línea: ¿cómo la sacás antes de procesar?"
    return 0
}

pista2() {
    echo "Dónde leer:"
    echo "  man sort → /-n  /-r  /-u  /-t  /-k   (fijate la forma -k5,5)"
    echo "  man uniq → /-c  /-d   y el primer párrafo de DESCRIPTION (líneas ADYACENTES)"
    { tiene top || tiene unicos; } && echo "  man cut → /-d /-f   ·  man tail → /-n  (+N = desde la línea N)"
    return 0
}

pista3() {
    echo "Del manual:"
    echo
    echo "── man uniq (ojo: solo compara líneas ADYACENTES, una al lado de la otra)"
    man_opcion uniq -c; man_opcion uniq -d
    echo "── man sort"; man_opcion sort -n; man_opcion sort -r; man_opcion sort -t; man_opcion sort -k
    echo "  -k5,5 = la clave empieza Y termina en el campo 5; -k5 = desde el 5 hasta el final de la línea."
    return 0
}

solucion() {
    echo "Una solución (hay otras):"
    echo
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            top) echo "  tail -n +2 ventas.csv | cut -d, -f2 | sort | uniq -c | sort -rn | head -3 > top.txt" ;;
            numerico) echo "  sort -rn numeros.txt > ordenados.txt          # -n numérico, -r al revés" ;;
            columna) echo "  tail -n +2 ventas.csv | sort -t, -k5,5n > por-monto.csv   # -k5,5 = solo la columna 5" ;;
            unicos) echo "  tail -n +2 ventas.csv | cut -d, -f3 | sort -u > productos.txt" ;;
            repetidos) echo "  sort suscriptos.txt | uniq -d > repetidos.txt   # uniq necesita los iguales juntos" ;;
        esac
    done
}

despues() {
    cat <<EOF
- sort compara como TEXTO por defecto ("100" < "9"). -n numérico, -h tamaños (2K, 1G), -r invierte.
- -t, -k5,5n: separador coma, ordenar SOLO por la columna 5 como número. '-k5' sin ',5' toma desde la 5 hasta el final.
- uniq trabaja con líneas ADYACENTES: casi siempre va después de sort. -c cuenta, -d solo los repetidos, -u solo los únicos.
- El clásico "ranking": cut | sort | uniq -c | sort -rn | head.
- sort usa el idioma del sistema (locale) para ordenar texto; LC_ALL=C sort ordena por bytes (más predecible en scripts).
- tail -n +2 = desde la línea 2 (saltear la cabecera).
Para explorar: sort -h, -V (versiones), -s (estable), -o (salida al mismo archivo), uniq -i, -f, comm, shuf.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué sort sin -n pone 100 antes que 9?
¿Por qué 'uniq -c' sin un sort antes da conteos incorrectos?
¿Qué diferencia hay entre 'sort -t, -k5' y 'sort -t, -k5,5n'?
¿Por qué hay que sacar la cabecera antes de ordenar o contar?
EOF
}
