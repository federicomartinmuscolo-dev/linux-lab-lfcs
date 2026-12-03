# Lección del Aula · huellas, parte 1 de 2: generar y verificar (sin desafío propio: lo desbloquea
# integridad-leer). Versión 4 (cápsula). Parte 2: leer el resultado, y la seguridad.
LECCION_ID=integridad-sha256
LECCION_VERSION=4
LECCION_TITULO="Huellas 1/2: una huella del contenido, generarla y verificarla (sha256sum)"
LECCION_ATOMO=
LECCION_MINUTOS=20
LECCION_COMANDOS="sha256sum md5sum cut"
LECCION_APRENDES='una huella resume el CONTENIDO: un bit distinto la cambia toda; el nombre, la fecha y los permisos no cuentan; sha256sum f, y una lista con sha256sum *.iso > lista; sha256sum -c lista verifica; la trampa de la ruta: verificá desde donde la generaste'

# ── teoría ──────────────────────────────────────────────────────────────────
TEORIA_TIT[1]="El modelo: una huella digital del contenido"
teoria_1() {
    cat <<'EOF'
Una huella (hash) es un número de tamaño FIJO que se calcula a partir del CONTENIDO de
un archivo. Como una huella digital: no te dice nada del archivo, pero lo identifica.

   $ sha256sum descargas/ubuntu.iso
   9f2c…e41a  descargas/ubuntu.iso
   └── 64 caracteres hexadecimales ──┘  (256 bits, de ahí el nombre)

Tres propiedades la hacen útil:

   1. DETERMINISTA: el mismo contenido da SIEMPRE la misma huella, en cualquier
      máquina. Por eso comparás tu copia con la huella que publica el proveedor.
   2. SOLO el contenido: el nombre, la fecha y los permisos no cuentan (demo 2). Pero
      los bytes, todos: un salto de línea extra ya es otro contenido.
   3. EFECTO AVALANCHA: si cambia UN bit, la huella cambia por completo. No hay
      "casi igual": o coincide entera, o no.

Y es de UN SOLO SENTIDO: de la huella no se vuelve al archivo, ni se fabrica otro con
la misma huella. No es cifrar (lección de binarios): no esconde nada.

Para qué: verificar una descarga o una copia, y detectar si alguien tocó archivos
(guardando hoy las huellas, mañana sabés qué cambió).

Demos 1 y 2: el efecto avalancha, y la huella que no mira el nombre ni la fecha.
EOF
}

TEORIA_TIT[2]="Generar y verificar: la lista y la trampa de la ruta"
teoria_2() {
    cat <<'EOF'
   sha256sum ARCHIVO…            imprime  HUELLA  RUTA  por cada archivo
   sha256sum *.iso > lista       guarda esas líneas: una "lista de verificación"
   sha256sum -c lista            (check) recalcula cada huella y compara:
                                   ubuntu.iso: OK      rescate.img: FAILED

La lista es TEXTO: la huella y la RUTA, escrita tal cual se la pasaste.

⚠ La trampa: -c lee esa ruta desde donde estés AHORA (como el cartel del enlace
  simbólico, lección de enlaces):

   parado en el sandbox:           sha256sum descargas/ubuntu.iso > afuera.sha256
   después, parado en descargas/:  sha256sum -c ../afuera.sha256
      busca descargas/descargas/ubuntu.iso  →  FAILED open or read   (y está perfecto)

   La regla: calculá desde ADENTRO de la carpeta, así la lista guarda solo los
   nombres, y verificá desde ahí mismo:
      cd descargas
      sha256sum *.iso *.img > huellas.sha256
      sha256sum -c huellas.sha256

Solo la huella, sin la ruta:   sha256sum x.iso | cut -d' ' -f1
(cut -d' ' -f1 se queda con lo que está antes del primer espacio: lección de cut y tr)

Demos 3 y 4: generar y verificar una lista, y la trampa de la ruta.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ sha256sum -c   y todo da "FAILED open or read", con los archivos perfectos
    La lista guardó rutas desde otra carpeta.  → verificá desde donde calculaste
  ✘ echo 'texto' | sha256sum   para un texto exacto: echo agrega \n  → printf 'texto'
  ✘ comparar huellas a ojo, de 64 caracteres   → sha256sum -c, que compara solo

Machete:

  sha256sum f · sha256sum f | cut -d' ' -f1 · sha256sum *.iso > lista (desde adentro)
  sha256sum -c lista · md5sum f (32 caracteres)

Dónde leerlo:

  man sha256sum  →  /-c
  info coreutils →  "sha2 utilities", con el formato de la lista

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    mkdir -p descargas entrega
    { echo "imagen de instalación"; seq 1 500; } > descargas/ubuntu.iso
    { echo "disco de rescate"; seq 1000 1300; } > descargas/rescate.img
    echo "notas de la descarga" > descargas/notas.txt
    echo "contenido A" > entrega/a.bin
    echo "contenido B" > entrega/b.bin
    echo "contenido C" > entrega/c.bin
    echo "contenido D" > entrega/d.bin
    ( cd entrega && sha256sum a.bin b.bin c.bin d.bin > SHA256SUMS )
    echo "contenido C alterado" > entrega/c.bin   # llegó corrupto
    rm entrega/d.bin                              # no llegó
}

