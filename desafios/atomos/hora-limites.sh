# Átomo: hora y límites (la zona horaria, una fuente de chrony que de verdad se lea, límites de
# archivos para una cuenta, de procesos para un grupo, y el techo de un servicio de systemd). Se juega
# ADENTRO del contenedor lab: cada sala lo restaura a su snapshot limpio. Spoiler: contiene la solución.

ATOMO_ID="hora-limites"
ATOMO_TITULO="hora y límites: timedatectl, chrony, limits.d y LimitNOFILE"
ATOMO_ACTO="VI"
ATOMO_COMANDOS="timedatectl ulimit systemctl"
ATOMO_TIEMPO_BASE=480
ATOMO_INSTALAR="(hacé la lección lxd: aula empezar lxd)"
ATOMO_LXD=1

_ZONAS=(America/Argentina/Buenos_Aires America/Montevideo America/Santiago America/Mexico_City
        Europe/Madrid America/Bogota)
_FUENTES=(hora.example.org ntp1.example.net reloj.example.com tiempo.example.org)
_PERSONAS=(ana bruno carla dario elena fede)
_GRUPOS=(devs practicantes becarios)
_ARCH=("2048 4096" "4096 8192" "8192 16384" "1500 3000")
_PROCS=(40 50 64 100)
_SERV=(8192 16384 32768 65536)

plan() {
    local -a pool=() p
    case $NIVEL in
        0) TAREAS=(zona) ;;
        1) TAREAS=(zona fuente) ;;
        2) TAREAS=(archivos procesos) ;;
        *) pool=(zona fuente archivos procesos servicio); tomar pool 3 TAREAS ;;
    esac
    ordenar_tareas zona fuente archivos procesos servicio
    elegir "${_ZONAS[@]}"; T_ZONA=$E
    elegir "${_FUENTES[@]}"; T_FUENTE=$E
    tomar _PERSONAS 3 p; T_USR=${p[0]}; T_MIEMBRO=${p[1]}; T_OTRO=${p[2]}
    elegir "${_GRUPOS[@]}"; T_GRUPO=$E
    elegir "${_ARCH[@]}"; T_SOFT=${E% *}; T_HARD=${E#* }
    elegir "${_PROCS[@]}"; T_NPROC=$E
    elegir "${_SERV[@]}"; T_SERV=$E
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · zona $T_ZONA · fuente $T_FUENTE · $T_USR nofile $T_SOFT/$T_HARD · @$T_GRUPO nproc $T_NPROC ($T_MIEMBRO) · app $T_SERV"
}

generar() {
    lab_restaurar || { echo "no pude restaurar $LAB" >&2; return 1; }
    en_lab "groupadd $T_GRUPO; useradd -m -s /bin/bash $T_USR; useradd -m -s /bin/bash -G $T_GRUPO $T_MIEMBRO
        useradd -m -s /bin/bash $T_OTRO
        printf '[Unit]\nDescription=app\n[Service]\nExecStart=/usr/bin/sleep infinity\n[Install]\nWantedBy=multi-user.target\n' > /etc/systemd/system/app.service
        systemctl daemon-reload; systemctl start app" >/dev/null 2>&1
    return 0
}

consigna() {
    local t k=1
    echo "Todo esto se hace ADENTRO del contenedor $LAB, como root:  lxc exec $LAB -- bash"
    for t in "${TAREAS[@]}"; do
        case $t in
            zona)     echo "$k. Que el sistema muestre la hora de la zona $T_ZONA." ;;
            fuente)   echo "$k. Que chrony use también el servidor $T_FUENTE (con iburst), en un archivo tuyo que de verdad lea." ;;
            archivos) echo "$k. Que $T_USR entre con $T_SOFT archivos abiertos de blando y $T_HARD de duro." ;;
            procesos) echo "$k. Que los del grupo $T_GRUPO no puedan tener más de $T_NPROC procesos (duro). $T_MIEMBRO es del grupo." ;;
            servicio) echo "$k. El servicio app tiene que correr con $T_SERV archivos abiertos (blando y duro), el proceso de verdad." ;;
        esac
        k=$(( k + 1 ))
    done
}

