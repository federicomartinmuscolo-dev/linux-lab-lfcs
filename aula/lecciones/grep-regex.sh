# Lección del Aula · expresiones regulares con grep (desbloquea el átomo "grep-regex")
# Versión 3: la lección corta (~30 min). Las opciones de grep (-i -v -w -c -n -r -l) están en la
# lección anterior, grep; acá, el lenguaje: . [ ] * + ? { } ^ $ ( ) | y -E -o.
LECCION_ID=grep-regex
LECCION_VERSION=3
LECCION_TITULO="Expresiones regulares: describir la forma de un texto"
LECCION_ATOMO=grep-regex
LECCION_MINUTOS=30
LECCION_COMANDOS="grep sort"

ACCESO='10.0.0.1 - ana [24/Nov/2026:10:00:01] "GET /index.html" 200 5120
10.0.0.2 - - [24/Nov/2026:10:00:05] "GET /api/404" 200 88
10.0.0.3 - beto [24/Nov/2026:10:01:10] "GET /admin" 403 120
10.0.0.1 - ana [24/Nov/2026:10:02:00] "GET /falta.html" 404 404
10.0.0.4 - - [24/Nov/2026:10:03:00] "POST /login" 500 0
10.0.0.5 - - [24/Nov/2026:10:03:30] "GET /no-existe" 404 210
10.0.0.4 - - [24/Nov/2026:10:04:00] "POST /login" 503 0
10.0.0.6 - carla [24/Nov/2026:10:05:00] "GET /index.html" 200 5120
10.0.0.2 - - [24/Nov/2026:10:06:00] "GET /otra" 404 99
10.0.0.7 - - [24/Nov/2026:10:07:00] "GET /api/500" 200 500
10.0.0.8 - - [24/Nov/2026:10:08:00] "GET /reporte" 500 0'
USUARIOS='root:x:0:0:root:/root:/bin/bash
ana:x:1000:1000:Ana:/home/ana:/bin/bash
chrootuser:x:1001:1001::/srv/jail:/bin/sh
groot:x:1002:1002:Groot:/home/groot:/bin/bash
Root:x:1003:1003:mayúscula:/home/Root:/bin/sh'
CONTACTOS='Ana Pérez <ana.perez@empresa.com>
beto_99@mail.ar, teléfono 1234
contacto: carla-g@sub.dominio.org
sin-dominio@
mal@dominio.c
@solo-dominio.com'
CONF='# configuración
puerto=8080

   # comentario con sangría
host=web01
#desactivado=1
modo=produccion'

# ── teoría ──────────────────────────────────────────────────────────────────
TEORIA_TIT[1]="El modelo: un patrón describe la FORMA del texto"
teoria_1() {
    cat <<'EOF'
En la lección de grep buscaste texto fijo: POST, root, '" 404 '. Pero muchas veces no
sabés el texto exacto, sabés su FORMA: "tres dígitos seguidos", "algo que empieza con
#", "letras, una arroba y un dominio". Para eso el patrón de grep es una EXPRESIÓN
REGULAR (regex): un mini-lenguaje para describir formas.

Una regex se lee de izquierda a derecha, y cada pieza describe UN lugar del texto.
Las letras y los números se describen a sí mismos: 'POST' es "una P, después una O…".
Algunos símbolos son especiales (parte 2).

¿Quién lee el patrón? Dos intérpretes, en este orden:

   tu línea  ──►  bash  ──►  grep  ──►  motor de regex
                   │                       │
       expande comodines y $variables      interpreta . * [ ] ^ $
       SI EL PATRÓN NO VA ENTRE COMILLAS

Con comillas simples, bash no toca nada. Sin comillas, bash puede "comerse" los * y
[ ] antes: grep a* usuarios.txt busca el nombre de un archivo (demo 6).

Y una opción que vas a usar todo el tiempo con regex:
   -o   imprime solo el PEDAZO que coincidió, uno por renglón (no la línea entera).
        Así se extraen IPs, emails o números de un texto.

Demo 1: -o con un patrón de IP.
EOF
}

