# Lección del Aula · grep: buscar líneas (desbloquea "grep")
# Versión 3: la lección corta (~30 min). Las opciones de grep con texto fijo; el lenguaje de las
# regex (. * [ ] ^ $ -E) está en la lección siguiente, grep-regex.
LECCION_ID=grep
LECCION_VERSION=3
LECCION_TITULO="grep: buscar líneas, contarlas y no caer en falsos positivos"
LECCION_ATOMO=grep
LECCION_MINUTOS=30
LECCION_COMANDOS="grep"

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
CONF='# configuración
puerto=8080
host=web01
modo=produccion'

# ── teoría ──────────────────────────────────────────────────────────────────
TEORIA_TIT[1]="El modelo: grep pasa cada línea por un colador"
teoria_1() {
    cat <<'EOF'
grep hace una sola cosa, siempre igual: lee el texto LÍNEA POR LÍNEA y, para cada
línea, se pregunta "¿el patrón aparece en ALGÚN lugar de esta línea?". Si aparece,
imprime la línea ENTERA. Si no, la descarta.

        acceso.log                      grep 'POST'                  pantalla
   ┌─────────────────────┐          ┌──────────────┐
   │ … "GET /index" 200  │ ───────► │  ¿aparece?   │ ── no ──►  (descartada)
   │ … "POST /login" 500 │ ───────► │  ¿aparece?   │ ── sí ──►  … "POST /login" 500
   │ … "GET /admin" 403  │ ───────► │  ¿aparece?   │ ── no ──►  (descartada)
   └─────────────────────┘          └──────────────┘

Dos cosas de este modelo explican casi todos los errores con grep:

   1. "En ALGÚN lugar de la línea": grep no sabe qué es un código de error, una ruta
      o una cantidad de bytes. Si buscás 404, te trae TODA línea donde aparezcan
      esos tres caracteres seguidos, sea donde sea (parte 3).
   2. Distingue mayúsculas: 'post' no encuentra POST (salvo con -i).

   grep 'PATRÓN' ARCHIVO…      en uno o varios archivos
   comando | grep 'PATRÓN'     en lo que imprime otro comando

El patrón va SIEMPRE entre comillas simples: así bash no toca nada y le llega intacto
a grep (en la lección que sigue vas a ver qué se rompe sin ellas).

Y grep responde con su código de salida ($?), como diff:
      0  encontró al menos una línea     1  no encontró nada     2  error

Demo 1: el colador con POST.
EOF
}

TEORIA_TIT[2]="Las opciones, agrupadas por lo que cambian"
teoria_2() {
    cat <<'EOF'
   QUÉ líneas
     -i   ignora mayúsculas y minúsculas      'root' encuentra Root y ROOT
     -v   invierte: las que NO coinciden       grep -v GET  todo lo que no es GET
     -w   el patrón como PALABRA entera: antes y después no puede haber letra,
          número ni _ .   'root' con -w: root sí · chrootuser y groot no

   QUÉ muestra
     -n   agrega el número de línea adelante ("3:…")
     -o   solo el pedazo que coincidió, uno por renglón (no la línea entera)
     -A 2 / -B 2 / -C 2    además, 2 líneas de contexto después / antes / alrededor

   QUÉ cuenta o responde
     -c   cuenta LÍNEAS que coinciden (no coincidencias)
     -q   no imprime nada: solo el código de salida (0 encontró · 1 no)
     -l   solo los NOMBRES de los archivos que tienen alguna coincidencia

   DÓNDE busca
     grep 'x' a.txt b.txt      en varios archivos (y antepone el nombre a cada línea)
     grep -r 'x' carpeta/      recursivo: todos los archivos de la carpeta y adentro

Las opciones de una letra se juntan: grep -ic (contar sin importar mayúsculas),
grep -rl (buscar en carpetas y listar archivos), grep -vc (contar las que no).

⚠ -c cuenta LÍNEAS. Si una línea tiene la palabra 3 veces, -c suma 1. Para contar
  coincidencias: cada una en su renglón con -o, y contás renglones con wc -l.

     $ echo '404 404 404' | grep -c 404             →  1
     $ echo '404 404 404' | grep -o 404 | wc -l     →  3

Demos 2, 3 y 4: -w y -i, -c contra -o, y -n, -r y -l.
EOF
}