# ── demos ───────────────────────────────────────────────────────────────────
DEMO_TIT[1]="un bit cambia toda la huella"
DEMO_CMD[1]='echo hola > a.txt
echo Hola > b.txt
sha256sum a.txt b.txt'
DEMO_TXT[1]="Una sola letra distinta (en bits, una h y una H difieren en uno solo) y las dos
huellas no se parecen en nada. Eso hace imposible 'retocar' un archivo sin que se
note."

DEMO_TIT[3]="generar una lista y verificarla"
DEMO_CMD[3]='cd descargas && sha256sum ubuntu.iso rescate.img > lista.sha256 && cat lista.sha256
cd descargas && sha256sum -c lista.sha256'
DEMO_TXT[3]="La lista es texto: 'huella  nombre', una línea por archivo. -c la lee, recalcula cada
huella y compara. Calculada y verificada desde el mismo lugar (adentro de descargas/):
todo OK."

DEMO_TIT[4]="por dentro: la trampa de la ruta"
DEMO_CMD[4]='sha256sum descargas/ubuntu.iso > afuera.sha256 && cat afuera.sha256
cd descargas && sha256sum -c ../afuera.sha256 2>/dev/null
sha256sum -c afuera.sha256'
DEMO_TXT[4]="La lista guardó el texto 'descargas/ubuntu.iso'. Parado adentro de descargas/, -c
busca descargas/ubuntu.iso desde ahí, o sea descargas/descargas/…: open or read, con
el archivo perfecto. Parado en el lugar donde se calculó (la última línea), OK."

DEMO_TIT[2]="por dentro: la huella mira solo el contenido"
DEMO_CMD[2]='cp descargas/notas.txt otro-nombre.txt
touch -d 2001-01-01 otro-nombre.txt
sha256sum descargas/notas.txt otro-nombre.txt
printf "hola" | sha256sum
echo "hola" | sha256sum'
DEMO_TXT[2]="La copia tiene otro nombre, otra carpeta y una fecha de 2001, y la misma huella: solo
cuenta el contenido. En cambio 'hola' con y sin el salto de línea que agrega echo dan
huellas distintas: ese byte también es contenido. El - en vez de un nombre es 'lo que
llegó por stdin'."

# ── pasos ───────────────────────────────────────────────────────────────────
PASO_TIPO[1]=respuesta
PASO_TXT[1]="¿Cuál es la huella SHA-256 de descargas/ubuntu.iso? (los 64 caracteres)"
PASO_RESP[1]='@set -- $(sha256sum descargas/ubuntu.iso); echo $1'
PASO_AYUDA[1]="sha256sum ARCHIVO. La huella es la primera columna. Podés copiarla de la
pantalla."
PASO_AYUDA2[1]="sha256sum lee todos los bytes del archivo, los pasa por el algoritmo y te
imprime el resultado (64 caracteres hex) seguido de la ruta. Para quedarte solo con la
huella: cut -d' ' -f1, porque la separa de la ruta un espacio."
PASO_SOL[1]="sha256sum descargas/ubuntu.iso | cut -d' ' -f1"
PASO_OK[1]="Esa es la huella: 64 caracteres que identifican el contenido exacto de ubuntu.iso.
Cualquier copia idéntica, en cualquier máquina, con cualquier nombre o fecha, da lo
mismo (demo 2).
Si le cambiaras un solo byte, la huella sería otra completamente distinta."

PASO_TXT[2]="Creá descargas/huellas.sha256 con las huellas de los .iso y los .img de descargas/
(los .txt no), de modo que PARADO EN descargas/ la verificación automática funcione."
PASO_AYUDA[2]="Entrá a descargas/ y calculá las huellas desde ahí, con un patrón para cada
extensión, redirigiendo a huellas.sha256. Así la lista guarda solo los nombres (sin
descargas/). Después volvé a la raíz del sandbox (cd ..)."
PASO_AYUDA2[2]="La lista guarda cada ruta como TEXTO, tal cual se la pasaste a sha256sum. Si
calculás parado en descargas/, las rutas son solo 'ubuntu.iso' y 'rescate.img', y esas
se leen bien desde descargas/. Los dos patrones (*.iso *.img) los expande bash y dejan
afuera los .txt."
PASO_SOL[2]='cd descargas && sha256sum *.iso *.img > huellas.sha256'
PASO_OK[2]="La lista tiene 'huella  ubuntu.iso' y 'huella  rescate.img', sin carpeta.
Por eso se verifica desde adentro de descargas/: ahí esos nombres existen.
Si la hubieras generado desde el sandbox (sha256sum descargas/*.iso …), la lista diría
'descargas/ubuntu.iso', y desde adentro de descargas/ fallaría. Es el paso
siguiente."
verificar_2() {
    check_existe "existe descargas/huellas.sha256" descargas/huellas.sha256 f
    [ -f descargas/huellas.sha256 ] || return 0
    check_conjunto_txt "lista ubuntu.iso y rescate.img (y nada más)" "$(awk '{print $2}' descargas/huellas.sha256 | sed 's/^\*//')" $'ubuntu.iso\nrescate.img'
    if (cd descargas && sha256sum --status -c huellas.sha256 2>/dev/null); then pass "parado en descargas/, la verificación da OK"
    else fail "parado en descargas/, la verificación da OK" "todo OK" "algo falla (¿desde dónde calculaste?)"; fi
}