TEORIA_TIT[2]="El lenguaje: qué carácter, cuántas veces, dónde"
teoria_2() {
    cat <<'EOF'
   QUÉ CARÁCTER va en ese lugar
     .            cualquier carácter, uno solo              'a.b'  → a1b  axb  a.b
     [abc]        uno de esos                               '[aeiou]'
     [0-9]        uno del rango                             '[0-9][0-9][0-9]'
     [^0-9]       uno que NO esté en el conjunto            '[^ ]'  no-espacio
     [[:digit:]] [[:alpha:]] [[:space:]]   clases POSIX (space incluye el tab)
     \.           un punto DE VERDAD (la \ le saca lo especial)

   CUÁNTAS VECES lo anterior (afectan SOLO a la pieza que tienen justo antes)
     *            cero o más                                'ro*t' → rt  rot  root
     +            una o más                                 'ro+t' → rot  root
     ?            cero o una                                'https?' → http  https
     {3}  {2,}  {2,4}    exactamente 3 · 2 o más · entre 2 y 4

   DÓNDE en la línea
     ^            el principio de la línea                  '^#'  empieza con #
     $            el final de la línea                      '/bin/sh$'  termina así

   AGRUPAR Y ELEGIR
     ( )          agrupa: el cuantificador afecta al grupo  '(ab)+' → ab  abab
     |            una cosa o la otra                        'GET|POST'

⚠ El * de una regex NO es el * del shell. En el shell, * es "cualquier cosa"; en una
  regex es "lo anterior, cero o más veces". "Cualquier cosa" en regex es .*
  Por eso grep 'a*' coincide con TODAS las líneas: "cero a" se cumple siempre.

Leer una regex armada, pieza por pieza:
   '^[0-9]+\.[0-9]+'   →  al principio, uno o más dígitos, un punto, uno o más dígitos

Demos 2, 3 y 4: el punto, el * y las clases.
EOF
}

TEORIA_TIT[3]="Básica contra extendida, y armar un patrón por partes"
teoria_3() {
    cat <<'EOF'
grep entiende DOS dialectos de regex, por razones históricas:

   grep 'patrón'       BÁSICA: +  ?  |  ( )  { }  son caracteres comunes (para que sean
                       especiales llevan barra: \+  \|  \{2\})
   grep -E 'patrón'    EXTENDIDA: son especiales tal cual. La cómoda: usala siempre.

   . * [ ] ^ $ funcionan igual en los dos. Por eso 'ro+t' sin -E no encuentra root:
   busca el texto "ro+t", con un + de verdad.

Armar un patrón por partes (el email del paso 5):

   usuario       [A-Za-z0-9._-]+       letras, números, punto, guion, guion bajo
   arroba        @
   dominio       [A-Za-z0-9.-]+        letras, números, puntos, guiones
   punto         \.                    un punto literal
   terminación   [A-Za-z]{2,}          dos o más letras (com, ar, org)

   juntos, con -o para quedarte solo con el email:
   grep -oE '[A-Za-z0-9._-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}' contactos.txt

Cada parte filtra un error: 'sin-dominio@' no tiene dominio, 'mal@dominio.c' tiene una
terminación de 1 letra.

Para no repetir lo que sacaste con -o: sort -u ordena las líneas y deja una de cada
(la lección de sort lo explica a fondo).

Demo 5: sacar comentarios y líneas vacías con ^, $ y |.
EOF
}

TEORIA_TIT[4]="Errores típicos, machete y dónde leerlo"
teoria_4() {
    cat <<'EOF'
  ✘ grep 'a*'  para "las que tienen a"      * es "cero o más": trae todas. → 'a'
  ✘ grep a* archivo  (sin comillas)         bash expande a* antes.  → 'a*'
  ✘ grep 'a.b'  para el texto a.b           . es cualquiera.        → 'a\.b'
  ✘ grep 'ro+t'  y no encuentra root        sin -E, + es común.     → grep -E
  ✘ grep -v '^#'  y quedan comentarios      tienen espacios antes.  → '^[[:space:]]*#'

Machete:

  .  [abc]  [^abc]  [0-9]  [[:space:]]   un carácter
  *  +  ?  {3}  {2,}                     cuántas veces lo anterior
  ^  $                                   principio y fin de la línea
  ( )  |                                 grupo y "o"          \.  un punto literal
  grep -E 'regex' f        extendida      grep -oE 'regex' f   solo lo que coincide
  grep -vE '^[[:space:]]*(#|$)' f        una config sin comentarios ni vacías

Dónde leerlo:

  man grep  →  /^REGULAR EXPRESSIONS    el lenguaje entero, con las clases [[:...:]]
            →  /Basic vs Extended       qué cambia entre grep y grep -E
  man 7 regex  →  la referencia completa de las regex POSIX

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    printf '%s\n' "$ACCESO" > acceso.log
    printf '%s\n' "$USUARIOS" > usuarios.txt
    printf '%s\n' "$CONTACTOS" > contactos.txt
    printf '%s\n' "$CONF" > app.conf
}