TEORIA_TIT[3]="Buscar sin falsos positivos: anclar a la estructura"
teoria_3() {
    cat <<'EOF'
grep busca en CUALQUIER lugar de la línea. En un log, eso es un problema:

   10.0.0.2 - - [24/Nov/2026:10:00:05] "GET /api/404" 200 88        ← 404 en la RUTA
   10.0.0.1 - ana [24/Nov/2026:10:02:00] "GET /falta.html" 404 404  ← código y bytes
   10.0.0.5 - - [24/Nov/2026:10:03:30] "GET /no-existe" 404 210     ← código

   grep 404 las trae a las tres, pero errores 404 hay DOS. La primera es un pedido que
   salió bien (200) a una ruta que se llama /api/404: un falso positivo.

La técnica: antes de escribir el patrón, mirá la FORMA de la línea y qué hay alrededor
de lo que querés.

   10.0.0.5 - - [24/Nov/2026:10:03:30] "GET /no-existe" 404 210
   └──IP──┘     └─────fecha y hora────┘ └────pedido────┘ └┬┘ └┬┘
                                                       código bytes

   El código está SIEMPRE justo después de la comilla que cierra el pedido, con un
   espacio antes y uno después. Esos caracteres van en el patrón:
      grep '" 404 ' acceso.log       ← la comilla y los espacios son el ancla

   /api/404 ya no entra (después del 404 viene una comilla) y el 404 de los bytes
   tampoco (antes no tiene comilla). Las comillas de afuera son simples porque adentro
   va una doble.

Lo mismo con -w: 'root' como palabra, para que no se cuelen chrootuser ni groot.

Regla del oficio: después de escribir un patrón, MIRÁ las líneas que trajo (sin -c)
antes de confiar en el número. Un conteo con líneas equivocadas es el error más caro:
parece que funcionó.

Demo 1 también muestra esto: 404 suelto contra '" 404 '.
EOF
}

TEORIA_TIT[4]="Errores típicos, machete y dónde leerlo"
teoria_4() {
    cat <<'EOF'
  ✘ grep 404 acceso.log  para contar errores 404
    Se cuelan rutas y bytes con 404.          → anclá:  grep -c '" 404 ' acceso.log
  ✘ grep -c 'error'  cuando hay varios por línea
    -c cuenta líneas.                         → grep -o 'error' archivo | wc -l
  ✘ grep root /etc/passwd  y se cuelan chrootuser y groot
                                              → grep -w root
  ✘ grep -r 'x'  sin carpeta, y se queda esperando
    Sin archivo ni carpeta, grep lee el teclado (Ctrl+C).  → grep -r 'x' .

Machete:

  grep 'x' f            las que tienen x        grep -v 'x' f    las que no
  grep -i · -w · -n     sin mayúsculas · palabra entera · número de línea
  grep -c 'x' f         cuántas LÍNEAS          grep -o 'x' f | wc -l   cuántas VECES
  grep -rl 'x' dir      qué archivos lo tienen  grep -q 'x' f    solo el código
  grep -C 2 'x' f       con 2 líneas de contexto alrededor

Dónde leerlo:

  man grep  →  /-w     /-v     /-c     /-o     /-r     /-l
            →  /EXIT STATUS    (el 0, 1 y 2)

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    printf '%s\n' "$ACCESO" > acceso.log
    printf '%s\n' "$USUARIOS" > usuarios.txt
    printf '%s\n' "$CONF" > app.conf
}

# ── demos ───────────────────────────────────────────────────────────────────
DEMO_TIT[1]="el colador, y el número suelto contra la estructura"
DEMO_CMD[1]="grep POST acceso.log
grep 404 acceso.log
grep '\" 404 ' acceso.log"
DEMO_TXT[1]="POST: las dos líneas que lo tienen, enteras. 404 suelto trajo /api/404 (una ruta, pedido
que salió bien) y la línea donde 404 también son los bytes. '\" 404 ' ancla el código
entre la comilla y un espacio: solo los 404 de verdad."

DEMO_TIT[2]="-w y -i"
DEMO_CMD[2]='grep root usuarios.txt
grep -w root usuarios.txt
grep -iw root usuarios.txt'
DEMO_TXT[2]="Sin -w, root aparece adentro de chrootuser y de groot. Con -w, solo como palabra
entera: la línea de root (que lo tiene dos veces). -i suma la línea de Root."

DEMO_TIT[3]="por dentro: -c cuenta líneas, no coincidencias"
DEMO_CMD[3]='echo "404 404 404" | grep -c 404
echo "404 404 404" | grep -o 404
echo "404 404 404" | grep -o 404 | wc -l'
DEMO_TXT[3]="Una línea con tres 404: -c dice 1, porque cuenta LÍNEAS que coinciden. -o pone cada
coincidencia en su propio renglón, y wc -l cuenta renglones: 3."

