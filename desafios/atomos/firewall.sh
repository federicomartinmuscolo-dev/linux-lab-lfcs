# Átomo: el firewall (ufw: encender sin quedarse afuera, abrir a todos, abrir a una sola IP, cerrar una
# regla vieja; o nftables a mano: descartar un puerto, la excepción en su lugar y que dure al reiniciar).
# Se juega ADENTRO del contenedor lab: cada sala lo restaura a su snapshot limpio y levanta servidores
# web de prueba; el verificador prueba de verdad, con conexiones desde la VM. Spoiler: contiene la solución.

ATOMO_ID="firewall"
ATOMO_TITULO="el firewall: ufw y nftables, probado desde afuera"
ATOMO_ACTO="VI"
ATOMO_COMANDOS="ufw nft systemctl"
ATOMO_TIEMPO_BASE=540
ATOMO_INSTALAR="(hacé la lección lxd: aula empezar lxd)"
ATOMO_LXD=1

_PUERTOS=(8080 8081 8443 9090 9100 5000 3000 7000)

plan() {
    local -a pool=() p
    case $NIVEL in
        0) TAREAS=(encender) ;;
        1) TAREAS=(encender publico) ;;
        2) TAREAS=(encender privado cerrar) ;;
        *) rnd 2
           if [ "$R" = 0 ]; then pool=(publico privado cerrar); tomar pool 2 TAREAS; TAREAS+=(encender)
           else TAREAS=(bloquear excepcion persistir); fi ;;
    esac
    ordenar_tareas encender publico privado cerrar bloquear excepcion persistir
    tomar _PUERTOS 3 p; T_P1=${p[0]}; T_P2=${p[1]}; T_P3=${p[2]}
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · público $T_P1 · privado/bloqueado $T_P2 · viejo $T_P3"
}

_servidores() {
    en_lab "mkdir -p /srv/web && echo 'hola desde lab' > /srv/web/index.html
        for p in $T_P1 $T_P2 $T_P3; do setsid python3 -m http.server \$p --directory /srv/web </dev/null >/dev/null 2>&1 & done
        sleep 1" >/dev/null 2>&1
}

generar() {
    lab_restaurar || { echo "no pude restaurar $LAB" >&2; return 1; }
    _servidores
    tiene cerrar && en_lab "ufw allow $T_P3/tcp" >/dev/null 2>&1
    return 0
}

consigna() {
    local t k=1
    echo "Todo esto se hace ADENTRO del contenedor $LAB, como root:  lxc exec $LAB -- bash"
    echo "En $LAB atienden servidores web de prueba; los vas a probar desde tu VM (curl --max-time 3)."
    echo "\"Tu VM\" es su IP del lado de $LAB: la puerta de enlace de $LAB (ip route, adentro)."
    for t in "${TAREAS[@]}"; do
        case $t in
            encender)   echo "$k. Encendé el firewall con ufw: lo que entra, negado; lo que sale, permitido. ssh (22) tiene"
                        echo "   que seguir llegando." ;;
            publico)    echo "$k. Que al servidor del puerto $T_P1/tcp pueda llegar cualquiera." ;;
            privado)    echo "$k. Que al servidor del puerto $T_P2/tcp pueda llegar SOLO tu VM." ;;
            cerrar)     echo "$k. Hay una regla vieja que abre el puerto $T_P3/tcp: ese servicio ya no se usa. Que no llegue nadie."
                        echo "   No toques las demás reglas." ;;
            bloquear)   echo "$k. Sin ufw, con nft: que las conexiones al $T_P2/tcp se descarten en silencio (sin avisar)." ;;
            excepcion)  echo "$k. Pero tu VM sí tiene que llegar al $T_P2/tcp (y nadie más). El $T_P1 queda abierto." ;;
            persistir)  echo "$k. Que todo eso siga después de reiniciar: /etc/nftables.conf y el servicio que lo carga." ;;
        esac
        k=$(( k + 1 ))
    done
}

_ip() { local r; r=$(lxc list "$LAB" -c 4 -f csv 2>/dev/null); echo "${r%% *}"; }
_llega() { curl -s --max-time 3 "http://$(_ip):$1/" >/dev/null 2>&1 && echo sí || echo no; }
_ssh_llega() { timeout 4 bash -c "</dev/tcp/$(_ip)/22" 2>/dev/null && echo sí || echo no; }

