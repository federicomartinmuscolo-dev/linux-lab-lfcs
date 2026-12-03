# Lección del Aula · más ayuda, parte 2 de 2: info y /usr/share/doc (desbloquea "mas-ayuda")
# Versión 4 (cápsula). Cierra la serie mas-ayuda → info-doc.
LECCION_ID=info-doc
LECCION_VERSION=4
LECCION_TITULO="Más ayuda 2/2: info, el manual largo, y /usr/share/doc"
LECCION_ATOMO=mas-ayuda
LECCION_MINUTOS=25
LECCION_COMANDOS="info zcat zless zgrep dpkg"
# readlink -f (demo 4) se explica ahí; su lección es la de enlaces
LECCION_ADELANTA="readlink"
LECCION_APRENDES='info: el manual largo de GNU, en nodos (n p u q); info | grep: buscar sin abrirlo; /usr/share/doc/PAQUETE: README, NEWS y ejemplos; zcat y zgrep leen los .gz sin descomprimirlos; dpkg -S: de qué paquete viene un programa'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: info, el manual largo de GNU, y cómo moverte"
teoria_1() {
    cat <<'EOF'
Muchas páginas de man de GNU terminan con algo así: "The full documentation is
maintained as a Texinfo manual… info coreutils". man es la referencia; info es el
LIBRO: explicaciones largas, ejemplos y casos especiales.

En tu VM vale doble: los comandos de uutils tienen páginas de man cortas, pero el
manual de GNU (info coreutils) explica cada comando a fondo. Las opciones casi siempre
coinciden.

info está armado en NODOS (como páginas de un libro) unidos entre sí. Arriba de cada
nodo, una línea te dice dónde estás y adónde podés ir:

   File: coreutils.info,  Node: tac invocation,  Next: nl invocation,
         Prev: cat invocation,  Up: Output of entire files

   Next     el nodo siguiente, del mismo nivel      →  tecla n
   Prev     el anterior                             →  tecla p
   Up       el nodo de arriba (el capítulo)         →  tecla u

Las teclas que necesitás:

   espacio · Backspace    bajar · subir (y al final del nodo, pasa al siguiente)
   n · p · u              siguiente · anterior · arriba
   Enter                  seguir el enlace o el ítem de menú donde está el cursor
                          (los ítems de menú empiezan con *; Tab salta al próximo)
   l                      volver al nodo de antes (como "atrás" en un navegador)
   t                      al principio del manual (el nodo Top)
   s  o  /                buscar en TODO el manual (después, otra vez s o / y Enter
                          para la siguiente)
   q                      salir                     h   el tutorial de info

Ir directo al nodo de un comando, sin navegar:

   info coreutils 'tac invocation'     el nodo de tac en el manual de coreutils
   info coreutils 'ls invocation'      (casi todos se llaman "X invocation")
   info tac                            muchas veces info lo encuentra solo

Leerlo como texto plano, para pasarlo por grep:

   info coreutils 'tac invocation' | grep -A2 -- --before

Demos 1 y 2: la cabecera de un nodo, y buscar en info sin abrirlo.
EOF
}

