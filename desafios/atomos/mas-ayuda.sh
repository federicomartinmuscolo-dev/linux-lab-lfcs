# Átomo: más allá de man (type, help, info, /usr/share/doc y dpkg). Spoiler: contiene la solución.
# La habilidad: saber QUÉ es algo para encontrar su ayuda, y usar los manuales largos.

ATOMO_ID="mas-ayuda"
ATOMO_TITULO="type, help, info y /usr/share/doc"
ATOMO_ACTO="0"
ATOMO_COMANDOS="type help info zgrep dpkg"
ATOMO_TIEMPO_BASE=420

# nombre|tipo para type -t
_TIPOS=(
    "cd|builtin" "read|builtin" "export|builtin" "pwd|builtin" "echo|builtin"
    "if|keyword" "while|keyword" "time|keyword" "case|keyword"
    "tar|file" "find|file" "sha256sum|file" "xargs|file"
)
# builtin|qué hace la opción|respuestas aceptadas
_BUILTINS=(
    "read|no muestra en pantalla lo que se tipea (para pedir una contraseña)|-s"
    "read|muestra un mensaje antes de esperar la respuesta|-p"
    "read|se rinde si no le responden en N segundos|-t"
    "read|lee solo N caracteres, sin esperar el Enter|-n"
    "echo|no agrega el salto de línea del final|-n"
    "echo|interpreta secuencias como \\\\n y \\\\t|-e"
    "type|muestra TODOS los lugares donde hay algo con ese nombre|-a"
    "type|responde con una sola palabra (builtin, file…)|-t"
    "cd|sigue la estructura física de carpetas, sin pasar por los enlaces simbólicos|-P"
    "kill|lista los nombres de las señales|-l"
    "umask|muestra la máscara en forma simbólica (u=rwx,…)|-S"
    "history|borra todo el historial|-c"
    "jobs|muestra también el número de proceso (PID) de cada trabajo|-l"
    "hash|olvida todas las rutas de programas que tenía recordadas|-r"
)
# comando|qué hace la opción (según el manual de GNU, en info coreutils)|respuestas aceptadas
_INFO=(
    "tac|pone el separador ANTES de cada registro, en vez de después|-b --before"
    "tac|usa otro separador en vez del salto de línea|-s --separator"
    "nl|empieza a numerar desde otro número|-v --starting-line-number"
    "nl|aumenta la numeración de a N, en vez de a 1|-i --line-increment"
    "seq|usa otro separador entre los números, en vez del salto de línea|-s --separator"
    "split|usa sufijos numéricos (00, 01…) en vez de letras|-d --numeric-suffixes"
    "shuf|muestra solo N líneas|-n --head-count"
    "fold|corta en los espacios, sin partir las palabras|-s --spaces"
    "fold|usa un ancho distinto de 80 columnas|-w --width"
    "wc|cuenta caracteres (no bytes)|-m --chars"
    "uniq|compara solo los primeros N caracteres de cada línea|-w --check-chars"
    "paste|une todas las líneas de cada archivo en una sola|-s --serial"
    "expand|pone las paradas de tabulación cada N columnas|-t --tabs"
)
# programa (el nombre del paquete lo calcula verificar con dpkg)
_PROGRAMAS=(tar find grep sed gzip xz file less man)
# paquete|palabra a contar en su NEWS.gz
_NEWS=("grep|regex" "grep|option" "findutils|bug" "findutils|option" "tar|option" "tar|bug")

_campo() { local IFS='|'; local -a p; read -r -a p <<< "$1"; printf '%s' "${p[$2]}"; }

plan() {
    local -a pool=()
    case $NIVEL in
        0) elegir tipo builtin; TAREAS=("$E") ;;
        1) TAREAS=(tipo builtin) ;;
        2) TAREAS=(builtin info paquete) ;;
        *) pool=(tipo builtin info paquete news); tomar pool 3 TAREAS ;;
    esac
    ordenar_tareas tipo builtin info paquete news
    rnd "${#_TIPOS[@]}";     T_TIPO=${_TIPOS[R]}
    rnd "${#_BUILTINS[@]}";  T_BI=${_BUILTINS[R]}
    rnd "${#_INFO[@]}";      T_INFO=${_INFO[R]}
    rnd "${#_PROGRAMAS[@]}"; T_PROG=${_PROGRAMAS[R]}
    rnd "${#_NEWS[@]}";      T_NEWS=${_NEWS[R]}
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]}$(tiene tipo && echo " · tipo: $(_campo "$T_TIPO" 0)")$(tiene builtin && echo " · builtin: $(_campo "$T_BI" 0) $(_campo "$T_BI" 2)")$(tiene info && echo " · info: $(_campo "$T_INFO" 0) $(_campo "$T_INFO" 2 | cut -d' ' -f1)")$(tiene paquete && echo " · paquete de: $T_PROG")$(tiene news && echo " · news: $(_campo "$T_NEWS" 0)/$(_campo "$T_NEWS" 1)")"
}

