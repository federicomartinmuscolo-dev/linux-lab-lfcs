# Átomo: el entorno de la shell (export, alias, PATH, funciones, type, variables para los hijos).
# Se trabaja en perfil.sh de la sala, que el verificador carga en una shell nueva.
# Spoiler: contiene la solución.

ATOMO_ID="entorno"
ATOMO_TITULO="El entorno: export, PATH, alias y funciones"
ATOMO_ACTO="II½"
ATOMO_COMANDOS="export alias type source"
ATOMO_TIEMPO_BASE=360

_VARS=("EDITOR|vim" "EDITOR|nano" "LANG|C" "PAGER|less" "VISUAL|vim" "BROWSER|lynx")
_ALIAS=("la|ls -la" "ll|ls -lh" "gs|git status" "..|cd .." "df|df -h" "rmi|rm -i" "ports|ss -tln")
_PALABRAS=("cd|builtin" "echo|builtin" "pwd|builtin" "export|builtin" "if|keyword" "for|keyword"
           "cat|file" "ls|file" "grep|file" "type|builtin" "while|keyword" "sort|file")
_FUNCS=("contar|imprima cuántas entradas (archivos o carpetas) tiene la carpeta que le pasás"
        "saludar|imprima: hola, NOMBRE  (con el nombre que le pasás)"
        "doble|imprima el doble del número que le pasás")
_COLORES=(rojo verde azul violeta)

_campo() { local IFS='|'; local -a p; read -r -a p <<< "$1"; printf '%s' "${p[$2]}"; }

plan() {
    local -a pool=()
    case $NIVEL in
        0) TAREAS=(exportar) ;;
        1) TAREAS=(alias path) ;;
        2) TAREAS=(funcion tipo hijo) ;;
        *) pool=(exportar alias path funcion tipo hijo); tomar pool 3 TAREAS ;;
    esac
    ordenar_tareas exportar alias path funcion tipo hijo
    elegir "${_VARS[@]}"; T_VAR=$E
    elegir "${_ALIAS[@]}"; T_ALIAS=$E
    elegir "${_PALABRAS[@]}"; T_PAL=$E
    elegir "${_FUNCS[@]}"; T_FUNC=$E
    elegir "${_COLORES[@]}"; T_COLOR=$E
    elegir herramientas utiles scripts; T_BIN=$E
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · $(_campo "$T_VAR" 0)=$(_campo "$T_VAR" 1) · alias $(_campo "$T_ALIAS" 0) · type $(_campo "$T_PAL" 0) · función $(_campo "$T_FUNC" 0) · COLOR=$T_COLOR · PATH $T_BIN"
}

generar() {
    printf '# perfil.sh: tu .bashrc de práctica\n' > perfil.sh
    mkdir -p "$T_BIN"; printf '#!/bin/sh\necho "herramienta de la mazmorra"\n' > "$T_BIN/mazmorra"; chmod +x "$T_BIN/mazmorra"
    printf '#!/bin/sh\necho "el color es: [$COLOR]"\n' > hijo.sh; chmod +x hijo.sh
    return 0
}

consigna() {
    local t k=1
    echo "Todo va en perfil.sh (tu .bashrc de práctica): se prueba cargándolo en una shell nueva."
    for t in "${TAREAS[@]}"; do
        case $t in
            exportar) echo "$k. Que $(_campo "$T_VAR" 0) valga $(_campo "$T_VAR" 1) para los programas que se lancen (no solo para la shell)." ;;
            alias)    echo "$k. Un alias $(_campo "$T_ALIAS" 0) que corra: $(_campo "$T_ALIAS" 1)" ;;
            path)     echo "$k. En $T_BIN/ hay un programa, mazmorra. Agregá esa carpeta (con su ruta completa) al principio del"
                      echo "   PATH, sin perder las carpetas que ya tiene." ;;
            funcion)  echo "$k. Una función $(_campo "$T_FUNC" 0) que $(_campo "$T_FUNC" 1)." ;;
            tipo)     echo "$k. ¿Qué tipo de comando es $(_campo "$T_PAL" 0), según bash (una palabra: alias, function, builtin,"
                      echo "   keyword o file)? Escribilo en tipo.txt." ;;
            hijo)     echo "$k. hijo.sh imprime la variable COLOR. Hacé que, con perfil.sh cargado, imprima [$T_COLOR]." ;;
        esac
        k=$(( k + 1 ))
    done
}

