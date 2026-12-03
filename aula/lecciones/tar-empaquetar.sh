# Lección del Aula · tar, parte 1 de 2: la caja, el compresor, crear y listar (sin desafío propio:
# lo desbloquea tar-extraer). Versión 4 (cápsula). Parte 2: las rutas internas y extraer.
LECCION_ID=tar-empaquetar
LECCION_VERSION=4
LECCION_TITULO="tar 1/2: una caja y un compresor aparte; crear y listar"
LECCION_ATOMO=
LECCION_MINUTOS=20
LECCION_COMANDOS="tar gzip xz file"
# du -cb (sumar bytes, demo 3) se explica ahí; su lección es la de discos
LECCION_ADELANTA="du"
LECCION_APRENDES='tar arma una CAJA (no comprime) y gzip o xz comprimen aparte; los modos: -c crear, -t listar, -x extraer; la f va al final, pegada al nombre; -z gzip y -J xz; --exclude saca archivos de la caja'

# ── teoría ──────────────────────────────────────────────────────────────────
TEORIA_TIT[1]="El modelo: una caja, y un compresor aparte"
teoria_1() {
    cat <<'EOF'
tar hace UNA sola cosa: mete muchos archivos y carpetas en UN archivo. Su nombre viene
de "tape archive": se inventó para grabar respaldos en cintas, que solo se pueden
escribir de corrido, un byte detrás del otro.

Por dentro, un tar es una fila: una ficha, un archivo, otra ficha, otro archivo…

   respaldo.tar
   ┌────────────────┬───────────┬────────────────┬───────────┬─────┐
   │ ficha:         │ los bytes │ ficha:         │ los bytes │ …   │
   │ proyecto/      │ de        │ proyecto/src/  │ de        │     │
   │ README.md      │ README.md │ main.c         │ main.c    │     │
   │ permisos, dueño│           │ permisos, dueño│           │     │
   │ fecha, tamaño  │           │ fecha, tamaño  │           │     │
   └────────────────┴───────────┴────────────────┴───────────┴─────┘

   Cada ficha guarda la RUTA del archivo (tal como la escribiste al crear: parte 2 de la serie),
   sus permisos, su dueño y su fecha. Por eso un tar sirve de respaldo: al extraer,
   los archivos vuelven con todo eso.

tar NO comprime. Un tar pesa lo mismo que sus archivos, o más: guarda todo en
bloques de 512 bytes, así que dos archivos de 14 bytes dan un tar de 10240 (demo 3).

La compresión la hace OTRO programa (gzip, xz, bzip2), que recibe el tar entero y lo
achica. La letra de compresión de tar es un atajo para "pasalo por ese programa":

      tar -czf x.tar.gz proyecto              c: crear · z: por gzip
      es lo mismo que
      tar -cf - proyecto | gzip > x.tar.gz    el - después de la f es "a stdout"

   Por eso los nombres tienen dos extensiones: .tar (la caja) y .gz (el compresor).
   .tgz es la abreviatura de .tar.gz.

Esta separación es la filosofía de Unix otra vez: tar empaqueta, gzip comprime, y se
conectan. Por eso un .gz suelto (sin tar) es un solo archivo comprimido, y un .tar
suelto es una caja sin comprimir.

Demo 3: la caja y el compresor, por separado y juntos.
EOF
}

