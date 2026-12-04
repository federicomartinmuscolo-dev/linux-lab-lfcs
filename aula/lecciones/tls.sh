# Lección del Aula · certificados, parte 2 de 2: una autoridad (CA) propia, firmar un pedido, verificar
# la cadena, vigilar vencimientos y emparejar claves con certificados. Versión 4 (cápsula). Cierra la
# serie certificados → tls y desbloquea el desafío "certificados". Sin root, en el sandbox; preparar
# deja un pedido (web.key + web.csr), tres certificados en viejos/ y una clave con tres candidatos en pares/.
LECCION_ID=tls
LECCION_VERSION=4
LECCION_TITULO="Certificados 2/2: una CA propia, firmar, verificar y vigilar vencimientos"
LECCION_ATOMO="certificados"
LECCION_MINUTOS=25
LECCION_COMANDOS="openssl update-ca-certificates"
LECCION_REQUIERE="openssl"
LECCION_INSTALAR="sudo apt install openssl"
LECCION_APRENDES='una CA es una clave y un certificado raíz que firma los pedidos de otros; x509 -req -CA -CAkey -CAcreateserial firma, y -copy_extensions copy conserva los nombres alternativos; openssl verify -CAfile comprueba la cadena; -enddate y -checkend para los vencimientos; una clave y un certificado son pareja si tienen la misma clave pública'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: una autoridad que firma"
teoria_1() {
    cat <<'EOF'
Un autofirmado (lección anterior) no lo garantiza nadie. Una empresa arma su propia
AUTORIDAD (CA): una clave y un certificado raíz. Los clientes confían en la raíz una vez, y
desde ahí, en todo lo que ella firme:

   ca.key + ca.crt (raíz, autofirmada)
        │ firma
        ▼
   web.crt (issuer: la CA)  ◄── el cliente lo acepta porque confía en ca.crt

   openssl req -x509 -newkey rsa:2048 -nodes -keyout ca.key -out ca.crt -days 365 \
       -subj "/CN=Lab CA"                                   la CA (ca.key: 600, y bien guardada)
   openssl x509 -req -in web.csr -CA ca.crt -CAkey ca.key -CAcreateserial \
       -days 90 -copy_extensions copy -out web.crt          firmar un pedido

   -CAcreateserial         crea ca.srl: el número de serie de cada certificado que firma
   -copy_extensions copy   pasa los nombres alternativos del pedido al certificado (sin
                           esto, se pierden)

   openssl verify -CAfile ca.crt web.crt     "web.crt: OK" si la cadena cierra

Para que TODO el sistema confíe en tu CA: el ca.crt en /usr/local/share/ca-certificates/
(con .crt) y sudo update-ca-certificates. curl, apt y los demás la van a aceptar.

Demo 1: lo que dejó preparar, y un pedido que todavía nadie firmó.
EOF
}

TEORIA_TIT[2]="Vigilar vencimientos y emparejar"
teoria_2() {
    cat <<'EOF'
Un certificado vencido corta el servicio de golpe. Para vigilarlos:

   openssl x509 -in X.crt -noout -enddate           notAfter=… (la fecha, en GMT)
   openssl x509 -in X.crt -noout -checkend 2592000  "will not expire" si vale 30 días más
                                                     (en SEGUNDOS; y el código de salida:
                                                     0 si vale, 1 si vence: para un script)
   for f in *.crt; do echo "$f $(openssl x509 -in $f -noout -enddate)"; done

¿Esta clave va con este certificado? Si no son pareja, nginx no arranca. Son pareja si
tienen la MISMA clave pública; se comparan sus resúmenes (lección de sha256):

   openssl pkey -in X.key -pubout | sha256sum
   openssl x509 -in X.crt -noout -pubkey | sha256sum        ← el mismo resumen: pareja

Y el certificado de un servidor que está andando, sin bajarlo a mano:

   openssl s_client -connect HOST:443 -servername NOMBRE </dev/null 2>/dev/null \
       | openssl x509 -noout -subject -dates

(-servername dice qué nombre pedís: un servidor con varios sitios elige por ese nombre.)

Demo 2: los vencimientos de viejos/, de un vistazo.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ firmar sin -copy_extensions copy
    El certificado sale sin los nombres alternativos.   → -copy_extensions copy
  ✘ verify sin -CAfile
    "unable to get local issuer certificate": no sabe de tu CA.   → -CAfile ca.crt
  ✘ -checkend 30 creyendo que son días
    Son segundos.   → 30 días = 2592000
  ✘ una clave y un certificado que no son pareja
    nginx no arranca ("key values mismatch").   → comparar las claves públicas

Machete:

  openssl x509 -req -in X.csr -CA ca.crt -CAkey ca.key -CAcreateserial -days N \
      -copy_extensions copy -out X.crt
  openssl verify -CAfile ca.crt X.crt
  openssl x509 -in X.crt -noout -enddate · -checkend SEGUNDOS · -issuer
  openssl pkey -in X.key -pubout | sha256sum  vs  openssl x509 -in X.crt -noout -pubkey | sha256sum

Dónde leerlo:

  man openssl-x509    →  /-CAcreateserial   /-copy_extensions   /-checkend
  man openssl-verify  →  /-CAfile
  man openssl-s_client  →  /-servername
EOF
}

