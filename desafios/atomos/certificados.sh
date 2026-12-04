# Átomo: certificados con openssl, sin root (un autofirmado con nombres alternativos, firmar un pedido con
# una CA conservando sus nombres, encontrar los que vencen pronto y la pareja de una clave). Todo en la sala.
# Spoiler: contiene la solución.

ATOMO_ID="certificados"
ATOMO_TITULO="certificados: claves, pedidos, una CA y vencimientos"
ATOMO_ACTO="IX"
ATOMO_COMANDOS="openssl"
ATOMO_TIEMPO_BASE=480
ATOMO_REQUIERE="openssl"
ATOMO_INSTALAR="sudo apt install openssl"

_NOMBRES=(app.lab api.lab tienda.lab intra.lab)
_CERTS=(correo web vpn ldap backup)

plan() {
    local -a pool=(autofirmado firmar vence pareja)
    case $NIVEL in
        0) TAREAS=(autofirmado) ;;
        1) TAREAS=(firmar) ;;
        2) TAREAS=(vence pareja) ;;
        *) barajar pool; TAREAS=("${pool[@]:0:3}") ;;
    esac
    ordenar_tareas autofirmado firmar vence pareja
    local -a dos=(); tomar _NOMBRES 2 dos; T_NOMBRE=${dos[0]}; T_PEDIDO=${dos[1]}
    elegir 30 90 180 365; T_DIAS=$E
    elegir 60 90 120; T_DIAS2=$E
    # vence: 4 certificados; 1 o 2 vencen en menos de 30 días
    local -a cs=("${_CERTS[@]}"); barajar cs; T_VC=("${cs[@]:0:4}")
    rnd 2; T_NCORTOS=$(( R + 1 ))
    T_VDIAS=()
    local i; for (( i = 0; i < 4; i++ )); do
        if (( i < T_NCORTOS )); then rnd_entre 3 25; else rnd_entre 45 400; fi; T_VDIAS+=("$R")
    done
    T_CORTOS=("${T_VC[@]:0:T_NCORTOS}")
    elegir a b c d; T_PAR=$E
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · $T_NOMBRE ${T_DIAS}d · pedido $T_PEDIDO ${T_DIAS2}d · vencen: ${T_CORTOS[*]} · pareja $T_PAR"
}

# los días de un certificado de "vence", por nombre (T_VC y T_VDIAS van en el mismo orden)
_dias_de() {
    local i
    for (( i = 0; i < ${#T_VC[@]}; i++ )); do [ "${T_VC[i]}" = "$1" ] && { echo "${T_VDIAS[i]}"; return; }; done
}

_ec() { openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -keyout "${2:-/dev/null}" -out "$1" -days "$3" -subj "/CN=$4" 2>/dev/null; }

generar() {
    local n k
    if tiene firmar; then
        mkdir -p ca
        _ec ca/ca.crt ca/ca.key 365 "Lab CA"
        openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-256 -out pedido.key 2>/dev/null
        openssl req -new -key pedido.key -subj "/CN=$T_PEDIDO" -addext "subjectAltName=DNS:$T_PEDIDO,DNS:www.$T_PEDIDO" -out pedido.csr 2>/dev/null
    fi
    if tiene vence; then
        mkdir -p certs
        for n in "${T_VC[@]}"; do _ec "certs/$n.crt" "" "$(_dias_de "$n")" "$n.lab"; done
    fi
    if tiene pareja; then
        mkdir -p pares
        openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-256 -out pares/clave.key 2>/dev/null
        for k in a b c d; do
            if [ "$k" = "$T_PAR" ]; then openssl req -x509 -key pares/clave.key -out "pares/$k.crt" -days 90 -subj "/CN=$k.lab" 2>/dev/null
            else _ec "pares/$k.crt" "" 90 "$k.lab"; fi
        done
    fi
    return 0
}

consigna() {
    local t k=1
    echo "En la sala (sin root), con openssl."
    for t in "${TAREAS[@]}"; do
        case $t in
            autofirmado) echo "$k. servidor.key (sin contraseña, solo para vos) y servidor.crt autofirmado por $T_DIAS días, para"
                         echo "   $T_NOMBRE y también www.$T_NOMBRE (como nombres alternativos)." ;;
            firmar)      echo "$k. Firmá pedido.csr con la CA de ca/: firmado.crt, por $T_DIAS2 días, con TODOS los nombres que trae"
                         echo "   el pedido." ;;
            vence)       echo "$k. En vencen.txt, uno por línea, los archivos de certs/ que vencen en los próximos 30 días"
                         echo "   (solo el nombre, como web.crt)." ;;
            pareja)      echo "$k. En pareja.txt, el certificado de pares/ que va con pares/clave.key (solo el nombre)." ;;
        esac
        k=$(( k + 1 ))
    done
}

