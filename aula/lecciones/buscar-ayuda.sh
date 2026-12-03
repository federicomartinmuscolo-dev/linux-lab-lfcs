# Lección del Aula · buscar ayuda, parte 1 de 2: --help y man por dentro (sin desafío propio: lo
# desbloquea secciones). Versión 4 (cápsula). Parte 2: las secciones, whatis y apropos.
LECCION_ID=buscar-ayuda
LECCION_VERSION=4
LECCION_TITULO="Buscar ayuda 1/2: --help, y una página de man por dentro"
LECCION_ATOMO=
LECCION_MINUTOS=25
LECCION_COMANDOS="man less grep"
# whatis en un demo (la descripción de una línea de cada página) se explica ahí; es de la parte 2
LECCION_ADELANTA="whatis"
LECCION_APRENDES='la documentación no se lee: se BUSCA; cmd --help | grep -i palabra; man es less: espacio, b, /palabra, n, q; las partes de una página: SYNOPSIS, OPTIONS, EXAMPLES; uutils y GNU: dos versiones del mismo comando'

POEMA='Caminante, son tus huellas
el camino y nada más;
caminante, no hay camino,
se hace camino al andar.'

# ── teoría ──────────────────────────────────────────────────────────────────
TEORIA_TIT[1]="El modelo: la documentación no se lee, se BUSCA"
teoria_1() {
    cat <<'EOF'
Si alguna vez abriste man y te agotaste leyendo, no es tu culpa: una página de man
no está hecha para leerse de arriba abajo. Es una REFERENCIA, como un diccionario:
buscás la palabra, leés ese párrafo y lo cerrás.

La ayuda viene en capas, de la más corta a la más larga:

   cmd --help          el resumen: las opciones en una pantalla  segundos
   man cmd             la referencia completa de UN comando      minutos
   info cmd · /usr/share/doc/   el manual largo y los README    lección de más ayuda

   y para cuando no sabés ni el NOMBRE del comando:
   apropos palabra     busca comandos por su descripción (en la parte 2)
   whatis cmd          la descripción de una línea de cmd (en la parte 2)

Qué usar:
   ¿no sabés el nombre?      →  apropos palabra       ("¿qué comando numera líneas?")
   ¿buscás una opción?       →  cmd --help | grep palabra,  o  man cmd  y  /palabra
   ¿querés un ejemplo?       →  man cmd  y  /^EXAMPLES

Un detalle de Ubuntu 26.04: trae coreutils en Rust (uutils) y, con el sistema en castellano,
su --help te habla en ESPAÑOL, mientras que man, whatis y apropos están en INGLÉS. Buscás
"tamaño" en uno y "size" en el otro (LANG=C ls --help: todo en inglés).

En el examen LFCS no hay internet: hay man, --help e info.
EOF
}

TEORIA_TIT[2]="--help: la ayuda corta, y cómo no leerla entera"
teoria_2() {
    cat <<'EOF'
Casi todo comando acepta --help: imprime el uso y la lista de opciones, y termina.

   $ ls --help | wc -l
   170                         ← 170 líneas: no se lee, se filtra

El patrón de todos los días: pasarlo por grep (lección de ver archivos: la tubería)
con la palabra de lo que querés hacer:

   ls --help | grep -i tamaño          ¿cómo ordeno por tamaño?
   ls --help | grep -- -C              ¿qué hace -C?

   -i    sin distinguir mayúsculas
   --    "acá terminan las opciones de grep": sin eso, grep creería que -C es suya
   -B1   muestra también la línea de ARRIBA: la opción suele estar una línea antes
         que su descripción  (-A1: la de abajo)

   O la ayuda entera en less, para buscar adentro:  ls --help | less  y  /tamaño

Leer una línea de --help:

   -S                    Ordenar por tamaño de archivo, el más grande primero.
   -c, --bytes <[-]NUM>  mostrar los primeros NÚM bytes de cada archivo
   └ corta ┘ └ larga ┘ └ lo que va después, si lleva un valor ┘

   La corta (-c) y la larga (--bytes) son la misma opción.

Demo 1: --help filtrado, en los dos idiomas.
EOF
}