TEORIA_TIT[2]="/usr/share/doc y los paquetes: README, ejemplos y novedades"
teoria_2() {
    cat <<'EOF'
Cada programa llega a tu sistema dentro de un PAQUETE (el de Debian/Ubuntu: .deb).
Y cada paquete puede traer su propia documentación en /usr/share/doc/PAQUETE/:

   README          qué es y cómo empezar
   NEWS            qué cambió en cada versión (para saber si una opción es nueva)
   changelog       el historial detallado
   copyright       la licencia
   examples/       ejemplos listos: configuraciones, scripts

   Los archivos largos vienen comprimidos (.gz) para ocupar menos. No hace falta
   descomprimirlos: hay versiones de las herramientas que leen .gz directo:

   zless NEWS.gz      como less          zcat NEWS.gz     como cat
   zgrep palabra NEWS.gz                  como grep

¿Y cómo sé de qué paquete viene un comando? Con dpkg, el gestor de paquetes de bajo
nivel:

   dpkg -S /usr/bin/grep          ¿de qué paquete es este archivo?   →  grep
   dpkg -S /usr/bin/find          →  findutils  (¡no siempre se llama igual!)
   dpkg -L findutils              todos los archivos que instaló ese paquete
   dpkg -L findutils | grep doc   solo su documentación

   Si el comando es un enlace (como ls en tu VM, que apunta a uutils), seguilo
   primero con readlink -f (te da el archivo de verdad; lección de enlaces):
              dpkg -S "$(readlink -f /usr/bin/ls)"   →  rust-coreutils

El camino completo para un comando que no conocés:

   type cmd              ¿qué es?
   whatis cmd            ¿qué hace, en una línea?
   cmd --help | grep …   la opción, rápido
   man cmd               la referencia, buscando con /
   info cmd              el manual largo, si es de GNU
   dpkg -S $(type -P cmd)      el paquete → /usr/share/doc/PAQUETE/ (ejemplos)
   Ojo: el paquete no siempre se llama como el programa: find (lo ves en la lección de
   find), el que busca archivos, viene del paquete findutils.

¿Y buscar una palabra en TODAS las páginas de man a la vez? man -K palabra lo hace
(busca en el texto completo, no solo en la descripción como apropos). Es lento, y
te va preguntando página por página: sirve como último recurso.

Demos 3, 4 y 5: /usr/share/doc, los paquetes, y zgrep.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ man cd   y "No manual entry for cd": es un builtin    → help cd
  ✘ which cd   y no sale nada: which busca programas      → type cd
  ✘ creer que ls es /usr/bin/ls: puede ser un alias (lección de alias)  → type ls
  ✘ abrir un NEWS.gz con cat y ver basura: está comprimido  → zless, zcat o zgrep
  ✘ buscar /usr/share/doc/find   y no existir: el paquete es findutils → dpkg -S /usr/bin/find

Machete:
  type cmd · type -t · type -a      help cmd · help -d cmd      info coreutils 'X invocation'
  en info:  espacio  n  p  u  Enter  l  t  q
  ls /usr/share/doc/PAQUETE/ · zless · zcat · zgrep · dpkg -S RUTA · dpkg -L PAQUETE

Dónde leerlo:

  help help · help type · info info (o h adentro) · man dpkg → /-S /-L · man zgrep

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() { : ; }

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="info: la cabecera de un nodo"
DEMO_CMD[1]='info coreutils "tac invocation" | head -n 14'
DEMO_TXT[1]="La primera línea te ubica: estás en el nodo 'tac invocation'; Next (tecla n) es el
de nl, Prev (tecla p) el de cat, y Up (tecla u) el capítulo 'Output of entire files'.
Después viene el texto, mucho más explicado que en man."

DEMO_TIT[2]="buscar en info sin abrirlo"
DEMO_CMD[2]='info coreutils "tac invocation" | grep -A3 -- "--before"
info coreutils "head invocation" | grep -A2 -- "--lines"'
DEMO_TXT[2]="info, cuando su salida va a un pipe, imprime el nodo como texto plano: se puede
pasar por grep como cualquier otra cosa. Así respondés '¿qué hace -b de tac?' en un
segundo."

DEMO_TIT[3]="/usr/share/doc: lo que trae cada paquete"
DEMO_CMD[3]='ls /usr/share/doc/less
zcat /usr/share/doc/less/NEWS.gz | head -n 8
ls /usr/share/doc/cron/examples'
DEMO_TXT[3]="less trae un README, NEWS (comprimido) y la licencia. zcat lo leyó sin descomprimirlo
en el disco: arriba de todo, las novedades de la última versión. cron (lo ves en la
lección de cron: programa tareas) trae una carpeta examples/ con scripts de ejemplo."

DEMO_TIT[4]="de qué paquete viene cada programa"
DEMO_CMD[4]='dpkg -S /usr/bin/grep
dpkg -S /usr/bin/find
dpkg -S "$(readlink -f /usr/bin/ls)"
dpkg -L findutils | grep doc'
DEMO_TXT[4]="grep viene del paquete grep, pero find viene de findutils: el nombre no siempre
coincide. ls es un enlace: siguiéndolo con readlink -f, aparece rust-coreutils (uutils).
dpkg -L lista todo lo que instaló un paquete; con grep doc, su documentación."

DEMO_TIT[5]="zgrep: buscar adentro de un .gz"
DEMO_CMD[5]='zgrep -c -i regex /usr/share/doc/grep/NEWS.gz
zgrep -i -m 3 "new option" /usr/share/doc/grep/NEWS.gz'
DEMO_TXT[5]="zgrep es grep para archivos comprimidos: -c cuenta las líneas que mencionan regex en
las novedades de grep, y el segundo muestra las primeras 3 que hablan de opciones
nuevas. Así averiguás desde qué versión existe algo."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TIPO[1]=uso
PASO_RC_LIBRE[1]=1
PASO_TXT[1]="Abrí el nodo de tac en el manual de coreutils: info coreutils 'tac invocation'.
Adentro, probá: espacio (bajar), n (nodo siguiente), p (anterior), u (arriba), l
(volver) y q (salir)."
PASO_USO[1]='info .*tac'
PASO_AYUDA[1]="info, el nombre del manual (coreutils) y el nombre del nodo entre comillas."
PASO_AYUDA2[1]="info coreutils abre el manual entero de coreutils. Si le agregás el nombre de un
nodo entre comillas, entra directo a ese nodo. Casi todos los comandos tienen uno
llamado 'X invocation'. Arriba vas a ver la línea con Next, Prev y Up."
PASO_SOL[1]="info coreutils 'tac invocation' > /dev/null"
PASO_OK[1]="Estabas en el nodo 'tac invocation'. Con n fuiste al de nl (Next), con p al de cat
(Prev), con u al capítulo (Up), y l te devolvió adonde estabas.
Esa línea de arriba es tu mapa: si te perdés en info, mirala.
El nodo de tac explica cosas que su página de man de uutils no dice."

PASO_TXT[2]="En ese nodo de info: ¿qué opción de tac hace que el separador vaya ANTES de cada
registro, en vez de después? Escribila en info-opcion.txt (la corta o la larga)."
PASO_AYUDA[2]="Leé las opciones del nodo 'tac invocation', o filtralo con grep: la palabra en
inglés es before."
PASO_AYUDA2[2]="Cuando la salida de info va a un pipe, sale como texto plano:
info coreutils 'tac invocation' | grep -B2 -A3 -i before
Las opciones aparecen como '-b' y '--before', una debajo de la otra, con su
explicación abajo."
PASO_SOL[2]='echo --before > info-opcion.txt'
PASO_OK[2]="-b o --before: 'attach the separator to the beginning of the record'.
Lo encontraste en el manual de GNU, que es el que tiene la explicación larga. La opción
es la misma en la versión de uutils (probá tac --help).
info … | grep es la forma rápida de responder '¿qué opción hace X?' sin navegar."
verificar_2() {
    [ -f info-opcion.txt ] || { fail "existe info-opcion.txt" "un archivo" "no existe"; return; }
    local r; r=$(tr -d ' \t\r\n' < info-opcion.txt)
    case $r in
        -b|--before) pass "info-opcion.txt tiene la opción de tac" ;;
        *) fail "info-opcion.txt tiene la opción de tac" "la opción que pone el separador antes" "${r:-vacío}" ;;
    esac
}

