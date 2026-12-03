# Átomo: red (calcular redes con prefijos, encontrar un servicio por su puerto, la puerta de enlace,
# y comandos de ip simulados). Spoiler: contiene la solución.

ATOMO_ID="red"
ATOMO_TITULO="Red: direcciones, rutas y puertos"
ATOMO_ACTO="IV"
ATOMO_COMANDOS="ip ss curl"
ATOMO_TIEMPO_BASE=420
ATOMO_REQUIERE="ip ss curl python3"
ATOMO_INSTALAR="sudo apt install iproute2 curl python3"

_IFACES=(eth1 eth2 ens34 ens38 enp0s8)

_a_int() { local IFS=.; local -a o; read -r -a o <<< "$1"; echo $(( (o[0] << 24) + (o[1] << 16) + (o[2] << 8) + o[3] )); }
_a_ip() { echo "$(( ($1 >> 24) & 255 )).$(( ($1 >> 16) & 255 )).$(( ($1 >> 8) & 255 )).$(( $1 & 255 ))"; }
_mascara() { echo $(( (0xFFFFFFFF << (32 - $1)) & 0xFFFFFFFF )); }
_red() { _a_ip $(( $(_a_int "$1") & $(_mascara "$2") )); }
_bcast() { _a_ip $(( ($(_a_int "$1") & $(_mascara "$2")) | (~$(_mascara "$2") & 0xFFFFFFFF) )); }
_hosts() { echo $(( (1 << (32 - $1)) - 2 )); }

_ip_al_azar() {   # → E: una IP privada al azar
    rnd 3
    case $R in
        0) rnd 256; local b=$R; rnd 256; local c=$R; rnd_entre 1 254; E="10.$b.$c.$R" ;;
        1) rnd_entre 16 31; local b=$R; rnd 256; local c=$R; rnd_entre 1 254; E="172.$b.$c.$R" ;;
        2) rnd 256; local c=$R; rnd_entre 1 254; E="192.168.$c.$R" ;;
    esac
}

plan() {
    local -a pool=()
    case $NIVEL in
        0) TAREAS=(red) ;;
        1) TAREAS=(red hosts) ;;
        2) TAREAS=(broadcast misma puerto) ;;
        *) pool=(red broadcast hosts misma puerto gateway sim); tomar pool 3 TAREAS ;;
    esac
    ordenar_tareas red broadcast hosts misma puerto gateway sim
    # prefijo: en nivel 0, múltiplos de 8; después, cualquiera entre 20 y 30
    if (( NIVEL == 0 )); then elegir 8 16 24; else rnd_entre 20 30; E=$R; fi; T_P=$E
    _ip_al_azar; T_IP=$E
    rnd_entre 20 30; T_HP=$R
    # misma red: la segunda IP, a veces en la misma red y a veces en la de al lado
    rnd_entre 22 29; T_MP=$R; _ip_al_azar; T_M1=$E
    local base tam; base=$(( $(_a_int "$T_M1") & $(_mascara "$T_MP") )); tam=$(( 1 << (32 - T_MP) ))
    rnd 2; T_MISMA=$R
    if (( T_MISMA )); then rnd_entre 1 $(( tam - 2 )); T_M2=$(_a_ip $(( base + R )))
    else rnd_entre 1 $(( tam - 2 )); T_M2=$(_a_ip $(( base + tam + R ))); fi
    # el servicio escondido
    rnd_entre 20000 39999; T_PORT=$R
    rnd 900000; T_CLAVE="señal-$(( R + 100000 ))"
    # comandos simulados
    elegir "${_IFACES[@]}"; T_IF=$E; _ip_al_azar; T_SIP=$E; rnd_entre 22 28; T_SP=$R
    T_SGW=$(_a_ip $(( ($(_a_int "$T_SIP") & $(_mascara "$T_SP")) + 1 )))
    [ "$T_SGW" = "$T_SIP" ] && T_SIP=$(_a_ip $(( $(_a_int "$T_SGW") + 1 )))
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · $T_IP/$T_P · hosts /$T_HP · misma $T_M1 y $T_M2 /$T_MP → $T_MISMA · puerto $T_PORT · sim $T_SIP/$T_SP vía $T_SGW en $T_IF"
}

_gw() { ip -4 route show default 2>/dev/null | awk '{print $3; exit}'; }
_carpeta_faro() { printf '%s' "${TMPDIR:-/tmp}/rogue-faro-$T_PORT"; }