TEORIA_TIT[3]="Una página de man por dentro, y moverte sin leerla: buscar con /"
teoria_3() {
    cat <<'EOF'
Todas las páginas de man tienen las mismas secciones, en el mismo orden:

   NAME          el nombre y la descripción de una línea (lo que muestra whatis)
   SYNOPSIS      cómo se escribe: [ ] opcional · ... se repite · MAYÚSCULAS lo
                 reemplazás vos (ls [OPTION]... [FILE]...)
   DESCRIPTION   qué hace, y casi siempre las opciones, cada una con su párrafo
   EXAMPLES      ejemplos listos para copiar (¡no todas la tienen!)
   SEE ALSO      páginas relacionadas: el siguiente lugar donde buscar

man te la muestra con less, así que se mueve con sus teclas (lección de ver archivos):
   /palabra Enter  buscar · n / N  siguiente / anterior · espacio / b · g / G · q

Las búsquedas que más rinden:
   /tamaño /size      la PALABRA de lo que querés hacer (en inglés, en man)
   /^ *-S             la línea donde se DEFINE -S (al principio, con espacios antes),
                      no las mil veces que se la menciona
   /-newer            una opción larga o rara: casi siempre la encontrás de una
   /^EXAMPLES         saltar a los ejemplos (^ para que sea el título)

   La primera coincidencia muchas veces no es la definición: n hasta que aparezca la
   línea que EMPIEZA con la opción y tiene su párrafo abajo.

Para practicar se usa la página de find, el comando que busca archivos (lo ves en la
lección de find): es larga, ideal para buscar sin leer.

Sin abrir la página:  man find | grep -n -- -newer   (en qué líneas aparece)

No todas las páginas traen EXAMPLES: la de find sí, la de less no (demo 6). Y Ubuntu trae
dos versiones de muchos comandos: la de uutils, que corre por defecto, y la de GNU, instalada
como gnu… (gnuls, gnuhead…): man gnuls (demo 5).

Demos 3, 4 y 6: dos SYNOPSIS, buscar sin abrir la página, y EXAMPLES.
EOF
}

TEORIA_TIT[4]="Errores típicos, machete y dónde leerlo"
teoria_4() {
    cat <<'EOF'
  ✘ abrir man y leer de arriba abajo            → /palabra, n, leés el párrafo, q
  ✘ ls --help | grep size   con el --help en español  → grep -i tamaño
  ✘ ls --help | grep -C   y grep se queja        → grep -- -C
  ✘ man cd   y "No manual entry": cd es parte de bash   → help cd (lección de más ayuda)

Machete:

  cmd --help | grep -i palabra · cmd --help | less · LANG=C cmd --help
  en man:  /palabra  n  N  g  G  espacio  b  q · /^EXAMPLES

Dónde leerlo (sí, con lo que aprendiste hoy):

  man man      →  /^ *1 +Executable   ·   man less  →  /^ *\/pattern

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    printf '%s\n' "$POEMA" > poema.txt
}

# ── demos ───────────────────────────────────────────────────────────────────
DEMO_TIT[1]="--help filtrado, en los dos idiomas"
DEMO_CMD[1]='ls --help | wc -l
ls --help | grep -iE -B1 "tamaño|by file size"
LANG=C ls --help | grep -i -B1 "by file size"
ls --help | grep -- " -C"'
DEMO_TXT[1]="Unas 170 líneas que nadie va a leer enteras. Con grep aparecen solo las que
hablan de tamaño; -B1 suma la línea de arriba, donde suele estar la opción. Con
LANG=C, la misma ayuda en inglés. Y para buscar una opción que empieza con guion,
grep -- (si no, grep cree que -C es suya)."

DEMO_TIT[2]="por dentro: man muestra un archivo comprimido"
DEMO_CMD[2]='man -w ls
man -P cat ls | head -n 8'
DEMO_TXT[2]="man -w dice dónde está la página: un archivo .gz en /usr/share/man/man1/ (la
carpeta de la sección 1), escrito en un lenguaje de formato viejo (roff). man lo
descomprime, lo formatea y te lo muestra con less (el .gz por dentro: lección de más ayuda).
Con -P cat, sin less: texto plano, que podés pasar por grep."

DEMO_TIT[3]="dos SYNOPSIS del mismo comando: GNU y uutils"
DEMO_CMD[3]='man gnuls | grep -A2 "^SYNOPSIS"
man ls | grep -A3 "^SYNOPSIS"'
DEMO_TXT[3]="La de ls de GNU (gnuls) es una línea: [OPTION]... son opciones opcionales y
repetibles; [FILE]... uno o varios archivos, también opcionales. La de ls de uutils (la que
corre por defecto) dice lo mismo de otra forma: lista cada opción entre corchetes, con su
forma corta y la larga, como [-l|--long]."

