# Lección del Aula · binarios, parte 1 de 3: mirar los bytes (sin desafío propio: lo desbloquea cifrar)
# Versión 4 (cápsula). Parte 2: base64. Parte 3: codificar, ofuscar y cifrar (cifrar).
LECCION_ID=bytes
LECCION_VERSION=4
LECCION_TITULO="binarios 1/3: todo archivo es una fila de bytes (file, xxd, strings)"
LECCION_ATOMO=
LECCION_MINUTOS=25
LECCION_COMANDOS="file xxd od strings"
LECCION_APRENDES="todo archivo es una fila de bytes, y la extensión puede mentir; el hexadecimal: dos dígitos por byte; los números mágicos y file; xxd -l -p: mirar los bytes; strings: el texto escondido en un binario"

_PNG_B64="iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg=="
MENSAJE='la reunión se pasó a las 15 hs'
SECRETO='Nos vemos en el Puerto 8080'

# ── teoría ──────────────────────────────────────────────────────────────────
TEORIA_TIT[1]="El modelo: para Linux, todo archivo es una fila de bytes"
teoria_1() {
    cat <<'EOF'
Para Linux no existen "archivos de texto", "imágenes" o "programas". Existe una sola
cosa: una FILA DE BYTES. Lo que la hace texto, imagen o programa es qué bytes tiene y
quién los interpreta.

Un byte son 8 bits: un número del 0 al 255. Para escribirlo cómodo se usa el sistema
HEXADECIMAL (base 16: 0-9 y a-f), donde cada byte son exactamente DOS dígitos:

      decimal     0     10     104    255
      hex         00    0a     68     ff
      bits        00000000  00001010  01101000  11111111

El texto también son bytes: cada carácter tiene su número en una tabla (ASCII, y su
extensión UTF-8). Un archivo que dice "hola" y termina en salto de línea es esto:

      bytes en hex     68   6f   6c   61   0a
      carácter          h    o    l    a   \n  (salto de línea, invisible)

      (Las letras con acento y la ñ ocupan 2 bytes en UTF-8.)

¿Y la extensión, el .txt o el .png? Es solo parte del NOMBRE: Linux no la mira, y
puede mentir. "foto.jpg" puede ser un programa.

Para saber qué es un archivo DE VERDAD hay que mirar sus bytes. Casi todos los
formatos empiezan con una firma fija, sus "números mágicos":

      PNG    89 50 4e 47    (\x89 P N G)          gzip   1f 8b
      PDF    25 50 44 46    (% P D F)             zip    50 4b   (P K)
      ELF    7f 45 4c 46    (\x7f E L F)  ← los programas de Linux
      JPEG   ff d8 ff                             script #!     23 21

Es una serie de tres partes chicas: mirar los bytes (hoy), pasarlos como texto
(base64, en la parte 2), y la diferencia entre codificar, ofuscar y cifrar (parte 3).
En ciberseguridad es el día a día: un "factura.pdf" que es un ejecutable.
EOF
}

