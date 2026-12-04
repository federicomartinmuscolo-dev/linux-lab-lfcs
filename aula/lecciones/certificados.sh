# Lección del Aula · certificados, parte 1 de 2: una clave, un pedido (CSR) y un certificado autofirmado,
# con openssl. Versión 4 (cápsula). Abre la serie certificados → tls (el desafío "certificados" lo
# desbloquea la parte 2). Sin root, en el sandbox.
LECCION_ID=certificados
LECCION_VERSION=4
LECCION_TITULO="Certificados 1/2: clave privada, pedido (CSR) y certificado autofirmado con openssl"
LECCION_ATOMO=""
LECCION_MINUTOS=25
LECCION_COMANDOS="openssl"
LECCION_REQUIERE="openssl"
LECCION_INSTALAR="sudo apt install openssl"
LECCION_APRENDES='cifrado de clave pública: lo que cierra la clave pública solo lo abre la privada (y al revés: firmar); un certificado es una clave pública + un nombre + la firma de quien lo garantiza; openssl genpkey (la clave, con 600), openssl req -new (el pedido, CSR) y openssl x509 -req (firmarlo); req -x509 en un paso, con -addext subjectAltName; mirar un certificado: x509 -noout -subject -issuer -dates -ext'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: dos claves y una firma"
teoria_1() {
    cat <<'EOF'
En la lección de cifrar, una sola clave cerraba y abría. Acá son DOS, hechas de a par:

   clave PRIVADA   la guardás vos (permisos 600, nunca sale del servidor)
   clave PÚBLICA   se la das a cualquiera

Lo que se cierra con la pública solo lo abre la privada: cualquiera te puede mandar algo
que solo vos leés. Y al revés: lo que FIRMÁS con la privada, cualquiera lo comprueba con la
pública. Así funcionan HTTPS, ssh (lección de ssh: id_ed25519 y id_ed25519.pub) y los
paquetes firmados.

Un CERTIFICADO es una clave pública con un nombre ("soy app.lab") y la FIRMA de alguien que
lo garantiza (una autoridad, CA). El navegador confía en el nombre si confía en quien firmó.

   web.key   la clave privada                (genpkey)
   web.csr   el PEDIDO: clave pública + nombre, para que alguien lo firme   (req -new)
   web.crt   el certificado: el pedido, firmado        (x509 -req)

AUTOFIRMADO: el pedido lo firma su propia clave. Sirve para probar y para lo interno; el
navegador avisa porque nadie de confianza lo garantiza.

   openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out web.key
   openssl req -new -key web.key -subj "/CN=app.lab/O=Lab" -out web.csr
   openssl x509 -req -in web.csr -signkey web.key -days 90 -out web.crt

Demo 1: un par de claves, y lo que tiene adentro un certificado.
EOF
}

TEORIA_TIT[2]="En un paso, con varios nombres; y cómo mirarlo"
teoria_2() {
    cat <<'EOF'
Para una prueba rápida, req -x509 hace la clave y el certificado autofirmado de una vez:

   openssl req -x509 -newkey rsa:2048 -nodes -keyout api.key -out api.crt -days 365 \
       -subj "/CN=api.lab" -addext "subjectAltName=DNS:api.lab,DNS:www.api.lab"

   -nodes          la clave sin contraseña (un servicio que arranca solo no puede tipearla)
   -addext …       los NOMBRES ALTERNATIVOS (SAN): hoy el navegador mira estos, no el CN

Mirar un certificado (o un pedido):

   openssl x509 -in web.crt -noout -subject -issuer   a nombre de quién, y quién firmó
   openssl x509 -in web.crt -noout -dates             desde cuándo y hasta cuándo
   openssl x509 -in web.crt -noout -ext subjectAltName
   openssl x509 -in web.crt -noout -text              todo
   openssl req  -in web.csr -noout -subject           el nombre de un pedido

En un autofirmado, subject e issuer son iguales. Los tres archivos son texto (PEM): entre
BEGIN y END, base64 (lección de base64). La .key es la única que importa esconder.

Demo 2: el certificado de una página de verdad no se ve sin red; el de tu sistema, sí.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ la .key con 644
    Cualquiera en la máquina se hace pasar por vos.   → chmod 600 (genpkey ya la crea así)
  ✘ solo el CN, sin subjectAltName
    Los navegadores lo rechazan.   → -addext "subjectAltName=DNS:…"
  ✘ mandarle la .key a la CA
    A la CA va el .csr; la clave no sale nunca.
  ✘ -subj "CN=app.lab" sin la barra
    req lo rechaza.   → "/CN=app.lab/O=…"

Machete:

  openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out X.key
  openssl req -new -key X.key -subj "/CN=NOMBRE" -out X.csr
  openssl x509 -req -in X.csr -signkey X.key -days N -out X.crt
  openssl req -x509 -newkey rsa:2048 -nodes -keyout X.key -out X.crt -days N -subj … -addext …
  openssl x509 -in X.crt -noout -subject -issuer -dates -ext subjectAltName

Dónde leerlo:

  man openssl-req     →  /-addext   /-nodes   /-subj
  man openssl-x509    →  /-signkey   /-dates   /-ext
  man openssl-genpkey →  /rsa_keygen_bits
EOF
}