# ── demos ───────────────────────────────────────────────────────────────────
DEMO_TIT[1]="-o: solo lo que coincide"
DEMO_CMD[1]="grep -oE '^[0-9.]+' acceso.log | head -n 3
grep -oE '[a-z._-]+@[a-z.-]+' contactos.txt"
DEMO_TXT[1]="-o recorta: cada coincidencia en su renglón, sin el resto de la línea. '^[0-9.]+' es
'al principio, dígitos y puntos': la IP. El patrón de email es flojo a propósito: dejó
pasar mal@dominio.c y perdió beto_99@mail.ar (no acepta números). En el paso 5 armás
uno bien."

DEMO_TIT[2]="el punto es cualquier carácter"
DEMO_CMD[2]="echo 'a1b axb a.b' | grep -o 'a.b'
echo 'a1b axb a.b' | grep -o 'a\.b'"
DEMO_TXT[2]="'a.b' encontró las tres: el punto acepta 1, x o un punto. Con \\. el punto es literal
y solo queda a.b."

DEMO_TIT[3]="por dentro: el * de regex no es el del shell"
DEMO_CMD[3]="echo 'rt rot root' | grep -o 'ro*t'
printf 'hola\nxyz\n' | grep 'a*'
printf 'hola\nxyz\n' | grep 'a.*'"
DEMO_TXT[3]="'ro*t' = una r, CERO O MÁS o, una t: entran rt, rot y root. El * afecta solo a la o.
'a*' trajo también xyz, que no tiene ninguna a: 'cero a' se cumple en cualquier
línea. Lo que en el shell es *, en regex es .*: 'a.*' exige una a y después lo que sea."

DEMO_TIT[4]="regex básica contra extendida"
DEMO_CMD[4]="echo 'root roooot ro+t' | grep -o 'ro+t'
echo 'root roooot ro+t' | grep -oE 'ro+t'
echo 'root roooot ro+t' | grep -o 'ro\+t'"
DEMO_TXT[4]="Sin -E, el + es un carácter común: solo encontró el texto 'ro+t'. Con -E, + es
'una o más': root y roooot. En la básica, para que el + sea especial va con barra
(\\+). Usá -E y te olvidás de las barras."

DEMO_TIT[5]="sacar comentarios y líneas vacías"
DEMO_CMD[5]="grep -v '^#' app.conf
grep -vE '^[[:space:]]*(#|\$)' app.conf"
DEMO_TXT[5]="El primero deja pasar la línea vacía y el comentario con sangría (su # no está al
principio). El segundo acepta espacios antes del #, y la alternativa \$ (la línea
termina enseguida) descarta las vacías."

DEMO_TIT[6]="por dentro: sin comillas, bash se mete primero"
DEMO_CMD[6]='echo grep a* usuarios.txt
grep a* usuarios.txt; echo "código de grep: $?"
grep "a*" usuarios.txt | head -n 2'
DEMO_TXT[6]="El echo muestra lo que grep RECIBE de verdad: bash expandió a* con los archivos de
la carpeta (acceso.log app.conf). Entonces grep buscó el texto 'acceso.log' en
app.conf y usuarios.txt, no encontró nada y devolvió 1. Con comillas, el patrón
llegó intacto."

