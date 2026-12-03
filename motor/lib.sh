# lib.sh — funciones comunes del motor y de los átomos. Se carga con `source`.
#
# Aleatoriedad determinística: cada sala nace de una SEMILLA. El motor hace
# RANDOM=$SEMILLA justo antes de plan(), así generar y verificar ven el mismo
# escenario sin guardar las respuestas en disco.
# Regla para los átomos: usar rnd/rnd_entre/elegir/barajar/tomar SOLO dentro de
# plan(), y nunca dentro de $(...) (una subshell no avanza el RANDOM del padre).

# ── azar ────────────────────────────────────────────────────────────────────
# rnd N          → R en [0, N)
rnd() { R=$(( (RANDOM * 32768 + RANDOM) % $1 )); }
# rnd_entre A B  → R en [A, B]
rnd_entre() { R=$(( $1 + (RANDOM * 32768 + RANDOM) % ($2 - $1 + 1) )); }
# elegir a b c…  → E = uno de los argumentos
elegir() { E=${@:$(( RANDOM % $# + 1 )):1}; }
# barajar NOMBRE_ARRAY  → mezcla el array en el lugar (Fisher-Yates)
barajar() {
    local -n _bar=$1
    local i j t
    for (( i = ${#_bar[@]} - 1; i > 0; i-- )); do
        j=$(( RANDOM % (i + 1) ))
        t=${_bar[i]}; _bar[i]=${_bar[j]}; _bar[j]=$t
    done
}
# tomar ORIGEN N DESTINO → DESTINO = N elementos distintos de ORIGEN, al azar
tomar() {
    local -n _tor=$1 _tdst=$3
    local _tmp=("${_tor[@]}")
    barajar _tmp
    _tdst=("${_tmp[@]:0:$2}")
}

# ── escenario ───────────────────────────────────────────────────────────────
# rellenar ARCHIVO BYTES ETIQUETA → archivo de tamaño exacto; 1.ª línea "ID:ETIQUETA"
rellenar() {
    local cab="ID:$3"$'\n'
    local resto=$(( $2 - ${#cab} ))
    (( resto < 0 )) && resto=0
    { printf '%s' "$cab"; head -c "$resto" /dev/zero | tr '\0' 'x'; } > "$1"
}

# man_extracto PÁGINA REGEX_INICIO REGEX_FIN [MÁX_LÍNEAS] → imprime ese tramo de la página man
man_extracto() {
    local max=${4:-0}
    local txt
    txt=$(MANWIDTH=${MANWIDTH:-100} man -P cat "$1" 2>/dev/null) || txt=""
    if [ -z "$txt" ]; then
        echo "(no encontré 'man $1'; instalalo con: sudo apt install man-db manpages)"
        return
    fi
    # here-string y no pipe: awk sale antes de leer todo y un pipe daría SIGPIPE (rc=141)
    awk -v a="$2" -v b="$3" -v max="$max" '
        p && $0 ~ b {exit}
        $0 ~ a {p=1}
        p { print; if (max > 0 && ++n >= max) { print "              […]"; exit } }' <<< "$txt"
}

# man_opcion PÁGINA OPCIÓN [MÁX_LÍNEAS] → el párrafo de UNA opción (-d, --delete, -k…).
# Funciona con las páginas de GNU y con las de uutils (Ubuntu 26.04), que tienen otro formato.
# Si no está en man, cae a 'PÁGINA --help'.
man_opcion() {
    local pag=$1 op=$2 max=${3:-12} txt out
    txt=$(MANWIDTH=${MANWIDTH:-100} man -P cat "$pag" 2>/dev/null) || txt=""
    out=$(awk -v op="$op" -v max="$max" '
        function es_op(s,   k, sig) {
            k = index(s, op); if (k == 0) return 0
            if (k > 1 && substr(s, k - 2, 2) != ", " && substr(s, k - 1, 1) != "|" && substr(s, k - 1, 1) != "[") return 0
            sig = substr(s, k + length(op), 1)
            return (sig == "" || sig ~ /[ ,=\[|\]]/)
        }
        !p {
            linea = $0; sub(/^[ \t]+/, "", linea)
            if (linea ~ /^-/ && es_op(linea)) { p = 1; ind = match($0, /[^ \t]/); print; n = 1 }
            next
        }
        p {
            i = match($0, /[^ \t]/)
            if ($0 !~ /^[ \t]*$/ && i <= ind) exit
            print
            if (++n >= max) { print "              […]"; exit }
        }' <<< "$txt")
    if [ -z "$out" ]; then
        out=$("$pag" --help 2>&1 | grep -E -A2 -- "(^|[ ,])$op([ ,=]|$)" | head -n "$max")
    fi
    printf '%s\n' "${out:-(no encontré $op en man $pag)}"
    echo
}

# ── verificación ────────────────────────────────────────────────────────────
_PASS=0
_FAIL=0
ROGUE_DETALLE=${ROGUE_DETALLE:-0}   # 1 = mostrar nombres concretos (para depurar átomos)

inciso() { printf '── %s\n' "$*"; }
pass() { echo "[PASS] $1"; _PASS=$(( _PASS + 1 )); }
# fail "descripción" [esperado] [encontrado]
fail() {
    echo "[FAIL] $1"
    if [ $# -ge 2 ]; then
        echo "       esperado:   ${2:-<vacío>}"
        echo "       encontrado: ${3:-<vacío>}"
    fi
    _FAIL=$(( _FAIL + 1 ))
}
check_eq() { if [ "$2" = "$3" ]; then pass "$1"; else fail "$1" "$2" "$3"; fi; }
detalle() { [ "$ROGUE_DETALLE" = 1 ] && echo "       · $*"; return 0; }

# check_contenido "descripción" ARCHIVO "contenido esperado"
# Compara el archivo completo. Si difiere, muestra la primera línea distinta.
check_contenido() {
    local desc=$1 f=$2 esp=$3
    if [ ! -f "$f" ]; then
        fail "$desc" "existe el archivo $f" "no existe"
        return
    fi
    local enc
    enc=$(cat "$f"; printf x); enc=${enc%x}
    if [ "$enc" = "$esp" ]; then pass "$desc"; return; fi
    local -a le lf
    mapfile -t le <<< "${esp%$'\n'}"
    mapfile -t lf <<< "${enc%$'\n'}"
    [ -z "$enc" ] && lf=()
    local i n=${#le[@]}
    (( ${#lf[@]} > n )) && n=${#lf[@]}
    for (( i = 0; i < n; i++ )); do
        if [ "${le[i]-<no hay línea>}" != "${lf[i]-<no hay línea>}" ]; then
            fail "$desc" "${#le[@]} líneas; la línea $((i + 1)) es: ${le[i]-<no hay línea>}" \
                         "${#lf[@]} líneas; la línea $((i + 1)) es: ${lf[i]-<no hay línea>}"
            return
        fi
    done
    fail "$desc" "termina con salto de línea" "difiere en el salto de línea final"
}

# ── tareas (átomos con varias consignas por sala) ───────────────────────────
# tiene TAREA → ¿está en ${TAREAS[@]}?
tiene() { [[ " ${TAREAS[*]} " == *" $1 "* ]]; }
# ordenar_tareas t1 t2 … → deja TAREAS en ese orden de presentación
ordenar_tareas() {
    local -a _o=() ; local _t
    for _t in "$@"; do tiene "$_t" && _o+=("$_t"); done
    TAREAS=("${_o[@]}")
}

# _normalizar_lineas → quita \r, espacios al final, "./" inicial y líneas vacías; ordena sin repetir
_normalizar_lineas() { tr -d '\r' | sed -e 's/[[:space:]]*$//' -e 's#^\./##' | grep -v '^$' | LC_ALL=C sort -u; }

# check_conjunto "descripción" ARCHIVO "líneas esperadas" → mismo conjunto, sin importar el orden
check_conjunto() {
    if [ ! -f "$2" ]; then fail "$1" "existe el archivo $2" "no existe"; return; fi
    check_conjunto_txt "$1" "$(cat "$2")" "$3"
}
# check_conjunto_txt "descripción" "líneas encontradas" "líneas esperadas"
check_conjunto_txt() {
    local desc=$1 esp enc ne nf
    esp=$(printf '%s\n' "$3" | _normalizar_lineas)
    enc=$(printf '%s\n' "$2" | _normalizar_lineas)
    if [ "$esp" = "$enc" ]; then pass "$desc"; return; fi
    ne=$(printf '%s' "$esp" | grep -c ''); nf=$(printf '%s' "$enc" | grep -c '')
    local sobran faltan
    faltan=$(LC_ALL=C comm -23 <(printf '%s\n' "$esp") <(printf '%s\n' "$enc") | grep -c .)
    sobran=$(LC_ALL=C comm -13 <(printf '%s\n' "$esp") <(printf '%s\n' "$enc") | grep -c .)
    fail "$desc" "$ne líneas" "$nf líneas ($faltan faltan, $sobran sobran)"
}

# check_numero "descripción" ARCHIVO N → el archivo contiene solo ese número
check_numero() {
    if [ ! -f "$2" ]; then fail "$1" "existe el archivo $2" "no existe"; return; fi
    check_eq "$1" "$3" "$(tr -d ' \t\r\n' < "$2")"
}

# lista_corta a b c … → "a, b, c, …" (máximo 4)
lista_corta() {
    local out="" i=0
    for x in "$@"; do
        (( i == 4 )) && { out+=", …"; break; }
        out+="${out:+, }$x"; i=$(( i + 1 ))
    done
    printf '%s' "${out:-<ninguno>}"
}

# ── atajos para el Aula (también sirven en los átomos) ─────────────────────
# check_existe "descripción" RUTA [f|d|l] → existe (y es archivo, carpeta o enlace simbólico)
check_existe() {
    local desc=$1 r=$2 t=${3:-}
    case $t in
        f) [ -f "$r" ] && [ ! -L "$r" ] && { pass "$desc"; return; }; fail "$desc" "un archivo: $r" "$(_que_es "$r")" ;;
        d) [ -d "$r" ] && [ ! -L "$r" ] && { pass "$desc"; return; }; fail "$desc" "una carpeta: $r" "$(_que_es "$r")" ;;
        l) [ -L "$r" ] && { pass "$desc"; return; }; fail "$desc" "un enlace simbólico: $r" "$(_que_es "$r")" ;;
        *) { [ -e "$r" ] || [ -L "$r" ]; } && { pass "$desc"; return; }; fail "$desc" "existe $r" "no existe" ;;
    esac
}
# check_falta "descripción" RUTA → NO existe
check_falta() {
    if [ -e "$2" ] || [ -L "$2" ]; then fail "$1" "que $2 no exista" "existe ($(_que_es "$2"))"; else pass "$1"; fi
}
_que_es() {
    if [ -L "$1" ]; then echo "un enlace simbólico"
    elif [ -d "$1" ]; then echo "una carpeta"
    elif [ -f "$1" ]; then echo "un archivo"
    elif [ -e "$1" ]; then echo "otra cosa"
    else echo "no existe"
    fi
}

# ── comandos de root, simulados ─────────────────────────────────────────────
# simular SCRIPT CMD… → corre SCRIPT con esos comandos (y sudo) reemplazados por grabadoras,
# sin PATH: nada real se ejecuta. Imprime una línea por llamada: cmd<TAB>arg1<TAB>arg2…
simular() {
    local s=$1 defs="" c n; shift
    [ -f "$s" ] || return 0
    for c in "$@"; do
        for n in "$c" "/usr/sbin/$c" "/sbin/$c" "/usr/bin/$c" "/bin/$c"; do
            defs+="function $n { local IFS=\$'\t'; printf '%s\t%s\n' $c \"\$*\"; }; "
        done
    done
    env -i PATH=/nonexistent HOME=/nonexistent "$BASH" --noprofile --norc -c \
        "function sudo { \"\$@\"; }; function /usr/bin/sudo { \"\$@\"; }; $defs source \"\$1\"" _ "$s" 2>/dev/null
    return 0
}
# leer_opciones "a1<TAB>a2…" "CORTAS_CON_ARG" "largas con arg" → OPT[clave]=valor y POS=(posicionales)
# Entiende -abc agrupadas, -sVALOR, --larga VALOR y --larga=VALOR.
declare -gA OPT=(); declare -ga POS=()
leer_opciones() {
    local -a a; IFS=$'\t' read -r -a a <<< "$1"
    local conarg=$2 largas=" $3 " i=0 x k l
    OPT=(); POS=()
    while (( i < ${#a[@]} )); do
        x=${a[i]}
        case $x in
            --) POS+=("${a[@]:i+1}"); break ;;
            --*=*) k=${x%%=*}; OPT[${k#--}]=${x#*=} ;;
            --*) k=${x#--}; if [[ $largas == *" $k "* ]]; then i=$((i+1)); OPT[$k]=${a[i]-}; else OPT[$k]=1; fi ;;
            -?*) l=${x#-}
                 while [ -n "$l" ]; do
                     k=${l:0:1}; l=${l:1}
                     if [[ $conarg == *"$k"* ]]; then
                         if [ -n "$l" ]; then OPT[$k]=$l; else i=$((i+1)); OPT[$k]=${a[i]-}; fi; break
                     fi
                     OPT[$k]=1
                 done ;;
            *) POS+=("$x") ;;
        esac
        i=$((i+1))
    done
}
# conjunto_lista "a,b,c" → a, b y c ordenados, uno por línea (para comparar listas de grupos)
conjunto_lista() { tr ',' '\n' <<< "$1" | sed '/^$/d' | sort -u; }

# ── procesos de práctica ────────────────────────────────────────────────────
# programa_practica NOMBRE MINUTOS [CUERPO] → crea ./NOMBRE: un script que duerme en un lazo.
# CUERPO se corre al empezar (por ejemplo, un trap). Al arrancar crea .listo-PID.
# Un "guardia" aparte (se llama bash) lo termina con KILL si pasan MINUTOS, si su archivo
# desaparece o se regenera (otra sala), aunque el programa esté detenido con STOP.
programa_practica() {
    local nom=$1 min=$2 cuerpo=${3:-:} tok
    tok="ficha-$(date +%s%N)-$$-$RANDOM"
    cat > "$nom" <<EOF
#!/bin/bash
# $tok
exec </dev/null >/dev/null 2>&1
cd "\${0%/*}" || exit 1
$cuerpo
G_P=\$\$ G_F="\$PWD/\${0##*/}" G_T="$tok" bash -c 'for (( i = 0; i < $(( min * 30 )); i++ )); do kill -0 "\$G_P" 2>/dev/null || exit 0; grep -q "\$G_T" "\$G_F" 2>/dev/null || break; sleep 2; done; kill -CONT "\$G_P"; kill -9 "\$G_P"' &
: > ".listo-\$\$"
while :; do sleep 1 & wait \$!; done
EOF
    chmod +x "$nom"
}
# vivos_aqui NOMBRE → los PID tuyos con ese nombre exacto cuya carpeta actual es esta
vivos_aqui() {
    local p d; d=$(pwd -P)
    for p in $(pgrep -x -u "$(id -u)" "$1" 2>/dev/null); do
        [ "$(readlink "/proc/$p/cwd" 2>/dev/null)" = "$d" ] && echo "$p"
    done
    return 0
}
# esperar_listos N → espera (hasta 5 s) a que N programas de práctica creen su .listo-PID
esperar_listos() {
    local k
    for (( k = 0; k < 50; k++ )); do
        [ "$(find . -maxdepth 1 -name '.listo-*' 2>/dev/null | grep -c .)" -ge "$1" ] && break
        sleep 0.1
    done
    rm -f .listo-*
}
# limpiar_practica NOMBRE… → termina los programas de práctica de una sala anterior en esta carpeta
limpiar_practica() {
    local n p
    for n in "$@"; do
        for p in $(vivos_aqui "$n"); do kill -CONT "$p" 2>/dev/null; kill -9 "$p" 2>/dev/null; done
    done
    return 0
}

# ── el contenedor del lab (LXD) ─────────────────────────────────────────────
# Las lecciones y los desafíos con root (LECCION_LXD=1 / ATOMO_LXD=1) se hacen adentro de un
# contenedor LXD, donde el operador es root sin poner en riesgo la VM. Se arma en la lección lxd.
LAB=${LAB_CONTENEDOR:-lab}; export LAB
lab_existe() { command -v lxc >/dev/null 2>&1 && lxc info "$LAB" >/dev/null 2>&1; }
# en_lab COMANDO → lo corre adentro del contenedor, como root, con bash -c
en_lab() { lxc exec "$LAB" -- bash -c "$*"; }
# en_lab_como USUARIO COMANDO → lo corre como ese usuario (con su entorno de login)
en_lab_como() { local u=$1; shift; lxc exec "$LAB" -- su - "$u" -c "$*"; }
# lab_restaurar → vuelve el contenedor al snapshot "limpio" y espera a que arranque
lab_restaurar() {
    lxc restore "$LAB" limpio >/dev/null 2>&1 || return 1
    lxc start "$LAB" >/dev/null 2>&1
    local k
    for (( k = 0; k < 50; k++ )); do en_lab 'test -e /etc/passwd' >/dev/null 2>&1 && break; sleep 0.2; done
    # cloud-init crea el usuario ubuntu al primer arranque: si no terminó, los UID cambian
    en_lab 'cloud-init status --wait' >/dev/null 2>&1
    return 0
}
# lab_ip → la IPv4 de eth0, preguntada ADENTRO (lxc list puede mostrar la de antes de un reinicio)
lab_ip() { en_lab "ip -4 -o addr show eth0 2>/dev/null | cut -d' ' -f7 | cut -d/ -f1 | head -n1" 2>/dev/null; }
# lab_reiniciar → reinicia el contenedor (lo que quede es lo que se guardó) y espera a que tenga red
lab_reiniciar() {
    lxc restart "$LAB" >/dev/null 2>&1 || return 1
    local k
    for (( k = 0; k < 50; k++ )); do en_lab 'test -e /etc/passwd' >/dev/null 2>&1 && break; sleep 0.2; done
    en_lab 'systemctl is-system-running --wait' >/dev/null 2>&1
    for (( k = 0; k < 50; k++ )); do [ -n "$(lab_ip)" ] && break; sleep 0.2; done
    return 0
}
# lab_falta → texto de lo que falta para usar el contenedor (vacío si está todo)
lab_falta() {
    command -v lxc >/dev/null 2>&1 || { echo "lxc (LXD)"; return; }
    lxc info "$LAB" >/dev/null 2>&1 || { echo "el contenedor $LAB"; return; }
    local i; i=$(lxc info "$LAB" 2>/dev/null); grep -qw limpio <<< "$i" || echo "el snapshot limpio de $LAB"
}
# el contenedor de Docker (se arma en la lección docker): LXD con anidamiento y docker.io adentro
DOCKER=${LAB_DOCKER:-docker}; export DOCKER
en_docker() { lxc exec "$DOCKER" -- bash -c "$*"; }
docker_falta() {
    command -v lxc >/dev/null 2>&1 || { echo "lxc (LXD)"; return; }
    lxc info "$DOCKER" >/dev/null 2>&1 || { echo "el contenedor $DOCKER (hacé la lección docker)"; return; }
    lxc exec "$DOCKER" -- bash -c 'command -v docker' >/dev/null 2>&1 || echo "docker adentro de $DOCKER"
}
