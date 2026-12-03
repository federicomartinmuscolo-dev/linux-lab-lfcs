# Átomo: scripts de bash I. Cada sala pide scripts con una especificación (argumentos, salida,
# código de salida), y el verificador los corre con casos de prueba. Spoiler: contiene la solución.

ATOMO_ID="scripts"
ATOMO_TITULO="Scripts I: argumentos, comillas, if y códigos de salida"
ATOMO_ACTO="II½"
ATOMO_COMANDOS="bash test echo exit"
ATOMO_TIEMPO_BASE=480

plan() {
    local -a pool=()
    case $NIVEL in
        0) elegir saludo par; TAREAS=("$E") ;;
        1) TAREAS=(contar mayor) ;;
        2) TAREAS=(clasificar extension calcular) ;;
        *) pool=(saludo par contar mayor clasificar extension calcular); tomar pool 3 TAREAS ;;
    esac
    ordenar_tareas saludo par contar mayor clasificar extension calcular
    elegir hola buenas "qué tal"; T_SALUDO=$E
    elegir + - x; T_OP=$E
    rnd_entre 2 9; T_N1=$R; rnd_entre 11 40; T_N2=$R
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · saludo '$T_SALUDO' · operación $T_OP"
}

generar() {
    printf 'una\ndos\ntres\ncuatro\n' > 'datos de prueba.txt'
    mkdir -p carpeta-vacia; : > sin-extension
    return 0
}

consigna() {
    local t k=1
    echo "Escribí cada script en la sala, con #!/bin/bash y permiso de ejecución. Se prueban con varios casos."
    for t in "${TAREAS[@]}"; do
        case $t in
            saludo)     echo "$k. saludo.sh NOMBRE → imprime: $T_SALUDO, NOMBRE   (el nombre puede tener espacios)." ;;
            par)        echo "$k. par.sh NÚMERO → imprime par o impar." ;;
            contar)     echo "$k. contar.sh ARCHIVO → imprime solo cuántas líneas tiene (el nombre puede tener espacios). Si no"
                        echo "   recibe exactamente un argumento: 'uso: contar.sh ARCHIVO' a stderr y código 2." ;;
            mayor)      echo "$k. mayor.sh A B → imprime el mayor de los dos números enteros (si son iguales, ese número)." ;;
            clasificar) echo "$k. clasificar.sh RUTA → imprime archivo, carpeta o nada, y termina con 0 si existe y con 1 si no." ;;
            extension)  echo "$k. extension.sh ARCHIVO → imprime la extensión (lo que va después del último punto, sin el punto),"
                        echo "   o 'sin extensión' si el nombre no tiene punto." ;;
            calcular)   echo "$k. calcular.sh A B → imprime A $T_OP B (números enteros)$( [ "$T_OP" = x ] && echo ': la x es multiplicar')." ;;
        esac
        k=$(( k + 1 ))
    done
}

_c() { local s=$1; shift; local o r; o=$(bash "$s" "$@" 2>/dev/null); r=$?; printf '%s|%s' "$o" "$r"; }
_trim() { tr -d ' '; }
_script_ok() {   # NOMBRE → existe, con shebang de bash y ejecutable
    local s=$1
    if [ ! -f "$s" ]; then fail "$s existe" "un script $s" "no existe"; return 1; fi
    if head -n1 "$s" | grep -qE '^#! ?(/usr)?/bin/(env +)?bash'; then pass "$s tiene el shebang de bash"; else fail "$s tiene el shebang de bash" "#!/bin/bash" "$(head -n1 "$s")"; fi
    if [ -x "$s" ]; then pass "$s es ejecutable"; else fail "$s es ejecutable" "permiso x" "sin x"; fi
    return 0
}
_casos() {   # DESCRIPCIÓN SCRIPT ESPERADO ARGS… (una línea por caso en la variable CASOS)
    local desc=$1 s=$2 bien=0 tot=0 esp linea; shift 2
    while IFS= read -r linea; do
        [ -z "$linea" ] && continue
        esp=${linea%%$'\t'*}; local -a a; IFS=$'\x1f' read -r -a a <<< "${linea#*$'\t'}"
        tot=$(( tot + 1 ))
        [ "$(_c "$s" "${a[@]}")" = "$esp" ] && bien=$(( bien + 1 ))
    done <<< "$CASOS"
    check_eq "$desc" "$tot de $tot casos bien" "$bien de $tot casos bien"
}
# caso ESPERADO ARG… → una línea para CASOS (los argumentos separados por \x1f)
caso() { local e=$1; shift; local IFS=$'\x1f'; printf '%s\t%s\n' "$e" "$*"; }