# apaga TODOS los servidores de la mazmorra (los que corren en una carpeta rogue-faro-*), sin
# depender de plan: el motor lo llama al cerrar la sala
_apagar_faros() {
    local p
    for p in $(pgrep -u "$(id -u)" -f 'http.server [0-9]+ --bind 127.0.0.1' 2>/dev/null); do
        readlink "/proc/$p/cwd" 2>/dev/null | grep -q '/rogue-faro-' && kill "$p" 2>/dev/null
    done
    rm -rf "${TMPDIR:-/tmp}"/rogue-faro-* 2>/dev/null
    return 0
}

generar() {
    if tiene puerto; then
        _apagar_faros
        local d; d=$(_carpeta_faro); mkdir -p "$d"
        printf '%s\n' "$T_CLAVE" > "$d/clave.txt"
        printf '<h1>faro</h1>\n' > "$d/index.html"
        # todo el subshell sin terminal ni pipes heredados (si no, el que lo llama espera para siempre)
        ( cd "$d" || exit 1; exec setsid timeout 3600 python3 -m http.server "$T_PORT" --bind 127.0.0.1 ) </dev/null >/dev/null 2>&1 &
        local k
        for (( k = 0; k < 50; k++ )); do
            ss -Htln 2>/dev/null | awk '{print $4}' | grep -q ":$T_PORT\$" && break
            sleep 0.1
        done
    fi
    return 0
}

consigna() {
    local t k=1
    for t in "${TAREAS[@]}"; do
        case $t in
            red)       echo "$k. ¿Cuál es la dirección de RED de $T_IP/$T_P? Escribila en red.txt (sin el prefijo)." ;;
            broadcast) echo "$k. ¿Cuál es la dirección de BROADCAST de $T_IP/$T_P? Escribila en broadcast.txt." ;;
            hosts)     echo "$k. ¿Cuántas máquinas (direcciones usables) entran en una red /$T_HP? Escribí el número en hosts.txt." ;;
            misma)     echo "$k. ¿$T_M1 y $T_M2, las dos con /$T_MP, están en la misma red? Escribí si o no en misma.txt." ;;
            puerto)    echo "$k. En esta máquina hay un servidor web de la mazmorra escuchando en 127.0.0.1, en algún puerto"
                       echo "   entre 20000 y 39999. Escribí el puerto en puerto.txt, y bajá de ese servidor /clave.txt a"
                       echo "   la sala, como clave.txt." ;;
            gateway)   echo "$k. ¿Cuál es la puerta de enlace por defecto de ESTA máquina? Escribila en gw.txt." ;;
            sim)       echo "$k. Escribí en red.sh (con sudo) los comandos temporales para: ponerle $T_SIP/$T_SP a $T_IF, levantar"
                       echo "   $T_IF y poner $T_SGW como puerta de enlace por defecto. (Se revisa simulado: no se cambia nada.)" ;;
        esac
        k=$(( k + 1 ))
    done
}

_leer() { [ -f "$1" ] && head -n1 "$1" | tr -d '\r' | sed 's/^[[:space:]]*//; s/[[:space:]]*$//'; }