PASO_TIPO[3]=respuesta
PASO_TXT[3]="El paquete cron trae ejemplos en /usr/share/doc/cron/examples. ¿Cuántos archivos hay
ahí? (un número)"
PASO_RESP[3]='@set -- /usr/share/doc/cron/examples/*; echo $#'
PASO_AYUDA[3]="ls de esa carpeta, y contá (o ls | wc -l)."
PASO_AYUDA2[3]="/usr/share/doc tiene una carpeta por paquete, con lo que el paquete trae de
documentación. examples/ es una subcarpeta con ejemplos. Listala y contá los
archivos."
PASO_SOL[3]='ls /usr/share/doc/cron/examples | wc -l'
PASO_OK[3]="Esos son los ejemplos que trae cron: scripts para revisar y explicar tus tareas
programadas.
Muchos paquetes traen examples/: configuraciones de muestra, scripts. Cuando man no
tiene ejemplos, es el siguiente lugar donde mirar.
ls -d /usr/share/doc/*/examples te lista todos los paquetes que traen ejemplos."

PASO_TXT[4]="El README de bash viene comprimido: /usr/share/doc/bash/README.gz. Guardá su
contenido, descomprimido, en leeme.txt (sin tocar el original)."
PASO_AYUDA[4]="Hay una versión de cat que lee archivos .gz directamente."
PASO_AYUDA2[4]="Los archivos .gz están comprimidos con gzip (lección de tar): cat te mostraría bytes ilegibles.
zcat los descomprime al vuelo y los escribe en stdout, sin crear ningún archivo ni
tocar el original. Lo demás es la redirección de siempre: > leeme.txt"
PASO_SOL[4]='zcat /usr/share/doc/bash/README.gz > leeme.txt'
PASO_OK[4]="leeme.txt tiene el README de bash, legible, y el .gz quedó como estaba.
zcat, zless y zgrep son cat, less y grep para archivos .gz: leen el comprimido sin que
tengas que descomprimirlo en el disco.
Con gzip -d lo descomprimías en el lugar, pero necesitabas permiso de escritura en
/usr/share/doc (que no tenés)."
verificar_4() {
    [ -f leeme.txt ] || { fail "existe leeme.txt" "un archivo" "no existe"; return; }
    if cmp -s leeme.txt <(zcat /usr/share/doc/bash/README.gz 2>/dev/null); then
        pass "leeme.txt tiene el README descomprimido"
    elif gzip -t leeme.txt 2>/dev/null; then
        fail "leeme.txt tiene el README descomprimido" "texto legible" "sigue comprimido (es un .gz copiado)"
    else
        fail "leeme.txt tiene el README descomprimido" "el contenido de README.gz descomprimido" "otra cosa"
    fi
}

PASO_TIPO[5]=respuesta
PASO_TXT[5]="¿De qué PAQUETE viene el programa find? (el nombre del paquete)"
PASO_RESP[5]='@set -- $(dpkg -S "$(readlink -f "$(command -v find)")" 2>/dev/null); echo ${1%:}|@dpkg -S /usr/bin/find 2>/dev/null'
PASO_AYUDA[5]="dpkg -S con la ruta del programa. La ruta te la da type -P find."
PASO_AYUDA2[5]="Cada archivo del sistema lo instaló algún paquete, y dpkg lleva la cuenta.
dpkg -S RUTA te dice cuál. La ruta de find la sacás con  type -P find , y después:
dpkg -S /usr/bin/find . Contesta 'paquete: ruta': el nombre del paquete va antes de
los dos puntos."
PASO_SOL[5]='dpkg -S /usr/bin/find'
PASO_OK[5]="findutils: el paquete no se llama igual que el comando. Por eso la documentación de
find está en /usr/share/doc/findutils, no en /usr/share/doc/find.
Con dpkg -L findutils ves todo lo que instaló: find, sus compañeros y sus páginas.
Esto también te dice qué paquete instalar en otra máquina (lo ves en la lección de apt)."

PASO_TIPO[6]=respuesta
PASO_TXT[6]="Sin descomprimirlo: ¿cuántas líneas de /usr/share/doc/grep/NEWS.gz mencionan la
palabra regex (sin importar mayúsculas)? (un número)"
PASO_RESP[6]='@zgrep -c -i regex /usr/share/doc/grep/NEWS.gz'
PASO_AYUDA[6]="zgrep es grep para .gz, y acepta las mismas opciones: -c cuenta, -i ignora
mayúsculas."
PASO_AYUDA2[6]="zgrep descomprime al vuelo y busca, como zcat | grep pero en un solo comando.
Las opciones son las de grep (lección de grep): -c cuenta las LÍNEAS que coinciden
y -i no distingue mayúsculas."
PASO_SOL[6]='zgrep -c -i regex /usr/share/doc/grep/NEWS.gz'
PASO_OK[6]="Esas son las líneas de las novedades de grep que hablan de regex, contadas sin
descomprimir nada.
El NEWS de un paquete sirve para saber desde qué versión existe una opción o por qué
algo cambió de comportamiento.
zgrep, zcat y zless: con eso, todo /usr/share/doc es tuyo."

cierre() {
    cat <<'EOF'
  1. ¿Qué tiene info que no tenga man? ¿Cómo te movés entre nodos?
  2. ¿Qué encontrás en /usr/share/doc/PAQUETE?
  3. ¿Cómo leés un NEWS.gz sin descomprimirlo?
EOF
}
