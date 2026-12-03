# Átomo: cuentas con root (useradd, usermod -aG, gpasswd -d, chage, usermod -L, nologin, userdel -r,
# cuentas de sistema, groupadd -g). Se juega ADENTRO del contenedor lab: cada sala lo restaura
# a su snapshot limpio y arma el escenario. Spoiler: contiene la solución.

ATOMO_ID="cuentas"
ATOMO_TITULO="Cuentas con root: usuarios y grupos de verdad"
ATOMO_ACTO="V"
ATOMO_COMANDOS="useradd usermod chage gpasswd groupadd userdel"
ATOMO_TIEMPO_BASE=420
ATOMO_INSTALAR="(hacé la lección lxd: aula empezar lxd)"
ATOMO_LXD=1

_PERSONAS=(ana bruno carla dario elena fede gabi hugo ines juan lara marcos nora pablo)
_GRUPOS=(devs web soporte ventas auditoria backup-ops redes)
_SHELLS=(/bin/bash /bin/bash /bin/zsh /bin/sh)

plan() {
    local -a pool=() p g
    case $NIVEL in
        0) TAREAS=(crear) ;;
        1) TAREAS=(crear sumar) ;;
        2) TAREAS=(sumar sacar vencer) ;;
        *) pool=(crear sumar sacar vencer bloquear nologin borrar sistema grupo); tomar pool 3 TAREAS ;;
    esac
    ordenar_tareas grupo crear sumar sacar vencer bloquear nologin borrar sistema
    tomar _PERSONAS 7 p; tomar _GRUPOS 4 g
    T_NUEVO=${p[0]}; T_SUMA=${p[1]}; T_SACA=${p[2]}; T_VENCE=${p[3]}; T_BLOQ=${p[4]}; T_NOLOG=${p[5]}; T_BORRA=${p[6]}
    T_G1=${g[0]}; T_G2=${g[1]}; T_G3=${g[2]}; T_GNUEVO=${g[3]}
    elegir "${_SHELLS[@]}"; T_SHELL=$E
    T_CONGRUPOS=$(( NIVEL >= 1 ? 1 : 0 ))
    elegir 30 45 60 90 180; T_MAX=$E; elegir 5 7 10 14; T_AVISO=$E
    rnd 900; T_GID=$(( 3000 + R ))
    elegir backup logs web cola; T_SVC="svc-$E"
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · crear $T_NUEVO ($T_SHELL$( (( T_CONGRUPOS )) && echo ", $T_G1 y $T_G2")) · sumar $T_SUMA a $T_G2 · sacar a $T_SACA de $T_G1 · chage $T_VENCE $T_MAX/$T_AVISO · grupo $T_GNUEVO:$T_GID"
}

generar() {
    lab_restaurar || { echo "no pude restaurar $LAB" >&2; return 1; }
    en_lab "for g in $T_G1 $T_G2 $T_G3; do groupadd \$g; done
        useradd -m -s /bin/bash -G $T_G1 $T_SUMA
        useradd -m -s /bin/bash -G $T_G1,$T_G2 $T_SACA
        useradd -m -s /bin/bash $T_VENCE
        useradd -m -s /bin/bash $T_BLOQ && echo '$T_BLOQ:Clave123!' | chpasswd
        useradd -m -s /bin/bash $T_NOLOG
        useradd -m -s /bin/bash $T_BORRA && echo 'archivos de $T_BORRA' > /home/$T_BORRA/notas.txt" >/dev/null 2>&1
    return 0
}

