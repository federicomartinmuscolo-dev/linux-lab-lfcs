# Lección del Aula · find, parte 1 de 2: recorrer el árbol y preguntar (sin desafío propio: lo
# desbloquea find-acciones). Versión 4 (cápsula). Parte 2: combinar y actuar (find-acciones).
LECCION_ID=find-tamano
LECCION_VERSION=4
LECCION_TITULO="find 1/2: recorrer el árbol y hacerle preguntas (tipo, nombre, tamaño, fecha)"
LECCION_ATOMO=
LECCION_MINUTOS=25
LECCION_COMANDOS="find wc"
LECCION_APRENDES='find recorre TODO el árbol y le pregunta a cada cosa; -type f y -type d; -name con el patrón entre comillas; -size +2048c y el redondeo de k y M; -mtime +30: modificado hace más de 30 días'

# ── teoría ──────────────────────────────────────────────────────────────────
TEORIA_TIT[1]="El modelo: find recorre el árbol y le hace preguntas a cada cosa"
teoria_1() {
    cat <<'EOF'
find no es como ls. ls te muestra una carpeta. find RECORRE un árbol entero, archivo
por archivo y carpeta por carpeta, y a cada cosa que encuentra le hace una serie de
preguntas. Las que responden "sí" a TODAS, salen.

   find DÓNDE   PREGUNTAS…   ACCIÓN
   find almacen -type f -size +2048c -print

        almacen/
        ├── a.log         ¿es archivo? sí  · ¿pesa más de 2048? no   → afuera
        ├── c.log         ¿es archivo? sí  · ¿pesa más de 2048? sí   → -print ✔
        ├── sub/          ¿es archivo? NO  (no sigue preguntando)    → afuera
        │   └── d.log     ¿es archivo? sí  · ¿pesa más de 2048? no   → afuera
        └── .cache.bin    ¿es archivo? sí  · ¿pesa más de 2048? sí   → -print ✔

Tres cosas de este modelo que explican casi todo:

   1. find recorre TODO: las subcarpetas, y también lo oculto. El "oculto" es una
      convención del * de bash y de ls; find la ignora. Por eso find encuentra cosas
      que ls * nunca te mostraría.

   2. Las preguntas se hacen EN ORDEN, de izquierda a derecha, y unidas con "y". En
      cuanto una da "no", find deja de preguntar y pasa a lo siguiente. El orden
      importa, sobre todo con acciones que hacen algo (lo ves en la parte 2).

   3. Si no ponés ninguna acción, find usa -print: muestra la ruta. Por eso
      find almacen -type f   ya imprime: el -print está implícito.

¿Y los patrones de -name? Los compara FIND, no bash (es lo que aclaraste en la kata):

      find almacen -name '*.log'
      bash no toca el patrón (por las comillas) → find lo recibe intacto → y lo compara
      él mismo con el nombre de CADA cosa que recorre, en todas las carpetas.

   Sin comillas, bash se mete antes: expande *.log con los archivos de la carpeta
   donde estás parado, y find recibe otra cosa (parte 2).

Demo 1: find contra ls, sobre el mismo árbol.
EOF
}