verificar() {
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            saludo)     inciso "saludo.sh"; _script_ok saludo.sh || continue
                        CASOS=$(caso "$T_SALUDO, Ana|0" Ana; caso "$T_SALUDO, Ana María|0" "Ana María"; caso "$T_SALUDO, x|0" x)
                        _casos "saluda bien (también con espacios)" saludo.sh ;;
            par)        inciso "par.sh"; _script_ok par.sh || continue
                        CASOS=$(caso "par|0" 4; caso "impar|0" 7; caso "par|0" 0; caso "$( (( T_N2 % 2 )) && echo impar || echo par)|0" "$T_N2")
                        _casos "dice par o impar" par.sh ;;
            contar)     inciso "contar.sh"; _script_ok contar.sh || continue
                        local o; o=$(bash contar.sh 'datos de prueba.txt' 2>/dev/null | _trim)
                        check_eq "cuenta las líneas (con espacios en el nombre)" 4 "$o"
                        check_eq "sin argumentos termina con 2" 2 "$(_c contar.sh | cut -d'|' -f2)"
                        local e; e=$(bash contar.sh 2>&1 >/dev/null)
                        if [[ $e == *'uso: contar.sh'* ]]; then pass "avisa el uso en stderr"; else fail "avisa el uso en stderr" "uso: contar.sh ARCHIVO" "${e:-nada}"; fi ;;
            mayor)      inciso "mayor.sh"; _script_ok mayor.sh || continue
                        CASOS=$(caso "$T_N2|0" "$T_N1" "$T_N2"; caso "$T_N2|0" "$T_N2" "$T_N1"; caso "5|0" 5 5; caso "-1|0" -1 -8; caso "10|0" 10 9)
                        _casos "elige el mayor (también con negativos y con 10 contra 9)" mayor.sh ;;
            clasificar) inciso "clasificar.sh"; _script_ok clasificar.sh || continue
                        CASOS=$(caso "archivo|0" 'datos de prueba.txt'; caso "carpeta|0" carpeta-vacia; caso "nada|1" no-existe-esto)
                        _casos "clasifica y sale con el código pedido" clasificar.sh ;;
            extension)  inciso "extension.sh"; _script_ok extension.sh || continue
                        CASOS=$(caso "txt|0" 'datos de prueba.txt'; caso "gz|0" respaldo.tar.gz; caso "sin extensión|0" sin-extension; caso "sh|0" a.b.sh)
                        _casos "imprime la extensión" extension.sh ;;
            calcular)   inciso "calcular.sh"; _script_ok calcular.sh || continue
                        local r1 r2; case $T_OP in +) r1=$(( T_N1 + T_N2 )); r2=-3 ;; -) r1=$(( T_N1 - T_N2 )); r2=7 ;; x) r1=$(( T_N1 * T_N2 )); r2=-10 ;; esac
                        CASOS=$(caso "$r1|0" "$T_N1" "$T_N2"; caso "$r2|0" 2 -5)
                        _casos "hace la cuenta" calcular.sh ;;
        esac
    done
}

_escribir() { printf '#!/bin/bash\n%s\n' "$2" > "$1"; chmod +x "$1"; }
_resolver_impl() {
    local roto=$1 t
    for t in "${TAREAS[@]}"; do
        case $t in
            saludo)     if [ "$roto" = saludo ]; then _escribir saludo.sh "echo \"$T_SALUDO, \$1\" | cut -d' ' -f1-2"
                        else _escribir saludo.sh "echo \"$T_SALUDO, \$1\""; fi ;;
            par)        if [ "$roto" = par ]; then _escribir par.sh 'if [ $(( $1 % 2 )) -eq 0 ]; then echo impar; else echo par; fi'
                        else _escribir par.sh 'if [ $(( $1 % 2 )) -eq 0 ]; then echo par; else echo impar; fi'; fi ;;
            contar)     if [ "$roto" = contar ]; then _escribir contar.sh 'wc -l < $1'
                        else _escribir contar.sh $'if [ $# -ne 1 ]; then\n    echo "uso: contar.sh ARCHIVO" >&2\n    exit 2\nfi\nwc -l < "$1"'; fi ;;
            mayor)      if [ "$roto" = mayor ]; then _escribir mayor.sh 'if [[ $1 > $2 ]]; then echo "$1"; else echo "$2"; fi'
                        else _escribir mayor.sh 'if [ "$1" -ge "$2" ]; then echo "$1"; else echo "$2"; fi'; fi ;;
            clasificar) if [ "$roto" = clasificar ]; then _escribir clasificar.sh 'if [ -f "$1" ]; then echo archivo; elif [ -d "$1" ]; then echo carpeta; else echo nada; fi'
                        else _escribir clasificar.sh $'if [ -f "$1" ]; then echo archivo\nelif [ -d "$1" ]; then echo carpeta\nelse echo nada; exit 1\nfi'; fi ;;
            extension)  if [ "$roto" = extension ]; then _escribir extension.sh 'echo "${1#*.}"'
                        else _escribir extension.sh $'n=$(basename "$1")\nif [[ $n == *.* ]]; then echo "${n##*.}"; else echo "sin extensión"; fi'; fi ;;
            calcular)   local op=$T_OP; [ "$op" = x ] && op='*'
                        if [ "$roto" = calcular ]; then _escribir calcular.sh "echo \$1 $T_OP \$2"
                        else _escribir calcular.sh "echo \$(( \$1 $op \$2 ))"; fi ;;
        esac
    done
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