preparar() {
    :   # el sandbox empieza vacío: todo lo creás vos
}

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="un par de claves, y lo que tiene adentro un certificado"
DEMO_CMD[1]='openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out /tmp/demo.key 2>/dev/null
ls -l /tmp/demo.key; head -n 1 /tmp/demo.key
openssl pkey -in /tmp/demo.key -pubout | head -n 2
rm -f /tmp/demo.key'
DEMO_TXT[1]="genpkey la creó con rw------- (solo vos): es la privada. pkey -pubout saca la pública DE la
privada (son un par). Los dos son texto PEM: una línea BEGIN, base64, y una END."

DEMO_TIT[2]="el certificado de una página de verdad no se ve sin red; el de tu sistema, sí"
DEMO_CMD[2]='ls /etc/ssl/certs | head -n 4
openssl x509 -in /etc/ssl/certs/ISRG_Root_X1.pem -noout -subject -issuer -enddate 2>/dev/null || echo "(no está ese: probá con otro de /etc/ssl/certs)"'
DEMO_TXT[2]="/etc/ssl/certs son las autoridades en las que confía tu sistema. Una raíz se firma a sí misma
(subject = issuer): la confianza empieza en algún lado. Por eso un autofirmado tuyo no vale
afuera: no está en esa lista."

# ── pasos ───────────────────────────────────────────────────────────────────

_bits() { openssl pkey -in "$1" -noout -text 2>/dev/null | head -n1 | grep -o '[0-9]\+ bit' | cut -d' ' -f1; }
_pub() { openssl pkey -in "$1" -pubout 2>/dev/null | sha256sum | cut -c1-16; }
_pubcrt() { openssl x509 -in "$1" -noout -pubkey 2>/dev/null | sha256sum | cut -c1-16; }
_pubcsr() { openssl req -in "$1" -noout -pubkey 2>/dev/null | sha256sum | cut -c1-16; }

PASO_TXT[1]="En el sandbox: una clave privada RSA de 2048 bits, web.key, que solo vos puedas leer."
PASO_AYUDA[1]="genpkey, con el algoritmo y la cantidad de bits. Mirá los permisos después."
PASO_AYUDA2[1]="openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out web.key; ls -l web.key"
PASO_SOL[1]="openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out web.key 2>/dev/null"
PASO_OK[1]="ls -l dice rw-------: genpkey ya la crea solo para vos. Es el único archivo de los tres que
importa esconder: con ella, cualquiera se hace pasar por tu servidor. (Esos +++ que imprime
son el progreso de buscar números primos: no es un error.)"
verificar_1() {
    check_eq "web.key es una clave RSA de 2048 bits" 2048 "$(_bits web.key)"
    check_eq "solo vos la podés leer" 600 "$(stat -c %a web.key 2>/dev/null)"
}

PASO_TXT[2]="El pedido web.csr, hecho con esa clave, para el nombre app.lab (CN) de la organización Lab (O)."
PASO_AYUDA[2]="req -new, con la clave y el nombre en -subj (cada parte empieza con /)."
PASO_AYUDA2[2]="openssl req -new -key web.key -subj \"/CN=app.lab/O=Lab\" -out web.csr
Comprobalo: openssl req -in web.csr -noout -subject"
PASO_SOL[2]="openssl req -new -key web.key -subj '/CN=app.lab/O=Lab' -out web.csr"
PASO_OK[2]="El pedido lleva tu clave PÚBLICA y el nombre, firmados con la privada (así la CA sabe que el
que pide tiene la clave). Es lo que le mandarías a una autoridad: el .csr, nunca la .key.
Sin -subj, req te hacía las preguntas una por una."
verificar_2() {
    case $(openssl req -in web.csr -noout -subject 2>/dev/null) in *"CN=app.lab"*) pass "web.csr es para app.lab" ;; *) fail "web.csr es para app.lab" "CN=app.lab" "$(openssl req -in web.csr -noout -subject 2>&1 | head -n1)" ;; esac
    case $(openssl req -in web.csr -noout -subject 2>/dev/null) in *"O=Lab"*) pass "de la organización Lab" ;; *) fail "de la organización Lab" "O=Lab" "no está" ;; esac
    check_eq "hecho con la clave web.key" "$(_pub web.key)" "$(_pubcsr web.csr)"
}

