# Átomo: primeros pasos (moverse por el árbol con cd y ls, rutas absolutas y relativas,
# ocultos, nombres con espacios, y anotar con echo/pwd y >). Spoiler: contiene la solución.

ATOMO_ID="primeros-pasos"
ATOMO_TITULO="moverse por carpetas y anotar rutas"
ATOMO_ACTO="0"
ATOMO_COMANDOS="pwd cd ls echo"
ATOMO_TIEMPO_BASE=300

_ZONAS=(archivo deposito taller oficina galpon biblioteca)
_SUBS=(cajas estantes viejo nuevo 2025 2026 varios fondo)
_TESOROS=(mapa.txt llave.txt receta.txt plano.txt clave.txt nota.txt)
_ESPACIOS=("actas viejas" "Mis Documentos" "fotos de enero" "copias 2024" "para revisar")

plan() {
    local -a pool=()
    case $NIVEL in
        0) TAREAS=(ruta ocultos) ;;
        1) TAREAS=(ruta ocultos tamano) ;;
        2) TAREAS=(ruta espacios relativa) ;;
        *) pool=(ocultos tamano espacios relativa); tomar pool 2 TAREAS; TAREAS+=(ruta) ;;
    esac
    ordenar_tareas ruta ocultos tamano espacios relativa
    # el árbol: 3 zonas, cada una con 2 subcarpetas; el tesoro va en una de las 6, dos niveles abajo
    local -a z s
    z=("${_ZONAS[@]}"); barajar z; T_ZONAS=("${z[@]:0:3}")
    s=("${_SUBS[@]}"); barajar s; T_SUBS=("${s[@]:0:6}")
    rnd 3; T_ZT=$R; rnd 2; T_ST=$R; rnd 2; T_FONDO=$(( R + 1 ))
    elegir "${_TESOROS[@]}"; T_TESORO=$E
    T_RUTA_REL="${T_ZONAS[T_ZT]}/${T_SUBS[T_ZT * 2 + T_ST]}/fondo-$T_FONDO/$T_TESORO"
    # ocultos: 1 a 4 archivos que empiezan con punto en una zona (más uno visible de señuelo)
    rnd 3; T_ZO=$R; rnd_entre 1 4; T_NOCULTOS=$R
    # tamaño: un archivo con N líneas de texto fijo (N al azar)
    rnd 3; T_ZM=$R; rnd_entre 3 40; T_LINEAS=$R
    # una carpeta con espacios, con un solo archivo adentro
    elegir "${_ESPACIOS[@]}"; T_ESP=$E
    rnd 3; T_ZE=$R; elegir informe.txt resumen.txt lista.txt borrador.txt; T_ESP_ARCH=$E
    # relativa: desde la sub 0 de una zona hasta la sub 1 de otra
    rnd 3; T_ZA=$R; T_ZB=$(( (T_ZA + 1) % 3 ))
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · tesoro en $T_RUTA_REL · $T_NOCULTOS ocultos en ${T_ZONAS[T_ZO]} · ${T_LINEAS} líneas · '$T_ESP' en ${T_ZONAS[T_ZE]}"
}

generar() {
    local i j
    for i in 0 1 2; do
        for j in 0 1; do mkdir -p "${T_ZONAS[i]}/${T_SUBS[i * 2 + j]}/fondo-1" "${T_ZONAS[i]}/${T_SUBS[i * 2 + j]}/fondo-2"; done
        echo "nada importante" > "${T_ZONAS[i]}/leeme.txt"
    done
    echo "lo encontraste" > "$T_RUTA_REL"
    for (( i = 1; i <= T_NOCULTOS; i++ )); do echo "oculto $i" > "${T_ZONAS[T_ZO]}/.config-$i"; done
    echo "visible" > "${T_ZONAS[T_ZO]}/config-visible"
    for (( i = 1; i <= T_LINEAS; i++ )); do echo "renglón $i del inventario"; done > "${T_ZONAS[T_ZM]}/inventario.txt"
    mkdir -p "${T_ZONAS[T_ZE]}/$T_ESP"
    echo "adentro" > "${T_ZONAS[T_ZE]}/$T_ESP/$T_ESP_ARCH"
    return 0
}

_bytes() { wc -c < "${T_ZONAS[T_ZM]}/inventario.txt" | tr -d ' '; }

