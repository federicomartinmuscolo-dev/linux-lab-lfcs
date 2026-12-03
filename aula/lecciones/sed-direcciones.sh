# Lección del Aula · sed, parte 2 de 3: elegir líneas (sin desafío propio: lo desbloquea sed-en-el-lugar)
# Versión 4 (cápsula). Parte 1: sustituir (sed). Parte 3: -i (sed-en-el-lugar).
LECCION_ID=sed-direcciones
LECCION_VERSION=4
LECCION_TITULO="sed 2/3: elegir líneas, con p, -n, d y las direcciones"
LECCION_ATOMO=
LECCION_MINUTOS=20
LECCION_COMANDOS="sed"
LECCION_APRENDES="un comando de sed es DIRECCIÓN + COMANDO; p imprime y -n apaga la impresión automática; d borra; direcciones por número (2,4), por patrón (/x/) y rangos (/a/,/b/)"

SITIO='url=http://ejemplo.com
api=http://api.ejemplo.com/v1
seguro=https://pagos.ejemplo.com
nota=usamos http para pruebas
espejo=http://a.com http://b.com'
SITIO_OK='url=https://ejemplo.com
api=https://api.ejemplo.com/v1
seguro=https://pagos.ejemplo.com
nota=usamos http para pruebas
espejo=https://a.com https://b.com'
ENV='# PORT del servicio
PORT=3000
ADMIN_PORT=3001
EXPORT=si
OTHER_PORT=3002'
LOGS='2026-11-24 10:00 [INFO] arranque
2026-11-24 10:00 [DEBUG] cargando módulos
2026-11-24 10:01 [INFO] modo DEBUG desactivado
2026-11-24 10:02 [ERROR] falló la conexión
2026-11-24 10:02 [DEBUG] reintento 1
2026-11-24 10:03 [INFO] conectado'
INI='[general]
nombre=app
[db]
host=db01
puerto=5432
[cache]
ttl=60
[log]
nivel=info'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[2]="Direcciones: a qué líneas se aplica cada comando"
teoria_2() {
    cat <<'EOF'
Sin dirección, un comando se aplica a todas las líneas. Con dirección, solo a las que
elijas:

   POR NÚMERO
     sed -n '5p' f            la línea 5
     sed -n '2,4p' f          de la 2 a la 4, incluidas
     sed -n '$p' f            la última ($ acá es "la última línea", no "fin de línea")
     sed '1d' f               todo menos la primera (como tail -n +2)

   POR PATRÓN (una regex entre barras)
     sed -n '/ERROR/p' f      las que tienen ERROR (como grep ERROR)
     sed '/^#/d' f            todo menos los comentarios (como grep -v '^#')

   UN RANGO ENTRE DOS PATRONES
     sed -n '/^\[db\]/,/^\[cache\]/p' datos.ini
         desde la primera línea que coincide con el primero, hasta la siguiente que
         coincide con el segundo, las dos incluidas. Así sacás un bloque de una
         configuración sin saber en qué número de línea está.
         (los corchetes se escapan: \[ \] , porque en una regex [ ] es un conjunto)

   DIRECCIÓN + SUSTITUCIÓN:  sed '/^\[db\]/,/^\[/ s/^host=.*/host=db02/' datos.ini
         cambia host= SOLO dentro de la sección [db]

La trampa de las direcciones por patrón: el patrón busca en TODA la línea, como grep.

   2026-11-24 10:00 [DEBUG] cargando módulos          ← nivel DEBUG
   2026-11-24 10:01 [INFO] modo DEBUG desactivado     ← nivel INFO, dice DEBUG

   sed '/DEBUG/d'     borra LAS DOS
   sed '/\[DEBUG\]/d' borra solo la primera: el nivel va entre corchetes, y eso es la
                      estructura del log (lección de grep, "anclar a la estructura")

Demo 2: p, -n y d, con la trampa del DEBUG.
EOF
}