preparar() {
    local k
    openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out web.key 2>/dev/null
    openssl req -new -key web.key -subj '/CN=app.lab/O=Lab' -addext 'subjectAltName=DNS:app.lab' -out web.csr
    mkdir -p viejos pares
    for k in alfa:400 beta:15 gama:120; do
        openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -keyout /dev/null \
            -out "viejos/${k%%:*}.crt" -days "${k##*:}" -subj "/CN=${k%%:*}.lab" 2>/dev/null
    done
    openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-256 -out pares/clave.key 2>/dev/null
    openssl req -x509 -key pares/clave.key -out pares/b.crt -days 90 -subj '/CN=b.lab' 2>/dev/null
    for k in a c; do
        openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -keyout /dev/null \
            -out "pares/$k.crt" -days 90 -subj "/CN=$k.lab" 2>/dev/null
    done
}

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="lo que dejó preparar, y un pedido que todavía nadie firmó"
DEMO_CMD[1]='ls -l . viejos pares
openssl req -in web.csr -noout -subject
openssl req -in web.csr -noout -text | grep -A1 "Alternative Name"'
DEMO_TXT[1]="web.csr pide un certificado para app.lab, y trae su nombre alternativo (DNS:app.lab). Lo vas a
firmar con tu CA en el paso 2. viejos/ y pares/ son para los pasos 3 y 4."

DEMO_TIT[2]="los vencimientos de viejos/, de un vistazo"
DEMO_CMD[2]='for f in viejos/*.crt; do echo "$f  $(openssl x509 -in $f -noout -enddate)"; done'
DEMO_TXT[2]="Un for (lección de bucles) y una línea por certificado: así se revisa un servidor entero. Las
fechas están en GMT; para comparar sin leer, -checkend."

# ── pasos ───────────────────────────────────────────────────────────────────

_pub() { openssl pkey -in "$1" -pubout 2>/dev/null | sha256sum | cut -c1-16; }
_pubcrt() { openssl x509 -in "$1" -noout -pubkey 2>/dev/null | sha256sum | cut -c1-16; }

PASO_TXT[1]="Tu autoridad: ca.key (sin contraseña) y ca.crt autofirmado por 365 días, con el nombre Lab CA."
PASO_AYUDA[1]="req -x509 en un paso, como el api.crt de la lección anterior, con -subj \"/CN=Lab CA\"."
PASO_AYUDA2[1]="openssl req -x509 -newkey rsa:2048 -nodes -keyout ca.key -out ca.crt -days 365 -subj \"/CN=Lab CA\""
PASO_SOL[1]="openssl req -x509 -newkey rsa:2048 -nodes -keyout ca.key -out ca.crt -days 365 -subj '/CN=Lab CA' 2>/dev/null"
PASO_OK[1]="Una raíz como las de /etc/ssl/certs: subject = issuer = Lab CA. Desde ahora, ca.key es lo más
valioso de la carpeta: con ella se firma CUALQUIER nombre. En una empresa, vive fuera de los
servidores. Sin una CA, cada autofirmado había que aceptarlo uno por uno."
verificar_1() {
    case $(openssl x509 -in ca.crt -noout -subject 2>/dev/null) in *"CN=Lab CA"*|*"CN = Lab CA"*) pass "ca.crt se llama Lab CA" ;; *) fail "ca.crt se llama Lab CA" "subject CN=Lab CA" "$(openssl x509 -in ca.crt -noout -subject 2>&1 | head -n1)" ;; esac
    check_eq "ca.key y ca.crt son pareja" "$(_pub ca.key)" "$(_pubcrt ca.crt)"
    if openssl x509 -in ca.crt -noout -checkend $(( 364 * 86400 )) >/dev/null 2>&1; then pass "vale un año"; else fail "vale un año" "365 días" "$(openssl x509 -in ca.crt -noout -enddate 2>/dev/null)"; fi
}