verificar() {
    local t r c l dir lev gw
    for t in "${TAREAS[@]}"; do
        case $t in
            red)       inciso "red.txt"; r=$(_leer red.txt); check_eq "red.txt tiene la dirección de red" "$(_red "$T_IP" "$T_P")" "${r%/*}" ;;
            broadcast) inciso "broadcast.txt"; check_eq "broadcast.txt tiene el broadcast" "$(_bcast "$T_IP" "$T_P")" "$(_leer broadcast.txt)" ;;
            hosts)     inciso "hosts.txt"; check_numero "hosts.txt tiene las direcciones usables" hosts.txt "$(_hosts "$T_HP")" ;;
            misma)     inciso "misma.txt"; r=$(_leer misma.txt); r=${r,,}; r=${r/sí/si}
                       check_eq "misma.txt dice si están en la misma red" "$( (( T_MISMA )) && echo si || echo no)" "$r" ;;
            puerto)    inciso "puerto.txt y clave.txt"
                       check_numero "puerto.txt tiene el puerto del servidor" puerto.txt "$T_PORT"
                       check_eq "clave.txt es el archivo del servidor" "$T_CLAVE" "$(_leer clave.txt)" ;;
            gateway)   inciso "gw.txt"; check_eq "gw.txt tiene la puerta de enlace" "$(_gw)" "$(_leer gw.txt)" ;;
            sim)       inciso "red.sh"
                       [ -f red.sh ] || { fail "red.sh tiene los comandos" "un script" "no existe"; continue; }
                       dir=0; lev=0; gw=0
                       while IFS=$'\t' read -r c r; do
                           l=" ${r//$'\t'/ } "
                           [[ $l =~ \ (a|addr|address)\ (add|a)\ $T_SIP/$T_SP\ .*dev\ $T_IF\  ]] && dir=1
                           [[ $l =~ \ (a|addr|address)\ (add|a)\ (dev\ $T_IF\ )$T_SIP/$T_SP\  ]] && dir=1
                           [[ $l =~ \ (l|link)\ set\ (dev\ )?$T_IF\ .*up\  ]] && lev=1
                           [[ $l =~ \ (r|route)\ (add|a|replace)\ default\ via\ $T_SGW\  ]] && gw=1
                       done < <(simular red.sh ip)
                       [ $dir = 1 ] && pass "le pone la dirección a la interfaz" || fail "le pone la dirección a la interfaz" "ip addr add IP/PREFIJO dev INTERFAZ" "no está"
                       [ $lev = 1 ] && pass "levanta la interfaz" || fail "levanta la interfaz" "ip link set INTERFAZ up" "no está"
                       [ $gw = 1 ] && pass "pone la puerta de enlace" || fail "pone la puerta de enlace" "ip route add default via …" "no está" ;;
        esac
    done
}

_resolver_impl() {
    local roto=$1 t p
    for t in "${TAREAS[@]}"; do
        case $t in
            red)       if [ "$roto" = red ]; then echo "$T_IP" | sed 's/\.[0-9]*$/.0/' > red.txt; else _red "$T_IP" "$T_P" > red.txt; fi
                       [ "$roto" = red ] && [ "$(cat red.txt)" = "$(_red "$T_IP" "$T_P")" ] && _bcast "$T_IP" "$T_P" > red.txt ;;
            broadcast) if [ "$roto" = broadcast ]; then _red "$T_IP" "$T_P" > broadcast.txt; else _bcast "$T_IP" "$T_P" > broadcast.txt; fi ;;
            hosts)     if [ "$roto" = hosts ]; then echo $(( 1 << (32 - T_HP) )) > hosts.txt; else _hosts "$T_HP" > hosts.txt; fi ;;
            misma)     if [ "$roto" = misma ]; then (( T_MISMA )) && echo no > misma.txt || echo si > misma.txt
                       elif [ "$(_red "$T_M1" "$T_MP")" = "$(_red "$T_M2" "$T_MP")" ]; then echo si > misma.txt; else echo no > misma.txt; fi ;;
            puerto)    p=$(ss -Htlnp 2>/dev/null | awk '{print $4}' | sed -n 's/^127\.0\.0\.1:\([0-9]*\)$/\1/p' | while read -r x; do (( x >= 20000 && x <= 39999 )) && curl -s --max-time 2 "http://127.0.0.1:$x/clave.txt" | grep -q '^señal-' && echo "$x"; done | head -n1)
                       echo "$p" > puerto.txt
                       if [ "$roto" = puerto ]; then echo "señal-0" > clave.txt; else curl -s --max-time 5 -o clave.txt "http://127.0.0.1:$p/clave.txt"; fi ;;
            gateway)   if [ "$roto" = gateway ]; then ip -4 -o addr show | awk '/ lo /{next} {print $4; exit}' | cut -d/ -f1 > gw.txt; else _gw > gw.txt; fi ;;
            sim)       {
                           echo "sudo ip addr add $T_SIP/$T_SP dev $T_IF"
                           echo "sudo ip link set $T_IF up"
                           [ "$roto" = sim ] || echo "sudo ip route add default via $T_SGW"
                       } > red.sh ;;
        esac
    done
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

limpiar() { _apagar_faros; }