# ── pasos ───────────────────────────────────────────────────────────────────
PASO_TIPO[1]=respuesta
PASO_TXT[1]="¿Cuántas líneas de usuarios.txt TERMINAN en /bin/sh?"
PASO_RESP[1]='2'
PASO_AYUDA[1]="Hay un símbolo que quiere decir 'el final de la línea'."
PASO_AYUDA2[1]="\$ al final del patrón ancla al fin de la línea: '/bin/sh\$' solo coincide si después
de sh no hay nada más. Con -c contás: grep -c '/bin/sh\$' usuarios.txt"
PASO_SOL[1]="grep -c '/bin/sh\$' usuarios.txt"
PASO_OK[1]="2: chrootuser y Root. Sin el \$, '/bin/sh' también habría encontrado algo como /bin/shell.
^ y \$ no son caracteres del texto: son LUGARES (el principio y el final de la línea).
Por eso '^root:' es la forma exacta de pedir la línea del usuario root en /etc/passwd."

PASO_TXT[2]="Guardá en codigos.txt el código de respuesta de cada pedido de acceso.log (los 3
dígitos, sin nada más), uno por línea y en orden."
PASO_AYUDA[2]="Dos grep -o en fila: el primero saca la comilla, el espacio y 3 dígitos; el segundo,
de eso, solo los dígitos."
PASO_AYUDA2[2]="'\" [0-9]{3}' describe 'comilla, espacio, tres dígitos': el código, anclado a la
estructura como en la lección de grep. -oE lo recorta. Después, del pedazo '\" 404',
grep -oE '[0-9]{3}' deja solo el número:
grep -oE '\" [0-9]{3}' acceso.log | grep -oE '[0-9]{3}' > codigos.txt"
PASO_SOL[2]="grep -oE '\" [0-9]{3}' acceso.log | grep -oE '[0-9]{3}' > codigos.txt"
PASO_OK[2]="11 códigos, uno por pedido. {3} es 'exactamente tres veces lo anterior', y [0-9] 'un
dígito': juntos, tres dígitos.
Sin el ancla de la comilla, '[0-9]{3}' también agarraba los bytes (5120 → 512) y las
rutas (/api/404): el patrón tiene que describir la forma Y el lugar."
verificar_2() { check_contenido "codigos.txt tiene los 11 códigos en orden" codigos.txt $'200\n200\n403\n404\n500\n404\n503\n200\n404\n200\n500\n'; }

PASO_TXT[3]="Guardá en ips.txt las IPs que recibieron algún código 500 o 503, una por línea, sin
repetir."
PASO_AYUDA[3]="Tres piezas: un grep -E con el código anclado ('\" 50[03] '), otro que recorte la
IP del principio (-oE '^[0-9.]+') y sort -u para no repetir."
PASO_AYUDA2[3]="Es una cadena de filtros: el primero se queda con las LÍNEAS que tienen el
código ([03] es 'un 0 o un 3'), el segundo saca de cada línea solo la IP del
principio (-o con ^), y el tercero ordena y elimina las repetidas."
PASO_SOL[3]="grep -E '\" 50[03] ' acceso.log | grep -oE '^[0-9.]+' | sort -u > ips.txt"
PASO_OK[3]="10.0.0.4 (dos veces, con 500 y 503: sort -u la dejó una) y 10.0.0.8.
Sin anclar se te colaba 10.0.0.7: su pedido es a /api/500 y pesa 500 bytes, pero
salió bien (200).
'50[03]' es un 5, un 0 y después un 0 o un 3: el [ ] vale por un solo carácter, como
en los comodines."
verificar_3() {
    check_conjunto "ips.txt tiene las IPs con 500 o 503" ips.txt $'10.0.0.4\n10.0.0.8'
    check_eq "sin repetir" 2 "$(grep -c . ips.txt 2>/dev/null)"
}

PASO_TIPO[4]=respuesta
PASO_TXT[4]="El error típico del *. ¿Cuántas líneas de app.conf cuenta  grep -c 'x*' app.conf ?
(app.conf no tiene ninguna x)"
PASO_RESP[4]='7'
PASO_AYUDA[4]="Corrélo. Después pensá qué quiere decir * en una regex."
PASO_AYUDA2[4]="En una regex, * es 'lo anterior, CERO o más veces'. 'x*' se cumple con cero x, y cero
x hay en cualquier línea, incluso en la vacía."
PASO_SOL[4]="grep -c 'x*' app.conf"
PASO_OK[4]="7: TODAS las líneas, aunque ninguna tenga x. 'Cero x' siempre se cumple.
Es el error de pensar el * como el del shell. Para 'tiene una x': 'x'. Para 'una x y
después cualquier cosa': 'x.*'. Para 'empieza con x': '^x'."

