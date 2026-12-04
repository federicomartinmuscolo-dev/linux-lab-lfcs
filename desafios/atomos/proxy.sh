# Átomo: nginx como proxy inverso adentro de lab (instalarlo, un sitio por nombre hacia una app que solo
# escucha en 127.0.0.1, las cabeceras Host y X-Real-IP, y repartir entre dos apps con upstream). Cada
# sala restaura lab y levanta dos apps de prueba que contestan su nombre y las cabeceras que reciben.
# Spoiler: contiene la solución.

ATOMO_ID="proxy"
ATOMO_TITULO="proxy: nginx delante de una app, por nombre y repartiendo"
ATOMO_ACTO="VIII"
ATOMO_COMANDOS="nginx systemctl apt"
ATOMO_TIEMPO_BASE=540
ATOMO_INSTALAR="(hacé la lección lxd: aula empezar lxd; lab necesita salida a internet para apt)"
ATOMO_LXD=1

_NOMBRES=(app.lab tienda.lab api.lab)
_SITIOS=(app tienda api)
_PUERTOS=(8080 8081 9000 5000)

plan() {
    case $NIVEL in
        0) TAREAS=(sitio) ;;
        1|2) TAREAS=(sitio cabeceras) ;;
        *) TAREAS=(sitio cabeceras balanceo) ;;
    esac
    ordenar_tareas sitio cabeceras balanceo
    rnd 3; T_NOMBRE=${_NOMBRES[R]}; T_SITIO=${_SITIOS[R]}
    local -a _dos=(); tomar _PUERTOS 2 _dos; T_P1=${_dos[0]}; T_P2=${_dos[1]}
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · $T_NOMBRE (sitio $T_SITIO) → $T_P1 (y $T_P2)"
}

generar() {
    lab_restaurar || { echo "no pude restaurar $LAB" >&2; return 1; }
    lab_app_eco "$T_P1" uno
    lab_app_eco "$T_P2" dos
    return 0
}

consigna() {
    local t k=1
    echo "Adentro de $LAB, como root. Hay dos apps que solo escuchan en 127.0.0.1: \"uno\" en el $T_P1 y"
    echo "\"dos\" en el $T_P2. nginx tiene que estar instalado, andando y habilitado; tu sitio se llama"
    echo "$T_SITIO (en sites-available, activado). Se prueba desde tu VM, pidiendo el nombre $T_NOMBRE."
    for t in "${TAREAS[@]}"; do
        case $t in
            sitio)     echo "$k. Los pedidos a $T_NOMBRE llegan a la app del $T_P1." ;;
            cabeceras) echo "$k. La app recibe el nombre que pidió el cliente y la IP del cliente (X-Real-IP)." ;;
            balanceo)  echo "$k. $T_NOMBRE reparte los pedidos entre las dos apps." ;;
        esac
        k=$(( k + 1 ))
    done
}

_pedir() { curl -s -m 5 -H "Host: $T_NOMBRE" "http://$(lab_ip)/" 2>/dev/null; }

verificar() {
    local t r a
    inciso "nginx"
    check_eq "activo" active "$(en_lab 'systemctl is-active nginx' 2>/dev/null)"
    check_eq "habilitado" enabled "$(en_lab 'systemctl is-enabled nginx' 2>/dev/null)"
    if en_lab "test -L /etc/nginx/sites-enabled/$T_SITIO && test -f /etc/nginx/sites-available/$T_SITIO" >/dev/null 2>&1; then pass "el sitio $T_SITIO, activado"
    else fail "el sitio $T_SITIO, activado" "sites-available/$T_SITIO y un enlace en sites-enabled" "no está así"; fi
    r=$(_pedir)
    for t in "${TAREAS[@]}"; do
        case $t in
            sitio)     inciso "$T_NOMBRE"
                       case $r in "app uno"*|"app dos"*) pass "llega a la app" ;; *) fail "llega a la app" "la respuesta de la app" "$(head -n1 <<< "$r" | cut -c1-60)" ;; esac
                       tiene balanceo || case $r in "app uno"*) pass "la del $T_P1" ;; *) fail "la del $T_P1" "app uno" "$(head -n1 <<< "$r" | cut -c1-40)" ;; esac ;;
            cabeceras) inciso "las cabeceras"
                       case $r in *"Host: $T_NOMBRE"*) pass "la app recibe Host: $T_NOMBRE" ;; *) fail "la app recibe Host: $T_NOMBRE" "Host: $T_NOMBRE" "$(grep '^Host' <<< "$r")" ;; esac
                       case $r in *"X-Real-IP: None"*|"") fail "y la IP del cliente" "X-Real-IP: (la IP de tu VM)" "$(grep '^X-Real-IP' <<< "$r")" ;; *) pass "y la IP del cliente" ;; esac ;;
            balanceo)  inciso "el reparto"
                       # cada worker de nginx reparte por su cuenta: con ocho pedidos aparecen las dos
                       a=$(for _ in 1 2 3 4 5 6 7 8; do _pedir | head -n1; done | sort -u | tr '\n' ' ')
                       case $a in *"app dos"*"app uno"*|*"app uno"*"app dos"*) pass "en ocho pedidos contestan las dos apps" ;; *) fail "en ocho pedidos contestan las dos apps" "app uno y app dos" "${a:-nada}" ;; esac ;;
        esac
    done
}