consigna() {
    local t k=1
    echo "Todo esto se hace ADENTRO del contenedor $LAB, como root:  lxc exec $LAB -- bash"
    for t in "${TAREAS[@]}"; do
        case $t in
            grupo)    echo "$k. Creá el grupo $T_GNUEVO con el GID $T_GID." ;;
            crear)    echo "$k. Creá la cuenta $T_NUEVO, con su carpeta personal y $T_SHELL como shell$( (( T_CONGRUPOS )) && echo ", en los grupos $T_G1 y $T_G2")." ;;
            sumar)    echo "$k. $T_SUMA está en $T_G1. Sumalo también a $T_G2, sin sacarlo de $T_G1." ;;
            sacar)    echo "$k. $T_SACA está en $T_G1 y $T_G2. Sacalo de $T_G1 (que siga en $T_G2)." ;;
            vencer)   echo "$k. La contraseña de $T_VENCE tiene que vencer cada $T_MAX días y avisar $T_AVISO días antes." ;;
            bloquear) echo "$k. Bloqueá la contraseña de $T_BLOQ, sin borrarla (que se pueda desbloquear después)." ;;
            nologin)  echo "$k. $T_NOLOG no tiene que poder entrar al sistema, pero su cuenta y sus archivos se quedan." ;;
            borrar)   echo "$k. Borrá la cuenta $T_BORRA y también su carpeta personal." ;;
            sistema)  echo "$k. Creá la cuenta de sistema $T_SVC para un servicio: UID de sistema, que nadie pueda entrar con ella"
                      echo "   y sin carpeta en /home." ;;
        esac
        k=$(( k + 1 ))
    done
}

_campo_pw() { en_lab "getent passwd '$1' | cut -d: -f$2" 2>/dev/null; }
_secundarios() { en_lab "id -nG '$1' 2>/dev/null | tr ' ' '\n' | grep -vx '$1' | sort | tr '\n' ' '" 2>/dev/null; }
_shadow() { en_lab "getent shadow '$1' | cut -d: -f$2" 2>/dev/null; }
_esperado_grupos() { printf '%s\n' "$@" | sort | tr '\n' ' '; }

verificar() {
    local t u h
    for t in "${TAREAS[@]}"; do
        case $t in
            grupo)    inciso "grupo $T_GNUEVO"; check_eq "$T_GNUEVO existe con el GID pedido" "$T_GID" "$(en_lab "getent group $T_GNUEVO | cut -d: -f3" 2>/dev/null)" ;;
            crear)    inciso "cuenta $T_NUEVO"
                      check_eq "$T_NUEVO tiene la shell pedida" "$T_SHELL" "$(_campo_pw "$T_NUEVO" 7)"
                      if en_lab "test -d /home/$T_NUEVO && test -e /home/$T_NUEVO/.bashrc" 2>/dev/null; then pass "$T_NUEVO tiene su carpeta personal"
                      else fail "$T_NUEVO tiene su carpeta personal" "/home/$T_NUEVO (con lo de /etc/skel)" "no está"; fi
                      (( T_CONGRUPOS )) && check_eq "$T_NUEVO está en los grupos pedidos" "$(_esperado_grupos "$T_G1" "$T_G2")" "$(_secundarios "$T_NUEVO")" ;;
            sumar)    inciso "$T_SUMA"; check_eq "$T_SUMA está en los dos grupos" "$(_esperado_grupos "$T_G1" "$T_G2")" "$(_secundarios "$T_SUMA")" ;;
            sacar)    inciso "$T_SACA"; check_eq "$T_SACA quedó solo en $T_G2" "$T_G2 " "$(_secundarios "$T_SACA")" ;;
            vencer)   inciso "$T_VENCE"; check_eq "máximo y aviso de la contraseña" "$T_MAX $T_AVISO" "$(_shadow "$T_VENCE" 5) $(_shadow "$T_VENCE" 6)" ;;
            bloquear) inciso "$T_BLOQ"; h=$(_shadow "$T_BLOQ" 2)
                      if [[ $h == '!$'* ]]; then pass "la contraseña de $T_BLOQ está bloqueada (y se puede desbloquear)"
                      else fail "la contraseña de $T_BLOQ está bloqueada (y se puede desbloquear)" "un ! adelante del hash" "${h:0:4}…"; fi ;;
            nologin)  inciso "$T_NOLOG"
                      case $(_campo_pw "$T_NOLOG" 7) in
                          /usr/sbin/nologin|/sbin/nologin|/bin/false|/usr/bin/false) pass "$T_NOLOG no puede entrar" ;;
                          *) fail "$T_NOLOG no puede entrar" "una shell que rechace el ingreso" "$(_campo_pw "$T_NOLOG" 7)" ;;
                      esac
                      if en_lab "test -e /home/$T_NOLOG" 2>/dev/null; then pass "sus archivos siguen"; else fail "sus archivos siguen" "/home/$T_NOLOG" "no está"; fi ;;
            borrar)   inciso "$T_BORRA"
                      check_eq "$T_BORRA ya no existe" "" "$(en_lab "getent passwd $T_BORRA" 2>/dev/null)"
                      if en_lab "test -e /home/$T_BORRA" 2>/dev/null; then fail "su carpeta personal ya no está" "borrada" "sigue ahí"; else pass "su carpeta personal ya no está"; fi ;;
            sistema)  inciso "$T_SVC"; u=$(en_lab "id -u $T_SVC" 2>/dev/null)
                      if [ -n "$u" ] && (( u < 1000 )); then pass "$T_SVC tiene UID de sistema"; else fail "$T_SVC tiene UID de sistema" "menor que 1000" "${u:-no existe}"; fi
                      case $(_campo_pw "$T_SVC" 7) in
                          /usr/sbin/nologin|/sbin/nologin|/bin/false|/usr/bin/false) pass "nadie puede entrar con $T_SVC" ;;
                          *) fail "nadie puede entrar con $T_SVC" "nologin" "$(_campo_pw "$T_SVC" 7)" ;;
                      esac
                      if en_lab "test -e /home/$T_SVC" 2>/dev/null; then fail "$T_SVC no tiene carpeta en /home" "sin /home/$T_SVC" "existe"; else pass "$T_SVC no tiene carpeta en /home"; fi ;;
        esac
    done
}

