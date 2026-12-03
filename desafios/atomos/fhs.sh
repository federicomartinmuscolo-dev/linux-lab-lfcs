# Átomo: la FHS de todos los días (dónde va cada cosa: configuración, logs, programas, temporales y
# carpetas personales; encontrar archivos reales de /etc y /var/log). Spoiler: contiene la solución.
# El resto del árbol (/proc, /dev, /boot, /var/lib, los montajes) está en el átomo fhs-sistema.

ATOMO_ID="fhs"
ATOMO_TITULO="La FHS de todos los días: dónde va cada cosa"
ATOMO_ACTO="0"
ATOMO_COMANDOS="man ls cat"
ATOMO_TIEMPO_BASE=300

# caso|carpetas aceptadas (la respuesta puede ser una de ellas o algo adentro)|error típico (para el mutante)
# los 5 primeros son los del nivel 0
_DONDE=("la configuración de un servicio nuevo|/etc|/usr/share"
        "los logs que escribe un servicio|/var/log|/etc"
        "un script tuyo para que lo usen todos los usuarios|/usr/local/bin|/usr/bin"
        "un temporal que puede desaparecer al reiniciar|/tmp|/var/tmp"
        "la carpeta personal de un usuario común, ana|/home/ana|/root"
        "un temporal que tiene que sobrevivir a un reinicio|/var/tmp|/tmp"
        "la carpeta personal del usuario root|/root|/"
        "los manuales (las páginas de man) de los paquetes|/usr/share/man|/etc"
        "la documentación que traen los paquetes (README, ejemplos)|/usr/share/doc|/usr/local"
        "un comando de administración que instaló un paquete, como useradd|/usr/sbin /sbin|/usr/local/bin"
        "un comando común que instaló un paquete, como grep|/usr/bin /bin|/usr/local/bin")
# pregunta|archivo esperado (se compara con readlink -f)
_ENCONTRAR=("el archivo de configuración del CLIENTE de ssh|/etc/ssh/ssh_config"
            "el archivo que dice el nombre de esta máquina|/etc/hostname"
            "el archivo con la lista de shells que se pueden usar para entrar|/etc/shells"
            "el archivo que traduce nombres a direcciones a mano, antes que el DNS|/etc/hosts"
            "el archivo que dice qué distribución y versión es esta|/etc/os-release"
            "el archivo con las cuentas de usuario|/etc/passwd"
            "el log de apt (qué se instaló con apt y cuándo)|/var/log/apt/history.log"
            "el programa ls|/usr/bin/ls")

_campo() { local IFS='|'; local -a p; read -r -a p <<< "$1"; printf '%s' "${p[$2]}"; }

plan() {
    local -a d e
    case $NIVEL in
        0) TAREAS=(donde); T_N=3 ;;
        1) TAREAS=(donde encontrar); T_N=4 ;;
        2) TAREAS=(donde encontrar); T_N=5 ;;
        *) TAREAS=(donde encontrar encontrar2); T_N=6 ;;
    esac
    # desde el nivel 1 entran los casos con trampa (/tmp contra /var/tmp, /root, sbin…)
    if (( NIVEL == 0 )); then d=("${_DONDE[@]:0:5}"); else d=("${_DONDE[@]}"); fi
    tomar d "$T_N" T_CASOS
    e=("${_ENCONTRAR[@]}"); tomar e 2 T_BUSCARES
    T_BUSCAR=${T_BUSCARES[0]}; T_BUSCAR2=${T_BUSCARES[1]}
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · casos: $(for x in "${T_CASOS[@]}"; do printf '%s; ' "$(_campo "$x" 1)"; done)buscar $(_campo "$T_BUSCAR" 1)$(tiene encontrar2 && echo " y $(_campo "$T_BUSCAR2" 1)")"
}