verificar() {
    local t v s
    for t in "${TAREAS[@]}"; do
        case $t in
            encender)  inciso "ufw"; v=$(en_lab 'ufw status verbose' 2>/dev/null)
                       if grep -q '^Status: active' <<< "$v"; then pass "ufw está activo"; else fail "ufw está activo" "Status: active" "inactivo"; fi
                       if grep -q 'deny (incoming)' <<< "$v"; then pass "lo que entra, negado"; else fail "lo que entra, negado" "deny (incoming)" "otra política"; fi
                       if grep -q 'allow (outgoing)' <<< "$v"; then pass "lo que sale, permitido"; else fail "lo que sale, permitido" "allow (outgoing)" "otra política"; fi
                       check_eq "ssh sigue llegando desde tu VM" sí "$(_ssh_llega)" ;;
            publico)   inciso "el $T_P1"; check_eq "desde tu VM llegás" sí "$(_llega "$T_P1")"
                       s=$(en_lab 'ufw status' 2>/dev/null | grep -E "^$T_P1(/tcp)? ")
                       if grep -q 'Anywhere' <<< "$s"; then pass "abierto para cualquiera"; else fail "abierto para cualquiera" "ALLOW desde Anywhere" "${s:-sin regla}"; fi ;;
            privado)   inciso "el $T_P2"; check_eq "desde tu VM llegás" sí "$(_llega "$T_P2")"
                       s=$(en_lab 'ufw status' 2>/dev/null | grep -E "^$T_P2(/tcp)? ")
                       if [ -n "$s" ] && ! grep -q 'Anywhere' <<< "$s"; then pass "abierto solo para una IP"; else fail "abierto solo para una IP" "ALLOW desde la IP de tu VM" "${s:-sin regla}"; fi ;;
            cerrar)    inciso "el $T_P3"; check_eq "ya no llega nadie" no "$(_llega "$T_P3")"
                       if en_lab 'ufw status' 2>/dev/null | grep -qE "^$T_P3(/tcp)? .*ALLOW"; then fail "sin la regla vieja" "borrada" "sigue (o hay otra que la contradice)"; else pass "sin la regla vieja"; fi ;;
            bloquear)  inciso "el $T_P2, con nft"
                       check_eq "ufw no se usó" inactive "$(en_lab 'ufw status' 2>/dev/null | head -n1 | cut -d' ' -f2)"
                       if en_lab 'nft list ruleset' 2>/dev/null | grep -qE "tcp dport $T_P2 .*drop"; then pass "una regla lo descarta en silencio (drop)"; else fail "una regla lo descarta en silencio (drop)" "tcp dport … drop" "no hay (¿reject?)"; fi
                       tiene excepcion || check_eq "desde tu VM ya no llega" no "$(_llega "$T_P2")"
                       check_eq "el $T_P1 sigue abierto" sí "$(_llega "$T_P1")" ;;
            excepcion) inciso "la excepción"; check_eq "tu VM llega al $T_P2" sí "$(_llega "$T_P2")" ;;
            persistir) inciso "después de reiniciar"
                       check_eq "el servicio nftables está habilitado" enabled "$(en_lab 'systemctl is-enabled nftables' 2>/dev/null)"
                       if en_lab 'nft -c -f /etc/nftables.conf' >/dev/null 2>&1; then pass "nftables.conf es válido"; else fail "nftables.conf es válido" "nft -c sin errores" "tiene errores"; fi
                       if en_lab "grep -qE 'tcp dport $T_P2 .*drop' /etc/nftables.conf" 2>/dev/null; then pass "nftables.conf tiene el drop"; else fail "nftables.conf tiene el drop" "la regla guardada" "no está"; fi
                       if en_lab "grep -qE 'saddr .*tcp dport $T_P2 .*accept' /etc/nftables.conf" 2>/dev/null; then pass "y la excepción"; else fail "y la excepción" "la regla guardada" "no está"; fi ;;
        esac
    done
}

_resolver_impl() {
    local roto=$1 t c="" vm='$(ip route show default | cut -d" " -f3)'
    for t in "${TAREAS[@]}"; do
        case $t in
            encender)  [ "$roto" = encender ] || c+="ufw allow 22/tcp;"
                       c+="ufw default deny incoming; ufw default allow outgoing; ufw --force enable;" ;;
            publico)   [ "$roto" = publico ] && c+="ufw allow $T_P1/udp;" || c+="ufw allow $T_P1/tcp;" ;;
            privado)   [ "$roto" = privado ] && c+="ufw allow $T_P2/tcp;" || c+="ufw allow from $vm to any port $T_P2 proto tcp;" ;;
            cerrar)    [ "$roto" = cerrar ] && c+="ufw deny $T_P3/tcp;" || c+="ufw --force delete allow $T_P3/tcp;" ;;
            bloquear)  c+="nft add table inet filtro; nft add chain inet filtro entrada '{ type filter hook input priority 0; policy accept; }';"
                       [ "$roto" = bloquear ] && c+="nft add rule inet filtro entrada tcp dport $T_P2 reject;" \
                                              || c+="nft add rule inet filtro entrada tcp dport $T_P2 counter drop;" ;;
            excepcion) [ "$roto" = excepcion ] && c+="nft add rule inet filtro entrada ip saddr $vm tcp dport $T_P2 accept;" \
                                               || c+="nft insert rule inet filtro entrada ip saddr $vm tcp dport $T_P2 accept;" ;;
            persistir) c+="echo 'flush ruleset' > /etc/nftables.conf; nft list ruleset >> /etc/nftables.conf;"
                       [ "$roto" = persistir ] || c+="systemctl enable nftables;" ;;
        esac
    done
    en_lab "$c" >/dev/null 2>&1
    return 0
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