DEMO_TIT[4]="buscar una opción sin abrir la página"
DEMO_CMD[4]='man -P cat find | grep -n -- "-newer "
man -P cat find | grep -A3 -- "^ *-newer reference"'
DEMO_TXT[4]="El primero dice en qué líneas aparece -newer: varias menciones, y una sola donde
empieza la línea con la opción (la definición). El segundo busca justo esa línea
con ^ y espacios, y muestra su párrafo. Es lo mismo que hacés adentro de man con
/^ *-newer."

DEMO_TIT[5]="uutils y GNU: dos versiones del mismo comando"
DEMO_CMD[5]='ls --version | head -n 1
gnuls --version | head -n 1
ls --help | head -n 3'
DEMO_TXT[5]="ls es la de uutils (la que corre por defecto) y gnuls la de GNU: las dos hacen lo
mismo. La de uutils tiene la ayuda en español. Y el manual largo de GNU está en info
coreutils: ahí, cada comando tiene su nodo 'X invocation' con todo explicado (la
lección de más ayuda te enseña a moverte en info)."

DEMO_TIT[6]="la sección EXAMPLES"
DEMO_CMD[6]='man find | grep -A16 "^EXAMPLES"
man -P cat less | grep -c "^EXAMPLES"'
DEMO_TXT[6]="find trae ejemplos explicados, cada uno con su comando listo ($ find …). La de less no
tiene sección EXAMPLES: el grep cuenta 0. Cuando no hay ejemplos en man,
los buscás en info o en /usr/share/doc (lección de más ayuda)."

# ── pasos ───────────────────────────────────────────────────────────────────
PASO_TIPO[1]=uso
PASO_TXT[1]="Buscá en la ayuda corta de ls cómo ordenar por tamaño, SIN leerla entera:
pasá ls --help por grep. (Si te sale en español, buscá tamaño; en inglés sería
size.)"
PASO_USO[1]='ls +--help.*\|.*grep'
PASO_AYUDA[1]="ls --help imprime la ayuda en stdout, así que la podés filtrar con un pipe. grep
-i busca la palabra sin importar mayúsculas."
PASO_AYUDA2[1]="La salida de ls --help son 170 líneas. El pipe se las pasa a grep, que deja
solo las que tienen la palabra. Como la opción suele estar en la línea de arriba de
su descripción, -B1 te muestra también esa. La forma:  ls --help | grep -i -B1 ___"
PASO_SOL[1]='ls --help | grep -i -B1 tamaño'
PASO_OK[1]="Ahí está: entre las líneas que hablan de tamaño aparece la opción que ordena por
tamaño (fijate cuál es la letra, en la línea de arriba de la descripción).
De 170 líneas pasaste a leer 4. Así se usa --help: se filtra, no se lee.
En inglés, en otra máquina:  LANG=C ls --help | grep -i size"

PASO_TXT[2]="Escribí en opcion.txt la opción de ls que ordena por tamaño, el más grande primero
(solo la opción, por ejemplo -x)."
PASO_AYUDA[2]="Es la que encontraste en el paso 1. Ojo con las mayúsculas: en las opciones, -s
y -S son DISTINTAS."
PASO_AYUDA2[2]="En la salida del paso 1, la línea 'Ordenar por tamaño de archivo, el más grande
primero' es la descripción; la opción está en la línea de arriba, a la izquierda. Una
sola letra, en mayúscula. Escribila con echo:  echo ___ > opcion.txt"
PASO_SOL[2]='echo -S > opcion.txt'
PASO_OK[2]="-S, en mayúscula. ls -lS te lista los archivos del más grande al más chico.
La mayúscula importa: -s (minúscula) es otra opción, que muestra el tamaño en bloques.
Las opciones distinguen mayúsculas siempre.
La forma larga equivalente es --sort=size: más larga, pero imposible de confundir."
verificar_2() {
    [ -f opcion.txt ] || { fail "existe opcion.txt" "un archivo" "no existe"; return; }
    local r; r=$(tr -d ' \t\r\n' < opcion.txt)
    case $r in
        -S|--sort=size) pass "opcion.txt tiene la opción que ordena por tamaño" ;;
        -s) fail "opcion.txt tiene la opción que ordena por tamaño" "la opción de ordenar" "-s, que es OTRA opción (ojo con la mayúscula)" ;;
        *)  fail "opcion.txt tiene la opción que ordena por tamaño" "la opción de ordenar por tamaño" "${r:-vacío}" ;;
    esac
}

