# Átomo: find por tipo y tamaño (+ mover lo encontrado)
# Spoiler: este archivo contiene la solución.

ATOMO_ID="find-tamano"
ATOMO_TITULO="find por tipo y tamaño"
ATOMO_ACTO="I"
ATOMO_COMANDOS="find mv xargs mkdir"
ATOMO_TIEMPO_BASE=480

_NOMBRES=(factura informe backup nomina cliente ventas acceso auditoria registro inventario
          contrato presupuesto legajo reporte balance pedido stock remito minuta acta planilla
          recibo licencia poliza)
_EXTS=(dat log csv bin txt img)
_CARPETAS=(2024 2025 2026 archivo viejo tmp sucursal-norte sucursal-sur rrhh compras)
_SUBCARPETAS=(q1 q2 q3 q4 enero marzo junio)

# Variables que deja plan():
#   COMP (mas|menos)  UNIDAD (c|k)  T (umbral en bytes)  K (umbral en KiB si UNIDAD=k)
#   FILTRO_EXT ("" o extensión)  PRECREAR (1 si cuarentena/ ya existe)
#   F_DIR[i] F_NOM[i] F_TAM[i] F_EXP[i]  (archivos regulares)
#   TRAMPA_DIR  ENLACE ENLACE_DEST  VARIANTE
plan() {
    elegir mas menos; COMP=$E
    (( NIVEL == 0 )) && COMP=mas
    if (( NIVEL >= 2 )); then elegir c k; UNIDAD=$E; else UNIDAD=c; fi
    if [ "$UNIDAD" = k ]; then rnd_entre 8 40; K=$R; T=$(( K * 1024 )); else rnd_entre 3000 60000; T=$R; K=""; fi
    FILTRO_EXT=""
    if (( NIVEL >= 3 )); then elegir "${_EXTS[@]}"; FILTRO_EXT=$E; fi
    PRECREAR=$(( NIVEL == 0 ? 1 : 0 ))

    # carpetas
    local -a dirs=() base=()
    tomar _CARPETAS $(( NIVEL >= 2 ? 5 : 3 )) base
    dirs=("almacen")
    local d
    for d in "${base[@]}"; do dirs+=("almacen/$d"); done
    if (( NIVEL >= 3 )); then
        elegir "${base[@]}"; local padre=$E
        elegir "${_SUBCARPETAS[@]}"; dirs+=("almacen/$padre/$E")
    fi
    DIRS=("${dirs[@]}")

    # archivos: 3 que cumplen, 3 que no, trampas de borde, y el resto al azar
    local -a noms=()
    tomar _NOMBRES 23 noms
    local n tope=$(( 16 + 2 * NIVEL ))
    (( tope > 22 )) && tope=22          # hay 23 nombres distintos
    rnd_entre $(( 12 + NIVEL )) "$tope"; n=$R
    local -a bordes=()
    if (( NIVEL >= 2 )); then
        bordes=($(( T - 1 )) "$T" $(( T + 1 )))
        [ "$UNIDAD" = k ] && bordes+=($(( T - 500 )) $(( T - 300 )))
    fi
    F_DIR=(); F_NOM=(); F_TAM=(); F_EXP=()
    local i cat tam ext nom
    for (( i = 0; i < n; i++ )); do
        if (( i < 3 )); then cat=si
        elif (( i < 6 )); then cat=no
        elif (( i - 6 < ${#bordes[@]} )); then cat=borde
        else elegir si no; cat=$E
        fi
        case $cat in
            borde) tam=${bordes[i - 6]} ;;
            si|no)
                if [[ ( $cat == si && $COMP == mas ) || ( $cat == no && $COMP == menos ) ]]; then
                    rnd_entre $(( T * 13 / 10 )) $(( T * 3 )); tam=$R
                else
                    rnd_entre $(( T / 5 )) $(( T * 7 / 10 )); tam=$R
                fi ;;
        esac
        if [ -n "$FILTRO_EXT" ] && (( i < 2 )); then ext=$FILTRO_EXT
        else elegir "${_EXTS[@]}"; ext=$E
        fi
        rnd_entre 10 99
        nom="${noms[i]}-$R.$ext"
        (( NIVEL >= 2 && i % 4 == 1 )) && nom="${noms[i]} $R.$ext"     # nombres con espacios
        (( NIVEL >= 1 && i == 0 )) && nom=".$nom"                       # un oculto que sí cumple
        elegir "${DIRS[@]}"
        F_DIR[i]=$E; F_NOM[i]=$nom; F_TAM[i]=$tam
    done

    # cuál debería terminar en cuarentena
    for (( i = 0; i < n; i++ )); do
        local ok=0
        if [ "$COMP" = mas ]; then (( F_TAM[i] > T )) && ok=1; else (( F_TAM[i] < T )) && ok=1; fi
        if [ -n "$FILTRO_EXT" ] && [[ "${F_NOM[i]}" != *".$FILTRO_EXT" ]]; then ok=0; fi
        F_EXP[i]=$ok
    done

    # trampas que no son archivos regulares
    elegir "${DIRS[@]:1}"; rnd_entre 10 99
    TRAMPA_DIR="$E/respaldo-$R.${FILTRO_EXT:-dat}"                      # un directorio con cara de archivo
    ENLACE=""; ENLACE_DEST=""
    if (( NIVEL >= 3 )); then
        local j; for (( j = 0; j < n; j++ )); do (( F_EXP[j] )) && break; done
        rnd_entre 10 99
        ENLACE="almacen/atajo-$R.${FILTRO_EXT:-dat}"
        ENLACE_DEST="${F_DIR[j]}/${F_NOM[j]}"
    fi

    MUTANTE_APLICA=$(( NIVEL >= 1 ? 1 : 0 ))   # desde nivel 1 hay un oculto que sí cumple

    local txt_comp; [ "$COMP" = mas ] && txt_comp="más de" || txt_comp="menos de"
    if [ "$UNIDAD" = k ]; then UMBRAL_TXT="$txt_comp $K KiB"; else UMBRAL_TXT="$txt_comp $T bytes"; fi
    VARIANTE="$COMP $([ "$UNIDAD" = k ] && echo "$K KiB" || echo "$T bytes")${FILTRO_EXT:+ · solo .$FILTRO_EXT} · $n archivos$( (( NIVEL >= 2 )) && echo " · bordes")$( [ -n "$ENLACE" ] && echo " · enlace")"
}

generar() {
    local d i
    for d in "${DIRS[@]}"; do mkdir -p "$d"; done
    (( PRECREAR )) && mkdir -p cuarentena
    for i in "${!F_NOM[@]}"; do rellenar "${F_DIR[i]}/${F_NOM[i]}" "${F_TAM[i]}" "${F_NOM[i]}"; done
    mkdir -p "$TRAMPA_DIR"
    if [ -n "$ENLACE" ]; then
        ln -s "$(realpath --relative-to="$(dirname "$ENLACE")" "$ENLACE_DEST")" "$ENLACE"
    fi
}

consigna() {
    cat <<EOF
En almacen/ se mezclaron archivos de varias sucursales y hay que aislar algunos.

Mové a cuarentena/ todos los archivos regulares de almacen/ (y de todas sus subcarpetas)
que pesen ${UMBRAL_TXT}${FILTRO_EXT:+ y cuyo nombre termine en .$FILTRO_EXT}.

  - Solo archivos regulares: directorios y enlaces simbólicos se quedan donde están.
  - cuarentena/ queda plana: los archivos van directo ahí, sin subcarpetas.
  - No borres, copies ni modifiques nada más.
EOF
    (( PRECREAR )) || echo "  - cuarentena/ todavía no existe."
    [ "$UNIDAD" = k ] && echo "  - 1 KiB = 1024 bytes. \"Menos de\" y \"más de\" son estrictos."
    [ "$UNIDAD" = c ] && (( NIVEL >= 2 )) && echo "  - \"Menos de\" y \"más de\" son estrictos."
    return 0
}

verificar() {
    local i esp=0 ok=0 tam
    inciso "cuarentena/"
    if [ ! -d cuarentena ]; then fail "existe el directorio cuarentena/"; return; fi
    local -A esperados=()
    local -a faltan=()
    for i in "${!F_NOM[@]}"; do
        (( F_EXP[i] )) || continue
        esp=$(( esp + 1 )); esperados["${F_NOM[i]}"]=1
        if [ -f "cuarentena/${F_NOM[i]}" ] && [ ! -L "cuarentena/${F_NOM[i]}" ]; then
            tam=$(stat -c %s "cuarentena/${F_NOM[i]}")
            if [ "$tam" = "${F_TAM[i]}" ]; then ok=$(( ok + 1 )); continue; fi
        fi
        faltan+=("${F_NOM[i]}")
    done
    check_eq "están todos los archivos que cumplen la condición" "$esp archivos" "$ok archivos"
    detalle "faltan: $(lista_corta "${faltan[@]}")"
    local -a extras=()
    local f
    while IFS= read -r -d '' f; do
        [ -n "${esperados[$f]-}" ] && [ ! -d "cuarentena/$f" ] && [ ! -L "cuarentena/$f" ] && continue
        extras+=("$f")
    done < <(find cuarentena -mindepth 1 -maxdepth 1 -printf '%P\0')
    check_eq "no hay nada de más en cuarentena/" "0 elementos de más" "${#extras[@]} elementos de más"
    detalle "de más: $(lista_corta "${extras[@]}")"
    local sub; sub=$(find cuarentena -mindepth 1 -type d | wc -l)
    check_eq "cuarentena/ no tiene subcarpetas" 0 "$sub"

    inciso "almacen/"
    local quedan=0 perdidos=0
    local -a q=() p=()
    for i in "${!F_NOM[@]}"; do
        if (( F_EXP[i] )); then
            [ -e "${F_DIR[i]}/${F_NOM[i]}" ] && { quedan=$(( quedan + 1 )); q+=("${F_NOM[i]}"); }
        else
            if [ ! -f "${F_DIR[i]}/${F_NOM[i]}" ] || [ "$(stat -c %s "${F_DIR[i]}/${F_NOM[i]}")" != "${F_TAM[i]}" ]; then
                perdidos=$(( perdidos + 1 )); p+=("${F_NOM[i]}")
            fi
        fi
    done
    check_eq "los archivos aislados ya no están en almacen/ (se movieron, no se copiaron)" 0 "$quedan"
    detalle "siguen en almacen/: $(lista_corta "${q[@]}")"
    check_eq "los archivos que no cumplen siguen en su lugar, intactos" 0 "$perdidos"
    detalle "movidos o tocados por error: $(lista_corta "${p[@]}")"
    if [ -d "$TRAMPA_DIR" ]; then pass "los directorios siguen en su lugar"
    else fail "los directorios siguen en su lugar" "existe un directorio que se movió o se borró" ""; fi
    if [ -n "$ENLACE" ]; then
        if [ -L "$ENLACE" ]; then pass "el enlace simbólico sigue en su lugar"
        else fail "el enlace simbólico sigue en su lugar"; fi
    fi
}

_find_cmd() {
    local s; [ "$COMP" = mas ] && s="+" || s="-"
    printf 'find almacen -type f%s -size %s%sc' "${FILTRO_EXT:+ -name '*.$FILTRO_EXT'}" "$s" "$T"
}

pista1() {
    cat <<EOF
Antes de tipear, escribí la lista de condiciones que tiene que cumplir un archivo para ir
a cuarentena/. ¿Cuántas son? ¿Alguna excluye cosas que no son archivos?

Una sola herramienta puede recorrer todas las subcarpetas aplicando todas esas condiciones
a la vez, y también hacer algo con cada resultado. ¿Cuál? ¿Y te va a mostrar los ocultos?
EOF
}

pista2() {
    cat <<EOF
Abrí 'man find' y buscá (tecla /):
  /-type   qué letra significa "archivo regular"
  /-size   qué significan + y -, y las letras c y k (leé la parte de "rounding up")
EOF
    [ -n "$FILTRO_EXT" ] && echo "  /-name   cómo filtrar por patrón de nombre (¡con comillas!)"
    cat <<EOF
Para mover lo encontrado tenés dos caminos:
  en man find: /-exec   (fijate la diferencia entre terminar en \; y en +)
  o 'man xargs' (/-0) junto con /-print0 de find.  En 'man mv' mirá -t.
EOF
}

pista3() {
    echo "Del manual (man find):"
    echo
    echo "       -type c"
    echo "              File is of type c:   […]"
    man_extracto find '^ {7}-type c' '^ {7}-[a-z]' | grep -E '^ {14}[dfl] '
    echo
    man_extracto find '^ {7}-size n' '^ {7}-[a-z]'
    man_extracto find '^ {7}-exec command [{][}] [+]' '^ {7}-[a-z]'
}

solucion() {
    local f; f=$(_find_cmd)
    cat <<EOF
Una solución (hay otras):

  mkdir -p cuarentena
  $f -exec mv -t cuarentena/ {} +

Equivalente con xargs, seguro para nombres con espacios:

  $f -print0 | xargs -0 mv -t cuarentena/

Claves de esta variante:
  -type f      deja afuera directorios y enlaces simbólicos.
  -size $([ "$COMP" = mas ] && echo + || echo -)${T}c   en bytes exactos (c). El signo es estricto: un archivo de $T bytes no entra.
EOF
    if [ "$UNIDAD" = k ] && [ "$COMP" = menos ]; then
        echo "  ¡Trampa! -size -${K}k redondea hacia arriba a bloques de 1 KiB: un archivo de $(( T - 500 )) bytes"
        echo "  cuenta como $K bloques y NO es menor que $K. Por eso conviene usar -size -${T}c."
    fi
    return 0
}

resolver() {   # solución de referencia (la usa pruebas/autojuego.sh)
    local s; [ "$COMP" = mas ] && s="+" || s="-"
    mkdir -p cuarentena
    if [ -n "$FILTRO_EXT" ]; then
        find almacen -type f -name "*.$FILTRO_EXT" -size "$s${T}c" -exec mv -t cuarentena/ {} +
    else
        find almacen -type f -size "$s${T}c" -exec mv -t cuarentena/ {} +
    fi
}

# mutante: un error típico que el verificador TIENE que detectar (si MUTANTE_APLICA=1).
# Error simulado: la solución correcta pero sin los archivos ocultos (lo que pasa con comodines).
mutante() {
    local s; [ "$COMP" = mas ] && s="+" || s="-"
    local -a filtro=()
    [ -n "$FILTRO_EXT" ] && filtro=(-name "*.$FILTRO_EXT")
    mkdir -p cuarentena
    find almacen -type f ! -name '.*' "${filtro[@]}" -size "$s${T}c" -exec mv -t cuarentena/ {} +
}

despues() {
    cat <<EOF
- find recorre todo el árbol (incluye ocultos); un comodín como * no ve los ocultos ni entra en subcarpetas.
- -type f = archivo regular; -type d directorio; -type l enlace simbólico.
- -size: + es "más de", - es "menos de", sin signo es "exactamente". c = bytes, k = KiB, M = MiB.
  find redondea HACIA ARRIBA a la unidad: -size -1M solo encuentra archivos vacíos.
- -exec cmd {} \; ejecuta una vez por archivo; -exec cmd {} + junta muchos en una sola ejecución.
- mv -t DESTINO permite poner el destino primero (por eso funciona con {} + y con xargs).
- -print0 | xargs -0: nombres separados por el byte nulo, a prueba de espacios y saltos de línea.
Banderas para explorar después: -iname, -maxdepth, -mindepth, -mmin/-mtime, -user, -perm, -empty, -delete, -ok, -printf.
Trampas de esta variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué un comodín como almacen/* no alcanza para encontrar todos los archivos que había que mover?
¿Qué diferencia hay entre terminar -exec con \; y con +? ¿Cuál es más eficiente y por qué?
¿Por qué -size -20k puede dejar afuera un archivo de 20 000 bytes aunque pese menos de 20 KiB?
¿Qué pasaría si quitás -type f y en almacen/ hay un directorio que cumple el tamaño?
EOF
}