TEORIA_TIT[2]="Los modos y las letras: -c -t -x y la f al final"
teoria_2() {
    cat <<'EOF'
Siempre elegís UN modo:

   -c   crear        tar -cf respaldo.tar proyecto
   -t   listar       tar -tf respaldo.tar             (mirar adentro SIN extraer)
   -x   extraer      tar -xf respaldo.tar

y casi siempre -f ARCHIVO: el nombre del tar con el que trabajás. Sin -f, tar usa
stdin y stdout (así funciona en un pipe, como en la parte 1).

⚠ La f va AL FINAL del grupo de letras, porque lo que viene justo después es el
  nombre del archivo:

      tar -czf x.tar.gz proyecto     ✔  c, z, y f seguida del nombre
      tar -cfz x.tar.gz proyecto     ✘  para tar, el nombre es "z": crea un archivo
                                        llamado z, y trata de meterle "x.tar.gz" (que
                                        no existe) y proyecto

Compresión (se elige al CREAR):

   -z    gzip     .tar.gz  .tgz    rápido, el más común
   -J    xz       .tar.xz          comprime más, es más lento (los paquetes del kernel)
   -j    bzip2    .tar.bz2         intermedio, más viejo
   -a    según la extensión:  tar -caf x.tar.xz proyecto  elige xz solo

Al LISTAR y EXTRAER, GNU tar mira los primeros bytes del archivo (los números
mágicos, lección de binarios) y detecta la compresión. No mira la extensión: un
.tar.gz renombrado a .tar se abre igual (demo 4). Igual podés poner la letra.

Las opciones de todos los días:

   -v                 verbose: muestra cada archivo mientras trabaja. Con -t,
                      formato largo: permisos, dueño, tamaño y fecha (como ls -l)
   -C CARPETA         "parate en CARPETA" antes de seguir (parte 2 de la serie)
   --exclude='PATRÓN' deja afuera lo que coincida, en todos los niveles

Las letras se pueden escribir pegadas con un guion (-czvf) o separadas (-c -z -v -f).
Incluso sin guion (tar czf), una costumbre vieja que vas a ver en tutoriales.

Demos 1 y 2: crear y listar, y la f mal ubicada.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ tar -cfz x.tar.gz proyecto   y aparece un archivo "z": lo que sigue a la f es el
    nombre                                           → tar -czf x.tar.gz proyecto
  ✘ creer que un .tar ocupa menos: sin -z o -J, tar no comprime nada
  ✘ --exclude=*.log   sin comillas: bash puede expandirlo antes   → --exclude='*.log'

Machete:

  tar -cf x.tar d · -czf x.tar.gz · -cJf x.tar.xz · -tf (listar) · -tvf (en detalle)
  --exclude='*.log'   ·   file x.tar.gz   (qué es de verdad)

Dónde leerlo:

  man tar   →  /-c   /-t   /--exclude
  info tar  →  el manual completo, con ejemplos

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    mkdir -p proyecto/src proyecto/docs proyecto/logs
    echo "# Proyecto" > proyecto/README.md
    echo 'int main(void) { return 0; }' > proyecto/src/main.c
    echo 'int suma(int a, int b) { return a + b; }' > proyecto/src/util.c
    echo "trazas de depuración" > proyecto/src/debug.log
    echo "Guía de uso" > proyecto/docs/guia.md
    echo "log de la aplicación" > proyecto/logs/app.log
    # el archivo que "llegó de otro equipo"
    mkdir -p .armado/etc .armado/bin
    echo "puerto=8080" > .armado/etc/app.conf
    echo "puerto=9090" > .armado/etc/app.conf.bak
    echo "host=db01" > .armado/etc/db.conf
    printf '#!/bin/sh\necho corriendo\n' > .armado/bin/run.sh
    echo "Instrucciones" > .armado/LEEME.txt
    tar -czf entrega.tar.gz -C .armado etc bin LEEME.txt
    rm -rf .armado
}

# ── demos ───────────────────────────────────────────────────────────────────
DEMO_TIT[1]="crear, listar y listar en detalle"
DEMO_CMD[1]='tar -cf a.tar proyecto
tar -tf a.tar
tar -tvf a.tar'
DEMO_TXT[1]="-t muestra las rutas guardadas en las fichas. Con -v, además, permisos, dueño, tamaño
y fecha de cada uno (como ls -l): todo eso viaja adentro del tar."

DEMO_TIT[2]="la f va al final"
DEMO_CMD[2]='tar -cfz x.tar proyecto
ls'
DEMO_TXT[2]="Con -cfz, lo que sigue a la f es el nombre del archivo: tar creó uno llamado 'z' y
trató de meterle 'x.tar' (que no existe, por eso el error). Fijate el archivo z en el
ls. Por eso: -czf, siempre la f al final."