PASO_TXT[3]="El certificado web.crt: ese pedido, firmado por su propia clave (autofirmado), válido 90 días."
PASO_AYUDA[3]="x509 -req con el pedido, la clave que firma y los días."
PASO_AYUDA2[3]="openssl x509 -req -in web.csr -signkey web.key -days 90 -out web.crt
Comprobalo: openssl x509 -in web.crt -noout -subject -issuer -dates"
PASO_SOL[3]="openssl x509 -req -in web.csr -signkey web.key -days 90 -out web.crt 2>/dev/null"
PASO_OK[3]="subject e issuer dicen lo mismo: se firmó a sí mismo. notAfter, dentro de 90 días: después
de esa fecha, cualquier cliente lo rechaza (por eso hay que vigilar los vencimientos). Sin
-days, x509 le daba 30."
verificar_3() {
    case $(openssl x509 -in web.crt -noout -subject 2>/dev/null) in *"CN=app.lab"*) pass "web.crt es para app.lab" ;; *) fail "web.crt es para app.lab" "subject CN=app.lab" "$(openssl x509 -in web.crt -noout -subject 2>&1 | head -n1)" ;; esac
    check_eq "autofirmado (issuer = subject)" "$(openssl x509 -in web.crt -noout -subject 2>/dev/null | cut -d= -f2-)" "$(openssl x509 -in web.crt -noout -issuer 2>/dev/null | cut -d= -f2-)"
    if openssl x509 -in web.crt -noout -checkend $(( 89 * 86400 )) >/dev/null 2>&1 && ! openssl x509 -in web.crt -noout -checkend $(( 91 * 86400 )) >/dev/null 2>&1; then pass "vale 90 días"; else fail "vale 90 días" "notAfter dentro de 90 días" "$(openssl x509 -in web.crt -noout -enddate 2>/dev/null)"; fi
    check_eq "con la clave pública de web.key" "$(_pub web.key)" "$(_pubcrt web.crt)"
}

PASO_TXT[4]="En un solo comando: api.key (sin contraseña) y api.crt autofirmado por 365 días, para api.lab
y también www.api.lab (como nombres alternativos)."
PASO_AYUDA[4]="req -x509 con -newkey y -nodes; los dos nombres van en -addext subjectAltName."
PASO_AYUDA2[4]="openssl req -x509 -newkey rsa:2048 -nodes -keyout api.key -out api.crt -days 365 \\
  -subj \"/CN=api.lab\" -addext \"subjectAltName=DNS:api.lab,DNS:www.api.lab\""
PASO_SOL[4]="openssl req -x509 -newkey rsa:2048 -nodes -keyout api.key -out api.crt -days 365 -subj '/CN=api.lab' -addext 'subjectAltName=DNS:api.lab,DNS:www.api.lab' 2>/dev/null"
PASO_OK[4]="openssl x509 -in api.crt -noout -ext subjectAltName lista los dos nombres: el certificado vale
para cualquiera de ellos. Sin -addext, solo tendría el CN, y los navegadores de hoy lo
rechazan. Sin -nodes, te pedía una contraseña para la clave (y nginx no podría arrancar solo)."
verificar_4() {
    local san; san=$(openssl x509 -in api.crt -noout -ext subjectAltName 2>/dev/null)
    case $san in *"DNS:api.lab"*) pass "api.crt vale para api.lab" ;; *) fail "api.crt vale para api.lab" "DNS:api.lab en subjectAltName" "${san:-sin nombres alternativos}" ;; esac
    case $san in *"DNS:www.api.lab"*) pass "y para www.api.lab" ;; *) fail "y para www.api.lab" "DNS:www.api.lab en subjectAltName" "${san:-sin nombres alternativos}" ;; esac
    if openssl x509 -in api.crt -noout -checkend $(( 364 * 86400 )) >/dev/null 2>&1; then pass "vale un año"; else fail "vale un año" "365 días" "$(openssl x509 -in api.crt -noout -enddate 2>/dev/null)"; fi
    if openssl pkey -in api.key -noout -passin pass: >/dev/null 2>&1; then pass "api.key sin contraseña"; else fail "api.key sin contraseña" "una clave que se lee sin pedir nada" "cifrada (o no está)"; fi
    check_eq "y son pareja" "$(_pub api.key)" "$(_pubcrt api.crt)"
}

PASO_TIPO[5]=respuesta
PASO_TXT[5]="De web.key, web.csr y web.crt: ¿cuál es el ÚNICO que no se le manda nunca a nadie?"
PASO_RESP[5]='web.key|.key|key'
PASO_AYUDA[5]="Dos son públicos por naturaleza. ¿Cuál permite hacerse pasar por vos?"
PASO_AYUDA2[5]="La privada."
PASO_SOL[5]="echo web.key"
PASO_OK[5]="web.key: con ella, cualquiera firma como si fuera tu servidor. El .csr va a la CA y el .crt lo
recibe cada cliente que se conecta. Si una clave se filtra, el certificado se REVOCA y se
hace uno nuevo con otra clave (lección siguiente: una CA propia)."

cierre() {
    cat <<'EOF'
  1. ¿Qué se puede hacer con la clave pública y qué solo con la privada?
  2. ¿Qué tiene un certificado, además de la clave pública?
  3. ¿Para qué sirve el .csr? ¿A quién se le manda?
  4. ¿Por qué hoy hace falta subjectAltName, y no alcanza con el CN?
EOF
}