PASO_TXT[2]="Firmá web.csr con tu CA: web.crt, por 90 días, conservando su nombre alternativo (app.lab)."
PASO_AYUDA[2]="x509 -req con -CA y -CAkey (y -CAcreateserial la primera vez); y la opción que copia las extensiones."
PASO_AYUDA2[2]="openssl x509 -req -in web.csr -CA ca.crt -CAkey ca.key -CAcreateserial -days 90 \\
  -copy_extensions copy -out web.crt         y después: openssl verify -CAfile ca.crt web.crt"
PASO_SOL[2]="openssl x509 -req -in web.csr -CA ca.crt -CAkey ca.key -CAcreateserial -days 90 -copy_extensions copy -out web.crt 2>/dev/null"
PASO_OK[2]="verify dice web.crt: OK: la cadena cierra en tu CA. issuer ya no es app.lab sino Lab CA, y
apareció ca.srl (el próximo que firmes lleva otro número de serie). Sin -copy_extensions
copy, web.crt no traía DNS:app.lab y un navegador lo rechazaba aunque la CA fuera de confianza."
verificar_2() {
    if openssl verify -CAfile ca.crt web.crt >/dev/null 2>&1; then pass "web.crt lo firmó tu CA (verify: OK)"; else fail "web.crt lo firmó tu CA (verify: OK)" "web.crt: OK" "$(openssl verify -CAfile ca.crt web.crt 2>&1 | tail -n1 | cut -c1-60)"; fi
    case $(openssl x509 -in web.crt -noout -ext subjectAltName 2>/dev/null) in *"DNS:app.lab"*) pass "conserva el nombre alternativo" ;; *) fail "conserva el nombre alternativo" "DNS:app.lab" "sin subjectAltName" ;; esac
    check_eq "es de la clave web.key" "$(_pub web.key)" "$(_pubcrt web.crt)"
    if openssl x509 -in web.crt -noout -checkend $(( 89 * 86400 )) >/dev/null 2>&1 && ! openssl x509 -in web.crt -noout -checkend $(( 91 * 86400 )) >/dev/null 2>&1; then pass "vale 90 días"; else fail "vale 90 días" "notAfter dentro de 90 días" "$(openssl x509 -in web.crt -noout -enddate 2>/dev/null)"; fi
}

PASO_TIPO[3]=respuesta
PASO_TXT[3]="De los certificados de viejos/: ¿cuál vence PRIMERO? (El nombre del archivo, como alfa.crt.)"
PASO_RESP[3]='beta.crt|beta|viejos/beta.crt'
PASO_AYUDA[3]="La fecha de vencimiento de cada uno (-enddate), o -checkend con unos días."
PASO_AYUDA2[3]="for f in viejos/*.crt; do echo \"\$f \$(openssl x509 -in \$f -noout -enddate)\"; done"
PASO_SOL[3]="for f in viejos/*.crt; do openssl x509 -in \$f -noout -checkend \$(( 30 * 86400 )) >/dev/null || echo \${f#viejos/}; done"
PASO_OK[3]="beta.crt: vence en unas dos semanas. Con -checkend \$(( 30 * 86400 )) en un for, un script
avisaría de todos los que vencen este mes (el código de salida es 1 para esos). Mirando
solo el CN, no hay forma de saberlo: la fecha está adentro."

PASO_TIPO[4]=respuesta
PASO_TXT[4]="¿Cuál de los certificados de pares/ es la pareja de pares/clave.key? (El nombre del archivo.)"
PASO_RESP[4]='b.crt|b|pares/b.crt'
PASO_AYUDA[4]="Compará el resumen de la clave pública de la clave con el de cada certificado."
PASO_AYUDA2[4]="openssl pkey -in pares/clave.key -pubout | sha256sum, y para cada uno:
openssl x509 -in pares/X.crt -noout -pubkey | sha256sum"
PASO_SOL[4]="k=\$(openssl pkey -in pares/clave.key -pubout | sha256sum); for f in pares/*.crt; do [ \"\$(openssl x509 -in \$f -noout -pubkey | sha256sum)\" = \"\$k\" ] && echo \${f#pares/}; done"
PASO_OK[4]="b.crt: su clave pública es la que sale de clave.key. Los tres dicen lo mismo a simple vista
(son certificados válidos), pero con a.crt o c.crt, nginx no arrancaría: 'key values
mismatch'. Es lo primero que se revisa cuando un servicio con TLS no levanta."

cierre() {
    cat <<'EOF'
  1. ¿Por qué un cliente confía en web.crt si nunca lo vio antes?
  2. ¿Qué se pierde al firmar sin -copy_extensions copy?
  3. ¿En qué unidad va -checkend, y para qué sirve su código de salida?
  4. ¿Cómo sabés si una clave y un certificado son pareja?
EOF
}
