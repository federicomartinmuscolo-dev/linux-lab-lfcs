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
# lab_app_eco PUERTO NOMBRE → una "app" de prueba adentro de lab, solo en 127.0.0.1:PUERTO, que contesta
# "app NOMBRE" y las cabeceras Host, X-Real-IP y X-Forwarded-For que recibió (para ver qué le pasa un
# proxy). No es un servicio: un reinicio de lab la apaga.
lab_app_eco() {
    en_lab "cat > /usr/local/bin/app-eco" <<'PY' >/dev/null 2>&1
import sys, http.server
puerto, nombre = int(sys.argv[1]), sys.argv[2]
class Eco(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        h = self.headers
        cuerpo = ("app %s\nHost: %s\nX-Real-IP: %s\nX-Forwarded-For: %s\n" % (
            nombre, h.get("Host"), h.get("X-Real-IP"), h.get("X-Forwarded-For"))).encode()
        self.send_response(200)
        self.send_header("Content-Type", "text/plain; charset=utf-8")
        self.send_header("Content-Length", str(len(cuerpo)))
        self.end_headers()
        self.wfile.write(cuerpo)
    def log_message(self, *args):
        pass
http.server.ThreadingHTTPServer(("127.0.0.1", puerto), Eco).serve_forever()
PY
    en_lab "setsid python3 /usr/local/bin/app-eco $1 $2 </dev/null >/dev/null 2>&1 &
        for k in \$(seq 20); do (exec 3<>/dev/tcp/127.0.0.1/$1) 2>/dev/null && break; sleep 0.2; done" >/dev/null 2>&1
}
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

# ── el disco de práctica (Acto VII) ─────────────────────────────────────────
# El almacenamiento de verdad (particiones, fstab, swap, LVM) se practica en tu VM, con sudo, sobre un
# SEGUNDO disco que no tiene nada tuyo (en VMware: Add → Hard Disk). Se elige una vez con
# `aula disco /dev/sdX` (tiene que estar vacío) y queda en ~/.rogue/disco. Las pruebas usan LAB_DISCO
# (una imagen en /tmp, con losetup). Todo lo destructivo pasa antes por disco_problema: nunca toca un
# disco que tenga / o /boot, ni uno con algo montado fuera de /mnt/practica.
PRACTICA=/mnt/practica
disco_elegido() { if [ -n "${LAB_DISCO:-}" ]; then printf '%s' "$LAB_DISCO"; else cat "$ROGUE_HOME/disco" 2>/dev/null; fi; }
# disco_parte DISCO N → el nombre de la partición N (sdb → sdb1; nvme0n2 y loop3 → nvme0n2p1, loop3p1)
disco_parte() { case $1 in *[0-9]) printf '%sp%s' "$1" "$2" ;; *) printf '%s%s' "$1" "$2" ;; esac; }
# disco_vars → DISCO y sus particiones DISCO1…DISCO4 (las soluciones y los verificadores las usan)
disco_vars() {
    DISCO=$(disco_elegido); DISCO1=""; DISCO2=""; DISCO3=""; DISCO4=""
    if [ -n "$DISCO" ]; then
        DISCO1=$(disco_parte "$DISCO" 1); DISCO2=$(disco_parte "$DISCO" 2)
        DISCO3=$(disco_parte "$DISCO" 3); DISCO4=$(disco_parte "$DISCO" 4)
    fi
    export DISCO DISCO1 DISCO2 DISCO3 DISCO4 PRACTICA
}
# disco_arbol DISCO → el disco, sus particiones y lo que haya encima (LVM), una ruta por línea
disco_arbol() { lsblk -nrpo NAME "$1" 2>/dev/null; }
# disco_problema DISCO → por qué ese disco NO se puede usar para practicar (vacío si se puede)
disco_problema() {
    local d=$1 t m s src tgt arbol
    [ -n "$d" ] || { echo "no elegiste el disco de práctica (aula disco)"; return; }
    [ -b "$d" ] || { echo "$d no es un disco"; return; }
    t=$(lsblk -dno TYPE "$d" 2>/dev/null)
    case $t in disk|loop) ;; *) echo "$d es '$t', no un disco entero"; return ;; esac
    # un loop solo si es una imagen de prueba (pruebas/con-disco.sh): los demás son de snap o de LXD
    if [ "$t" = loop ]; then
        case $(losetup -nO BACK-FILE "$d" 2>/dev/null | sed 's/ *$//') in
            /tmp/disco-qa.*) ;;
            *) echo "$d es un disco de mentira de otro programa (snap, LXD…): ese no"; return ;;
        esac
    fi
    # ¿está en el camino de / o de /boot? (lsblk -s va del sistema de archivos hacia sus discos)
    for m in / /boot /boot/efi; do
        s=$(findmnt -no SOURCE "$m" 2>/dev/null); [ -n "$s" ] || continue
        if lsblk -nsrpo NAME "$s" 2>/dev/null | grep -qx "$d"; then echo "$d tiene el sistema ($m): ese no"; return; fi
    done
    # ¿algo montado de este disco fuera de /mnt/practica?
    arbol=$(disco_arbol "$d")
    while read -r tgt src; do
        grep -qx "$src" <<< "$arbol" || continue
        case $tgt in "$PRACTICA"|"$PRACTICA"/*) ;; *) echo "$d tiene algo montado en $tgt: ese no"; return ;; esac
    done < <(findmnt -rno TARGET,SOURCE 2>/dev/null)
    return 0
}
disco_falta() {
    local d p; d=$(disco_elegido)
    [ -n "$d" ] || { echo "el disco de práctica"; return; }
    p=$(disco_problema "$d"); [ -z "$p" ] || echo "el disco de práctica ($p)"
}

# sudo_falta → vacío si este usuario puede usar sudo en la VM; si no, qué falta. Las pruebas
# (AULA_SUDO_N=1) necesitan sudo SIN contraseña: si no lo hay, la lección o el átomo se omiten.
sudo_falta() {
    command -v sudo >/dev/null 2>&1 || { echo "sudo"; return; }
    if [ "${AULA_SUDO_N:-0}" = 1 ]; then sudo -n true 2>/dev/null || echo "sudo sin contraseña (pruebas)"; return; fi
    sudo -n true 2>/dev/null && return
    id -nG | grep -qwE 'sudo|admin|wheel' || echo "sudo (tu usuario no está en el grupo sudo)"
}

# ── el arranque, en tu VM (lecciones modulos y grub, átomo arranque) ─────────
# Todo lo que se practica va en archivos que empiezan con "practica": así se limpia sin tocar
# lo demás. arranque_limpiar los borra (y regenera grub.cfg si había uno de GRUB) y descarga dummy.
arranque_limpiar() {
    sudo rm -f /etc/modules-load.d/*practica*.conf /etc/modprobe.d/*practica*.conf || return 1
    if compgen -G '/etc/default/grub.d/practica*.cfg' >/dev/null; then
        sudo rm -f /etc/default/grub.d/practica*.cfg
        sudo update-grub >/dev/null 2>&1 || return 1
    fi
    if lsmod | grep '^dummy ' >/dev/null; then sudo modprobe -r dummy 2>/dev/null; fi
    return 0
}
# grub_valor VAR → el valor que va a usar update-grub: /etc/default/grub y después cada
# /etc/default/grub.d/*.cfg, en orden (son líneas de shell: el último que asigna gana). Sin root.
grub_valor() {
    ( set +u; . /etc/default/grub; for f in /etc/default/grub.d/*.cfg; do [ -r "$f" ] && . "$f"; done
      eval "printf '%s' \"\${$1:-}\"" ) 2>/dev/null
}
# grub_al_dia ARCHIVO → verdadero si grub.cfg se regeneró después de tocar ARCHIVO (update-grub).
# grub.cfg no se puede leer sin root, pero su fecha sí (-nt compara con nanosegundos).
grub_al_dia() { [ -f "$1" ] && [ /boot/grub/grub.cfg -nt "$1" ]; }
# dummies → cuántas interfaces de red del módulo dummy hay ahora
dummies() { ip -o link show type dummy 2>/dev/null | grep -c .; }

# disco_limpiar → deja el disco de práctica vacío, como recién agregado (con sudo). Saca su swap, lo
# desmonta, borra su LVM y sus firmas, y saca de /etc/fstab SOLO las líneas de este disco o de
# /mnt/practica (antes guarda /etc/fstab.aula-respaldo).
disco_limpiar() {
    local d p arbol partes ids vgs="" s m part vg pv ajeno
    d=$(disco_elegido); p=$(disco_problema "$d")
    [ -z "$p" ] || { echo "no limpio el disco: $p" >&2; return 1; }
    arbol=$(disco_arbol "$d")
    partes=$(lsblk -nrpo NAME,TYPE "$d" 2>/dev/null | awk '$2 == "part" {print $1}')
    # lo que identifica al disco en fstab: UUID, LABEL y PARTUUID de todo el árbol, y los grupos de LVM
    ids=$(lsblk -nrpo UUID,LABEL,PARTUUID "$d" 2>/dev/null | tr ' ' '\n' | sed '/^$/d')
    # los grupos de LVM de SUS particiones (sin particiones, no se le pregunta nada a pvs: sin
    # argumentos listaría los del sistema). Y solo los grupos que viven ENTEROS en este disco.
    if [ -n "$partes" ]; then
        for vg in $(sudo pvs --noheadings -o vg_name $partes 2>/dev/null | tr -d ' ' | sed '/^$/d' | sort -u); do
            ajeno=0
            for pv in $(sudo pvs --noheadings -o pv_name -S "vg_name=$vg" 2>/dev/null); do
                grep -qx "$pv" <<< "$arbol" || ajeno=1
            done
            [ "$ajeno" = 0 ] && vgs+="$vg"$'\n'
        done
    fi
    # 1. la swap: archivos en /mnt/practica y particiones del disco
    while read -r s; do
        case $s in "$PRACTICA"/*) sudo swapoff "$s" ;; *) grep -qx "$s" <<< "$arbol" && sudo swapoff "$s" ;; esac
    done < <(swapon --show=NAME --noheadings 2>/dev/null)
    # 2. lo montado: /mnt/practica y lo del disco, de adentro hacia afuera
    #    (antes, sus cuotas: el kernel tiene abiertas las tablas y el disco no se liberaría)
    while read -r m; do
        command -v quotaoff >/dev/null 2>&1 && sudo quotaoff -ug "$m" >/dev/null 2>&1
        sudo umount -l "$m"
    done < <(findmnt -rno TARGET,SOURCE 2>/dev/null | while read -r m s; do
        case $m in "$PRACTICA"|"$PRACTICA"/*) echo "$m" ;; *) grep -qx "$s" <<< "$arbol" && echo "$m" ;; esac; done | sort -r)
    # 3. LVM
    for vg in $vgs; do sudo vgchange -an "$vg"; sudo vgremove -ff -y "$vg"; done
    for part in $partes; do sudo pvremove -ff -y "$part" 2>/dev/null; done
    # 4. /etc/fstab: fuera las líneas de este disco y las de /mnt/practica (las listas van por el
    #    entorno: mawk no acepta saltos de línea en -v)
    sudo cp /etc/fstab /etc/fstab.aula-respaldo
    IDS="$ids" DEVS="$arbol" VGS="$vgs" PR="$PRACTICA" awk '
        BEGIN { n = split(ENVIRON["IDS"], a, "\n"); for (i = 1; i <= n; i++) if (a[i] != "") id[a[i]] = 1
                n = split(ENVIRON["DEVS"], a, "\n"); for (i = 1; i <= n; i++) if (a[i] != "") dev[a[i]] = 1
                nv = split(ENVIRON["VGS"], vg, "\n"); pr = ENVIRON["PR"] }
        /^[ \t]*(#|$)/ { print; next }
        {   src = $1; v = src; sub(/^(UUID|LABEL|PARTUUID)=/, "", v); gsub(/"/, "", v)
            if ((v in id) || (src in dev)) next
            if (index($2, pr) == 1 || index(src, pr) == 1) next
            for (i = 1; i <= nv; i++) if (vg[i] != "" && (index(src, "/dev/" vg[i] "/") == 1 || index(src, "/dev/mapper/" vg[i] "-") == 1)) next
            print }' /etc/fstab | sudo tee /etc/fstab.aula-nuevo >/dev/null
    # seguro: si el fstab nuevo perdió la línea de /, no se toca nada
    if awk '$0 !~ /^[ \t]*#/ && $2 == "/"' /etc/fstab | grep -q . && ! awk '$0 !~ /^[ \t]*#/ && $2 == "/"' /etc/fstab.aula-nuevo | grep -q .; then
        echo "el fstab nuevo perdió la línea de /: lo dejo como estaba" >&2; sudo rm -f /etc/fstab.aula-nuevo
    else
        sudo mv /etc/fstab.aula-nuevo /etc/fstab
    fi
    # 5. las firmas y la tabla de particiones
    for part in $partes; do sudo wipefs -aq "$part"; done
    sudo wipefs -aq "$d"
    sudo blockdev --rereadpt "$d" 2>/dev/null || sudo partprobe "$d" 2>/dev/null
    sudo udevadm settle 2>/dev/null
    sudo mkdir -p "$PRACTICA"
    sudo systemctl daemon-reload
    return 0
}
# disco_armar_datos → el final de la parte 1 de almacenamiento: partición 1 (1 GiB, ext4, DATOS)
# montada en /mnt/practica/datos y en fstab por UUID, con nofail (con sudo)
disco_armar_datos() {
    printf 'label: gpt\n,1G\n' | sudo sfdisk -q "$DISCO" || return 1
    sudo udevadm settle
    sudo mkfs.ext4 -q -L DATOS "$DISCO1" || return 1
    sudo mkdir -p "$PRACTICA/datos"
    echo "UUID=$(sudo blkid -s UUID -o value "$DISCO1") $PRACTICA/datos ext4 defaults,nofail 0 2" | sudo tee -a /etc/fstab >/dev/null
    sudo systemctl daemon-reload
    sudo mount "$PRACTICA/datos"
}
# disco_armar_swap → el final de la parte 2 (sin el archivo): partición 2 (512 MiB, swap, SWAP),
# activa y en fstab
disco_armar_swap() {
    printf ',512M,S\n' | sudo sfdisk -q --no-reread --no-tell-kernel --append "$DISCO" || return 1
    sudo partprobe "$DISCO"; sudo udevadm settle
    sudo mkswap -L SWAP "$DISCO2" >/dev/null || return 1
    echo "UUID=$(sudo blkid -s UUID -o value "$DISCO2") none swap sw,nofail 0 0" | sudo tee -a /etc/fstab >/dev/null
    sudo systemctl daemon-reload
    sudo swapon "$DISCO2"
}
# fstab_de PUNTO → la línea de /etc/fstab con ese punto de montaje (o vacío)
fstab_de() { awk -v m="$1" '$0 !~ /^[ \t]*#/ && $2 == m' /etc/fstab 2>/dev/null | head -n1; }
# disco_info DEV COLUMNAS → lo que dice lsblk (sin root), ya actualizado por udev
disco_info() { udevadm settle 2>/dev/null; lsblk -dno "$2" "$1" 2>/dev/null | sed 's/ *$//'; }

# ── NFS en tu VM (lección nfs, átomo nfs) ───────────────────────────────────
# Servidor y cliente son la misma VM: /srv/practica-nfs* se exporta a 127.0.0.1 en
# /etc/exports.d/practica*.exports y se monta en /mnt/practica-nfs*. nfs_limpiar desmonta, saca de
# /etc/fstab SOLO las líneas de /mnt/practica-nfs* (antes guarda /etc/fstab.aula-respaldo), borra los
# exports de práctica, reexporta y borra las carpetas. No toca otros exports ni otros montajes.
nfs_limpiar() {
    local m
    for m in $(findmnt -rn -o TARGET 2>/dev/null | grep '^/mnt/practica-nfs' | sort -r); do sudo umount -l "$m"; done
    if awk '$0 !~ /^[ \t]*#/ && $2 ~ /^\/mnt\/practica-nfs/' /etc/fstab | grep -q .; then
        sudo cp /etc/fstab /etc/fstab.aula-respaldo
        awk '!($0 !~ /^[ \t]*#/ && $2 ~ /^\/mnt\/practica-nfs/)' /etc/fstab | sudo tee /etc/fstab.aula-nuevo >/dev/null
        if awk '$0 !~ /^[ \t]*#/ && $2 == "/"' /etc/fstab | grep -q . && ! awk '$0 !~ /^[ \t]*#/ && $2 == "/"' /etc/fstab.aula-nuevo | grep -q .; then
            sudo rm -f /etc/fstab.aula-nuevo
        else
            sudo mv /etc/fstab.aula-nuevo /etc/fstab
        fi
        sudo systemctl daemon-reload
    fi
    # nfs-kernel-server no siempre crea exports.d (en Ubuntu 26.04 no): sin ella, el tee falla
    sudo mkdir -p /etc/exports.d
    sudo rm -f /etc/exports.d/practica*.exports
    command -v exportfs >/dev/null 2>&1 && sudo exportfs -ra 2>/dev/null
    for m in /mnt/practica-nfs*; do [ -d "$m" ] && sudo rmdir "$m" 2>/dev/null; done
    sudo rm -rf /srv/practica-nfs*
    return 0
}
# nfs_exportado RUTA → las opciones con las que el servidor exporta RUTA a 127.0.0.1 (vacío si no la
# exporta). Sin root: /var/lib/nfs/etab es lo que exportfs dejó vigente.
nfs_exportado() { awk -v r="$1" '$1 == r { sub(/^[^ \t]+[ \t]+/, ""); print; exit }' /var/lib/nfs/etab 2>/dev/null; }

# AppArmor en tu VM (con sudo): todo lo de práctica se llama practica*.
# aa_modo PERFIL → enforce, complain… si está cargado en el kernel; vacío si no (la lista es de root)
aa_modo() {
    sudo cat /sys/kernel/security/apparmor/profiles 2>/dev/null |
        awk -v p="$1" '$1 == p { gsub(/[()]/, "", $2); print $2; exit }'
}
# apparmor_limpiar → descarga y borra los perfiles practica* (y sus enlaces en disable/ y
# force-complain/), los programas /usr/local/bin/practica-* y las carpetas /srv/practica-aa*
apparmor_limpiar() {
    local f p
    for f in /etc/apparmor.d/practica*; do
        [ -f "$f" ] && sudo apparmor_parser -R "$f" 2>/dev/null
    done
    while read -r p; do
        [ -n "$p" ] && printf '%s' "$p" | sudo tee /sys/kernel/security/apparmor/.remove >/dev/null 2>&1
    done < <(sudo cat /sys/kernel/security/apparmor/profiles 2>/dev/null | awk '$1 ~ /^practica/ { print $1 }')
    sudo rm -f /etc/apparmor.d/practica* /etc/apparmor.d/disable/practica* /etc/apparmor.d/force-complain/practica* \
        /etc/apparmor.d/local/practica* /usr/local/bin/practica-* || return 1
    sudo rm -rf /srv/practica-aa*
}
# apparmor_programa PROG → /usr/local/bin/PROG ARCHIVO: lo muestra, sin correr otros programas (solo bash)
apparmor_programa() {
    printf '%s\n' '#!/bin/bash' "# $1 ARCHIVO: lo muestra (sin otros programas: solo bash)" \
        'while IFS= read -r l || [ -n "$l" ]; do printf "%s\n" "$l"; done < "$1"' |
        sudo tee "/usr/local/bin/$1" >/dev/null || return 1
    sudo chmod 755 "/usr/local/bin/$1"
}
# apparmor_archivos DIR NOMBRE… → DIR/NOMBRE, legibles por todos (644): lo que frene será AppArmor
apparmor_archivos() {
    local d=$1 f; shift
    sudo mkdir -p "$d" || return 1
    for f in "$@"; do echo "archivo $f (de práctica)" | sudo tee "$d/$f" >/dev/null; sudo chmod 644 "$d/$f"; done
}
# apparmor_perfil PROG REGLA… → el texto de un perfil para /usr/local/bin/PROG (bash) con esas reglas
apparmor_perfil() {
    local p=$1 r; shift
    printf 'abi <abi/4.0>,\ninclude <tunables/global>\n\nprofile %s /usr/local/bin/%s {\n' "$p" "$p"
    printf '  include <abstractions/base>\n  include <abstractions/bash>\n  /usr/bin/bash ix,\n  /usr/local/bin/%s r,\n' "$p"
    for r in "$@"; do printf '  %s,\n' "$r"; done
    printf '}\n'
}

disco_vars
