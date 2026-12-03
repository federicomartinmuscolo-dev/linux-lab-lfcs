# Átomo: el servidor ssh (PermitRootLogin, MaxAuthTries contra un agregado viejo, el puerto con
# ssh.socket, AllowGroups sin dejar afuera a la cuenta de administración, Match Address, y un
# agregado roto). Se juega ADENTRO del contenedor lab: cada sala lo restaura a su snapshot limpio.
# Spoiler: contiene la solución.

ATOMO_ID="sshd"
ATOMO_TITULO="el servidor ssh: sshd_config.d, sshd -T y quién entra"
ATOMO_ACTO="VI"
ATOMO_COMANDOS="sshd systemctl usermod ss"
ATOMO_TIEMPO_BASE=540
ATOMO_INSTALAR="(hacé la lección lxd: aula empezar lxd)"
ATOMO_LXD=1

_PUERTOS=(2222 2200 2022 8022 22022)
_GRUPOS=(remoto ssh-ok operaciones soporte-ssh)
_PERSONAS=(ana bruno carla dario elena fede gabi hugo)
# red|una IP de adentro|una IP de afuera
_REDES=("192.168.1.0/24|192.168.1.50|203.0.113.9" "10.20.0.0/16|10.20.4.7|198.51.100.23"
        "172.16.5.0/24|172.16.5.9|192.0.2.44")
# lo que el agregado roto quería decir|cómo quedó escrito
_ROTOS=("X11Forwarding no|X11Forwading no" "X11Forwarding no|X11Forwarding nop"
        "MaxSessions 4|MaxSesions 4" "MaxSessions 4|MaxSessions cuatro")

_campo() { local IFS='|'; local -a p; read -r -a p <<< "$1"; printf '%s' "${p[$2]}"; }

plan() {
    local -a pool=() p
    case $NIVEL in
        0) TAREAS=(raiz) ;;
        1) TAREAS=(raiz intentos) ;;
        2) TAREAS=(puerto grupo) ;;
        *) pool=(raiz intentos puerto grupo match arreglar); tomar pool 3 TAREAS ;;
    esac
    ordenar_tareas raiz intentos puerto grupo match arreglar
    elegir "${_PUERTOS[@]}"; T_PUERTO=$E
    rnd_entre 2 5; T_INTENTOS=$R
    elegir "${_GRUPOS[@]}"; T_GRUPO=$E
    tomar _PERSONAS 2 p; T_MIEMBRO=${p[0]}; T_OTRO=${p[1]}
    elegir "${_REDES[@]}"; T_RED=$E
    elegir "${_ROTOS[@]}"; T_ROTO=$E
    # desde el nivel 1, un agregado viejo (01-viejo.conf) contradice lo que se pide
    T_VIEJO=0; (( NIVEL >= 1 )) && T_VIEJO=1
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · puerto $T_PUERTO · intentos $T_INTENTOS · grupo $T_GRUPO ($T_MIEMBRO) · red $(_campo "$T_RED" 0) · roto: $(_campo "$T_ROTO" 1) · viejo $T_VIEJO"
}

generar() {
    lab_restaurar || { echo "no pude restaurar $LAB" >&2; return 1; }
    en_lab "groupadd $T_GRUPO; useradd -m -s /bin/bash $T_MIEMBRO; useradd -m -s /bin/bash $T_OTRO" >/dev/null 2>&1
    if [ "$T_VIEJO" = 1 ]; then
        en_lab "printf '# heredado del servidor viejo\nPermitRootLogin yes\nMaxAuthTries 10\n' > /etc/ssh/sshd_config.d/01-viejo.conf" >/dev/null 2>&1
    fi
    if tiene arreglar; then
        en_lab "printf '# lo dejó un compañero: no anda\n%s\n' '$(_campo "$T_ROTO" 1)' > /etc/ssh/sshd_config.d/30-compa.conf" >/dev/null 2>&1
    fi
    return 0
}