_acepta() {   # RESPUESTA "LISTA" → 0 si es una de la lista o está adentro de una
    local r=${1%/} a
    [ -z "$r" ] && r=/
    for a in $2; do
        [ "$r" = "$a" ] && return 0
        [ "$a" != / ] && [[ $r == "$a"/* ]] && return 0
    done
    return 1
}

generar() {
    local i=1 c
    for c in "${T_CASOS[@]}"; do printf '%d %s\n' "$i" "$(_campo "$c" 0)"; i=$(( i + 1 )); done > casos.txt
    return 0
}

consigna() {
    local t k=1
    for t in "${TAREAS[@]}"; do
        case $t in
            donde)      echo "$k. casos.txt tiene $T_N cosas. Escribí en donde.txt en qué carpeta va cada una: una por línea,"
                        echo "   el número y la carpeta (por ejemplo: 1 /alguna/carpeta)." ;;
            encontrar)  echo "$k. Escribí en ruta.txt la ruta completa de $(_campo "$T_BUSCAR" 0)." ;;
            encontrar2) echo "$k. Escribí en ruta2.txt la ruta completa de $(_campo "$T_BUSCAR2" 0)." ;;
        esac
        k=$(( k + 1 ))
    done
}

_leer() { [ -f "$1" ] && head -n1 "$1" | tr -d '\r' | sed 's/^[[:space:]]*//; s/[[:space:]]*$//'; }
_chequear_ruta() {   # ARCHIVO ENTRADA
    local r; r=$(_leer "$1")
    check_eq "$1 tiene el archivo pedido" "$(readlink -f "$(_campo "$2" 1)")" "$( [ -n "$r" ] && readlink -f "$r")"
}

verificar() {
    local t i d bien
    for t in "${TAREAS[@]}"; do
        case $t in
            donde)      inciso "donde.txt"
                        [ -f donde.txt ] || { fail "cada caso está en su carpeta" "existe donde.txt" "no existe"; continue; }
                        bien=0
                        for i in "${!T_CASOS[@]}"; do
                            d=$(awk -v n=$(( i + 1 )) '$1 == n {print $2; exit}' donde.txt | tr -d '\r')
                            [ -n "$d" ] && _acepta "$d" "$(_campo "${T_CASOS[i]}" 1)" && bien=$(( bien + 1 ))
                        done
                        check_eq "cada caso está en su carpeta" "$T_N de $T_N" "$bien de $T_N" ;;
            encontrar)  inciso "ruta.txt"; _chequear_ruta ruta.txt "$T_BUSCAR" ;;
            encontrar2) inciso "ruta2.txt"; _chequear_ruta ruta2.txt "$T_BUSCAR2" ;;
        esac
    done
}

_resolver_impl() {
    local roto=$1 t i c r
    for t in "${TAREAS[@]}"; do
        case $t in
            donde)      for i in "${!T_CASOS[@]}"; do
                            c=${T_CASOS[i]}
                            if [ "$roto" = donde ] && [ "$i" = 0 ]; then echo "$(( i + 1 )) $(_campo "$c" 2)"
                            else r=$(_campo "$c" 1); echo "$(( i + 1 )) ${r%% *}"; fi
                        done > donde.txt ;;
            encontrar)  if [ "$roto" = encontrar ]; then dirname "$(_campo "$T_BUSCAR" 1)" > ruta.txt; else _campo "$T_BUSCAR" 1 > ruta.txt; fi ;;
            encontrar2) _campo "$T_BUSCAR2" 1 > ruta2.txt ;;
        esac
    done
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

pista1() {
    echo "Para cada cosa: ¿es configuración, algo que un programa escribe, un programa (¿de un paquete o tuyo?), un temporal o de una persona?"
    tiene donde && echo "¿Lo que escribe un programa va con su configuración? ¿Lo que instalás vos va donde instala apt? ¿Los dos temporales duran lo mismo?"
    { tiene encontrar || tiene encontrar2; } && echo "¿Es configuración, un log o un programa? Eso ya te dice la carpeta de arriba; después, ls ahí."
    return 0
}

pista2() {
    echo "Dónde leer:"
    echo "  man hier → /\\/etc   /\\/var\\/log   /\\/usr\\/local   /\\/tmp   /\\/var\\/tmp"
    { tiene encontrar || tiene encontrar2; } && echo "  ls /etc   ·   ls /var/log   ·   type -P COMANDO (para un programa)"
    return 0
}

pista3() {
    echo "Del manual (man hier):"
    echo
    man_extracto hier '^ +/etc +Contains' '^ +/etc/opt$' 4
    man_extracto hier '^ +/usr/local$' '^ +/usr/local/bin$' 6
    man_extracto hier '^ +/var/tmp$' '^ +/var/yp$' 4
    return 0
}

solucion() {
    echo "Una solución (hay otras):"
    echo
    local t i c
    for t in "${TAREAS[@]}"; do
        case $t in
            donde)      for i in "${!T_CASOS[@]}"; do c=${T_CASOS[i]}; echo "  $(( i + 1 )) $(_campo "$c" 1)      # $(_campo "$c" 0)"; done ;;
            encontrar)  echo "  echo $(_campo "$T_BUSCAR" 1) > ruta.txt" ;;
            encontrar2) echo "  echo $(_campo "$T_BUSCAR2" 1) > ruta2.txt" ;;
        esac
    done
    echo
    echo "La trampa: el log no va con la configuración; lo tuyo va en /usr/local; /tmp se borra y /var/tmp no; /root no es /."
}

despues() {
    cat <<EOF
- /etc configuración (texto) · /var/log lo que los programas escriben · /usr/bin programas de paquetes.
- /usr/local lo tuyo (apt no lo toca) · /usr/share/man y /usr/share/doc la documentación.
- /tmp se borra al reiniciar · /var/tmp sobrevive · /home/USUARIO (~) · /root no es /.
Para explorar: man hier, man file-hierarchy, type -P, ls /etc/*.d.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué el log de un servicio no va en /etc, al lado de su configuración?
¿Por qué un script tuyo va en /usr/local/bin y no en /usr/bin?
¿Qué diferencia hay entre /tmp y /var/tmp?
¿Por qué la carpeta de root está fuera de /home?
EOF
}