_resolver_impl() {
    local roto=$1 t c=""
    for t in "${TAREAS[@]}"; do
        case $t in
            grupo)    [ "$roto" = grupo ] && c+="groupadd $T_GNUEVO;" || c+="groupadd -g $T_GID $T_GNUEVO;" ;;
            crear)    local g=""; (( T_CONGRUPOS )) && g="-G $T_G1,$T_G2"
                      [ "$roto" = crear ] && c+="useradd -s $T_SHELL $g $T_NUEVO;" || c+="useradd -m -s $T_SHELL $g $T_NUEVO;" ;;
            sumar)    [ "$roto" = sumar ] && c+="usermod -G $T_G2 $T_SUMA;" || c+="usermod -aG $T_G2 $T_SUMA;" ;;
            sacar)    [ "$roto" = sacar ] && c+="gpasswd -d $T_SACA $T_G2;" || c+="gpasswd -d $T_SACA $T_G1;" ;;
            vencer)   [ "$roto" = vencer ] && c+="chage -M $T_AVISO -W $T_MAX $T_VENCE;" || c+="chage -M $T_MAX -W $T_AVISO $T_VENCE;" ;;
            bloquear) [ "$roto" = bloquear ] && c+="passwd -d $T_BLOQ;" || c+="usermod -L $T_BLOQ;" ;;
            nologin)  [ "$roto" = nologin ] && c+="userdel -r $T_NOLOG;" || c+="usermod -s /usr/sbin/nologin $T_NOLOG;" ;;
            borrar)   [ "$roto" = borrar ] && c+="userdel $T_BORRA;" || c+="userdel -r $T_BORRA;" ;;
            sistema)  [ "$roto" = sistema ] && c+="useradd -s /usr/sbin/nologin -M $T_SVC;" || c+="useradd -r -s /usr/sbin/nologin -M $T_SVC;" ;;
        esac
    done
    en_lab "$c" >/dev/null 2>&1
    return 0
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

pista1() {
    echo "Cada comando escribe en /etc/passwd, /etc/shadow o /etc/group: después de cada uno, mirá qué cambió (id, getent)."
    tiene crear && echo "¿useradd crea la carpeta personal si no se lo pedís? ¿Qué shell pone por defecto?"
    tiene sumar && echo "¿Darle un grupo nuevo a alguien le saca los que ya tenía? Depende de una opción."
    tiene sacar && echo "¿Hay forma de sacar a alguien de UN grupo sin reescribir la lista entera?"
    tiene vencer && echo "¿Qué comando maneja la 'edad' de una contraseña? ¿Qué letra es el máximo y cuál el aviso?"
    tiene bloquear && echo "Bloquear no es borrar: ¿qué marca le pone el sistema al hash para que no coincida?"
    tiene nologin && echo "¿Qué decide si alguien puede abrir una sesión, además de la contraseña?"
    tiene borrar && echo "¿userdel borra también la carpeta personal, o hay que pedírselo?"
    tiene sistema && echo "¿Qué opción de useradd da un UID de sistema? ¿Y cuál evita la carpeta personal?"
    tiene grupo && echo "¿groupadd deja elegir el número del grupo?"
    return 0
}