consigna() {
    local t k=1
    echo "Todo esto se hace ADENTRO del contenedor $LAB, como root:  lxc exec $LAB -- bash"
    echo "Lo tuyo va en /etc/ssh/sshd_config.d/ (sshd_config no se toca). Al terminar, todo aplicado."
    for t in "${TAREAS[@]}"; do
        case $t in
            raiz)     echo "$k. Que root no pueda entrar por ssh de ninguna forma (ni con clave)." ;;
            intentos) echo "$k. Que sshd corte la conexión después de $T_INTENTOS intentos de autenticación fallidos." ;;
            puerto)   echo "$k. Que sshd atienda en el puerto $T_PUERTO, y ya no en el 22 (escuchando de verdad)." ;;
            grupo)    echo "$k. Que solo puedan entrar por ssh los miembros del grupo $T_GRUPO. $T_MIEMBRO tiene que poder;"
                      echo "   $T_OTRO no. Y la cuenta ubuntu, con la que se administra $LAB, no se puede quedar afuera." ;;
            match)    echo "$k. Desde la red $(_campo "$T_RED" 0), que se pueda entrar con contraseña; desde cualquier"
                      echo "   otro lado, solo con clave." ;;
            arreglar) echo "$k. Un compañero dejó /etc/ssh/sshd_config.d/30-compa.conf y sshd ya no acepta la configuración."
                      echo "   Arreglalo para que diga lo que quería decir (la opción y el valor que se adivinan)." ;;
        esac
        k=$(( k + 1 ))
    done
}

_ef() { en_lab "sshd -T ${2:-} 2>/dev/null | grep -i '^$1 ' | cut -d' ' -f2-" 2>/dev/null; }

verificar() {
    local t s g
    inciso "la configuración"
    if en_lab 'sshd -t' >/dev/null 2>&1; then pass "sshd -t no encuentra errores"; else fail "sshd -t no encuentra errores" "nada" "hay un error"; fi
    check_eq "ssh.socket está activo" active "$(en_lab 'systemctl is-active ssh.socket' 2>/dev/null)"
    for t in "${TAREAS[@]}"; do
        case $t in
            raiz)     inciso "root"
                      check_eq "permitrootlogin" no "$(_ef permitrootlogin)" ;;
            intentos) inciso "intentos"
                      check_eq "maxauthtries" "$T_INTENTOS" "$(_ef maxauthtries)" ;;
            puerto)   inciso "el puerto"; s=$(en_lab 'ss -tln' 2>/dev/null)
                      check_eq "sshd -T dice el puerto pedido" "$T_PUERTO" "$(_ef port)"
                      if grep -qE ":$T_PUERTO " <<< "$s"; then pass "escucha de verdad en el puerto pedido"; else fail "escucha de verdad en el puerto pedido" "LISTEN en ese puerto (ss -tln)" "no escucha ahí"; fi
                      if grep -qE ':22 ' <<< "$s"; then fail "ya no escucha en el 22" "el 22 cerrado" "sigue abierto"; else pass "ya no escucha en el 22"; fi ;;
            grupo)    inciso "quién entra"
                      g=" $(_ef allowgroups) "
                      if [[ $g == *" $T_GRUPO "* ]]; then pass "hay una lista de grupos con el pedido"; else fail "hay una lista de grupos con el pedido" "AllowGroups con ese grupo" "no está"; fi
                      if [[ " $(en_lab "id -nG $T_MIEMBRO" 2>/dev/null) " == *" $T_GRUPO "* ]]; then pass "la persona que tiene que poder, puede"; else fail "la persona que tiene que poder, puede" "que esté en el grupo" "no está"; fi
                      if [[ " $(en_lab "id -nG $T_OTRO" 2>/dev/null) " == *" $T_GRUPO "* ]]; then fail "la que no, no" "fuera del grupo" "está adentro"; else pass "la que no, no"; fi
                      s=" $(en_lab 'id -nG ubuntu' 2>/dev/null) "
                      if [[ $s == *" $T_GRUPO "* ]]; then pass "ubuntu no se quedó afuera"; else fail "ubuntu no se quedó afuera" "ubuntu en el grupo" "afuera"; fi
                      if [[ $s == *" sudo "* ]]; then pass "ubuntu conserva sus otros grupos"; else fail "ubuntu conserva sus otros grupos" "sudo, entre otros" "los perdió"; fi ;;
            match)    inciso "la excepción"
                      check_eq "desde adentro de la red, con contraseña" yes "$(_ef passwordauthentication "-C user=ubuntu,host=pc,addr=$(_campo "$T_RED" 1)")"
                      check_eq "desde afuera, solo con clave" no "$(_ef passwordauthentication "-C user=ubuntu,host=pc,addr=$(_campo "$T_RED" 2)")" ;;
            arreglar) inciso "el agregado del compañero"
                      s=$(_campo "$T_ROTO" 0)
                      check_eq "dice lo que quería decir" "${s#* }" "$(_ef "${s%% *}")" ;;
        esac
    done
}

