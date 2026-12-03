# Átomo: kernel y NAT (parámetros con sysctl que duran, contra un archivo viejo que los pisa;
# redirección de puertos y masquerade con nftables, que duran). Se juega ADENTRO del contenedor lab:
# cada sala lo restaura; el verificador REINICIA lab y prueba desde la VM. Spoiler: contiene la solución.

ATOMO_ID="kernel-red"
ATOMO_TITULO="kernel y NAT: sysctl.d y nftables, después de reiniciar"
ATOMO_ACTO="VI"
ATOMO_COMANDOS="sysctl nft systemctl"
ATOMO_TIEMPO_BASE=540
ATOMO_INSTALAR="(hacé la lección lxd: aula empezar lxd)"
ATOMO_LXD=1

_PUBLICOS=(80 81 8000 8888)
_APPS=(8080 8081 9000 5000)
_SOMAX=(512 1024 2048 3000)

plan() {
    local -a pool=()
    case $NIVEL in
        0) TAREAS=(ping) ;;
        1) TAREAS=(ping somax) ;;
        2) TAREAS=(redirigir) ;;
        *) pool=(ping somax redirigir masquerade); tomar pool 3 TAREAS ;;
    esac
    ordenar_tareas ping somax redirigir masquerade
    elegir "${_PUBLICOS[@]}"; T_PUB=$E
    elegir "${_APPS[@]}"; T_APP=$E
    elegir "${_SOMAX[@]}"; T_SOMAX=$E
    # desde el nivel 1, un archivo viejo de sysctl.d (que se lee después) deshace lo del ping
    T_VIEJO=0; (( NIVEL >= 1 )) && T_VIEJO=1
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · público $T_PUB → app $T_APP · somaxconn $T_SOMAX · viejo $T_VIEJO"
}

_app() {
    en_lab "mkdir -p /srv/app && echo 'hola desde la app' > /srv/app/index.html
        setsid python3 -m http.server $T_APP --directory /srv/app </dev/null >/dev/null 2>&1 &
        sleep 1" >/dev/null 2>&1
}

generar() {
    lab_restaurar || { echo "no pude restaurar $LAB" >&2; return 1; }
    _app
    [ "$T_VIEJO" = 1 ] && en_lab "printf '# heredado\nnet.ipv4.icmp_echo_ignore_all = 0\n' > /etc/sysctl.d/90-viejo.conf" >/dev/null 2>&1
    return 0
}

consigna() {
    local t k=1
    echo "Todo esto se hace ADENTRO del contenedor $LAB, como root:  lxc exec $LAB -- bash"
    echo "Todo tiene que quedar aplicado ahora Y seguir después de reiniciar: el verificador reinicia $LAB"
    echo "y prueba desde tu VM. (La app de prueba no es un servicio: el verificador la vuelve a levantar.)"
    for t in "${TAREAS[@]}"; do
        case $t in
            ping)       echo "$k. Que $LAB no conteste el ping." ;;
            somax)      echo "$k. Que net.core.somaxconn valga $T_SOMAX." ;;
            redirigir)  echo "$k. La app atiende en el $T_APP/tcp. Que desde afuera también se llegue a ella por el $T_PUB/tcp." ;;
            masquerade) echo "$k. $LAB va a hacer de router: que reenvíe paquetes, y que lo que salga por eth0 salga con su IP." ;;
        esac
        k=$(( k + 1 ))
    done
}

_ip() { lab_ip; }