DEMO_TIT[4]="-n, -r y -l: dónde está"
DEMO_CMD[4]='grep -n POST acceso.log
grep -r web01 .
grep -rl web01 .'
DEMO_TXT[4]="-n pone el número de línea adelante. -r recorre la carpeta (. es la actual) y antepone
el nombre del archivo; con -l, solo los nombres."

DEMO_TIT[5]="el código de salida y -q"
DEMO_CMD[5]='grep -q POST acceso.log; echo "código: $?"
grep -q PUT acceso.log; echo "código: $?"
grep POST no-existe.log; echo "código: $?"'
DEMO_TXT[5]="-q no imprime nada: solo responde con el código. 0 encontró, 1 no encontró, y un
archivo que no existe da 2: error, que no es lo mismo que 'no encontré'."

# ── pasos ───────────────────────────────────────────────────────────────────
PASO_TIPO[1]=uso
PASO_TXT[1]="Mostrá las líneas de acceso.log que tienen el texto POST."
PASO_USO[1]='grep .*POST'
PASO_AYUDA[1]="grep PATRÓN ARCHIVO, con el patrón entre comillas simples."
PASO_AYUDA2[1]="grep lee acceso.log línea por línea, y para cada una se pregunta si 'POST'
aparece en algún lugar. Las que sí, las imprime enteras. La forma:  grep '___' acceso.log"
PASO_SOL[1]="grep 'POST' acceso.log"
PASO_OK[1]="Dos pedidos POST a /login: grep imprimió las líneas enteras donde apareció POST.
grep distingue mayúsculas: 'post' no habría encontrado nada (con -i, sí).
Acá POST no tiene trampa porque solo aparece en el método del pedido. Con 404, en los
pasos que siguen, no va a ser tan fácil."

PASO_TIPO[2]=respuesta
PASO_TXT[2]="¿Cuántas líneas de acceso.log contienen el texto 404 en CUALQUIER parte?"
PASO_RESP[2]='4'
PASO_AYUDA[2]="grep tiene una opción que cuenta las líneas que coinciden."
PASO_AYUDA2[2]="Con -c, grep no imprime las líneas: imprime cuántas coincidieron. Ojo: cuenta
LÍNEAS, y una línea cuenta una vez aunque tenga el 404 dos veces."
PASO_SOL[2]='grep -c 404 acceso.log'
PASO_OK[2]="4. Pero ¿son 4 errores 404? Antes de seguir, corré  grep 404 acceso.log  sin -c y
mirá cada línea.
Vas a ver que una es un pedido a /api/404 que salió bien (código 200), y que en otra
el 404 aparece dos veces (código y bytes). grep no sabe qué es un código: busca
caracteres."

PASO_TIPO[3]=respuesta
PASO_TXT[3]="¿Cuántos pedidos de acceso.log tienen CÓDIGO de respuesta 404? (el código va después
del pedido entre comillas: \"GET /x\" 404 …)"
PASO_RESP[3]='3'
PASO_AYUDA[3]="El número suelto también aparece en una ruta y en los bytes. Anclá el patrón a lo
que hay alrededor del código: la comilla de cierre y un espacio antes, un espacio
después."
PASO_AYUDA2[3]="Mirá la forma de una línea: … \"GET /no-existe\" 404 210. El código está SIEMPRE
justo después de la comilla que cierra el pedido y un espacio, y lo sigue otro
espacio. Si esos caracteres son parte del patrón, /api/404 y los bytes quedan
afuera. Comillas simples afuera, porque adentro va una doble:  grep -c '\" 404 ' acceso.log"
PASO_SOL[3]="grep -c '\" 404 ' acceso.log"
PASO_OK[3]="3, no 4: /api/404 era una ruta. Con la comilla y los espacios, el patrón describe
la ESTRUCTURA del log, no solo los números.
Si te hubieras quedado con el 4 del paso anterior, el informe estaba mal y nada te
avisaba: el conteo 'funcionó'. Es la trampa principal del desafío de grep."

PASO_TIPO[4]=respuesta
PASO_TXT[4]="¿Cuántas líneas de usuarios.txt contienen root, SIN importar mayúsculas y aunque
sea dentro de otra palabra?"
PASO_RESP[4]='4'
PASO_AYUDA[4]="Contar e ignorar mayúsculas: dos opciones juntas."
PASO_AYUDA2[4]="-i hace que grep compare sin distinguir mayúsculas (root, Root y ROOT son lo
mismo) y -c cuenta las líneas. Las opciones de una letra se juntan: -ic."
PASO_SOL[4]='grep -ic root usuarios.txt'
PASO_OK[4]="Cuatro: root, chrootuser, groot y Root.
Sin -w, grep encuentra 'root' adentro de chrootuser y de groot, porque solo busca esos
cuatro caracteres seguidos. Y -i sumó Root.
Si lo que querés es el USUARIO root, son demasiados. El paso siguiente afina."