generar() {
    printf '%s\n' "Respuestas: un archivo por pregunta, con la respuesta sola (ver la consigna)." > LEEME.txt
}

consigna() {
    local t k=1
    echo "Sin internet: encontrá cada respuesta en la ayuda del sistema (no todo tiene página de man)."
    echo
    for t in "${TAREAS[@]}"; do
        case $t in
            tipo)    echo "$k. Para bash, ¿qué es $(_campo "$T_TIPO" 0)? Escribí en tipo.txt UNA de estas palabras:"
                     echo "   alias, keyword, function, builtin o file" ;;
            builtin) echo "$k. ¿Qué opción de $(_campo "$T_BI" 0) $(_campo "$T_BI" 1)?"
                     echo "   Escribila en opcion.txt (por ejemplo -x)" ;;
            info)    echo "$k. Según el manual de GNU coreutils, ¿qué opción de $(_campo "$T_INFO" 0) $(_campo "$T_INFO" 1)?"
                     echo "   Escribila en info.txt (la corta o la larga)" ;;
            paquete) echo "$k. ¿De qué PAQUETE viene el programa $T_PROG? Escribí el nombre del paquete en paquete.txt" ;;
            news)    echo "$k. Sin descomprimirlo: ¿cuántas líneas de /usr/share/doc/$(_campo "$T_NEWS" 0)/NEWS.gz mencionan la"
                     echo "   palabra $(_campo "$T_NEWS" 1), sin importar mayúsculas? Escribí el número en cuenta.txt" ;;
        esac
        k=$(( k + 1 ))
    done
}

_paquete_de() { local p; p=$(dpkg -S "$(readlink -f "$(command -v "$1")")" 2>/dev/null | head -n 1); printf '%s' "${p%%:*}"; }
_cuenta_news() { zgrep -c -i -- "$(_campo "$T_NEWS" 1)" "/usr/share/doc/$(_campo "$T_NEWS" 0)/NEWS.gz" 2>/dev/null; }

_chequear_opcion() {   # DESC ARCHIVO ENTRADA
    local arch=$2 r ok=0 a
    [ -f "$arch" ] || { fail "$1" "existe $arch" "no existe"; return; }
    r=$(tr -d ' \t\r\n' < "$arch")
    for a in $(_campo "$3" 2); do
        [ "$r" = "$a" ] && ok=1
        [[ $a == --* && $r == "$a="* ]] && ok=1
    done
    if [ "$ok" = 1 ]; then pass "$1"
    elif [ -z "$r" ]; then fail "$1" "una opción" "el archivo está vacío"
    else fail "$1" "la opción que hace eso" "otra cosa"; detalle "escribiste $r"; fi
}

verificar() {
    local t r
    for t in "${TAREAS[@]}"; do
        case $t in
            tipo)    inciso "tipo.txt"
                     if [ ! -f tipo.txt ]; then fail "tipo.txt dice qué es para bash" "existe tipo.txt" "no existe"
                     else
                         r=$(tr -d ' \t\r\n' < tipo.txt | tr '[:upper:]' '[:lower:]')
                         if [ "$r" = "$(_campo "$T_TIPO" 1)" ]; then pass "tipo.txt dice qué es para bash"
                         else fail "tipo.txt dice qué es para bash" "una de: alias, keyword, function, builtin, file (la correcta)" "${r:-vacío}"; fi
                     fi ;;
            builtin) inciso "opcion.txt"; _chequear_opcion "opcion.txt tiene la opción pedida" opcion.txt "$T_BI" ;;
            info)    inciso "info.txt"; _chequear_opcion "info.txt tiene la opción pedida" info.txt "$T_INFO" ;;
            paquete) inciso "paquete.txt"; check_numero "paquete.txt tiene el paquete de $T_PROG" paquete.txt "$(_paquete_de "$T_PROG")" ;;
            news)    inciso "cuenta.txt"; check_numero "cuenta.txt tiene la cantidad de líneas" cuenta.txt "$(_cuenta_news)" ;;
        esac
    done
}

_resolver_impl() {
    local roto=$1 t
    for t in "${TAREAS[@]}"; do
        case $t in
            tipo)    if [ "$roto" = tipo ]; then echo alias > tipo.txt; else _campo "$T_TIPO" 1 > tipo.txt; fi ;;
            builtin) if [ "$roto" = builtin ]; then echo -x > opcion.txt; else _campo "$T_BI" 2 > opcion.txt; fi ;;
            info)    if [ "$roto" = info ]; then echo -x > info.txt; else _campo "$T_INFO" 2 | cut -d' ' -f1 > info.txt; fi ;;
            paquete) if [ "$roto" = paquete ]; then echo "$T_PROG-x" > paquete.txt; else _paquete_de "$T_PROG" > paquete.txt; fi ;;
            news)    if [ "$roto" = news ]; then echo 999999 > cuenta.txt; else _cuenta_news > cuenta.txt; fi ;;
        esac
    done
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