consigna() {
    local t k=1
    echo "Respondé cada punto en un archivo de esta carpeta, con la respuesta sola."
    echo
    for t in "${TAREAS[@]}"; do
        case $t in
            ruta)      echo "$k. En algún lugar adentro de estas carpetas hay un archivo llamado $T_TESORO."
                       echo "   Escribí en ruta.txt su ruta ABSOLUTA." ;;
            ocultos)   echo "$k. ¿Cuántos archivos ocultos hay en la carpeta ${T_ZONAS[T_ZO]}? Escribí el número en ocultos.txt" ;;
            tamano)    echo "$k. ¿Cuántos bytes pesa ${T_ZONAS[T_ZM]}/inventario.txt? Escribí el número en tamano.txt" ;;
            espacios)  echo "$k. En ${T_ZONAS[T_ZE]} hay una carpeta con espacios en el nombre, con un solo archivo adentro."
                       echo "   Escribí en dentro.txt el nombre de ese archivo." ;;
            relativa)  echo "$k. Escribí en relativa.txt una ruta RELATIVA que, parado en ${T_ZONAS[T_ZA]}/${T_SUBS[T_ZA * 2]},"
                       echo "   lleve a ${T_ZONAS[T_ZB]}/${T_SUBS[T_ZB * 2 + 1]} (sin / al principio)." ;;
        esac
        k=$(( k + 1 ))
    done
}

_leer() { [ -f "$1" ] && head -n1 "$1" | tr -d '\r' | sed 's/^[[:space:]]*//; s/[[:space:]]*$//'; }