PASO_TXT[5]="Guardá en emails.txt las direcciones de email VÁLIDAS de contactos.txt, una por
línea, en el orden en que aparecen. Válida = usuario@dominio.terminación, con
terminación de 2 o más letras. El usuario puede tener letras, números, punto, guion
y guion bajo."
PASO_AYUDA[5]="grep -oE con cinco partes: [A-Za-z0-9._-]+ para el usuario, @, un dominio con
letras, números, puntos y guiones, y al final \\. seguido de [A-Za-z]{2,}."
PASO_AYUDA2[5]="Armalo pieza por pieza (parte 3 de la teoría): cada pieza describe un tramo
del email, y + o {2,} dicen cuántas veces se repite. -o es indispensable: sin -o,
grep te da la línea entera. El \\. es un punto literal: sin la barra sería
'cualquier carácter'."
PASO_SOL[5]="grep -oE '[A-Za-z0-9._-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}' contactos.txt > emails.txt"
PASO_OK[5]="Tres emails válidos, cada uno en su renglón gracias a -o.
Quedaron afuera: 'sin-dominio@' (después de la @ no hay dominio), 'mal@dominio.c' (la
terminación tiene 1 letra y {2,} pide 2 o más) y '@solo-dominio.com' (antes de la @
no hay usuario, y + pide al menos uno)."
verificar_5() { check_contenido "emails.txt tiene los 3 emails válidos, en orden" emails.txt $'ana.perez@empresa.com\nbeto_99@mail.ar\ncarla-g@sub.dominio.org\n'; }

PASO_TIPO[6]=respuesta
PASO_TXT[6]="Corré  echo 'root roooot' | grep -c 'ro+t'  . ¿Qué número da?"
PASO_RESP[6]='0'
PASO_AYUDA[6]="Corrélo y pensá en qué dialecto de regex está grep sin opciones."
PASO_AYUDA2[6]="Sin -E, grep usa la regex BÁSICA, donde + es un carácter común: 'ro+t' busca el texto
r, o, +, t, que no está. Con -E, + es 'una o más'."
PASO_SOL[6]="echo 'root roooot' | grep -c 'ro+t'"
PASO_OK[6]="0: sin -E, el + es un + de verdad, y 'root roooot' no tiene ningún +.
Con grep -cE 'ro+t' da 1 (una línea). Por eso conviene usar -E siempre que el patrón
tenga + ? | ( ) o { }."

PASO_TXT[7]="Guardá en limpio.conf las líneas de app.conf que NO son comentarios ni están vacías,
en el mismo orden. Un comentario empieza con # (puede haber espacios antes)."
PASO_AYUDA[7]="grep -v para invertir, con -E y un patrón anclado al principio: espacios
opcionales ([[:space:]]*) y después un # o el fin de línea: (#|\$)."
PASO_AYUDA2[7]="Pensalo al revés: primero describí las líneas que NO querés, y -v se queda con
el resto. Las que no querés empiezan (^) con cero o más espacios ([[:space:]]*) y
después tienen un # o se terminan ahí mismo (\$). Juntos:  ^[[:space:]]*(#|\$)"
PASO_SOL[7]="grep -vE '^[[:space:]]*(#|\$)' app.conf > limpio.conf"
PASO_OK[7]="Quedaron las tres líneas de configuración, en orden.
Con  grep -v '^#'  se te colaban la línea vacía y el comentario con sangría: su # no
está en el principio exacto de la línea (demo 5).
Es la forma clásica de leer una config sin ruido:
grep -vE '^[[:space:]]*(#|\$)' /etc/ssh/sshd_config"
verificar_7() { check_contenido "limpio.conf tiene solo las líneas de configuración" limpio.conf $'puerto=8080\nhost=web01\nmodo=produccion\n'; }

cierre() {
    cat <<'EOF'
  1. ¿Qué significa el * en una regex? ¿Por qué  grep 'x*'  trae todas las líneas?
  2. ¿Qué significa el punto en una regex y cómo buscás un punto de verdad?
  3. ¿Qué cambia -E? ¿Por qué 'ro+t' sin -E no encuentra root?
  4. ¿Qué hacen ^ y $? ¿Por qué no son caracteres del texto?
EOF
}