pista1() {
    echo "No todo lo que tipeás es un programa con página de man."
    tiene tipo && echo "Hay un comando de bash que te dice qué es cada palabra (un builtin, una keyword, un archivo…). ¿Cuál?"
    tiene builtin && echo "$(_campo "$T_BI" 0) vive adentro de bash. Si no tiene página de man, ¿dónde está su ayuda?"
    tiene info && echo "El manual largo de GNU no es el de man: ¿qué otro lector de documentación hay, y cómo se llama el nodo de un comando?"
    tiene paquete && echo "Cada archivo del sistema lo instaló un paquete. ¿Qué herramienta lleva esa cuenta?"
    tiene news && echo "Un .gz está comprimido: ¿hay una versión de grep que lo lea sin descomprimirlo?"
    return 0
}

pista2() {
    echo "Dónde leer:"
    tiene tipo && echo "  help type → la opción que responde con UNA palabra"
    tiene builtin && echo "  help $(_campo "$T_BI" 0)   (y filtralo: help $(_campo "$T_BI" 0) | grep -i PALABRA; está en inglés)"
    tiene info && echo "  info coreutils '$(_campo "$T_INFO" 0) invocation'   (o con | grep -i PALABRA, en inglés)"
    tiene paquete && echo "  man dpkg → /-S   (la ruta del programa: command -v $T_PROG)"
    tiene news && echo "  man zgrep   (acepta las mismas opciones que grep: -c, -i)"
    return 0
}

pista3() {
    echo "De la documentación:"
    echo
    tiene tipo && help type 2>/dev/null | grep -A3 -- '^ *-t'
    tiene builtin && help "$(_campo "$T_BI" 0)" 2>/dev/null | grep -A2 -- "^ *$(_campo "$T_BI" 2)[[:space:]]"
    tiene info && info coreutils "$(_campo "$T_INFO" 0) invocation" 2>/dev/null | grep -A3 -- "‘$(_campo "$T_INFO" 2 | cut -d' ' -f2)"
    tiene paquete && man_opcion dpkg -S 6
    tiene news && man_extracto zgrep '^DESCRIPTION' '^OPTIONS|^ENVIRONMENT|^SEE' 8
    return 0
}

solucion() {
    echo "Una forma (hay otras):"
    echo
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            tipo)    echo "  type -t $(_campo "$T_TIPO" 0) > tipo.txt        # era: $(_campo "$T_TIPO" 1)" ;;
            builtin) echo "  help $(_campo "$T_BI" 0) | grep -i PALABRA     # era $(_campo "$T_BI" 2)"
                     echo "  echo $(_campo "$T_BI" 2) > opcion.txt" ;;
            info)    echo "  info coreutils '$(_campo "$T_INFO" 0) invocation' | grep -i -A2 PALABRA   # era $(_campo "$T_INFO" 2 | tr ' ' '/')"
                     echo "  echo $(_campo "$T_INFO" 2 | cut -d' ' -f1) > info.txt" ;;
            paquete) echo "  dpkg -S \"\$(readlink -f \"\$(command -v $T_PROG)\")\" | cut -d: -f1 > paquete.txt     # era $(_paquete_de "$T_PROG")" ;;
            news)    echo "  zgrep -c -i $(_campo "$T_NEWS" 1) /usr/share/doc/$(_campo "$T_NEWS" 0)/NEWS.gz > cuenta.txt" ;;
        esac
    done
    echo
    echo "La trampa: buscar con man algo que no es un programa (un builtin o una keyword), o creer que el"
    echo "paquete se llama igual que el comando."
}

despues() {
    cat <<EOF
- type dice qué es cada palabra para bash: alias, keyword, function, builtin o file. type -t responde con una
  palabra; type -a muestra todo lo que hay con ese nombre. which solo ve programas del PATH.
- Los builtins (cd, read, echo, export) viven adentro de bash: no tienen página de man propia. Su ayuda: help CMD,
  y en detalle en man bash → /^SHELL BUILTIN COMMANDS.
- info es el manual largo de GNU: info coreutils 'X invocation'. Teclas: n p u (siguiente, anterior, arriba),
  Enter, l (volver), s (buscar), q. Con | grep, se lee como texto.
- /usr/share/doc/PAQUETE: README, NEWS, examples/. zcat, zless y zgrep leen los .gz sin descomprimir.
- dpkg -S RUTA dice de qué paquete es un archivo (find → findutils); dpkg -L PAQUETE lista lo que instaló.
Para explorar: help -d, man -K, info info (el tutorial), dpkg -L, apt show PAQUETE.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué cd, read o export no pueden ser programas aparte? ¿Dónde está su ayuda?
¿Qué diferencia hay entre type y which? ¿Cuál usarías para saber si algo es un builtin?
¿Para qué sirve info si ya existe man? ¿Cómo te movés entre los nodos?
¿Por qué la documentación de find no está en /usr/share/doc/find? ¿Cómo lo averiguaste?
EOF
}