DEMO_TIT[3]="por dentro: la caja y el compresor (du suma tamaños: lección de discos)"
DEMO_CMD[3]='tar -cf caja.tar proyecto
ls -l caja.tar
du -cb proyecto/README.md proyecto/src/*.c | tail -n 1
tar -cf - proyecto | gzip > con-pipe.tar.gz
tar -czf con-z.tar.gz proyecto
ls -l con-pipe.tar.gz con-z.tar.gz
file caja.tar con-z.tar.gz'
DEMO_TXT[3]="(du -cb suma los bytes de los archivos: lección de discos.) Los archivos suman pocos bytes,
pero caja.tar pesa 10240: tar guarda todo en bloques
de 512 y no comprime nada. Con 'tar -cf -' tar escribe la caja a stdout, y gzip la
comprime: pesa lo mismo que con -z, porque -z es eso. file distingue la caja ('tar
archive') del comprimido ('gzip')."

DEMO_TIT[4]="por dentro: tar mira el contenido, no la extensión"
DEMO_CMD[4]='tar -czf de-verdad.tar.gz proyecto/docs
cp de-verdad.tar.gz disfrazado.tar
file disfrazado.tar
tar -tf disfrazado.tar'
DEMO_TXT[4]="disfrazado.tar se llama .tar, pero es un gzip (file lo dice). tar -tf, sin la z, lo
abrió igual: GNU tar leyó los primeros bytes (1f 8b, la firma de gzip, lección de
binarios) y detectó la compresión solo. La extensión es para los humanos."

# ── pasos ───────────────────────────────────────────────────────────────────
PASO_TXT[1]="Creá respaldo.tar (sin comprimir) con toda la carpeta proyecto."
PASO_AYUDA[1]="Modo crear + -f con el nombre del archivo, y después lo que querés empaquetar. Sin
letras de compresión."
PASO_AYUDA2[1]="tar -c arma la caja: recorre proyecto y escribe una ficha y los bytes de cada
cosa. -f le dice dónde escribir la caja (el nombre que sigue). Lo último de la línea
es qué empaquetar. La forma:  tar -c_ respaldo.tar proyecto  (la f al final)"
PASO_SOL[1]='tar -cf respaldo.tar proyecto'
PASO_OK[1]="respaldo.tar guarda proyecto/… con rutas relativas, permisos y fechas.
Mirá su tamaño (ls -l): pesa más que la suma de sus archivos, porque tar guarda todo
en bloques de 512 bytes y no comprime nada.
Si escribías -fc, tar tomaba 'c' como nombre de archivo y se quejaba: la f va al
final."
verificar_1() {
    check_existe "existe respaldo.tar" respaldo.tar f
    [ -f respaldo.tar ] || return 0
    if tar -tf respaldo.tar 2>/dev/null | grep -qx 'proyecto/src/main.c'; then pass "tiene proyecto/src/main.c adentro"
    else fail "tiene proyecto/src/main.c adentro" "la ruta proyecto/src/main.c" "no está (¿qué empaquetaste?)"; fi
    if gzip -t respaldo.tar 2>/dev/null || xz -t respaldo.tar 2>/dev/null; then fail "está sin comprimir" "un tar plano" "está comprimido"
    else pass "está sin comprimir"; fi
}

PASO_TXT[2]="Creá respaldo.tar.gz: lo mismo, pero comprimido con gzip."
PASO_AYUDA[2]="Una letra más en el grupo: la de gzip. Acordate de que la f va última."
PASO_AYUDA2[2]="-z le dice a tar que pase la caja por gzip antes de escribirla. Es exactamente
lo mismo que  tar -cf - proyecto | gzip > respaldo.tar.gz . En el grupo de letras, la
z va en cualquier lugar menos después de la f."
PASO_SOL[2]='tar -czf respaldo.tar.gz proyecto'
PASO_OK[2]="respaldo.tar.gz: la misma caja, pasada por gzip.
-z es un atajo: tar armó la caja y se la dio a gzip para comprimir. Compará el tamaño
con respaldo.tar.
La extensión .tar.gz es una convención para los humanos: al extraer, tar mira el
contenido (demo 4)."
verificar_2() {
    check_existe "existe respaldo.tar.gz" respaldo.tar.gz f
    [ -f respaldo.tar.gz ] || return 0
    if gzip -t respaldo.tar.gz 2>/dev/null; then pass "está comprimido con gzip"; else fail "está comprimido con gzip" "un archivo gzip" "otro formato"; fi
    if tar -tzf respaldo.tar.gz 2>/dev/null | grep -qx 'proyecto/src/main.c'; then pass "tiene proyecto/src/main.c adentro"
    else fail "tiene proyecto/src/main.c adentro" "la ruta proyecto/src/main.c" "no está"; fi
}

PASO_TXT[3]="Creá sin-logs.tar.gz con toda la carpeta proyecto, pero SIN ningún archivo .log
(hay en dos lugares distintos)."
PASO_AYUDA[3]="Hay una opción de exclusión que recibe un patrón. Ponelo entre comillas para que
lo interprete tar y no bash."
PASO_AYUDA2[3]="--exclude='PATRÓN' hace que tar, mientras recorre proyecto, compare el nombre de
cada cosa con el patrón y saltee las que coinciden, en todos los niveles. El patrón lo
tiene que comparar tar (como -name en find): por eso las comillas."
PASO_SOL[3]="tar -czf sin-logs.tar.gz --exclude='*.log' proyecto"
PASO_OK[3]="sin-logs.tar.gz tiene todo el proyecto menos los dos .log.
--exclude se aplicó en todos los niveles: src/debug.log y logs/app.log quedaron
afuera.
Muy útil para dejar afuera node_modules, .git o cachés. Con varias exclusiones, un
--exclude por patrón."
verificar_3() {
    check_existe "existe sin-logs.tar.gz" sin-logs.tar.gz f
    [ -f sin-logs.tar.gz ] || return 0
    local l; l=$(tar -tzf sin-logs.tar.gz 2>/dev/null)
    check_eq "no tiene archivos .log" 0 "$(grep -c '\.log$' <<< "$l")"
    if grep -qx 'proyecto/README.md' <<< "$l"; then pass "tiene el resto del proyecto"; else fail "tiene el resto del proyecto" "proyecto/README.md adentro" "no está"; fi
}

PASO_TIPO[4]=respuesta
PASO_TXT[4]="Te llegó entrega.tar.gz de otro equipo. SIN extraerlo: ¿cuántos archivos
terminados exactamente en .conf trae? (un .conf.bak no cuenta)"
PASO_RESP[4]='2'
PASO_AYUDA[4]="Listá su contenido y filtralo con grep: un patrón anclado al final de la línea
(\$)."
PASO_AYUDA2[4]="tar -t te da una ruta por línea. grep con '\\.conf\$' deja pasar solo las que
TERMINAN en .conf (el \$ es 'fin de línea', y el \\. es un punto literal). Así
app.conf.bak queda afuera: después del .conf viene .bak. -c cuenta las que pasaron."
PASO_SOL[4]="tar -tzf entrega.tar.gz | grep -c '\.conf\$'"
PASO_OK[4]="Dos: etc/app.conf y etc/db.conf.
Fijate que las rutas no tienen carpeta contenedora: etc/, bin/ y LEEME.txt van
directo. Extraído acá, te desparramaba todo en el sandbox.
Sin el \$, grep contaba también app.conf.bak: anclar a la estructura, otra vez."

cierre() {
    cat <<'EOF'
  1. ¿Qué hace tar, y qué hace gzip? ¿Por qué son dos cosas?
  2. ¿Por qué la f tiene que ir al final de las letras?
  3. ¿Cómo mirás qué tiene un .tar.gz sin extraerlo?
EOF
}