_con_perfil() { env -i HOME="$HOME" PATH=/usr/bin:/bin bash --norc --noprofile -c "source ./perfil.sh >/dev/null 2>&1; $1" 2>/dev/null; }
_leer() { [ -f "$1" ] && head -n1 "$1" | tr -d '\r' | sed 's/^[[:space:]]*//; s/[[:space:]]*$//'; }

verificar() {
    local t n v f d
    for t in "${TAREAS[@]}"; do
        case $t in
            exportar) inciso "$(_campo "$T_VAR" 0)"; n=$(_campo "$T_VAR" 0)
                      check_eq "un programa hijo ve $n=$(_campo "$T_VAR" 1)" "$(_campo "$T_VAR" 1)" "$(_con_perfil "bash -c 'echo \$$n'")" ;;
            alias)    inciso "alias $(_campo "$T_ALIAS" 0)"; n=$(_campo "$T_ALIAS" 0)
                      v=$(_con_perfil "alias -- '$n'" | sed "s/^alias $n=//; s/^'//; s/'\$//")
                      check_eq "el alias $n corre lo pedido" "$(_campo "$T_ALIAS" 1)" "$v" ;;
            path)     inciso "PATH"
                      check_eq "mazmorra se encuentra en $T_BIN" "$(pwd -P)/$T_BIN/mazmorra" "$(_con_perfil 'command -v mazmorra' | xargs -r readlink -f)"
                      check_eq "y está al principio del PATH" "$(pwd -P)/$T_BIN" "$(_con_perfil 'echo "${PATH%%:*}"' | xargs -r readlink -f)"
                      check_eq "ls sigue andando" /usr/bin/ls "$(_con_perfil 'command -v ls')" ;;
            funcion)  inciso "función $(_campo "$T_FUNC" 0)"; f=$(_campo "$T_FUNC" 0)
                      check_eq "$f es una función" function "$(_con_perfil "type -t $f")"
                      case $f in
                          contar)  d=$(mktemp -d); touch "$d/a" "$d/b" "$d/c"; mkdir "$d/sub"
                                   check_eq "contar cuenta las entradas" 4 "$(_con_perfil "contar '$d'" | tr -d ' ')"; rm -rf "$d" ;;
                          saludar) check_eq "saludar saluda" "hola, Ana" "$(_con_perfil 'saludar Ana')" ;;
                          doble)   check_eq "doble duplica" 42 "$(_con_perfil 'doble 21' | tr -d ' ')" ;;
                      esac ;;
            tipo)     inciso "tipo.txt"; check_eq "tipo.txt dice qué tipo de comando es" "$(_campo "$T_PAL" 1)" "$(_leer tipo.txt)" ;;
            hijo)     inciso "hijo.sh"; check_eq "hijo.sh imprime el color" "el color es: [$T_COLOR]" "$(_con_perfil './hijo.sh')" ;;
        esac
    done
}

_resolver_impl() {
    local roto=$1 t
    for t in "${TAREAS[@]}"; do
        case $t in
            exportar) if [ "$roto" = exportar ]; then echo "$(_campo "$T_VAR" 0)=$(_campo "$T_VAR" 1)" >> perfil.sh
                      else echo "export $(_campo "$T_VAR" 0)=$(_campo "$T_VAR" 1)" >> perfil.sh; fi ;;
            alias)    if [ "$roto" = alias ]; then echo "alias $(_campo "$T_ALIAS" 0)='ls'" >> perfil.sh
                      else echo "alias $(_campo "$T_ALIAS" 0)='$(_campo "$T_ALIAS" 1)'" >> perfil.sh; fi ;;
            path)     if [ "$roto" = path ]; then echo "export PATH=\"$PWD/$T_BIN\"" >> perfil.sh
                      else echo "export PATH=\"$PWD/$T_BIN:\$PATH\"" >> perfil.sh; fi ;;
            funcion)  case $(_campo "$T_FUNC" 0) in
                          contar)  echo 'contar() { ls -1A "$1" | wc -l; }' ;;
                          saludar) echo 'saludar() { echo "hola, $1"; }' ;;
                          doble)   echo 'doble() { echo $(( $1 * 2 )); }' ;;
                      esac >> perfil.sh
                      [ "$roto" = funcion ] && echo "unset -f $(_campo "$T_FUNC" 0)" >> perfil.sh ;;
            tipo)     if [ "$roto" = tipo ]; then echo file > tipo.txt; [ "$(_campo "$T_PAL" 1)" = file ] && echo builtin > tipo.txt
                      else bash -c "type -t $(_campo "$T_PAL" 0)" > tipo.txt; fi ;;
            hijo)     if [ "$roto" = hijo ]; then echo "COLOR=$T_COLOR" >> perfil.sh; else echo "export COLOR=$T_COLOR" >> perfil.sh; fi ;;
        esac
    done
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