TEORIA_TIT[1]="El modelo: DIRECCIÓN + COMANDO, y la impresión automática"
teoria_1() {
    cat <<'EOF'
Repaso de la parte 1: sed lee una línea, le aplica tus comandos, la IMPRIME sola y pasa a
la siguiente. Hasta ahora usaste un solo comando, s. Hoy, otros dos, y cómo elegir a qué
líneas se aplica cada uno.

Un comando de sed tiene dos partes:   DIRECCIÓN  COMANDO

      la dirección dice A QUÉ líneas: si no ponés ninguna, a todas
      el comando dice QUÉ hacerles: s (sustituir), p (imprimir), d (borrar)

      sed '2d' f              a la línea 2, borrala
      sed 's/a/b/' f          a todas, sustituí

p y la impresión automática: si le pedís a sed que imprima una línea con p, esa sale
DOS veces: la tuya y la automática del ciclo. La opción -n apaga la automática: solo
sale lo que vos imprimís.

      sed 'p' f       cada línea dos veces
      sed -n 'p' f    cada línea una vez (solo la del p)
      sed -n '2p' f   solo la línea 2

d es tirar la mesa SIN imprimirla y pasar a la siguiente: sed '/DEBUG/d' muestra todo
menos esas líneas.

Demo 1: el ciclo de sed, con p y -n.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ sed '2p' f   y la línea 2 sale repetida    → sed -n '2p' f
  ✘ sed '/DEBUG/d'   y se van líneas INFO      → '/\[DEBUG\]/d' (la estructura)
  ✘ sed -n '/[db]/p'   y salen líneas de más   → los corchetes se escapan: /\[db\]/
  ✘ sed -n '$p'  con comillas dobles            → con comillas simples: bash no toca el $

Machete:

  sed -n '2,4p' f  de la 2 a la 4 · sed -n '$p' f  la última · sed '1d' f  sin la primera
  sed -n '/x/p' f  las que tienen x (como grep) · sed '/x/d' f  sin esas (como grep -v)
  sed -n '/^\[a\]/,/^\[b\]/p' f           un bloque entre dos patrones
  sed '/^\[db\]/,/^\[/ s/x/y/' f          sustituir solo dentro de un bloque

Dónde leerlo:

  man sed    →  /-n
  info sed   →  "Addresses": todas las formas de elegir líneas

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    printf '%s\n' "$SITIO" > sitio.conf
    printf '%s\n' "$ENV" > app.env
    printf '%s\n' "$LOGS" > app.log
    printf '%s\n' "$INI" > datos.ini
    printf '%s\n' 'Pérez, Ana' 'Gómez, Beto' 'Ruiz, Carla' > personas.txt
}

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[2]="elegir líneas: p, -n y d"
DEMO_CMD[2]="sed -n '2,3p' app.log
sed -n '/ERROR/p' app.log
sed '/DEBUG/d' app.log
sed '/\\[DEBUG\\]/d' app.log"
DEMO_TXT[2]="-n con p: solo las líneas que pediste. Fijate el tercero: borró también la línea INFO
que dice 'modo DEBUG' en el mensaje. El cuarto busca [DEBUG] con los corchetes (la
estructura del log) y borra solo las de nivel DEBUG."

DEMO_TIT[1]="por dentro: el ciclo de sed"
DEMO_CMD[1]="printf 'uno\ndos\n' | sed 'p'
printf 'uno\ndos\n' | sed -n 'p'
printf 'uno\ndos\n' | sed -n '2p'"
DEMO_TXT[1]="Con 'p' cada línea sale dos veces: la que imprimió p y la que sed imprime solo al
final de cada ciclo. -n apaga esa impresión automática: con -n 'p' sale una vez, y
con -n '2p' solo la línea 2."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TXT[2]="Generá sin-debug.log con el contenido de app.log SIN las líneas de nivel [DEBUG].
Ojo: hay una línea INFO que dice DEBUG en el mensaje, y esa se queda. app.log no se
toca."
PASO_AYUDA[2]="El comando d borra las líneas que coinciden. El nivel está entre corchetes, y los
corchetes en una regex hay que escaparlos: \\[DEBUG\\]."
PASO_AYUDA2[2]="Una dirección /patrón/ con el comando d: las líneas que coinciden se tiran sin
imprimir, y las demás salen por stdout (que mandás a sin-debug.log con >). Si el
patrón es solo DEBUG, también coincide con el mensaje de la línea INFO. Con los
corchetes coincide solo con el nivel, pero en una regex [ ] es un conjunto: \\[ y \\]
son los corchetes de verdad."
PASO_SOL[2]="sed '/\\[DEBUG\\]/d' app.log > sin-debug.log"
PASO_OK[2]="Se fueron las dos líneas de nivel DEBUG, y quedó la INFO que dice 'modo DEBUG'.
Buscar '[DEBUG]' con corchetes es anclarse a la estructura del log, como con el 404 en
grep.
Sin -i, app.log quedó intacto: sed solo leyó el archivo y escribió el resultado en
otro."
verificar_2() {
    check_contenido "sin-debug.log no tiene las líneas [DEBUG]" sin-debug.log "$(grep -v '\[DEBUG\]' <<< "$LOGS")"$'\n'
    check_contenido "app.log quedó igual" app.log "$LOGS"$'\n'
}