pista1() {
    echo "Una dirección con /P: los primeros P bits son la red y el resto, la máquina."
    { tiene red || tiene broadcast; } && echo "Con un prefijo que no es múltiplo de 8: ¿de cuántas direcciones es cada bloque, y en cuál cae tu IP?"
    tiene hosts && echo "¿Cuántas direcciones quedan con 32 - P bits? ¿Hay alguna que no sea para máquinas?"
    tiene misma && echo "Calculá la red de cada una con el mismo prefijo: ¿coinciden?"
    tiene puerto && echo "¿Qué comando muestra los puertos que están escuchando? ¿Y cuál habla HTTP desde la terminal?"
    tiene gateway && echo "¿Qué ruta se usa para todo lo que no es de tu red?"
    tiene sim && echo "Son tres cosas distintas: la dirección, el estado de la interfaz y la ruta. ¿Qué objeto de ip maneja cada una?"
    return 0
}

pista2() {
    echo "Dónde leer:"
    { tiene red || tiene broadcast || tiene hosts || tiene misma; } && echo "  aula teoria red → parte 2 (los prefijos y la cuenta de los bloques)   ·   man ip-address → /PREFIX"
    tiene puerto && echo "  man ss → /-l   /-t   /-n   ·   man curl → /-o, --output"
    tiene gateway && echo "  man ip-route → /default"
    tiene sim && echo "  man ip-address → /ip address add   ·   man ip-link → /set   ·   man ip-route → /ip route add"
    return 0
}

pista3() {
    echo "Del manual:"
    echo
    { tiene red || tiene broadcast || tiene hosts || tiene misma || tiene gateway; } && man_extracto ip-address '^ +ip address add' '^ +ip address delete' 24
    tiene puerto && { man_opcion ss -l 4; man_opcion ss -t 4; man_opcion ss -n 4; man_opcion curl -o 10; }
    tiene sim && { man_extracto ip-route '^ +ip route add$' '^ +ip route (change|delete)$' 8; man_extracto ip-link '^ +ip link set - ' '^ +ip link show - ' 12; }
    return 0
}

solucion() {
    echo "Una solución (hay otras):"
    echo
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            red)       echo "  /$T_P → bloques de $(( 1 << (32 - T_P) )) direcciones: la red de $T_IP es $(_red "$T_IP" "$T_P")" ;;
            broadcast) echo "  /$T_P: red $(_red "$T_IP" "$T_P") → broadcast $(_bcast "$T_IP" "$T_P") (la última del bloque)" ;;
            hosts)     echo "  2^(32-$T_HP) - 2 = $(_hosts "$T_HP")      # menos la de red y la de broadcast" ;;
            misma)     echo "  redes /$T_MP: $(_red "$T_M1" "$T_MP") y $(_red "$T_M2" "$T_MP") → $( (( T_MISMA )) && echo si || echo no)" ;;
            puerto)    echo "  ss -tln | grep 127.0.0.1      # el que está entre 20000 y 39999: $T_PORT"
                       echo "  curl -s -o clave.txt http://127.0.0.1:$T_PORT/clave.txt" ;;
            gateway)   echo "  ip route show default | awk '{print \$3}' > gw.txt" ;;
            sim)       echo "  sudo ip addr add $T_SIP/$T_SP dev $T_IF"
                       echo "  sudo ip link set $T_IF up"
                       echo "  sudo ip route add default via $T_SGW" ;;
        esac
    done
    echo
    echo "La trampa: con prefijos que no son múltiplo de 8 la red no termina en .0; las usables son 2^n - 2."
}

despues() {
    cat <<EOF
- /P: P bits de red. Bloques de 2^(32-P) direcciones: la primera es la red, la última el broadcast, y
  quedan 2^(32-P) - 2 para máquinas. Máscaras: /24 .0 · /25 .128 · /26 .192 · /27 .224 · /28 .240.
- ip -br a · ip r (default via = puerta de enlace) · ip route get DESTINO.
- ss -tln (TCP escuchando, en números) · -p qué programa · -u UDP.
- curl URL · -o archivo · -I encabezados · -w '%{http_code}'.
- Con root: ip addr add/del · ip link set X up · ip route add default via …; permanente en /etc/netplan.
Para explorar: ip neigh, ss -tn, dig +short, resolvectl status, /etc/services.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué en una red /24 entran 254 máquinas y no 256?
¿Cómo sabe una máquina si un destino está en su red o tiene que ir a la puerta de enlace?
¿Qué diferencia hay entre que un servidor escuche en 127.0.0.1 o en 0.0.0.0?
¿Qué pasa con lo que configurás con ip addr add cuando reiniciás?
EOF
}