verificar() {
    local t n
    inciso "reinicio"
    lab_reiniciar
    _app
    pass "$LAB volvió a arrancar"
    for t in "${TAREAS[@]}"; do
        case $t in
            ping)       inciso "el ping"
                        check_eq "net.ipv4.icmp_echo_ignore_all" 1 "$(en_lab 'sysctl -n net.ipv4.icmp_echo_ignore_all' 2>/dev/null)"
                        if ping -c 1 -W 2 "$(_ip)" >/dev/null 2>&1; then fail "desde tu VM, no contesta" "100% packet loss" "contesta"; else pass "desde tu VM, no contesta"; fi ;;
            somax)      inciso "somaxconn"
                        check_eq "net.core.somaxconn" "$T_SOMAX" "$(en_lab 'sysctl -n net.core.somaxconn' 2>/dev/null)" ;;
            redirigir)  inciso "la redirección"
                        if curl -s --max-time 3 "http://$(_ip):$T_PUB/" 2>/dev/null | grep -q 'hola desde la app'; then pass "desde tu VM, el puerto público llega a la app"; else fail "desde tu VM, el puerto público llega a la app" "la página de la app" "nada"; fi ;;
            masquerade) inciso "el router"
                        check_eq "net.ipv4.ip_forward" 1 "$(en_lab 'sysctl -n net.ipv4.ip_forward' 2>/dev/null)"
                        if en_lab 'grep -rqE "^ *net\.ipv4\.ip_forward *= *1" /etc/sysctl.d /etc/sysctl.conf' 2>/dev/null; then pass "ip_forward está en un archivo"; else fail "ip_forward está en un archivo" "net.ipv4.ip_forward = 1 en /etc/sysctl.d" "no está (hoy viene en 1, pero no es tuyo)"; fi
                        n=$(en_lab 'nft list ruleset' 2>/dev/null)
                        if grep -qE 'type nat hook postrouting' <<< "$n" && grep -qE 'oifname "eth0" masquerade' <<< "$n"; then pass "masquerade al salir por eth0"; else fail "masquerade al salir por eth0" "una cadena nat en postrouting con masquerade" "no está"; fi ;;
        esac
    done
}