_resolver_impl() {
    local roto=$1 t c="" d=/etc/ssh/sshd_config.d
    # el agregado viejo se saca (el error típico con intentos: escribir en un 99 y dejarlo)
    { tiene raiz || tiene intentos; } && [ "$T_VIEJO" = 1 ] && [ "$roto" != intentos ] && c+="rm -f $d/01-viejo.conf;"
    for t in "${TAREAS[@]}"; do
        case $t in
            raiz)     [ "$roto" = raiz ] && c+="echo 'PermitRootLogin prohibit-password' >> $d/10-sala.conf;" \
                                         || c+="echo 'PermitRootLogin no' >> $d/10-sala.conf;" ;;
            intentos) [ "$roto" = intentos ] && c+="echo 'MaxAuthTries $T_INTENTOS' >> $d/99-sala.conf;" \
                                             || c+="echo 'MaxAuthTries $T_INTENTOS' >> $d/10-sala.conf;" ;;
            grupo)    c+="echo 'AllowGroups $T_GRUPO' >> $d/10-sala.conf; usermod -aG $T_GRUPO $T_MIEMBRO;"
                      [ "$roto" = grupo ] || c+="usermod -aG $T_GRUPO ubuntu;" ;;
            match)    [ "$roto" = match ] && c+="echo 'PasswordAuthentication yes' > $d/05-sala.conf;" \
                                          || c+="printf 'Match Address %s\n    PasswordAuthentication yes\n' '$(_campo "$T_RED" 0)' > $d/90-sala.conf;" ;;
            arreglar) [ "$roto" = arreglar ] && c+="rm -f $d/30-compa.conf;" \
                                             || c+="echo '$(_campo "$T_ROTO" 0)' > $d/30-compa.conf;" ;;
        esac
    done
    if tiene puerto; then
        c+="echo 'Port $T_PUERTO' > $d/20-puerto.conf;"
        [ "$roto" = puerto ] && c+="systemctl reload ssh;" || c+="systemctl daemon-reload; systemctl restart ssh.socket;"
    fi
    c+="sshd -t && systemctl reload ssh;"
    en_lab "$c" >/dev/null 2>&1
    return 0
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

pista1() {
    echo "sshd lee los agregados de sshd_config.d en orden, y de cada opción se queda con un solo valor. ¿Cuál?"
    echo "¿Cómo le preguntás a sshd qué valor quedó al final, sin leer los archivos?"
    tiene raiz && echo "PermitRootLogin tiene más de dos valores posibles. ¿Cuál deja entrar a root con clave?"
    tiene intentos && echo "Si escribiste el valor y sshd -T dice otro, ¿quién lo dijo antes que vos?"
    tiene puerto && echo "¿Quién abre de verdad el puerto 22 en Ubuntu? ¿sshd, o systemd?"
    tiene grupo && echo "Una lista de grupos deja afuera a todos los demás. ¿En qué grupos está ubuntu?"
    tiene match && echo "¿Cómo se escribe una excepción que vale solo para algunas conexiones? ¿Y dónde va en el archivo?"
    tiene arreglar && echo "¿Qué dice sshd -t, y en qué archivo y línea?"
    return 0
}

pista2() {
    echo "Dónde leer:"
    echo "  man sshd_config → arriba de todo: 'the first obtained value'   ·   man sshd → /-T"
    tiene raiz && echo "  man sshd_config → /PermitRootLogin"
    tiene intentos && echo "  man sshd_config → /MaxAuthTries"
    tiene puerto && echo "  man sshd_config → /^ +Port   ·   systemctl status ssh.socket   ·   ss -tlnp"
    tiene grupo && echo "  man sshd_config → /AllowGroups   ·   man usermod → /-a, --append"
    tiene match && echo "  man sshd_config → /^ +Match   ·   man sshd → /-C connection_spec"
    tiene arreglar && echo "  sshd -t   ·   man sshd_config → /X11Forwarding   /MaxSessions"
    return 0
}