verificar() {
    local t r dest
    for t in "${TAREAS[@]}"; do
        case $t in
            ruta)     inciso "ruta.txt"
                      r=$(_leer ruta.txt)
                      if [ ! -f ruta.txt ]; then fail "ruta.txt tiene la ruta absoluta del archivo" "existe ruta.txt" "no existe"
                      elif [[ $r != /* ]]; then fail "ruta.txt tiene la ruta absoluta del archivo" "una ruta que empiece con /" "una ruta relativa (o vacía)"
                      else check_eq "ruta.txt tiene la ruta absoluta del archivo" "$(readlink -f "$T_RUTA_REL")" "$(readlink -f "$r" 2>/dev/null)"; fi ;;
            ocultos)  inciso "ocultos.txt"; check_numero "ocultos.txt tiene la cantidad de ocultos" ocultos.txt "$T_NOCULTOS" ;;
            tamano)   inciso "tamano.txt"; check_numero "tamano.txt tiene el tamaño en bytes" tamano.txt "$(_bytes)" ;;
            espacios) inciso "dentro.txt"; check_eq "dentro.txt tiene el nombre del archivo" "$T_ESP_ARCH" "$(_leer dentro.txt)" ;;
            relativa) inciso "relativa.txt"
                      r=$(_leer relativa.txt)
                      dest=$(readlink -f "${T_ZONAS[T_ZB]}/${T_SUBS[T_ZB * 2 + 1]}")
                      if [ ! -f relativa.txt ]; then fail "relativa.txt lleva a la carpeta pedida" "existe relativa.txt" "no existe"
                      elif [ -z "$r" ] || [[ $r == /* ]] || [[ $r == ~* ]]; then fail "relativa.txt lleva a la carpeta pedida" "una ruta relativa (sin / ni ~ al principio)" "${r:-<vacía>}"
                      else check_eq "relativa.txt lleva a la carpeta pedida" "$dest" "$(cd "${T_ZONAS[T_ZA]}/${T_SUBS[T_ZA * 2]}" 2>/dev/null && cd "$r" 2>/dev/null && pwd -P)"; fi ;;
        esac
    done
}

_resolver_impl() {
    local roto=$1 t
    for t in "${TAREAS[@]}"; do
        case $t in
            ruta)     if [ "$roto" = ruta ]; then echo "$T_RUTA_REL" > ruta.txt; else echo "$PWD/$T_RUTA_REL" > ruta.txt; fi ;;
            ocultos)  if [ "$roto" = ocultos ]; then echo $(( T_NOCULTOS + 3 )) > ocultos.txt; else echo "$T_NOCULTOS" > ocultos.txt; fi ;;
            tamano)   if [ "$roto" = tamano ]; then echo "$T_LINEAS" > tamano.txt; else _bytes > tamano.txt; fi ;;
            espacios) if [ "$roto" = espacios ]; then echo "$T_ESP" > dentro.txt; else echo "$T_ESP_ARCH" > dentro.txt; fi ;;
            relativa) if [ "$roto" = relativa ]; then echo "../${T_SUBS[T_ZB * 2 + 1]}" > relativa.txt
                      else echo "../../${T_ZONAS[T_ZB]}/${T_SUBS[T_ZB * 2 + 1]}" > relativa.txt; fi ;;
        esac
    done
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

pista1() {
    echo "Antes de escribir nada: ¿dónde estás parado, y cómo mirás qué hay adentro de una carpeta sin entrar?"
    tiene ruta && echo "Una ruta absoluta, ¿con qué empieza? ¿Hay algún comando que te diga la ruta absoluta de donde estás?"
    tiene ocultos && echo "¿Qué tienen de distinto los nombres de los archivos ocultos? ¿ls los muestra siempre?"
    tiene tamano && echo "¿Qué formato de ls muestra el tamaño de cada archivo, y en qué unidad?"
    tiene espacios && echo "Para bash, ¿qué separa una palabra de otra? ¿Cómo le decís que un nombre con espacios es uno solo?"
    tiene relativa && echo "Desde la carpeta de partida, ¿cuántas veces tenés que subir para llegar a un lugar común con la de llegada?"
    return 0
}

pista2() {
    echo "Dónde leer:"
    echo "  man ls → /-a   /-l   ·   man pwd   ·   help cd"
    tiene relativa && echo "  .. es la carpeta de arriba: ../.. sube dos"
    return 0
}

pista3() {
    echo "Del manual (man ls):"
    echo
    man_opcion ls -a 4
    man_opcion ls -l 4
    { tiene ruta || tiene relativa; } && { echo; echo "man pwd:"; man_extracto pwd 'DESCRIPTION|Description' '^ *-L|^ *-P' 4; }
    return 0
}

solucion() {
    echo "Una solución (hay otras):"
    echo
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            ruta)     echo "  ls ${T_ZONAS[T_ZT]} ; ls ${T_ZONAS[T_ZT]}/${T_SUBS[T_ZT * 2 + T_ST]} …   # bajar mirando hasta encontrarlo"
                      echo "  echo \$PWD/$T_RUTA_REL > ruta.txt      # o: cd a su carpeta, pwd, y armarla" ;;
            ocultos)  echo "  ls -a ${T_ZONAS[T_ZO]}      # contar los que empiezan con punto (sin . ni ..)"
                      echo "  echo $T_NOCULTOS > ocultos.txt" ;;
            tamano)   echo "  ls -l ${T_ZONAS[T_ZM]}/inventario.txt      # el número antes de la fecha"
                      echo "  echo $(_bytes) > tamano.txt" ;;
            espacios) echo "  ls \"${T_ZONAS[T_ZE]}/$T_ESP\""
                      echo "  echo $T_ESP_ARCH > dentro.txt" ;;
            relativa) echo "  echo ../../${T_ZONAS[T_ZB]}/${T_SUBS[T_ZB * 2 + 1]} > relativa.txt   # sube a la raíz de la sala y baja" ;;
        esac
    done
    echo
    echo "La trampa: una ruta sin / al principio es relativa; los ocultos no se cuentan con ls solo; . y .. no son archivos."
}

despues() {
    cat <<EOF
- Ruta absoluta: empieza con / y vale desde cualquier lado. Relativa: desde la carpeta actual.
- . la actual · .. la de arriba · ~ tu carpeta personal · cd - la anterior · cd solo: a ~.
- ls -a muestra los ocultos (empiezan con punto) y además . y .., que no se cuentan.
- ls -l: el tamaño en bytes está antes de la fecha; -h lo escribe en K/M/G.
- Nombres con espacios: entre comillas, o con \\ antes del espacio (Tab lo hace solo).
Para explorar: man ls → /-R (recursivo), /-t (por fecha), /-S (por tamaño); help cd → -P.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué /home/alumno/notas y home/alumno/notas pueden ser dos archivos distintos?
¿Por qué ls -a muestra . y .., y por qué no hay que contarlos como ocultos?
¿Qué le pasa a cd con un nombre que tiene espacios, si no le ponés comillas?
¿Por qué ../.. funciona en cualquier carpeta sin saber cómo se llaman?
EOF
}