pista2() {
    echo "Dónde leer (adentro de lab también está man):"
    { tiene crear || tiene sistema; } && echo "  man useradd → /-m, --create-home   /-s, --shell   /-r, --system   /-M"
    { tiene sumar || tiene nologin || tiene bloquear; } && echo "  man usermod → /-a, --append   /-s, --shell   /-L, --lock"
    tiene sacar && echo "  man gpasswd → /-d, --delete"
    tiene vencer && echo "  man chage → /-M   /-W"
    tiene borrar && echo "  man userdel → /-r, --remove"
    tiene grupo && echo "  man groupadd → /-g, --gid"
    return 0
}

pista3() {
    echo "Del manual (man useradd, usermod…):"
    echo
    { tiene crear || tiene sistema; } && { man_opcion useradd -m 6; man_opcion useradd -r 8; }
    { tiene sumar || tiene bloquear || tiene nologin; } && { man_opcion usermod -a 6; man_opcion usermod -L 6; }
    tiene sacar && man_opcion gpasswd -d 4
    tiene vencer && { man_opcion chage -M 6; man_opcion chage -W 4; }
    tiene borrar && man_opcion userdel -r 8
    tiene grupo && man_opcion groupadd -g 6
    return 0
}

solucion() {
    echo "Una solución (hay otras), adentro de $LAB como root:"
    echo
    local t g
    for t in "${TAREAS[@]}"; do
        case $t in
            grupo)    echo "  groupadd -g $T_GID $T_GNUEVO" ;;
            crear)    g=""; (( T_CONGRUPOS )) && g=" -G $T_G1,$T_G2"
                      echo "  useradd -m -s $T_SHELL$g $T_NUEVO        # sin -m, no hay /home/$T_NUEVO" ;;
            sumar)    echo "  usermod -aG $T_G2 $T_SUMA                 # sin -a, sale de $T_G1" ;;
            sacar)    echo "  gpasswd -d $T_SACA $T_G1" ;;
            vencer)   echo "  chage -M $T_MAX -W $T_AVISO $T_VENCE" ;;
            bloquear) echo "  usermod -L $T_BLOQ                       # (o passwd -l): un ! adelante del hash" ;;
            nologin)  echo "  usermod -s /usr/sbin/nologin $T_NOLOG" ;;
            borrar)   echo "  userdel -r $T_BORRA" ;;
            sistema)  echo "  useradd -r -s /usr/sbin/nologin -M $T_SVC" ;;
        esac
    done
    echo
    echo "La trampa: -G sin -a reemplaza; useradd sin -m no crea el home; userdel sin -r deja los archivos."
}

despues() {
    cat <<EOF
- useradd -m -s SHELL [-G a,b] [-c TXT] · useradd -r -s /usr/sbin/nologin -M (cuenta de sistema).
- usermod -aG (sumar) · -G (reemplazar) · -s · -L / -U · -l · -e.   gpasswd -a / -d / -M.
- passwd / chpasswd · passwd -S / -l / -u / -e · chage -M -m -W -E -d (y chage -l para mirar).
- groupadd [-g GID] · groupdel · userdel [-r] (antes: find / -xdev -user USR).
- Todo termina en /etc/passwd, shadow, group: getent e id para comprobar.
Para explorar: useradd -D, /etc/skel, /etc/login.defs, vipw, adduser.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Qué diferencia hay entre usermod -G y usermod -aG?
¿Qué cambia en /etc/shadow cuando bloqueás una contraseña, y por qué se puede desbloquear?
¿Por qué una cuenta de servicio tiene nologin y UID de sistema?
¿Qué les pasa a los archivos de alguien si lo borrás sin -r?
EOF
}