pista1() {
    echo "perfil.sh se carga en una shell nueva: lo que quieras que exista ahí, tiene que estar escrito en el archivo."
    { tiene exportar || tiene hijo; } && echo "¿Los programas que lanzás ven todas tus variables, o solo algunas? ¿Qué las hace viajar?"
    tiene alias && echo "¿Cómo se define un alias, y por qué conviene comillas simples?"
    tiene path && echo "PATH es una lista con separador: ¿cómo agregás una carpeta sin borrar las demás?"
    tiene funcion && echo "¿Cómo recibe una función lo que le pasás? Es igual que en un script."
    tiene tipo && echo "¿Qué comando de bash te dice qué clase de cosa es un nombre?"
    return 0
}

pista2() {
    echo "Dónde leer:"
    { tiene exportar || tiene hijo; } && echo "  help export   ·   man bash → /^ENVIRONMENT"
    tiene alias && echo "  help alias   ·   man bash → /^ALIASES"
    tiene path && echo "  man bash → /PATH   (en Shell Variables)"
    tiene funcion && echo "  man bash → /^FUNCTIONS   (y /Positional Parameters)"
    tiene tipo && echo "  help type   (la opción -t)"
    return 0
}

pista3() {
    echo "De la ayuda de bash:"
    echo
    { tiene exportar || tiene hijo; } && help export 2>/dev/null | sed -n '1,8p'
    tiene alias && help alias 2>/dev/null | sed -n '1,10p'
    tiene tipo && help type 2>/dev/null | sed -n '1,16p'
    { tiene path || tiene funcion; } && man_extracto bash '^ +PATH +The search path' '^ +POSIXLY_CORRECT' 8
    tiene funcion && man_extracto bash '^FUNCTIONS' '^ARITHMETIC EVALUATION' 12
    return 0
}

solucion() {
    echo "Una solución (hay otras), agregando a perfil.sh:"
    echo
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            exportar) echo "  export $(_campo "$T_VAR" 0)=$(_campo "$T_VAR" 1)          # sin export, solo la ve la shell" ;;
            alias)    echo "  alias $(_campo "$T_ALIAS" 0)='$(_campo "$T_ALIAS" 1)'" ;;
            path)     echo "  export PATH=\"$PWD/$T_BIN:\$PATH\"          # sin :\$PATH, te quedás sin ls" ;;
            funcion)  case $(_campo "$T_FUNC" 0) in
                          contar)  echo '  contar() { ls -1A "$1" | wc -l; }' ;;
                          saludar) echo '  saludar() { echo "hola, $1"; }' ;;
                          doble)   echo '  doble() { echo $(( $1 * 2 )); }' ;;
                      esac ;;
            tipo)     echo "  type -t $(_campo "$T_PAL" 0) > tipo.txt      # → $(_campo "$T_PAL" 1)" ;;
            hijo)     echo "  export COLOR=$T_COLOR" ;;
        esac
    done
    echo
    echo "La trampa: sin export los hijos no la ven; PATH sin :\$PATH pisa todo; un archivo se CARGA con source."
}

despues() {
    cat <<EOF
- Variable de shell (VAR=x) contra de entorno (export VAR=x): solo las de entorno llegan a los hijos.
- El entorno va de padre a hijo, nunca al revés: por eso source (o .) y no ./archivo.
- export PATH="DIR:\$PATH" · type [-a|-t] · command -v · ./script (la carpeta actual no está en PATH).
- alias N='cmd' (reemplazo de texto) · N() { …; } (función, con \$1…; corre en tu shell).
- ~/.bashrc (interactiva) · ~/.profile (login) · source ~/.bashrc después de editarlo.
Para explorar: env -i, printenv, set -o, PS1, ~/.bash_aliases, /etc/profile.d.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué un programa no ve una variable que definiste sin export?
¿Por qué ./perfil.sh no cambia tu terminal y source perfil.sh sí?
¿Qué pasa si escribís PATH=$HOME/bin, sin :$PATH?
¿Por qué un cd adentro de un script no te mueve de carpeta?
EOF
}