pista1() {
    echo "Un script recibe sus argumentos en \$1, \$2…, y avisa cómo le fue con su código de salida."
    tiene saludo && echo "¿Qué pasa con un nombre con espacios si no lo ponés entre comillas?"
    tiene par && echo "¿Qué operación te da el resto de una división? ¿Dónde se hacen las cuentas en bash?"
    tiene contar && echo "¿Cómo hacés que wc no imprima el nombre del archivo? ¿Y qué hace el script si no le pasan nada?"
    tiene mayor && echo "¿Comparar como texto y como número da lo mismo? Probá 10 contra 9."
    tiene clasificar && echo "¿Qué pruebas de [ ] distinguen archivo de carpeta? ¿Y cómo elegís el código con que termina?"
    tiene extension && echo "¿Cómo te quedás con lo que hay después del ÚLTIMO punto (no del primero)?"
    tiene calcular && echo "¿Dónde se hacen las cuentas en bash, y qué símbolo es multiplicar?"
    return 0
}

pista2() {
    echo "Dónde leer:"
    echo '  man bash → /^ +Special Parameters   ($#, $@, $?)   ·   help test   ·   help exit'
    { tiene par || tiene calcular; } && echo "  man bash → /^ARITHMETIC EVALUATION"
    tiene mayor && echo "  help test → /-ge   (números) y /STRING1 < STRING2   (texto)"
    tiene extension && echo "  man bash → /^ +Parameter Expansion   (y busco: ##)"
    return 0
}

pista3() {
    echo "De la ayuda de bash:"
    echo
    help test 2>/dev/null | sed -n '/File operators/,/-x FILE/p' | head -12
    { tiene mayor || tiene par; } && help test 2>/dev/null | grep -E 'arg1 OP arg2|-eq|-ge' | head -4
    { tiene par || tiene calcular; } && man_extracto bash '^ARITHMETIC EVALUATION' '^CONDITIONAL EXPRESSIONS' 14
    tiene extension && man_extracto bash '^ +[$][{]parameter##word[}]' '^ +[$][{]parameter%word[}]' 8
    return 0
}

solucion() {
    echo "Una solución (hay otras):"
    echo
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            saludo)     echo "  saludo.sh:     echo \"$T_SALUDO, \$1\"" ;;
            par)        echo '  par.sh:        if [ $(( $1 % 2 )) -eq 0 ]; then echo par; else echo impar; fi' ;;
            contar)     echo '  contar.sh:     if [ $# -ne 1 ]; then echo "uso: contar.sh ARCHIVO" >&2; exit 2; fi'
                        echo '                 wc -l < "$1"' ;;
            mayor)      echo '  mayor.sh:      if [ "$1" -ge "$2" ]; then echo "$1"; else echo "$2"; fi      # [[ $1 > $2 ]] compara TEXTO' ;;
            clasificar) echo '  clasificar.sh: if [ -f "$1" ]; then echo archivo; elif [ -d "$1" ]; then echo carpeta; else echo nada; exit 1; fi' ;;
            extension)  echo '  extension.sh:  n=$(basename "$1"); [[ $n == *.* ]] && echo "${n##*.}" || echo "sin extensión"' ;;
            calcular)   echo "  calcular.sh:   echo \$(( \$1 $( [ "$T_OP" = x ] && echo '*' || echo "$T_OP") \$2 ))" ;;
        esac
    done
    echo "  (y en todos: #!/bin/bash en la primera línea, y chmod +x)"
    echo
    echo "La trampa: sin comillas se parten los espacios; > en [ ] compara texto (o redirige); \${n#*.} corta en el PRIMER punto."
}

despues() {
    cat <<EOF
- #!/bin/bash + chmod +x + ./script. \$1… \$# "\$@" \$0 · \$? · exit N · echo "…" >&2.
- Siempre "\$var" con comillas. \$(cmd) · \$(( a + b )) (enteros: * multiplica, % es el resto).
- if CMD; then …; elif …; else …; fi · [ -f -d -e -z -n ] · = != (texto) · -eq -lt -ge (números).
- \${var##*.} (después del último punto) · \${var%.*} (antes) · \${var:-defecto}.
Para explorar: bash -x script.sh, shellcheck (si lo instalás), [[ =~ ]], case.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué "$1" con comillas y no $1 solo?
¿Por qué [ 10 > 9 ] no compara números?
¿Para qué sirve el código de salida de un script, y quién lo lee?
¿Qué diferencia hay entre ${n#*.} y ${n##*.}?
EOF
}