pista1() {
    echo "Un firewall lee las reglas en orden; la primera que coincide decide, y si ninguna, la política."
    tiene encender && echo "Si encendés el firewall negando lo que entra, ¿qué pasa con la conexión de ssh? ¿Qué va primero?"
    tiene publico && echo "¿Por qué protocolo atiende un servidor web?"
    tiene privado && echo "¿Cómo se escribe una regla que solo coincide si la conexión viene de UNA IP?"
    tiene cerrar && echo "¿Alcanza con agregar una regla que niegue, si la vieja que permite está antes?"
    tiene bloquear && echo "¿Qué acción descarta sin avisar, y cuál avisa? ¿Dónde va la regla: tabla, cadena, hook?"
    tiene excepcion && echo "Si la excepción queda DETRÁS del drop, ¿llega a decidir algo?"
    tiene persistir && echo "Lo que hacés con nft vive en el kernel. ¿Qué lo vuelve a cargar al arrancar?"
    return 0
}

pista2() {
    echo "Dónde leer (adentro de $LAB):"
    { tiene encender || tiene publico || tiene privado || tiene cerrar; } && echo "  man ufw → /^ +default   /^ +allow   /from   /delete   y EXAMPLES"
    { tiene bloquear || tiene excepcion; } && echo "  man nft → /^ +ADD, CHANGE, CREATE   (insert)   /^STATEMENTS   (drop, reject)"
    tiene persistir && echo "  man nft → /-c, --check   ·   systemctl cat nftables (qué archivo lee)"
    return 0
}

pista3() {
    { tiene encender || tiene publico || tiene privado || tiene cerrar; } && { echo "Del manual (man ufw):"; echo; man_extracto ufw '^ +ufw allow from' '^ +ufw deny' 12; }
    { tiene bloquear || tiene excepcion || tiene persistir; } && { echo "Del manual (man nft):"; echo; man_extracto nft '^ +add rule' '^ +delete rule' 14; }
    tiene persistir && man_opcion nft -c 4
    return 0
}

solucion() {
    local t
    echo "Una solución (hay otras), adentro de $LAB como root (VM = ip route show default, la de via):"
    echo
    for t in "${TAREAS[@]}"; do
        case $t in
            encender)  echo "  ufw allow 22/tcp                      # ANTES de enable"
                       echo "  ufw default deny incoming && ufw default allow outgoing && ufw enable" ;;
            publico)   echo "  ufw allow $T_P1/tcp" ;;
            privado)   echo "  ufw allow from VM to any port $T_P2 proto tcp" ;;
            cerrar)    echo "  ufw delete allow $T_P3/tcp              # (ufw deny no alcanza: el allow viejo va antes)" ;;
            bloquear)  echo "  nft add table inet filtro"
                       echo "  nft add chain inet filtro entrada '{ type filter hook input priority 0; policy accept; }'"
                       echo "  nft add rule inet filtro entrada tcp dport $T_P2 counter drop" ;;
            excepcion) echo "  nft insert rule inet filtro entrada ip saddr VM tcp dport $T_P2 accept   # insert: antes del drop" ;;
            persistir) echo "  echo 'flush ruleset' > /etc/nftables.conf && nft list ruleset >> /etc/nftables.conf"
                       echo "  nft -c -f /etc/nftables.conf && systemctl enable nftables" ;;
        esac
    done
    echo
    echo "La trampa: ssh antes de enable; la primera regla que coincide decide (deny después de allow no"
    echo "cierra; accept después de drop no abre); drop es silencioso, reject avisa; sin enable no dura."
}

despues() {
    cat <<EOF
- Reglas en orden, la primera que coincide decide; si ninguna, la política. Lo de un servidor: negar lo que entra.
- ufw: allow 22/tcp ANTES de enable · allow from IP to any port N proto tcp · status numbered · delete.
- nft: tabla (inet) → cadena (hook input, policy) → reglas. add al final, insert al principio, -a para handles.
- drop: timeout del otro lado. reject: refused al instante. counter: qué regla le pega.
- Que dure: ufw enable ya lo deja; con nft, /etc/nftables.conf (con flush ruleset) y systemctl enable nftables.
Para explorar: ufw limit (contra fuerza bruta), ufw logging, nft ct state established,related, sets { 80, 443 }.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué ufw allow 22/tcp va antes de ufw enable?
¿Por qué un ufw deny no cierra un puerto que una regla vieja abre?
¿Qué ve del otro lado un curl contra un drop, y contra un reject?
¿Por qué una excepción agregada con nft add puede no funcionar?
EOF
}