_pub() { openssl pkey -in "$1" -pubout 2>/dev/null | sha256sum | cut -c1-16; }
_pubcrt() { openssl x509 -in "$1" -noout -pubkey 2>/dev/null | sha256sum | cut -c1-16; }
_vale() { openssl x509 -in "$1" -noout -checkend $(( $2 * 86400 )) >/dev/null 2>&1; }
_dura() { _vale "$1" $(( $2 - 1 )) && ! _vale "$1" $(( $2 + 1 )); }

verificar() {
    local t san esperado encontrado n
    for t in "${TAREAS[@]}"; do
        case $t in
            autofirmado) inciso "servidor.crt"
                         san=$(openssl x509 -in servidor.crt -noout -ext subjectAltName 2>/dev/null)
                         case $san in *"DNS:$T_NOMBRE"*) pass "vale para $T_NOMBRE" ;; *) fail "vale para $T_NOMBRE" "DNS:$T_NOMBRE en los nombres alternativos" "${san:-sin nombres alternativos}" ;; esac
                         case $san in *"DNS:www.$T_NOMBRE"*) pass "y para www.$T_NOMBRE" ;; *) fail "y para www.$T_NOMBRE" "DNS:www.$T_NOMBRE en los nombres alternativos" "${san:-sin nombres alternativos}" ;; esac
                         if _dura servidor.crt "$T_DIAS"; then pass "vale $T_DIAS días"; else fail "vale $T_DIAS días" "notAfter en $T_DIAS días" "$(openssl x509 -in servidor.crt -noout -enddate 2>/dev/null)"; fi
                         check_eq "autofirmado" "$(openssl x509 -in servidor.crt -noout -subject 2>/dev/null | cut -d= -f2-)" "$(openssl x509 -in servidor.crt -noout -issuer 2>/dev/null | cut -d= -f2-)"
                         check_eq "servidor.key y servidor.crt son pareja" "$(_pub servidor.key)" "$(_pubcrt servidor.crt)"
                         check_eq "la clave, solo para vos" 600 "$(stat -c %a servidor.key 2>/dev/null)"
                         if openssl pkey -in servidor.key -noout -passin pass: >/dev/null 2>&1; then pass "sin contraseña"; else fail "sin contraseña" "una clave que se lee sin pedir nada" "cifrada (o no está)"; fi ;;
            firmar)      inciso "firmado.crt"
                         if openssl verify -CAfile ca/ca.crt firmado.crt >/dev/null 2>&1; then pass "lo firmó la CA de ca/"; else fail "lo firmó la CA de ca/" "verify: OK" "$(openssl verify -CAfile ca/ca.crt firmado.crt 2>&1 | tail -n1 | cut -c1-60)"; fi
                         check_eq "es del pedido (su clave)" "$(_pub pedido.key)" "$(_pubcrt firmado.crt)"
                         san=$(openssl x509 -in firmado.crt -noout -ext subjectAltName 2>/dev/null)
                         n=0; case $san in *"DNS:$T_PEDIDO"*) n=$(( n + 1 )) ;; esac; case $san in *"DNS:www.$T_PEDIDO"*) n=$(( n + 1 )) ;; esac
                         check_eq "con los nombres del pedido" 2 "$n"
                         if _dura firmado.crt "$T_DIAS2"; then pass "vale $T_DIAS2 días"; else fail "vale $T_DIAS2 días" "notAfter en $T_DIAS2 días" "$(openssl x509 -in firmado.crt -noout -enddate 2>/dev/null)"; fi ;;
            vence)       inciso "vencen.txt"
                         esperado=$(printf '%s.crt\n' "${T_CORTOS[@]}" | _normalizar_lineas)
                         encontrado=$(sed 's#^certs/##' vencen.txt 2>/dev/null | _normalizar_lineas)
                         check_eq "cuántos vencen en 30 días" "$(grep -c . <<< "$esperado")" "$(grep -c . <<< "$encontrado")"
                         if [ "$esperado" = "$encontrado" ]; then pass "y son esos"; else fail "y son esos" "los que vencen antes de 30 días" "otros (o de más)"; fi ;;
            pareja)      inciso "pareja.txt"
                         encontrado=$(sed 's#^pares/##' pareja.txt 2>/dev/null | _normalizar_lineas)
                         if [ "$encontrado" = "$T_PAR.crt" ]; then pass "el certificado de clave.key"; else fail "el certificado de clave.key" "el que tiene su misma clave pública" "${encontrado:-nada}"; fi ;;
        esac
    done
}