_como() { en_lab "su - $1 -c '$2' 2>/dev/null" 2>/dev/null; }
_app_soft() { en_lab 'grep "open files" /proc/$(systemctl show app -p MainPID --value)/limits' 2>/dev/null | tr -s ' ' | cut -d' ' -f4; }

verificar() {
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            zona)     inciso "la zona"
                      check_eq "timedatectl dice la zona pedida" "$T_ZONA" "$(en_lab 'timedatectl show -p Timezone --value' 2>/dev/null)"
                      case $(en_lab 'readlink /etc/localtime' 2>/dev/null) in */zoneinfo/$T_ZONA) pass "/etc/localtime apunta a esa zona" ;;
                          *) fail "/etc/localtime apunta a esa zona" "…/zoneinfo/ZONA" "otra" ;; esac ;;
            fuente)   inciso "chrony"
                      if en_lab "grep -qE '^ *(server|pool) +${T_FUENTE//./\\.}( .*)? iburst' /etc/chrony/sources.d/*.sources /etc/chrony/chrony.conf" 2>/dev/null; then pass "chrony lee la fuente, con iburst"; else fail "chrony lee la fuente, con iburst" "server … iburst en un .sources (o en chrony.conf)" "no está donde chrony lee"; fi ;;
            archivos) inciso "$T_USR"
                      check_eq "blando de archivos al entrar" "$T_SOFT" "$(_como "$T_USR" 'ulimit -Sn')"
                      check_eq "duro de archivos al entrar" "$T_HARD" "$(_como "$T_USR" 'ulimit -Hn')" ;;
            procesos) inciso "el grupo $T_GRUPO"
                      check_eq "un miembro tiene el techo de procesos" "$T_NPROC" "$(_como "$T_MIEMBRO" 'ulimit -Hu')"
                      if [ "$(_como "$T_OTRO" 'ulimit -Hu')" = "$T_NPROC" ]; then fail "y alguien de afuera no" "otro valor" "también"; else pass "y alguien de afuera no"; fi ;;
            servicio) inciso "el servicio app"
                      check_eq "systemd le da el techo pedido" "$T_SERV" "$(en_lab 'systemctl show app -p LimitNOFILE --value' 2>/dev/null)"
                      check_eq "el proceso que corre lo tiene" "$T_SERV" "$(_app_soft)" ;;
        esac
    done
}

_resolver_impl() {
    local roto=$1 t c=""
    for t in "${TAREAS[@]}"; do
        case $t in
            zona)     [ "$roto" = zona ] && c+="echo 'export TZ=$T_ZONA' >> /root/.bashrc;" || c+="timedatectl set-timezone $T_ZONA;" ;;
            fuente)   [ "$roto" = fuente ] && c+="echo 'server $T_FUENTE iburst' > /etc/chrony/sources.d/sala.conf;" \
                                           || c+="echo 'server $T_FUENTE iburst' > /etc/chrony/sources.d/sala.sources;" ;;
            archivos) if [ "$roto" = archivos ]; then c+="echo '$T_USR soft nofile $T_SOFT' > /etc/security/limits.d/60-sala-a.conf;"
                      else c+="printf '$T_USR soft nofile $T_SOFT\n$T_USR hard nofile $T_HARD\n' > /etc/security/limits.d/60-sala-a.conf;"; fi ;;
            procesos) [ "$roto" = procesos ] && c+="echo '$T_GRUPO hard nproc $T_NPROC' > /etc/security/limits.d/60-sala-p.conf;" \
                                             || c+="echo '@$T_GRUPO hard nproc $T_NPROC' > /etc/security/limits.d/60-sala-p.conf;" ;;
            servicio) c+="mkdir -p /etc/systemd/system/app.service.d; printf '[Service]\nLimitNOFILE=$T_SERV\n' > /etc/systemd/system/app.service.d/limites.conf; systemctl daemon-reload;"
                      [ "$roto" = servicio ] || c+="systemctl restart app;" ;;
        esac
    done
    en_lab "$c" >/dev/null 2>&1
    return 0
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