PASO_TXT[3]="En man find, buscá con / la opción que encuentra archivos modificados MÁS
RECIENTEMENTE que otro archivo que le das de referencia. Escribila en opcion-find.txt
(por ejemplo: -algo)."
PASO_AYUDA[3]="La palabra en inglés es newer. Adentro de man find:  /newer  y n hasta que
aparezca la línea que EMPIEZA con la opción."
PASO_AYUDA2[3]="man find es largo: no lo leas. /newer y Enter salta a la primera mención; con n
vas a las siguientes. La definición es la línea que empieza con la opción (con
espacios adelante) y tiene su párrafo abajo: si buscás /^ *-newer vas casi directo.
La opción tiene un guion y una palabra."
PASO_SOL[3]='echo -newer > opcion-find.txt'
PASO_OK[3]="-newer ARCHIVO: la última modificación del archivo es más reciente que la
del archivo de referencia.
Lo encontraste en una página de más de mil líneas buscando una palabra. Con n
pasaste por las menciones hasta la definición.
Cerca vas a ver parientes: -anewer, -cnewer, -newerXY. Así se descubren opciones:
la que buscás te muestra las vecinas."
verificar_3() {
    [ -f opcion-find.txt ] || { fail "existe opcion-find.txt" "un archivo" "no existe"; return; }
    check_eq "opcion-find.txt tiene la opción de find" "-newer" "$(tr -d ' \t\r\n' < opcion-find.txt)"
}

PASO_TXT[4]="La página de find tiene una sección EXAMPLES. Buscala (/^EXAMPLES) y copiá en
ejemplo.txt el PRIMER comando de ejemplo: la primera línea que empieza con \$ find
(sin el \$ del principio)."
PASO_AYUDA[4]="Adentro de man find:  /^EXAMPLES . El primer ejemplo tiene una explicación y,
abajo, el comando. Podés copiarlo con el mouse, o sacarlo con grep."
PASO_AYUDA2[4]="/^EXAMPLES salta al título (el ^ evita caer en las menciones de la palabra).
Debajo hay un subtítulo, una explicación y una línea que empieza con \$ find: ese es
el comando. Lo más simple: copiarlo con el mouse y guardarlo con echo '…' > ejemplo.txt.
Con comandos:  man find | grep -m1 '\$ find' > ejemplo.txt   (cuando la salida de man va
a un pipe, sale como texto plano; grep -m1: solo la PRIMERA línea que coincide; \\\$
porque para grep un \$ solo es 'fin de línea'). El \$ y los espacios del principio
no importan: el paso los ignora."
PASO_SOL[4]="man find | grep -m1 '\\\$ find' > ejemplo.txt"
PASO_OK[4]="Ese es el primer ejemplo: buscar los archivos core en /tmp y borrarlos con xargs, que lo ves
en la lección de find.
El segundo ejemplo es el mismo con -print0 y xargs -0, la versión segura que vas a ver en
la lección de find: la documentación ya te lo explicaba.
Las secciones EXAMPLES son lo más útil de man cuando existen. /^EXAMPLES es una de
las búsquedas que más vas a usar."
verificar_4() {
    [ -f ejemplo.txt ] || { fail "existe ejemplo.txt" "un archivo" "no existe"; return; }
    local esp tiene
    esp=$(man -P cat find 2>/dev/null | col -b | grep -m1 '\$ find' | sed 's/^[[:space:]]*\$ //' | tr -s ' \t' ' ' | sed 's/ *$//')
    tiene=$(head -n 1 ejemplo.txt | sed 's/^[[:space:]]*\$*[[:space:]]*//' | tr -s ' \t' ' ' | sed 's/ *$//')
    check_eq "ejemplo.txt tiene el primer comando de EXAMPLES" "$esp" "$tiene"
}

cierre() {
    cat <<'EOF'
  1. ¿Por qué la documentación 'se busca' y no se lee?
  2. ¿Cómo buscás una palabra adentro de man? ¿Y la siguiente aparición?
  3. ¿Para qué sirve el -- en  grep -- -C ?
EOF
}