_resolver_impl() {
    local roto=$1 c="" s=/etc/sysctl.d/60-sala.conf nat=0
    [ "$T_VIEJO" = 1 ] && tiene ping && [ "$roto" != ping ] && c+="rm -f /etc/sysctl.d/90-viejo.conf;"
    if tiene ping; then
        [ "$roto" = ping ] && c+="sysctl -qw net.ipv4.icmp_echo_ignore_all=1;" || c+="echo 'net.ipv4.icmp_echo_ignore_all = 1' >> $s;"
    fi
    if tiene somax; then
        [ "$roto" = somax ] && c+="sysctl -qw net.core.somaxconn=$T_SOMAX;" || c+="echo 'net.core.somaxconn = $T_SOMAX' >> $s;"
    fi
    if tiene masquerade; then
        [ "$roto" = masquerade ] && c+="sysctl -qw net.ipv4.ip_forward=1;" || c+="echo 'net.ipv4.ip_forward = 1' >> $s;"
    fi
    c+="[ -f $s ] && sysctl -q --system;"
    if tiene redirigir || tiene masquerade; then
        c+="nft add table ip nat;"
        tiene redirigir && c+="nft add chain ip nat previa '{ type nat hook prerouting priority dstnat; }'; nft add rule ip nat previa tcp dport $T_PUB redirect to :$T_APP;"
        tiene masquerade && c+="nft add chain ip nat salida '{ type nat hook postrouting priority srcnat; }'; nft add rule ip nat salida oifname eth0 masquerade;"
        # el error típico con la redirección: funciona, pero no se guarda
        [ "$roto" = redirigir ] || c+="echo 'flush ruleset' > /etc/nftables.conf; nft list ruleset >> /etc/nftables.conf; systemctl enable -q nftables;"
    fi
    en_lab "$c" >/dev/null 2>&1
    return 0
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

pista1() {
    echo "sysctl -w cambia el kernel AHORA. ¿Qué lo vuelve a poner al arrancar?"
    tiene ping && echo "¿Qué parámetro hace que el kernel ignore el ping? ¿Algún otro archivo dice lo contrario, y se lee después?"
    tiene somax && echo "¿Cómo se llama el archivo donde va un parámetro para siempre, y con qué se aplica sin reiniciar?"
    tiene redirigir && echo "¿En qué punto del camino se cambia el DESTINO de un paquete? ¿Y cómo lo probás, desde adentro o desde afuera?"
    tiene masquerade && echo "Un router necesita dos cosas: que el kernel reenvíe, y cambiar el ORIGEN al salir. ¿Dónde va cada una?"
    { tiene redirigir || tiene masquerade; } && echo "Las reglas de nft viven en el kernel. ¿Qué las vuelve a cargar al arrancar?"
    return 0
}

pista2() {
    echo "Dónde leer (adentro de $LAB):"
    echo "  man sysctl → /--system   ·   man sysctl.d → /CONFIGURATION DIRECTORIES AND PRECEDENCE"
    { tiene redirigir || tiene masquerade; } && echo "  man nft → /^NAT STATEMENTS   (redirect, masquerade)   ·   systemctl cat nftables"
    return 0
}

pista3() {
    echo "Del manual (man sysctl.d):"
    echo
    man_extracto sysctl.d '^CONFIGURATION DIRECTORIES AND PRECEDENCE' '^CONFIGURATION FORMAT|^EXAMPLES' 14
    { tiene redirigir || tiene masquerade; } && { echo "Del manual (man nft):"; echo; man_extracto nft '^NAT STATEMENTS' '^TPROXY STATEMENT' 16; }
    return 0
}

solucion() {
    echo "Una solución (hay otras), adentro de $LAB como root:"
    echo
    [ "$T_VIEJO" = 1 ] && tiene ping && echo "  rm /etc/sysctl.d/90-viejo.conf           # se lee después: el último gana"
    tiene ping && echo "  echo 'net.ipv4.icmp_echo_ignore_all = 1' >> /etc/sysctl.d/60-sala.conf"
    tiene somax && echo "  echo 'net.core.somaxconn = $T_SOMAX' >> /etc/sysctl.d/60-sala.conf"
    tiene masquerade && echo "  echo 'net.ipv4.ip_forward = 1' >> /etc/sysctl.d/60-sala.conf"
    echo "  sysctl --system"
    if tiene redirigir || tiene masquerade; then
        echo "  nft add table ip nat"
        tiene redirigir && echo "  nft add chain ip nat previa '{ type nat hook prerouting priority dstnat; }'" \
                        && echo "  nft add rule ip nat previa tcp dport $T_PUB redirect to :$T_APP"
        tiene masquerade && echo "  nft add chain ip nat salida '{ type nat hook postrouting priority srcnat; }'" \
                         && echo "  nft add rule ip nat salida oifname eth0 masquerade"
        echo "  echo 'flush ruleset' > /etc/nftables.conf && nft list ruleset >> /etc/nftables.conf"
        echo "  systemctl enable nftables"
    fi
    echo
    echo "La trampa: -w no dura; en sysctl.d el último archivo gana; las reglas de nft no duran sin"
    echo "nftables.conf y enable; y el NAT se prueba desde afuera."
}

despues() {
    cat <<EOF
- /proc/sys/a/b/c = sysctl a.b.c. -w: ahora. /etc/sysctl.d/NN.conf + sysctl --system: para siempre.
- En sysctl.d el ÚLTIMO archivo gana (al revés que sshd_config.d). sysctl --system muestra el orden.
- En un contenedor, net.* es suyo; vm.* y kernel.* son del kernel compartido (permission denied).
- NAT: prerouting cambia el destino (redirect, dnat); postrouting, el origen (masquerade, snat).
- Lo local no pasa por prerouting: el NAT se prueba desde afuera.
Para explorar: dnat to IP:PUERTO, snat to IP, nft list ruleset -a, sysctl -a | grep forward.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué un sysctl -w no sobrevive a un reinicio?
¿Qué archivo de /etc/sysctl.d gana si dos hablan del mismo parámetro?
¿Por qué una redirección de puertos no se ve con ss -tln?
¿Qué dos cosas tienen que durar para que lab siga siendo router después de reiniciar?
EOF
}
