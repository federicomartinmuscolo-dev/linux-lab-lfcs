# Átomo: la red con netplan (una dirección fija además de DHCP, DNS y dominio, una ruta), en un archivo
# propio con permisos 600, sin tocar el de cloud-init. Se juega ADENTRO del contenedor lab: cada sala lo
# restaura y el verificador REINICIA lab (lo hecho con ip solo no dura). Spoiler: contiene la solución.

ATOMO_ID="netplan"
ATOMO_TITULO="netplan: dirección, DNS y rutas que sobreviven al reinicio"
ATOMO_ACTO="VIII"
ATOMO_COMANDOS="netplan resolvectl ip"
ATOMO_TIEMPO_BASE=480
ATOMO_INSTALAR="(hacé la lección lxd: aula empezar lxd)"
ATOMO_LXD=1

_DNS=(1.1.1.1 9.9.9.9 8.8.8.8)
_DOMINIOS=(lab.local corp.lan aula.test)
_ARCHIVOS=(60-practica 70-fija 80-oficina)

plan() {
    case $NIVEL in
        0) TAREAS=(dir) ;;
        1) TAREAS=(dir dns) ;;
        2) TAREAS=(dir ruta) ;;
        *) TAREAS=(dir dns ruta) ;;
    esac
    ordenar_tareas dir dns ruta
    rnd 200; T_RED=192.168.$(( R + 20 ))
    rnd 50; T_IP=$T_RED.$(( R + 10 ))     # .10–.59: el router .1 queda en la misma subred aun con /26
    elegir 24 25 26; T_PREF=$E
    elegir "${_DNS[@]}"; T_DNS=$E
    elegir "${_DOMINIOS[@]}"; T_DOM=$E
    elegir "${_ARCHIVOS[@]}"; T_ARCH=/etc/netplan/$E.yaml
    rnd 200; T_DESTINO=10.$(( R + 20 )).0.0/16
    T_VIA=$T_RED.1
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · $T_IP/$T_PREF en $T_ARCH · dns $T_DNS $T_DOM · $T_DESTINO via $T_VIA"
}

generar() {
    lab_restaurar || { echo "no pude restaurar $LAB" >&2; return 1; }
    return 0
}

consigna() {
    local t k=1
    echo "Adentro de $LAB, como root. Todo en $T_ARCH (sin tocar el archivo de cloud-init), y"
    echo "que dure: el verificador reinicia $LAB. eth0 tiene que seguir tomando su dirección por DHCP."
    for t in "${TAREAS[@]}"; do
        case $t in
            dir)  echo "$k. eth0 suma la dirección fija $T_IP/$T_PREF. El archivo, con los permisos que pide netplan." ;;
            dns)  echo "$k. eth0 usa el DNS $T_DNS y el dominio de búsqueda $T_DOM." ;;
            ruta) echo "$k. La red $T_DESTINO se alcanza por el router $T_VIA." ;;
        esac
        k=$(( k + 1 ))
    done
}

_direcciones() { en_lab 'ip -4 -o addr show eth0' 2>/dev/null; }

verificar() {
    local t k d
    inciso "el archivo"
    check_eq "$T_ARCH con permisos 600" 600 "$(en_lab "stat -c %a $T_ARCH" 2>/dev/null)"
    if en_lab 'test -f /etc/netplan/50-cloud-init.yaml && grep -q "dhcp4: true" /etc/netplan/50-cloud-init.yaml' >/dev/null 2>&1; then pass "el de cloud-init sigue como estaba"
    else fail "el de cloud-init sigue como estaba" "50-cloud-init.yaml con dhcp4: true" "cambió o no está"; fi
    lab_reiniciar
    # después del reinicio, la de DHCP puede tardar un poco más que la fija
    for (( k = 0; k < 40; k++ )); do [ "$(_direcciones | grep -c .)" -ge 2 ] && break; sleep 0.25; done
    pass "$LAB volvió a arrancar"
    d=$(_direcciones)
    for t in "${TAREAS[@]}"; do
        case $t in
            dir)  inciso "la dirección fija"
                  if grep -q " $T_IP/$T_PREF " <<< "$d"; then pass "eth0 tiene $T_IP/$T_PREF"; else fail "eth0 tiene $T_IP/$T_PREF" "después de reiniciar" "$(awk '{print $4}' <<< "$d" | tr '\n' ' ')"; fi
                  if grep -v " $T_IP/" <<< "$d" | grep -q 'inet '; then pass "y sigue la de DHCP"; else fail "y sigue la de DHCP" "dos direcciones en eth0" "$(grep -c . <<< "$d")"; fi ;;
            dns)  inciso "el DNS"
                  case $(en_lab 'resolvectl dns eth0' 2>/dev/null) in *"$T_DNS"*) pass "eth0 usa $T_DNS" ;; *) fail "eth0 usa $T_DNS" "en resolvectl dns eth0" "$(en_lab 'resolvectl dns eth0' 2>/dev/null | cut -d: -f2-)" ;; esac
                  case $(en_lab 'resolvectl domain eth0' 2>/dev/null) in *"$T_DOM"*) pass "dominio $T_DOM" ;; *) fail "dominio $T_DOM" "en resolvectl domain eth0" "$(en_lab 'resolvectl domain eth0' 2>/dev/null | cut -d: -f2-)" ;; esac ;;
            ruta) inciso "la ruta"
                  case $(en_lab 'ip route' 2>/dev/null) in *"$T_DESTINO via $T_VIA"*) pass "$T_DESTINO via $T_VIA" ;; *) fail "$T_DESTINO via $T_VIA" "en ip route, después de reiniciar" "no está" ;; esac ;;
        esac
    done
}

