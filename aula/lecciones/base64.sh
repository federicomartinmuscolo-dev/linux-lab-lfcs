# Lección del Aula · binarios, parte 2 de 3: base64 (sin desafío propio: lo desbloquea cifrar)
# Versión 4 (cápsula). Parte 1: mirar los bytes (bytes). Parte 3: codificar no es cifrar (cifrar).
LECCION_ID=base64
LECCION_VERSION=4
LECCION_TITULO="binarios 2/3: base64, bytes como texto"
LECCION_ATOMO=
LECCION_MINUTOS=20
LECCION_COMANDOS="base64"
LECCION_APRENDES="base64 pasa cualquier byte a letras seguras, y vuelve exacto; de 3 bytes salen 4 letras, y el = rellena; base64 -d decodifica y -w0 da una sola línea; la trampa de echo: el \n de más"

_PNG_B64="iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg=="
MENSAJE='la reunión se pasó a las 15 hs'
SECRETO='Nos vemos en el Puerto 8080'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="base64 por dentro: de 3 bytes a 4 letras"
teoria_1() {
    cat <<'EOF'
El problema que resuelve: muchos canales (el mail, JSON, una cabecera HTTP, una URL)
solo aceptan TEXTO común. Un byte 00 o ff los rompe. base64 convierte cualquier fila
de bytes en una fila de letras seguras, y se puede volver atrás exacto.

Cómo lo hace, paso a paso, con el texto "hol":

   1. los 3 bytes, en bits (8 cada uno):
        h          o          l
        01101000   01101111   01101100

   2. los MISMOS 24 bits, reagrupados de a 6:
        011010   000110   111101   101100
          26        6       61       44

   3. cada número de 0 a 63 es una letra del alfabeto de base64:
        A-Z = 0 a 25 · a-z = 26 a 51 · 0-9 = 52 a 61 · + = 62 · / = 63
          26 → a     6 → G     61 → 9     44 → s

   $ printf 'hol' | base64
   aG9s

   De cada 3 bytes salen 4 letras: el resultado es un tercio más grande.

¿Y si la cantidad de bytes no es múltiplo de 3? Se completa con =, que significa
"acá no había nada":

   printf 'hola'  | base64     aG9sYQ==      (4 bytes: sobran 1 → dos =)
   printf 'holaa' | base64     aG9sYWE=      (5 bytes: sobran 2 → un =)

Las opciones:
   base64 f            codifica (corta la salida en líneas de 76 caracteres)
   base64 -w0 f        codifica en UNA sola línea (para pegarla en un JSON o un comando)
   base64 -d f         decodifica. Con algo que no es base64 válido: "invalid input"

⚠ La trampa de echo: echo agrega un salto de línea (\n, byte 0a) al final, y ese byte
  también se codifica:

   printf 'hola' | base64     aG9sYQ==      ← h o l a
   echo 'hola'   | base64     aG9sYQo=      ← h o l a \n    (¡otro resultado!)

   Para codificar un texto EXACTO (una credencial), printf sin \n, o echo -n.

Demos 1, 2 y 3: ida y vuelta, los bits reagrupados, y el byte de más de echo.
EOF
}

TEORIA_TIT[2]="Errores típicos, machete y dónde leerlo"
teoria_2() {
    cat <<'EOF'
  ✘ echo 'texto' | base64  para algo exacto
    echo agrega un \n que también se codifica. → printf 'texto' | base64
  ✘ base64 f  y la salida sale cortada en varias líneas
    Corta cada 76 caracteres.                  → base64 -w0 f
  ✘ base64 -d  con algo que no es base64       → "invalid input": revisá que esté completo

Machete:

  printf 'x' | base64   codificar exacto     base64 -w0   en una línea
  base64 -d f            decodificar          echo -n 'x'  echo sin el \n

Dónde leerlo:

  man base64   →  /-d     /-w

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    mkdir -p muestras
    base64 -d <<< "$_PNG_B64" > muestras/vacaciones.txt          # el PNG de verdad
    printf 'esto no es una imagen\n' > muestras/logo.png
    echo "datos comprimidos" | gzip -n > muestras/informe.pdf
    printf '%%PDF-1.4\n%% documento\n' > muestras/foto.jpg
    printf '%s' "$MENSAJE" | base64 > mensaje.b64
    { head -c 200 /dev/zero; printf 'CLAVE=dragon42'; head -c 100 /dev/zero
      printf 'version 1.0.3'; head -c 50 /dev/zero; } > firmware.bin
    echo hola | gzip -n > paquete.gz
    tr 'A-Za-z' 'N-ZA-Mn-za-m' <<< "$SECRETO" > secreto.rot13
}

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="base64 ida y vuelta, y la trampa de echo"
DEMO_CMD[1]="printf 'hola' | base64
echo 'hola' | base64
echo aG9sYQ== | base64 -d; echo"
DEMO_TXT[1]="Con echo, el salto de línea final también se codifica y el resultado cambia
(aG9sYQo=). base64 -d vuelve atrás sin pedir nada: el echo del final es solo para que
el prompt no quede pegado."

DEMO_TIT[2]="por dentro: base64 reagrupa los bits"
DEMO_CMD[2]="printf 'hol' | xxd -b
printf 'hol' | base64
printf 'hola' | base64
printf 'holaa' | base64"
DEMO_TXT[2]="xxd -b muestra los 24 bits de 'hol'. Reagrupados de a 6 son 26, 6, 61 y 44, que en el
alfabeto de base64 son a, G, 9 y s: aG9s. Con 4 o 5 bytes sobran bits para un grupo
incompleto, y base64 completa con = : uno o dos, según cuánto falte."