TEORIA_TIT[2]="Mirar los bytes: file, xxd, od y strings"
teoria_2() {
    cat <<'EOF'
file: "¿qué es esto?"

   file lee los PRIMEROS bytes del archivo y los compara con su catálogo de números
   mágicos. El nombre no lo usa para nada.

   $ file muestras/vacaciones.txt
   muestras/vacaciones.txt: PNG image data, 1 x 1, 8-bit/color RGBA
   $ file -b f   sin el nombre adelante · file -L f   sigue los enlaces simbólicos

xxd: los bytes, tal cual

   $ xxd -l 16 muestras/vacaciones.txt
   00000000: 8950 4e47 0d0a 1a0a 0000 000d 4948 4452  .PNG........IHDR
   └posición┘ └──────── los bytes, en hex ─────────┘  └─ como texto ──┘

   · la posición (en hex) del primer byte de la fila
   · 16 bytes en hex, agrupados de a 2
   · los mismos bytes como texto: lo que no es imprimible sale como un punto

   -l N    solo N bytes          -s N     desde el byte N (saltea los primeros)
   -p      hex "plano": solo los dígitos, sin posición ni texto
   -b      en BITS en vez de hex (lo vas a usar en la parte 2)
   -r      al revés: de hex a binario. Con -p:  xxd -p f | xxd -r -p  devuelve f

od, la alternativa POSIX:  od -c f  muestra cada byte como carácter (\n, \r, \0)

strings: el texto que hay escondido en un binario

   Un programa compilado es casi todo bytes ilegibles, pero adentro tiene textos:
   mensajes de error, rutas, URLs, versiones, a veces claves. strings busca las
   secuencias de 4 o más caracteres imprimibles seguidos y te muestra solo esas.

   $ cat firmware.bin            ← basura en la terminal (o nada)
   $ strings firmware.bin
   CLAVE=dragon42
   version 1.0.3
   $ strings -n 10 f             solo secuencias de 10 o más (menos ruido)

Demos 1 a 5: file, xxd, strings, file por dentro, y de hex a bytes.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ confiar en la extensión                  → file foto.jpg (mira los números mágicos)
  ✘ cat binario  para ver qué tiene
    Llena la terminal de basura (reset la arregla).  → strings · xxd | less · file
  ✘ comparar firmas con espacios ('1f8b 0800')  → xxd -p -l 4 f  (plano: 1f8b0800)

Machete:

  file f   qué es (por el contenido)      xxd -l 16 f   los primeros 16 bytes en hex
  xxd -p -l 4 f   la firma, plana         xxd -r -p  de hex a bytes
  strings f   el texto escondido (-n 10: menos ruido)        od -c f   byte por byte

  Firmas:  PNG 89504e47 · gzip 1f8b · PDF 25504446 · ELF 7f454c46 · zip 504b

Dónde leerlo:

  man file     →  /-b     /-L
  man xxd      →  /-p     /-l     /-r
  man strings  →  /-n
  man ascii    →  la tabla de caracteres con sus números en hex (h = 68, \n = 0a)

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
DEMO_TIT[1]="file mira adentro, no el nombre"
DEMO_CMD[1]='file muestras/*'
DEMO_TXT[1]="Cuatro nombres, cuatro mentiras: el .txt es un PNG, el .png es texto, el .pdf es un
gzip y el .jpg es un PDF. file leyó los primeros bytes de cada uno y los comparó con su
catálogo de números mágicos."

DEMO_TIT[2]="los bytes en hexadecimal"
DEMO_CMD[2]='xxd -l 16 muestras/vacaciones.txt
xxd -l 16 paquete.gz
xxd -p -l 4 paquete.gz'
DEMO_TXT[2]="89 50 4e 47 = \\x89PNG (a la derecha se lee .PNG). 1f 8b = gzip. Con -p sale solo
el hex, sin posición ni texto: ideal para comparar firmas o guardarlas."

DEMO_TIT[3]="texto escondido en un binario"
DEMO_CMD[3]='head -c 80 firmware.bin | xxd | head -n 3
strings firmware.bin'
DEMO_TXT[3]="Los primeros bytes son todos 00 (nulos): con cat no ves nada útil. strings recorre el
archivo entero y saca solo las secuencias legibles de 4 o más caracteres."

DEMO_TIT[4]="por dentro: file solo lee los primeros bytes"
DEMO_CMD[4]="printf '%%PDF-1.4 esto no es un PDF' > falso.txt
file falso.txt
head -c 4 /usr/bin/ls | xxd
file /usr/bin/ls
file -L /usr/bin/ls"
DEMO_TXT[4]="Bastó con que falso.txt EMPIECE con %PDF para que file diga que es un PDF: mira la
firma, no revisa el archivo entero. /usr/bin/ls empieza con 7f 45 4c 46 (.ELF): un programa.
En Ubuntu 26.04 es un enlace simbólico al binario de uutils: file sin -L te dice eso, y
con -L sigue el enlace."

DEMO_TIT[5]="ida y vuelta: de binario a hex y de vuelta"
DEMO_CMD[5]="xxd -p paquete.gz
xxd -p paquete.gz | xxd -r -p | gzip -d"
DEMO_TXT[5]="xxd -p escribe el gzip entero como texto hex. xxd -r -p lo vuelve a convertir en los
bytes originales, y gzip -d los descomprime: 'hola'. Así se pasa un binario por un
lugar que solo acepta texto (como base64, pero ocupando el doble)."

# ── pasos ───────────────────────────────────────────────────────────────────
PASO_TIPO[1]=respuesta
PASO_TXT[1]="En muestras/ hay cuatro archivos cuyos nombres mienten. ¿Cuál es DE VERDAD una imagen
PNG? (respondé con el nombre del archivo)"
PASO_RESP[1]='vacaciones.txt|muestras/vacaciones.txt'
PASO_AYUDA[1]="Hay un comando que identifica el tipo por el contenido. Acepta varios archivos a
la vez."
PASO_AYUDA2[1]="file lee los primeros bytes de cada archivo y los compara con su catálogo de
firmas. Un PNG siempre empieza con 89 50 4e 47 (\\x89PNG), se llame como se llame. Con
muestras/* le pasás los cuatro de una (bash expande el comodín)."
PASO_SOL[1]="file muestras/* | grep 'PNG image' | cut -d: -f1"
PASO_OK[1]="vacaciones.txt: se llama .txt pero empieza con \\x89PNG.
file no miró el nombre: miró los bytes. Para Linux la extensión es solo parte del
nombre, y nadie la controla.
Si hubieras elegido por el nombre, decías logo.png, que es texto. Es el error que
explota un atacante cuando manda 'factura.pdf'."

PASO_TIPO[2]=respuesta
PASO_TXT[2]="¿Qué es en realidad muestras/informe.pdf? Respondé con una palabra: gzip, texto,
png, pdf o elf."
PASO_RESP[2]='gzip|gz'
PASO_AYUDA[2]="file sobre ese archivo, o mirá sus primeros bytes con xxd -l 4 y compará con la
tabla de la teoría."
PASO_AYUDA2[2]="Un PDF de verdad empieza con 25 50 44 46 (%PDF). Mirá los primeros 4 bytes de
informe.pdf con xxd -l 4: si son otros, no es un PDF. Buscalos en la tabla de firmas
de la parte 1 (o dejá que file haga esa comparación por vos)."
PASO_SOL[2]="file -b muestras/informe.pdf | grep -qi gzip && echo gzip"
PASO_OK[2]="gzip: empieza con 1f 8b, no con %PDF.
Un archivo comprimido disfrazado de PDF es exactamente como llegan muchos adjuntos
maliciosos: el nombre dice una cosa, los bytes otra.
Lo verificaste de dos formas posibles: file (que compara con su catálogo) o xxd (que
te muestra los bytes para que compares vos)."

PASO_TIPO[4]=respuesta
PASO_TXT[4]="firmware.bin es un binario. ¿Qué número de versión dice adentro?"
PASO_RESP[4]='1.0.3|version 1.0.3'
PASO_AYUDA[4]="cat no te va a servir. Hay un comando que extrae solo el texto legible de un
binario."
PASO_AYUDA2[4]="strings recorre todos los bytes del archivo y, cada vez que encuentra 4 o más
caracteres imprimibles seguidos, los muestra en una línea. Todo lo demás (los bytes
nulos, la basura) lo ignora. Entre lo que muestre va a estar la versión."
PASO_SOL[4]="strings firmware.bin | grep version | cut -d' ' -f2"
PASO_OK[4]="1.0.3. strings ignoró los cientos de bytes nulos y te mostró solo los textos.
Con cat habrías visto nada o basura, porque los bytes 00 no se imprimen.
strings es lo primero que se corre sobre un ejecutable sospechoso: URLs, IPs, rutas,
versiones y mensajes salen a la luz."

PASO_TXT[5]="Dentro de firmware.bin también hay un texto CLAVE=… Escribí en clave.txt SOLO el
valor (lo que va después del =)."
PASO_AYUDA[5]="strings, después grep para quedarte con la línea de CLAVE= y cut -d= -f2 para el
valor."
PASO_AYUDA2[5]="Tres estaciones: strings saca los textos del binario, grep deja pasar solo el que
tiene 'CLAVE=', y cut lo corta en el = y se queda con el pedazo 2. La salida de cut,
al archivo."
PASO_SOL[5]="strings firmware.bin | grep 'CLAVE=' | cut -d= -f2 > clave.txt"
PASO_OK[5]="dragon42. Tres herramientas encadenadas otra vez: strings saca texto, grep filtra y
cut recorta.
Esto pasa de verdad: claves y tokens 'olvidados' adentro de programas y firmwares.
Por eso nunca se guarda una clave en el código: con strings la ve cualquiera."
verificar_5() { check_numero "clave.txt tiene solo el valor de la clave" clave.txt dragon42; }

PASO_TXT[3]="Escribí en firma.txt los primeros 4 bytes de paquete.gz en hexadecimal, en
minúsculas y sin espacios (8 caracteres, como 0a1b2c3d)."
PASO_AYUDA[3]="xxd tiene un modo 'plano' que imprime solo el hex, sin posición ni texto, y otro
para limitar la cantidad de bytes."
PASO_AYUDA2[3]="xxd -l 4 paquete.gz muestra posición, espacios y texto. -p (plain) saca todo
eso y deja solo los dígitos hex, pegados. Combinado con -l 4, son exactamente 4
bytes: 8 dígitos."
PASO_SOL[3]='xxd -p -l 4 paquete.gz > firma.txt'
PASO_OK[3]="1f8b0800: la firma de gzip (1f 8b), el método de compresión (08, deflate) y las
banderas (00).
Así se guardan y comparan firmas en un script: if [ \"\$(xxd -p -l 2 f)\" = 1f8b ];
then es un gzip.
xxd -r -p hace el camino al revés: de hex a bytes (demo 5)."
verificar_3() { check_numero "firma.txt tiene los 4 primeros bytes en hex" firma.txt 1f8b0800; }

cierre() {
    cat <<'EOF'
  1. ¿Por qué Linux no se fija en la extensión? ¿Cómo sabe file qué es un archivo?
  2. ¿Qué te muestra cada columna de xxd?
  3. ¿Para qué sirve strings en un binario?
EOF
}