PASO_TXT[3]="Guardá en lineas.txt las líneas 2 a 4 (incluidas) de app.log."
PASO_AYUDA[3]="-n para que no imprima todo, una dirección con un rango y el comando p."
PASO_AYUDA2[3]="La dirección '2,4' son las líneas de la 2 a la 4. El comando p las imprime. Pero
sed imprime TODAS las líneas solo, al final de cada ciclo: sin -n, te salían todas
(y las 2 a 4, dos veces). Con -n solo sale lo que imprime p."
PASO_SOL[3]="sed -n '2,4p' app.log > lineas.txt"
PASO_OK[3]="Las líneas 2, 3 y 4, una vez cada una.
-n apagó la impresión automática y p imprimió solo las del rango.
sed -n 'N,Mp' es el 'mostrame de la línea N a la M'. head -n 4 | tail -n 3 también
llega, pero hay que hacer la cuenta."
verificar_3() { check_contenido "lineas.txt tiene las líneas 2 a 4" lineas.txt "$(sed -n '2,4p' <<< "$LOGS")"$'\n'; }

PASO_TXT[4]="Guardá en seccion.txt las líneas de datos.ini desde la que dice [db] hasta la que
dice [cache], las dos incluidas."
PASO_AYUDA[4]="Una dirección puede ser un rango entre dos patrones: /desde/,/hasta/. Escapá los
corchetes y usá -n con p."
PASO_AYUDA2[4]="sed empieza a imprimir en la primera línea que coincide con el patrón 'desde' y
sigue línea por línea hasta la siguiente que coincide con 'hasta', incluida. No
importa en qué número de línea estén. Los patrones van anclados (^) y con los
corchetes escapados: /^\\[db\\]/"
PASO_SOL[4]="sed -n '/^\\[db\\]/,/^\\[cache\\]/p' datos.ini > seccion.txt"
PASO_OK[4]="De [db] a [cache], con host y puerto en el medio.
Los rangos por patrón sacan un bloque de una configuración sin saber en qué número de
línea está: si mañana alguien agrega líneas arriba, el comando sigue funcionando.
Sin el ^, un comentario que dijera '[db]' en el medio de una línea también abría el
rango."
verificar_4() { check_contenido "seccion.txt va de [db] a [cache]" seccion.txt $'[db]\nhost=db01\npuerto=5432\n[cache]\n'; }

PASO_TIPO[1]=respuesta
PASO_TXT[1]="app.log tiene 6 líneas. ¿Cuántas líneas imprime  sed '2p' app.log  (sin -n)?"
PASO_RESP[1]='7|siete'
PASO_AYUDA[1]="Corrélo y contá, o pasalo por wc -l. Después pensá en la impresión automática."
PASO_AYUDA2[1]="sed imprime cada línea al final de su ciclo, siempre. Y en la línea 2, además, el comando p
la imprime una vez más."
PASO_SOL[1]="sed '2p' app.log | wc -l"
PASO_OK[1]="7: las 6 de la impresión automática, más la línea 2 otra vez, la del p.
Es el error más común con p: te olvidás del -n y ves la línea repetida.
sed -n '2p' app.log da solo la línea 2: -n apagó la automática."

cierre() {
    cat <<'EOF'
  1. ¿Por qué  sed '2p'  imprime la línea 2 dos veces? ¿Qué agrega -n?
  2. ¿Por qué  sed '/DEBUG/d'  borró una línea INFO? ¿Cómo lo evitás?
  3. ¿Cómo sacás un bloque de una configuración sin saber en qué línea empieza?
EOF
}