PASO_TIPO[3]=respuesta
PASO_TXT[3]="El error típico. Desde la raíz del sandbox, corré:
    sha256sum descargas/ubuntu.iso > afuera.sha256
    cd descargas
    sha256sum -c ../afuera.sha256
    cd ..
¿Qué te dijo sobre ubuntu.iso: OK, FAILED o FAILED open or read?"
PASO_RESP[3]='failed open or read|open or read'
PASO_AYUDA[3]="Corrélos y leé la línea del resultado. Después mirá qué ruta guardó la lista:
cat afuera.sha256"
PASO_AYUDA2[3]="La lista guardó el texto 'descargas/ubuntu.iso', porque así se lo pasaste. Al
verificar parado en descargas/, -c busca esa ruta DESDE AHÍ: descargas/descargas/
ubuntu.iso, que no existe. No puede abrir el archivo, así que ni calcula la huella."
PASO_SOL[3]="sha256sum descargas/ubuntu.iso > afuera.sha256; cd descargas && sha256sum -c ../afuera.sha256 2>/dev/null | grep -o 'FAILED open or read'"
PASO_OK[3]="FAILED open or read, y el archivo está perfecto.
La lista guardó la ruta 'descargas/ubuntu.iso' como texto, y -c la leyó desde
descargas/: buscó descargas/descargas/ubuntu.iso. Es el cartel del enlace simbólico
otra vez (lección de enlaces): una ruta relativa se lee desde donde se usa.
La regla: verificá desde el mismo lugar donde calculaste."

PASO_TIPO[4]=uso
PASO_TXT[4]="Verificá descargas/huellas.sha256 con sha256sum, parado en descargas/."
PASO_USO[4]='sha256sum .*(-c|--check).*huellas\.sha256'
PASO_AYUDA[4]="La opción de check lee la lista y compara."
PASO_AYUDA2[4]="Con -c, sha256sum no calcula huellas de los archivos que le nombrás: lee la LISTA,
y para cada línea abre la ruta que dice, recalcula su huella y la compara con la
anotada. Parado donde se generó (descargas/), las rutas se leen bien."
PASO_SOL[4]='cd descargas && sha256sum -c huellas.sha256'
PASO_OK[4]="Dos OK: las huellas recalculadas coinciden con las de la lista.
Esta vez funcionó porque la lista guarda solo nombres y la verificaste desde la misma
carpeta donde la generaste.
En un script, preguntarías el código de salida en vez de leer la pantalla (con --status: no muestra nada, solo el código)."

PASO_TXT[5]="Escribí en huella-md5.txt SOLO el hash MD5 (32 caracteres, sin el nombre) de
descargas/notas.txt"
PASO_AYUDA[5]="md5sum funciona igual que sha256sum. Para quedarte con la primera columna: cut
con separador espacio y campo 1."
PASO_AYUDA2[5]="md5sum imprime 'huella  nombre', igual que sha256sum pero con 32 caracteres.
cut -d' ' -f1 corta en el primer espacio y se queda con lo de antes: la huella. Y > la
manda al archivo."
PASO_SOL[5]="md5sum descargas/notas.txt | cut -d' ' -f1 > huella-md5.txt"
PASO_OK[5]="huella-md5.txt tiene los 32 caracteres del MD5.
MD5 sirve para detectar errores de copia accidentales, pero no para seguridad: se
pueden fabricar dos archivos distintos con el mismo MD5 (parte 2 de la serie).
Para verificar un instalador o una evidencia, siempre SHA-256."
verificar_5() {
    [ -f huella-md5.txt ] || { fail "existe huella-md5.txt" "un archivo" "no existe"; return; }
    local esp; set -- $(md5sum descargas/notas.txt); esp=$1
    check_eq "huella-md5.txt tiene solo el hash" "$esp" "$(tr -d ' \t\r\n' < huella-md5.txt)"
}

cierre() {
    cat <<'EOF'
  1. ¿Qué mira una huella: el nombre, la fecha o el contenido?
  2. ¿Qué guarda una lista de sha256sum, y cómo se verifica?
  3. ¿Por qué verificar desde otra carpeta da 'FAILED open or read'?
EOF
}