PASO_TXT[5]="Guardá en root.txt las líneas de usuarios.txt que mencionan root en minúsculas y
como PALABRA completa (chrootuser y groot no cuentan)."
PASO_AYUDA[5]="Hay una opción de palabra completa. Sin -i, Root con mayúscula queda afuera solo."
PASO_AYUDA2[5]="Con -w, grep acepta la coincidencia solo si antes y después NO hay un carácter
de palabra (letra, número o _). En 'chrootuser' antes de root hay una h; en 'groot',
una o. La forma:  grep ___ root usuarios.txt > root.txt"
PASO_SOL[5]='grep -w root usuarios.txt > root.txt'
PASO_OK[5]="Solo la línea de root: -w exige que antes y después del patrón no haya letra,
número ni _.
chrootuser quedó afuera (la h pegada), groot también (la o pegada), y Root por la
mayúscula."
verificar_5() { check_contenido "root.txt tiene solo la línea de root" root.txt "$(head -n1 <<< "$USUARIOS")"$'\n'; }

PASO_TXT[6]="Guardá en no-get.txt las líneas de acceso.log que NO son pedidos GET."
PASO_AYUDA[6]="grep tiene una opción que invierte: muestra las líneas que NO coinciden."
PASO_AYUDA2[6]="Con -v, grep hace el colador al revés: descarta las que tienen el patrón e imprime
el resto. La forma:  grep -v ___ acceso.log > no-get.txt"
PASO_SOL[6]="grep -v 'GET' acceso.log > no-get.txt"
PASO_OK[6]="Quedaron los dos POST: todo lo que no tenía GET.
-v es muy útil para sacar ruido: grep -v DEBUG app.log saca las líneas de depuración.
Combinado con -c (grep -vc GET) te dice cuántas no son GET, sin mostrarlas."
verificar_6() { check_contenido "no-get.txt tiene las líneas que no son GET" no-get.txt "$(grep -v GET <<< "$ACCESO")"$'\n'; }

_linea_admin() { grep -n '/admin' acceso.log; }
PASO_TIPO[7]=respuesta
PASO_TXT[7]="¿En qué número de línea de acceso.log está el pedido a /admin?"
PASO_RESP[7]='3|@_linea_admin'
PASO_AYUDA[7]="grep tiene una opción que antepone el número de línea."
PASO_AYUDA2[7]="Con -n, grep sigue imprimiendo las líneas que coinciden, pero adelante de cada
una pone su número y dos puntos: '3:10.0.0.3 - beto …'. El número es la posición en
el archivo, contando desde 1."
PASO_SOL[7]="grep -n '/admin' acceso.log"
PASO_OK[7]="Línea 3. -n antepone el número de línea y dos puntos.
Sirve para ir directo a la línea con un editor (vim +3 acceso.log: vim lo ves en la lección de vim) o para decir en un
informe DÓNDE está el problema.
Con -C 2 sumás 2 líneas de contexto alrededor: útil para ver qué pasó justo antes."

PASO_TIPO[8]=respuesta
PASO_TXT[8]="Buscando en TODOS los archivos del sandbox a la vez: ¿cuál contiene el texto web01?
(respondé con el nombre del archivo)"
PASO_RESP[8]='app.conf'
PASO_AYUDA[8]="grep puede recorrer carpetas (recursivo) y mostrar solo los nombres de archivo
que coinciden. La carpeta actual es ."
PASO_AYUDA2[8]="-r hace que grep entre en la carpeta que le das y en todas sus subcarpetas,
archivo por archivo. -l cambia lo que muestra: en vez de las líneas, solo el nombre
de cada archivo que tuvo alguna coincidencia. La forma:  grep -__ web01 ."
PASO_SOL[8]='grep -rl web01 .'
PASO_OK[8]="app.conf: grep -r recorrió la carpeta entera y -l mostró solo el nombre del archivo.
Es tu buscador de configuraciones: grep -rl 'PermitRootLogin' /etc te dice qué
archivo hay que editar.
Sin -l te mostraba cada línea con el nombre del archivo adelante."

cierre() {
    cat <<'EOF'
  1. ¿Por qué  grep 404 acceso.log  no cuenta bien los errores 404? ¿Cómo lo arreglás?
  2. ¿Qué diferencia hay entre  grep root  y  grep -w root ?
  3. ¿Por qué  -c  no sirve para contar coincidencias cuando hay varias por línea?
  4. ¿Qué te dice el código de salida de grep, y para qué sirve -q?
EOF
}