DEMO_TIT[3]="por dentro: el byte de más de echo"
DEMO_CMD[3]="printf 'hola' | xxd
echo 'hola' | xxd
echo -n 'hola' | xxd"
DEMO_TXT[3]="printf mandó 4 bytes (68 6f 6c 61). echo mandó 5: el 0a del final es el salto de línea
(a la derecha, el punto después de hola). echo -n no lo agrega. Ese 0a es el que
cambia el resultado de base64, de un hash o de una comparación."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TXT[1]="mensaje.b64 está codificado en base64. Guardá el texto original en mensaje.txt"
PASO_AYUDA[1]="base64 tiene una opción para decodificar."
PASO_AYUDA2[1]="Decodificar es hacer el camino al revés: cada 4 letras de base64 se convierten
en sus 24 bits, se reagrupan de a 8 y vuelven a ser los 3 bytes originales. No hace
falta ninguna clave: la regla es pública. La opción es una letra (decode)."
PASO_SOL[1]='base64 -d mensaje.b64 > mensaje.txt'
PASO_OK[1]="'la reunión se pasó a las 15 hs': base64 -d deshizo la codificación sin pedir nada.
Cualquiera que tenga el archivo puede leerlo. Nunca guardes contraseñas 'protegidas'
con base64.
Fijate que las letras con acento también volvieron bien: base64 trabaja con bytes, y
los 2 bytes de cada letra con acento viajaron intactos."
verificar_1() { check_contenido "mensaje.txt tiene el texto original" mensaje.txt "$MENSAJE"; }

PASO_TIPO[2]=respuesta
PASO_TXT[2]="El error típico. Corré los dos y compará:
    echo 'admin' | base64
    printf 'admin' | base64
¿Dan el mismo resultado? (si o no)"
PASO_RESP[2]='no'
PASO_AYUDA[2]="Corrélos uno abajo del otro y fijate en el final de cada uno. Para entender por
qué, pasá cada uno por xxd en vez de base64."
PASO_AYUDA2[2]="base64 codifica TODOS los bytes que le llegan. echo manda 'admin' y un salto de
línea (el byte 0a); printf manda solo 'admin'. Son entradas distintas, de 6 y de 5
bytes: los resultados no pueden ser iguales."
PASO_SOL[2]='[ "$(echo admin | base64)" = "$(printf admin | base64)" ] && echo si || echo no'
PASO_OK[2]="No: echo dio YWRtaW4K y printf dio YWRtaW4=.
echo agregó un salto de línea (0a) al final, y ese byte también se codificó (demo 3).
El texto 'se ve igual', pero los bytes no.
Si esa codificación era una credencial, la del echo no funciona: el servidor espera
'admin', no 'admin' más un salto de línea. El paso siguiente es eso, en serio."

PASO_TXT[3]="Codificá en base64 el texto  admin:secreto  EXACTO (sin salto de línea al final) y
guardá el resultado en credencial.b64"
PASO_AYUDA[3]="echo agrega un salto de línea que también se codificaría (paso 4). printf no lo
agrega si no se lo pedís."
PASO_AYUDA2[3]="Lo que tiene que llegarle a base64 son exactamente los 13 bytes de
'admin:secreto', ni uno más. printf imprime su texto tal cual (el salto de línea solo
aparece si escribís \\n). Su salida, por un pipe, a base64, y la de base64 al archivo."
PASO_SOL[3]="printf 'admin:secreto' | base64 > credencial.b64"
PASO_OK[3]="YWRtaW46c2VjcmV0bw==: los 13 bytes exactos, completados con dos =.
Es exactamente lo que viaja en una cabecera HTTP 'Authorization: Basic'. Por eso sin
HTTPS es como mandarla en texto plano (lo ves en la parte 3).
Con echo habrías obtenido YWRtaW46c2VjcmV0bwo=: un byte más codificado, y una
credencial que el servidor rechaza."
verificar_3() {
    [ -f credencial.b64 ] || { fail "existe credencial.b64" "un archivo" "no existe"; return; }
    local enc; enc=$(tr -d ' \r\n' < credencial.b64)
    if [ "$enc" = "YWRtaW46c2VjcmV0bw==" ]; then pass "credencial.b64 codifica admin:secreto exacto"
    elif [ "$enc" = "YWRtaW46c2VjcmV0bwo=" ]; then fail "credencial.b64 codifica admin:secreto exacto" "el texto sin salto de línea" "se codificó también un salto de línea"
    else fail "credencial.b64 codifica admin:secreto exacto" "base64 de admin:secreto" "otra cosa"; fi
}

PASO_TIPO[4]=respuesta
PASO_TXT[4]="Para cerrar: ¿qué texto es  aG9sYQ==  en base64?"
PASO_RESP[4]='hola'
PASO_AYUDA[4]="Decodificalo. base64 -d lee de la entrada si no le das un archivo."
PASO_AYUDA2[4]="echo aG9sYQ== | base64 -d. Acá no importa el \\n de echo: lo que se decodifica son las
letras, y el \\n que agrega echo, base64 -d lo ignora."
PASO_SOL[4]='echo aG9sYQ== | base64 -d'
PASO_OK[4]="hola: 4 bytes. De los 3 primeros (h o l) salen 4 letras (aG9s); el cuarto (a) da 2
letras más (YQ), y los dos = completan el último grupo de 4.
Cuando veas == al final de algo, es casi seguro base64."

cierre() {
    cat <<'EOF'
  1. ¿Qué problema resuelve base64? ¿Por qué el resultado es más largo?
  2. ¿Qué significa el = del final?
  3. ¿Por qué  echo admin | base64  y  printf admin | base64  dan distinto?
EOF
}