_conf() {
    local roto=$1 destino="http://127.0.0.1:$T_P1"
    if tiene balanceo; then
        destino="http://apps"
        printf 'upstream apps {\n    server 127.0.0.1:%s;\n' "$T_P1"
        [ "$roto" = balanceo ] || printf '    server 127.0.0.1:%s;\n' "$T_P2"
        printf '}\n'
    fi
    printf 'server {\n    listen 80;\n    server_name %s;\n    location / {\n        proxy_pass %s;\n' "$T_NOMBRE" "$destino"
    if tiene cabeceras; then
        printf '        proxy_set_header Host $host;\n'
        [ "$roto" = cabeceras ] || printf '        proxy_set_header X-Real-IP $remote_addr;\n'
    fi
    printf '    }\n}\n'
}
_resolver_impl() {
    local roto=$1 enlace="ln -sf /etc/nginx/sites-available/$T_SITIO /etc/nginx/sites-enabled/$T_SITIO"
    [ "$roto" = sitio ] && enlace=true
    en_lab "apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq nginx" >/dev/null 2>&1
    en_lab "cat > /etc/nginx/sites-available/$T_SITIO && $enlace && nginx -t && systemctl reload nginx" < <(_conf "$roto") >/dev/null 2>&1
    return 0
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

pista1() {
    echo "¿Qué paquete, y cómo sabés que quedó andando y que arranca solo?"
    tiene sitio && echo "¿Cómo elige nginx qué bloque server atiende un pedido? ¿Y qué hace que un archivo de sites-available se lea?"
    tiene cabeceras && echo "Detrás del proxy, ¿de dónde cree la app que viene el pedido? ¿Cómo se lo cuenta nginx?"
    tiene balanceo && echo "¿Cómo se le da a proxy_pass un grupo de destinos en vez de uno?"
    return 0
}

pista2() {
    echo "Dónde leer (en $LAB, con nginx instalado):"
    echo "  /etc/nginx/sites-available/default   (un sitio de ejemplo, comentado)   ·   man nginx → /-t"
    tiene cabeceras && echo "  /etc/nginx/proxy_params   (las cabeceras de siempre)"
    tiene balanceo && echo "  grep -rn upstream /etc/nginx   (si no aparece: es un bloque upstream NOMBRE { server …; })"
    echo "  para probar desde tu VM: curl -H 'Host: $T_NOMBRE' http://IP-DE-LAB/"
    return 0
}

pista3() {
    echo "Del sitio de ejemplo de nginx (sites-available/default, sin las líneas vacías):"
    echo
    en_lab "grep -v '^\s*$' /etc/nginx/sites-available/default 2>/dev/null | sed -n '/^server/,/^}/p' | head -n 14" 2>/dev/null | sed 's/^/   /'
    tiene cabeceras && { echo; echo "Y /etc/nginx/proxy_params:"; echo; en_lab "cat /etc/nginx/proxy_params" 2>/dev/null | sed 's/^/   /'; }
    en_lab "test -f /etc/nginx/sites-available/default" >/dev/null 2>&1 || {
        echo "   (todavía no instalaste nginx: apt install nginx, y volvé a pedir esta pista)"
        echo "   server { listen 80; server_name NOMBRE; location / { proxy_pass http://127.0.0.1:PUERTO; } }"
        echo "   nginx -t   revisa la configuración: 'syntax is ok' y 'test is successful'"
        echo "   systemctl reload nginx   la aplica sin cortar conexiones"; }
    return 0
}

solucion() {
    echo "Una solución (hay otras), adentro de $LAB:"
    echo
    echo "  apt update && apt install -y nginx            # queda enabled y active"
    echo "  cat > /etc/nginx/sites-available/$T_SITIO <<'EOF'"
    _conf "" | sed 's/^/  /'
    echo "  EOF"
    echo "  ln -s /etc/nginx/sites-available/$T_SITIO /etc/nginx/sites-enabled/"
    echo "  nginx -t && systemctl reload nginx"
    echo
    echo "La trampa: sin el enlace en sites-enabled el sitio no existe; sin Host y X-Real-IP la app cree que"
    echo "todo viene de 127.0.0.1; el upstream va afuera de server, y proxy_pass apunta a su nombre."
}

despues() {
    cat <<EOF
- Proxy inverso: nginx atiende el 80 y pasa a la app (que escucha en 127.0.0.1). Un server por nombre.
- sites-available + enlace en sites-enabled · nginx -t && systemctl reload nginx · 502 = la app no contesta.
- proxy_set_header Host \$host; X-Real-IP \$remote_addr (o include proxy_params). upstream para repartir.
Para explorar: listen 443 ssl con un certificado (lección de openssl), return 301, location /ruta/,
access_log y error_log por sitio, upstream con weight o backup.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Cómo elige nginx qué bloque server contesta un pedido?
¿Por qué hace falta el enlace en sites-enabled?
¿Qué cree la app sobre el cliente si nginx no le pasa X-Real-IP?
¿Qué ve el cliente si la app está caída, y dónde mirás por qué?
EOF
}