TEORIA_TIT[2]="Las preguntas: tipo, nombre, tamaño y fecha"
teoria_2() {
    cat <<'EOF'
POR TIPO
   -type f      archivo regular        -type d    carpeta
   -type l      enlace simbólico       (-xtype l: enlace roto, lección de enlaces)

POR NOMBRE
   -name 'PATRÓN'     con los comodines de siempre: * ? [ ]
   -iname 'PATRÓN'    igual, sin distinguir mayúsculas (.LOG, .Log, .log)
   -path 'PATRÓN'     sobre la ruta entera ('*/sub/*'), no solo el nombre

   ⚠ Las comillas, siempre. Mirá lo que pasa si en la carpeta donde estás parado hay
     un archivo prueba.log:

      $ echo find almacen -name *.log
      find almacen -name prueba.log           ← lo que find recibe de verdad

     bash expandió *.log ANTES, con los archivos de TU carpeta. find buscó archivos
     llamados exactamente "prueba.log": ninguno. Y si en tu carpeta hay dos .log,
     find recibe -name a.log b.log y da un error raro ("paths must precede
     expression"). Si no hay ninguno, bash pasa el patrón literal y "anda" de
     casualidad: el peor caso, porque mañana, en otra carpeta, deja de andar.

POR TAMAÑO   -size N  con unidad:  c bytes · k KiB · M MiB · G GiB
   -size +2048c     MÁS de 2048 bytes
   -size -2048c     MENOS de 2048 bytes
   -size 2048c      EXACTAMENTE 2048 bytes

   ⚠ El redondeo: con k, M o G, find primero redondea el tamaño HACIA ARRIBA, a
     unidades enteras, y recién después compara.

        un archivo de 500 bytes  →  para find, "1k" (lo redondeó a 1 unidad)
        -size -1k  =  "menos de 1 unidad"  =  0 unidades  =  solo archivos VACÍOS

     Para bordes exactos, medí en bytes:  -size -1024c  (menos de 1 KiB de verdad).

POR FECHA
   -mtime +30       modificado hace MÁS de 30 días     -mtime -1   en el último día
   -mmin -60        en los últimos 60 minutos          -newer f    más nuevo que f

OTRAS
   -empty           archivos de 0 bytes o carpetas vacías
   -user ana        cuyo dueño es ana
   -perm -o+w       que cualquiera puede escribir (lo vas a usar en el Acto III)
   -maxdepth 1      no bajar más de 1 nivel (va ANTES de las demás preguntas)

Demos 2 y 3: las comillas, y los tamaños con el redondeo.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ find . -name *.log   (sin comillas): bash lo expande antes      → '*.log'
  ✘ find -size -1k   y no encuentra uno de 500 bytes: redondea a 1k  → -size -1024c
  ✘ -mtime 30   para 'más de 30 días': sin signo es EXACTAMENTE 30   → -mtime +30

Machete:

  find d -maxdepth 1 · -type f / -type d · -name '*.log' · -iname · ! -name 'x'
  -size +10M · -size -1024c · -mtime +30 · -mtime -1 · -empty

Dónde leerlo:

  man find   →  /-size  (el redondeo)  /-mtime  /-name

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    mkdir -p almacen/sub/profundo almacen/vacio almacen/vacio2/interno cuarentena
    head -c 500   /dev/zero > almacen/a.log
    head -c 2048  /dev/zero > almacen/b.log
    head -c 3000  /dev/zero > almacen/c.log
    head -c 5000  /dev/zero > "almacen/informe final.pdf"
    head -c 10000 /dev/zero > almacen/.cache.bin
    head -c 1500  /dev/zero > almacen/sub/d.log
    : > almacen/sub/e.tmp
    head -c 4096  /dev/zero > almacen/sub/profundo/f.dat
    head -c 100   /dev/zero > "almacen/viejo backup.tmp"
    local viejo=$(( $(date +%s) - 90 * 86400 ))
    touch -d "@$viejo" almacen/a.log almacen/c.log
}

# ── demos ───────────────────────────────────────────────────────────────────
DEMO_TIT[1]="find ve todo; ls solo lo de arriba"
DEMO_CMD[1]='ls almacen
find almacen'
DEMO_TXT[1]="ls no muestra .cache.bin ni lo que hay adentro de sub/. find recorre todo el árbol,
ocultos incluidos, y muestra cada ruta completa."

DEMO_TIT[2]="por dentro: las comillas en -name"
DEMO_CMD[2]='touch x.log
echo find almacen -name *.log
find almacen -name *.log
find almacen -name "*.log"'
DEMO_TXT[2]="El echo muestra lo que find RECIBE sin comillas: bash vio x.log en la carpeta actual
y cambió *.log por x.log antes de que find arrancara. find buscó archivos llamados
exactamente x.log y no encontró ninguno en almacen/. Con comillas, el patrón le llegó a
find, que lo comparó con cada archivo del árbol."

DEMO_TIT[3]="tamaños: más, exacto y el redondeo"
DEMO_CMD[3]='find almacen -type f -size +2048c
find almacen -type f -size 2048c
find almacen -type f -size -1k
find almacen -type f -size -1024c'
DEMO_TXT[3]="+2048c deja afuera a b.log, que pesa justo 2048. -size -1k encontró solo el archivo
vacío: a.log (500 bytes) y 'viejo backup.tmp' (100) pesan menos de 1 KiB, pero find los
redondeó a 1k, y 1 no es menos que 1. En bytes (-1024c) no hay redondeo: salen los
tres."

# ── pasos ───────────────────────────────────────────────────────────────────
PASO_TIPO[1]=respuesta
PASO_TXT[1]="¿Cuántos ARCHIVOS regulares hay en almacen/, contando subcarpetas y ocultos?"
PASO_RESP[1]='9'
PASO_AYUDA[1]="Hay un test de tipo para quedarte solo con archivos regulares. Para contar, pasale
la salida a wc -l con un pipe."
PASO_AYUDA2[1]="A cada cosa que recorre, find le pregunta '¿sos un archivo regular?' (-type f).
Las carpetas responden que no y quedan afuera. Cada ruta que sale es una línea, y wc
-l cuenta líneas."
PASO_SOL[1]='find almacen -type f | wc -l'
PASO_OK[1]="Nueve archivos.
-type f descartó las carpetas. Sin él habrías contado también almacen, sub, vacio,
vacio2, interno y profundo: 15.
Pensá en -type f como un filtro que va primero: casi toda búsqueda de archivos lo
necesita."

PASO_TIPO[2]=respuesta
PASO_TXT[2]="¿Cuántos archivos .log hay en todo almacen/?"
PASO_RESP[2]='4'
PASO_AYUDA[2]="-name con un patrón. Acordate de las comillas (demo 2)."
PASO_AYUDA2[2]="-name compara el NOMBRE de cada cosa (no la ruta entera) con el patrón. El patrón
lo tiene que comparar find, archivo por archivo: por eso va entre comillas, para que
bash no lo expanda antes con lo que hay en tu carpeta."
PASO_SOL[2]='find almacen -name "*.log" | wc -l'
PASO_OK[2]="Cuatro: a.log, b.log, c.log y sub/d.log.
El * de -name lo comparó find con el nombre de cada cosa que recorrió, también adentro
de las subcarpetas.
Acá sin comillas también habría funcionado, de casualidad: en la carpeta donde estás no
hay ningún .log. El paso que sigue te muestra qué pasa cuando sí hay."

PASO_TIPO[3]=respuesta
PASO_TXT[3]="El error típico. Corré estos dos comandos (el primero crea un .log en TU carpeta):
    touch prueba.log
    find almacen -name *.log | wc -l
¿Qué número da ahora, sin las comillas?"
PASO_RESP[3]='0|cero'
PASO_AYUDA[3]="Corrélos. Después mirá qué recibió find de verdad:  echo find almacen -name *.log"
PASO_AYUDA2[3]="Sin comillas, bash ve el * antes que nadie y lo expande en la carpeta donde estás
parado. Ahí hay un archivo que coincide: prueba.log. Entonces find recibe
-name prueba.log, y busca en almacen/ archivos que se llamen exactamente así."
PASO_SOL[3]='touch prueba.log; find almacen -name *.log | wc -l'
PASO_OK[3]="Cero: find buscó archivos llamados exactamente 'prueba.log' en almacen/, y no hay.
bash expandió *.log con los archivos de TU carpeta antes de que find arrancara. Las
comillas no son para find: son para que bash NO toque el patrón.
Lo peligroso es que en el paso anterior 'funcionaba' sin comillas. Un comando que
anda o no según la carpeta donde estás es un error esperando a pasar."

PASO_TIPO[4]=respuesta
PASO_TXT[4]="¿Cuántos archivos pesan MÁS de 2048 bytes?"
PASO_RESP[4]='4'
PASO_AYUDA[4]="-size con + y la unidad de bytes (c). Sumale -type f."
PASO_AYUDA2[4]="-size +2048c pregunta 'más de 2048 bytes', estricto: 2048 justos no entra. En
bytes (c) no hay redondeo. Y -type f evita que se cuele una carpeta que por casualidad
pese más."
PASO_SOL[4]='find almacen -type f -size +2048c | wc -l'
PASO_OK[4]="Cuatro: c.log, informe final.pdf, .cache.bin y f.dat.
b.log pesa justo 2048: 'más de' lo deja afuera. Así funcionan los bordes en find: + y
- son estrictos.
Si querés 'de 2048 en adelante': -size +2047c."

PASO_TIPO[5]=respuesta
PASO_TXT[5]="¿Cuántos archivos de almacen/ se modificaron por última vez hace MÁS de 30 días?"
PASO_RESP[5]='2'
PASO_AYUDA[5]="Hay un test de find que cuenta días desde la última modificación, con + para
'más de'."
PASO_AYUDA2[5]="-mtime mira la fecha de modificación de cada archivo y la convierte en días
(enteros) hasta hoy. +30 es 'más de 30 días', -30 'menos de 30'. Sumale -type f, como
siempre que hablás de archivos."
PASO_SOL[5]='find almacen -type f -mtime +30 | wc -l'
PASO_OK[5]="Dos: a.log y c.log, que tienen 90 días.
-mtime cuenta días; -mmin cuenta minutos. Por eso importa conservar las fechas en un
respaldo (lección de crear y copiar): si no, todo parece de hoy.
Combinados con -delete limpian logs viejos:  find /var/log/app -name '*.log' -mtime
+30 -delete  (probado antes sin -delete)."

cierre() {
    cat <<'EOF'
  1. ¿Qué diferencia hay entre find y ls?
  2. ¿Por qué el patrón de -name va entre comillas?
  3. ¿Qué significan +, - y nada en -size y en -mtime?
EOF
}