_resolver_impl() {
    local roto=$1 t f k ext="-copy_extensions copy"
    for t in "${TAREAS[@]}"; do
        case $t in
            autofirmado) if [ "$roto" = autofirmado ]; then
                             openssl req -x509 -newkey rsa:2048 -nodes -keyout servidor.key -out servidor.crt -days "$T_DIAS" -subj "/CN=$T_NOMBRE"
                         else
                             openssl req -x509 -newkey rsa:2048 -nodes -keyout servidor.key -out servidor.crt -days "$T_DIAS" -subj "/CN=$T_NOMBRE" -addext "subjectAltName=DNS:$T_NOMBRE,DNS:www.$T_NOMBRE"
                         fi
                         chmod 600 servidor.key ;;
            firmar)      [ "$roto" = firmar ] && ext=""
                         # shellcheck disable=SC2086
                         openssl x509 -req -in pedido.csr -CA ca/ca.crt -CAkey ca/ca.key -CAcreateserial -days "$T_DIAS2" $ext -out firmado.crt ;;
            vence)       : > vencen.txt
                         for f in certs/*.crt; do openssl x509 -in "$f" -noout -checkend 2592000 >/dev/null || basename "$f" >> vencen.txt; done
                         # el error típico: sumar uno que todavía vale (mirar mal la unidad de -checkend)
                         if [ "$roto" = vence ]; then
                             for f in certs/*.crt; do openssl x509 -in "$f" -noout -checkend 2592000 >/dev/null && { basename "$f" >> vencen.txt; break; }; done
                         fi ;;
            pareja)      k=$(openssl pkey -in pares/clave.key -pubout | sha256sum)
                         for f in pares/*.crt; do
                             if [ "$(openssl x509 -in "$f" -noout -pubkey | sha256sum)" = "$k" ]; then [ "$roto" = pareja ] || basename "$f"
                             elif [ "$roto" = pareja ]; then basename "$f"; fi
                         done | head -n1 > pareja.txt ;;
        esac
    done >/dev/null 2>&1
    return 0
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

pista1() {
    tiene autofirmado && echo "¿Con qué opción de req se agregan los nombres alternativos? ¿Y cuál deja la clave sin contraseña?"
    tiene firmar && echo "Al firmar un pedido con una CA, ¿qué pasa con las extensiones (los nombres) que traía el pedido?"
    tiene vence && echo "¿Qué opción de x509 contesta 'vence o no' en un plazo? ¿En qué unidad está ese plazo?"
    tiene pareja && echo "¿Qué tienen en común una clave y su certificado? ¿Cómo comparás eso sin leerlo a ojo?"
    return 0
}

pista2() {
    echo "Dónde leer:"
    tiene autofirmado && echo "  man openssl-req → /-addext   /-nodes   /-x509"
    tiene firmar && echo "  man openssl-x509 → /-CAcreateserial   /-copy_extensions   ·   man openssl-verify → /-CAfile"
    tiene vence && echo "  man openssl-x509 → /-checkend   /-enddate"
    tiene pareja && echo "  man openssl-x509 → /-pubkey   ·   man openssl-pkey → /-pubout   ·   sha256sum"
    return 0
}

pista3() {
    echo "Del manual (man openssl-x509):"
    echo
    { tiene firmar || tiene autofirmado; } && man_extracto openssl-x509 '^ +-copy_extensions' '^ +-[a-z]' 8
    { tiene vence || tiene pareja; } && { echo; man_extracto openssl-x509 '^ +-checkend' '^ +-[a-z]' 6; }
    tiene autofirmado && { echo; echo "Del manual (man openssl-req):"; echo; man_extracto openssl-req '^ +-addext' '^ +-[a-z]' 8; }
    return 0
}

solucion() {
    local t
    echo "Una solución (hay otras), en la sala:"
    echo
    for t in "${TAREAS[@]}"; do
        case $t in
            autofirmado) echo "  openssl req -x509 -newkey rsa:2048 -nodes -keyout servidor.key -out servidor.crt -days $T_DIAS \\"
                         echo "      -subj '/CN=$T_NOMBRE' -addext 'subjectAltName=DNS:$T_NOMBRE,DNS:www.$T_NOMBRE'"
                         echo "  chmod 600 servidor.key      # (req -x509 ya la crea así; no está de más)" ;;
            firmar)      echo "  openssl x509 -req -in pedido.csr -CA ca/ca.crt -CAkey ca/ca.key -CAcreateserial -days $T_DIAS2 \\"
                         echo "      -copy_extensions copy -out firmado.crt"
                         echo "  openssl verify -CAfile ca/ca.crt firmado.crt" ;;
            vence)       echo "  for f in certs/*.crt; do openssl x509 -in \$f -noout -checkend 2592000 >/dev/null || basename \$f; done > vencen.txt" ;;
            pareja)      echo "  openssl pkey -in pares/clave.key -pubout | sha256sum"
                         echo "  for f in pares/*.crt; do echo \"\$(openssl x509 -in \$f -noout -pubkey | sha256sum) \$f\"; done   # el mismo resumen"
                         echo "  echo $T_PAR.crt > pareja.txt" ;;
        esac
    done
    echo
    echo "La trampa: -addext para los nombres (el CN solo no alcanza); al firmar, -copy_extensions copy o los"
    echo "nombres del pedido se pierden; -checkend va en SEGUNDOS (30 días = 2592000); la pareja se compara"
    echo "por la clave pública, no por el nombre."
}

despues() {
    cat <<EOF
- Clave (genpkey, 600) → pedido (req -new) → certificado (x509 -req: -signkey autofirmado, o -CA/-CAkey).
  En un paso: req -x509 -newkey … -nodes -addext subjectAltName=…
- Mirar: x509 -noout -subject -issuer -dates -ext subjectAltName · verify -CAfile · -checkend SEGUNDOS.
- Pareja: misma clave pública (pkey -pubout vs x509 -pubkey, por sha256sum).
Para explorar: openssl s_client -connect HOST:443 -servername N, /usr/local/share/ca-certificates +
update-ca-certificates, listen 443 ssl en nginx (ssl_certificate y ssl_certificate_key).
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué un certificado sin subjectAltName es rechazado hoy?
¿Qué se pierde al firmar un pedido sin -copy_extensions copy?
¿Por qué -checkend 30 no revisa 30 días?
¿Cómo sabés que una clave y un certificado son pareja?
EOF
}