pista1() {
    tiene zona && echo "La hora del kernel está bien. ¿Qué cambia cómo se MUESTRA, para todo el sistema (no solo tu shell)?"
    tiene fuente && echo "¿Qué archivos lee chrony de la carpeta sources.d? Mirá el sourcedir y el final del nombre."
    { tiene archivos || tiene procesos; } && echo "¿Cuándo se aplican los límites de limits.d? ¿Cómo lo probás como si la cuenta entrara?"
    tiene archivos && echo "Un techo tiene dos valores. ¿Pediste los dos?"
    tiene procesos && echo "¿Cómo distingue limits.d un grupo de un usuario?"
    tiene servicio && echo "¿Un servicio entra por su o por ssh? ¿Dónde va su techo, y qué hace falta para que el proceso lo tome?"
    return 0
}

pista2() {
    echo "Dónde leer (adentro de $LAB):"
    tiene zona && echo "  man timedatectl → /set-timezone   ·   timedatectl list-timezones"
    tiene fuente && echo "  man chrony.conf → /sourcedir   /^ +server"
    { tiene archivos || tiene procesos; } && echo "  man limits.conf → /<domain>   /<type>   /<item>   ·   su - USUARIO -c 'ulimit -a'"
    tiene servicio && echo "  man systemd.exec → /LimitNOFILE   ·   cat /proc/PID/limits"
    return 0
}

pista3() {
    tiene zona && { echo "Del manual (man timedatectl):"; echo; man_extracto timedatectl '^ +set-timezone' '^ +set-local-rtc' 8; }
    tiene fuente && { echo "Del manual (man chrony.conf):"; echo; man_extracto chrony.conf '^ +sourcedir' '^ +[a-z]+ ' 14; }
    { tiene archivos || tiene procesos; } && { echo "Del manual (man limits.conf):"; echo; man_extracto limits.conf '^ +<domain>' '^ +<item>' 22; }
    tiene servicio && { echo "Del manual (man systemd.exec):"; echo; man_extracto systemd.exec '^ +LimitCPU=' '^ +UMask=' 14; }
    return 0
}

solucion() {
    local t
    echo "Una solución (hay otras), adentro de $LAB como root:"
    echo
    for t in "${TAREAS[@]}"; do
        case $t in
            zona)     echo "  timedatectl set-timezone $T_ZONA" ;;
            fuente)   echo "  echo 'server $T_FUENTE iburst' > /etc/chrony/sources.d/sala.sources    # .sources, no .conf" ;;
            archivos) echo "  printf '$T_USR soft nofile $T_SOFT\n$T_USR hard nofile $T_HARD\n' > /etc/security/limits.d/60-sala.conf" ;;
            procesos) echo "  echo '@$T_GRUPO hard nproc $T_NPROC' >> /etc/security/limits.d/60-sala.conf   # con @: un grupo" ;;
            servicio) echo "  systemctl edit app  →  [Service]  LimitNOFILE=$T_SERV"
                      echo "  systemctl daemon-reload && systemctl restart app" ;;
        esac
    done
    echo
    echo "La trampa: TZ es de una shell; sourcedir lee solo *.sources; limits.d se aplica al entrar"
    echo "(y @ es un grupo); un servicio no lee limits.d, y sin restart el proceso sigue con el techo viejo."
}

despues() {
    cat <<EOF
- La hora del kernel va en UTC; la zona son anteojos: timedatectl set-timezone (y /etc/localtime es el enlace).
- chrony: server|pool HOST iburst en /etc/chrony/sources.d/*.sources; chronyc sources / tracking.
- ulimit: blando (el que vale) y duro (el techo). Sin root, el blando sube hasta el duro y nada más.
- limits.d: usuario|@grupo|* soft|hard|- ítem valor. Lo aplica pam_limits al entrar.
- Servicios: LimitNOFILE= (y LimitNPROC=…) en la unidad; daemon-reload y restart.
Para explorar: ulimit -a, limits de core (volcados), TZ=… date, chronyc makestep, systemctl show -p Limit…
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué export TZ=… no cambia la zona del sistema?
¿Por qué chrony ignora un archivo sala.conf en sources.d?
¿Cuándo se aplican los límites de limits.d, y por qué un servicio no los toma?
¿Qué diferencia hay entre el límite blando y el duro?
EOF
}