_yaml() {
    printf 'network:\n  version: 2\n  ethernets:\n    eth0:\n      addresses: [%s/%s]\n' "$T_IP" "$T_PREF"
    tiene dns && printf '      nameservers:\n        addresses: [%s]\n        search: [%s]\n' "$T_DNS" "$T_DOM"
    tiene ruta && printf '      routes:\n        - to: %s\n          via: %s\n' "$T_DESTINO" "$T_VIA"
    return 0
}
_resolver_impl() {
    local roto=$1 permisos=600
    [ "$roto" = dir ] && permisos=644
    en_lab "cat > $T_ARCH && chmod $permisos $T_ARCH && netplan apply" < <(_yaml) >/dev/null 2>&1
    return 0
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

pista1() {
    echo "¿Dónde se escribe la red para que dure, y en qué orden se leen esos archivos? ¿Qué pasa con las listas?"
    tiene dir && echo "¿Por qué netplan se queja de un archivo que cualquiera puede leer?"
    tiene dns && echo "¿Adentro de qué va nameservers? ¿Y qué dos cosas lleva?"
    tiene ruta && echo "Una ruta dice A DÓNDE y POR DÓNDE: ¿cómo se escriben esas dos cosas en el YAML?"
    return 0
}

pista2() {
    echo "Dónde leer:"
    echo "  ls /usr/share/doc/netplan/examples   →  static.yaml"
    tiene ruta && echo "  /usr/share/doc/netplan/examples/static-routes.yaml"
    echo "  man netplan-apply   ·   man netplan-try → /--timeout   ·   netplan get ethernets.eth0"
    tiene dns && echo "  man resolvectl → /^ +dns   /^ +domain"
    return 0
}

pista3() {
    local f=/usr/share/doc/netplan/examples/static.yaml
    echo "El ejemplo que trae netplan ($f, en $LAB):"
    echo
    en_lab "cat $f" 2>/dev/null | sed 's/^/   /'
    tiene ruta && { echo; echo "Y el de rutas (static-routes.yaml):"; echo; en_lab "cat /usr/share/doc/netplan/examples/static-routes.yaml" 2>/dev/null | sed 's/^/   /'; }
    echo
    echo "Del manual (man netplan-try, en $LAB):"
    echo
    en_lab "MANWIDTH=100 man -P cat netplan-try 2>/dev/null" 2>/dev/null | awk '/^DESCRIPTION/{p=1; next} /^OPTIONS/{exit} p' | sed '/^ *$/d' | head -n 4
    return 0
}

solucion() {
    echo "Una solución (hay otras), adentro de $LAB:"
    echo
    echo "  cat > $T_ARCH <<'EOF'"
    _yaml | sed 's/^/  /'
    echo "  EOF"
    echo "  chmod 600 $T_ARCH"
    echo "  netplan apply            # (por ssh: netplan try)"
    echo
    echo "La trampa: un archivo propio (las listas se suman a las de cloud-init, que sigue dando DHCP),"
    echo "permisos 600, y escribirlo en YAML: con ip addr add o ip route add, el reinicio se lo lleva."
}

despues() {
    cat <<EOF
- netplan: /etc/netplan/*.yaml en orden; los valores los gana el último, las listas se suman.
  Un archivo propio, 600. generate valida (archivo:línea:columna), apply aplica, try vuelve atrás solo.
- Comprobar: ip -br addr, ip route, resolvectl dns/domain IFAZ, netplan get ethernets.IFAZ.
Para explorar: dhcp4: false con gateway en routes (to: default), varias direcciones, /usr/share/doc/netplan/examples
(bond, bridge, vlan), netplan status.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué un archivo propio y no el de cloud-init?
¿Qué pasa con addresses si dos archivos de /etc/netplan lo definen para eth0?
¿Por qué ip addr add no alcanza para esta sala?
¿Por qué netplan try es más seguro que apply por ssh?
EOF
}