pista3() {
    echo "Del manual (man sshd_config):"
    echo
    man_extracto sshd_config '^DESCRIPTION' '^ +AcceptEnv' 9
    tiene raiz && man_extracto sshd_config '^ +PermitRootLogin' '^ +PermitTTY' 12
    tiene intentos && man_extracto sshd_config '^ +MaxAuthTries' '^ +MaxSessions' 6
    tiene puerto && man_extracto sshd_config '^ +Port ' '^ +PrintLastLog' 6
    tiene grupo && man_extracto sshd_config '^ +AllowGroups' '^ +AllowStreamLocalForwarding' 10
    tiene match && man_extracto sshd_config '^ +Match ' '^ +MaxAuthTries' 14
    tiene arreglar && man_extracto sshd_config '^ +X11Forwarding' '^ +X11UseLocalhost' 6
    return 0
}

solucion() {
    local t d=/etc/ssh/sshd_config.d
    echo "Una solución (hay otras), adentro de $LAB como root:"
    echo
    { tiene raiz || tiene intentos; } && [ "$T_VIEJO" = 1 ] && echo "  rm $d/01-viejo.conf          # se lee primero, y el primero gana"
    for t in "${TAREAS[@]}"; do
        case $t in
            raiz)     echo "  echo 'PermitRootLogin no' >> $d/10-sala.conf" ;;
            intentos) echo "  echo 'MaxAuthTries $T_INTENTOS' >> $d/10-sala.conf" ;;
            puerto)   echo "  echo 'Port $T_PUERTO' > $d/20-puerto.conf"
                      echo "  systemctl daemon-reload && systemctl restart ssh.socket     # el puerto lo abre el socket" ;;
            grupo)    echo "  echo 'AllowGroups $T_GRUPO' >> $d/10-sala.conf"
                      echo "  usermod -aG $T_GRUPO $T_MIEMBRO && usermod -aG $T_GRUPO ubuntu   # con -a: conserva sudo" ;;
            match)    echo "  printf 'Match Address $(_campo "$T_RED" 0)\n    PasswordAuthentication yes\n' > $d/90-sala.conf"
                      echo "  sshd -T -C user=ubuntu,host=pc,addr=$(_campo "$T_RED" 1) | grep ^passwordauth    # yes" ;;
            arreglar) echo "  echo '$(_campo "$T_ROTO" 0)' > $d/30-compa.conf      # estaba: $(_campo "$T_ROTO" 1)" ;;
        esac
    done
    echo "  sshd -t && systemctl reload ssh"
    echo
    echo "La trampa: el primero gana (un 99 o una línea vieja más arriba); el Port se aplica con ssh.socket;"
    echo "una lista de grupos deja afuera a quien no está, tu cuenta incluida."
}

despues() {
    cat <<EOF
- Lo tuyo en /etc/ssh/sshd_config.d/NN-nombre.conf. De cada opción vale el PRIMER valor leído.
- sshd -T: lo que aplica. sshd -T -C user=U,host=H,addr=IP: lo que aplicaría a esa conexión.
- sshd -t antes de systemctl reload ssh. El Port, en Ubuntu: daemon-reload y restart ssh.socket.
- AllowGroups/AllowUsers son listas blancas; DenyUsers/DenyGroups, negras. Match al final del archivo.
- Lo mínimo en un servidor: PermitRootLogin no, PasswordAuthentication no, y una lista de quién entra.
Para explorar: ClientAliveInterval, LoginGraceTime, ListenAddress, Banner, journalctl -u ssh -f.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué una opción en 99-mio.conf puede no hacer nada?
¿Por qué cambiar el Port con reload no alcanza en Ubuntu?
¿Qué revisás antes de aplicar un AllowGroups?
¿Por qué un Match va al final del archivo?
EOF
}
