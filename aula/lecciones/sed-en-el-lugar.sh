# Lección del Aula · sed, parte 3 de 3: editar en el lugar (desbloquea el átomo "sed-edicion")
# Versión 4 (cápsula). Cierra la serie sed → sed-direcciones → sed-en-el-lugar.
LECCION_ID=sed-en-el-lugar
LECCION_VERSION=4
LECCION_TITULO="sed 3/3: editar el archivo en el lugar, con -i"
LECCION_ATOMO=sed-edicion
LECCION_MINUTOS=25
LECCION_COMANDOS="sed"
LECCION_APRENDES="sed 's/…/' f > f vacía el archivo; -i edita en el lugar, y -i.bak deja respaldo; por dentro, -i crea un archivo nuevo (otro inodo); probar antes: sed … f | diff f -; anclar con ^ para no cambiar de más"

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

TEORIA_TIT[1]="Editar en el lugar: -i, y lo que hace por dentro"
teoria_1() {
    cat <<'EOF'
Hasta acá sed solo IMPRIMIÓ. Para cambiar el archivo de verdad:

   sed -i 's/viejo/nuevo/' f         edita f "en el lugar"
   sed -i.bak 's/viejo/nuevo/' f     igual, y deja una copia de cómo estaba: f.bak

¿Por qué no  sed 's/…/' f > f ?  Por lo mismo que en sort (lección de sort): bash
vacía f con el > ANTES de que sed lo lea. Queda vacío, sin ningún error.

Lo que hace -i por dentro (y por qué importa)

   sed -i no escribe sobre el archivo. Hace esto:

      1. lee f y va escribiendo el resultado en un archivo TEMPORAL nuevo
      2. al terminar, renombra el temporal con el nombre f

   El nombre f pasa a apuntar a un archivo NUEVO, con OTRO inodo (lección de enlaces).
   El archivo viejo sigue existiendo si alguien más lo nombra. Con un enlace duro:

      $ ln f.txt duro.txt          dos nombres, el mismo inodo
      $ sed -i 's/hola/chau/' f.txt
      $ cat f.txt                  chau mundo        ← inodo nuevo
      $ cat duro.txt               hola mundo        ← el inodo viejo, sin cambios

   Los dos nombres ya no son el mismo archivo: el cambio no se ve por los dos.

El método seguro, siempre:

   1. la misma línea SIN -i, y mirás la salida
   2. mejor todavía: comparala con el original usando diff (lección de diff)
         sed 's#http://#https://#g' sitio.conf | diff sitio.conf -
         (el - le dice a diff "el segundo archivo es lo que te llega por stdin")
   3. recién ahí, -i  (o -i.bak si es un archivo importante)

   Si algo sale mal:  mv f.bak f  y volvés a como estaba.

Demos 2 y 3: el inodo que cambia con -i, y probar antes con diff. Y el demo 1: por qué anclar.
EOF
}

TEORIA_TIT[2]="Errores típicos, machete y dónde leerlo"
teoria_2() {
    cat <<'EOF'
Antes de cualquier -i, anclá: 's/PORT=.*/…/' también agarra ADMIN_PORT=, OTHER_PORT= y
hasta EXPORT= (EX-PORT=). Con ^ adelante, solo la línea que EMPIEZA así:
   's/^PORT=.*/PORT=8080/'     ^ = al principio de la línea · .* = todo el resto

  ✘ sed 's/…/' f > f   y f queda vacío         → sed -i 's/…/' f
  ✘ un -i que salió mal, sin respaldo          → antes, sin -i (o | diff f -); -i.bak
  ✘ sed -i .bak …   (con espacio)              → pegado: -i.bak
  ✘ sed 's/PORT=.*/…/'   y cambian ADMIN_PORT y EXPORT   → anclá: 's/^PORT=.*/…/'

Machete:

  sed -i 's/a/b/' f        en el lugar
  sed -i.bak 's/a/b/' f    con respaldo en f.bak (si sale mal: mv f.bak f)
  sed 's/a/b/' f | diff f -        probar antes: qué cambiaría

Dónde leerlo:

  man sed    →  /-i
  info sed   →  "Reporting Bugs" cuenta por qué -i rompe los enlaces duros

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

DEMO_TIT[1]="anclar"
DEMO_CMD[1]="sed 's/PORT=.*/PORT=9/' app.env
sed 's/^PORT=.*/PORT=9/' app.env"
DEMO_TXT[1]="Sin ^, cambiaron ADMIN_PORT, OTHER_PORT y hasta EXPORT, que adentro tiene 'PORT='
(EX-PORT=): quedó EXPORT=9. Con ^PORT=, solo la línea que EMPIEZA así. El comentario
'# PORT del servicio' se salvó en los dos casos: después de PORT tiene un espacio."

DEMO_TIT[2]="por dentro: -i crea un archivo nuevo"
DEMO_CMD[2]="echo 'hola mundo' > f.txt
ln f.txt duro.txt
ls -i f.txt duro.txt
sed -i 's/hola/chau/' f.txt
ls -i f.txt duro.txt
cat f.txt duro.txt"
DEMO_TXT[2]="Antes del -i, f.txt y duro.txt tienen el mismo inodo: son el mismo archivo. sed -i
escribió el resultado en un archivo nuevo y le puso el nombre f.txt: f.txt tiene otro
inodo, y duro.txt sigue nombrando al viejo, que todavía dice 'hola mundo'."

DEMO_TIT[3]="probar antes, con diff"
DEMO_CMD[3]="sed 's#http://#https://#g' sitio.conf | diff sitio.conf -
sed 's/http/https/g' sitio.conf | diff sitio.conf -"
DEMO_TXT[3]="diff compara el archivo con lo que sed IMPRIMIRÍA (el - es 'lo que llega por
stdin'). El primero cambia solo las direcciones http://. El segundo muestra el
desastre ANTES de hacerlo: httpss y la palabra 'http' de la nota también cambiada.
Nada se tocó: sin -i, sed solo imprime."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TXT[3]="Editando sitio.conf EN EL LUGAR, cambiá TODAS las direcciones http:// por https://.
Las que ya son https:// y la palabra http suelta tienen que quedar igual."
PASO_AYUDA[3]="Juntá lo de los dos pasos anteriores (patrón específico + g) y agregá la opción de
editar en el lugar."
PASO_AYUDA2[3]="Tres piezas: 'http://' como VIEJO (específico: no está adentro de https:// ni en
la palabra http suelta), la g al final para todas las de la línea, y -i para que sed
escriba el resultado en el archivo en vez de la pantalla. Probalo primero sin -i:
sed 's#…#…#g' sitio.conf | diff sitio.conf -"
PASO_SOL[3]="sed -i 's#http://#https://#g' sitio.conf"
PASO_OK[3]="Todas las direcciones http:// pasaron a https://, la que ya era https:// quedó igual,
y la palabra 'http' de la nota también.
-i hizo que sed escribiera el resultado en el archivo (en realidad, en un archivo
nuevo con el mismo nombre: lo viste en la teoría).
Antes de un -i en serio, siempre la misma línea sin -i, mirando la salida o con
| diff sitio.conf - (demo 3)."
verificar_3() { check_contenido "sitio.conf quedó con https:// en todas las direcciones" sitio.conf "$SITIO_OK"$'\n'; }

PASO_TXT[2]="En app.env (editándolo en el lugar), cambiá el valor de la variable PORT a 8080.
Solo PORT: ni ADMIN_PORT, ni OTHER_PORT, ni EXPORT, ni el comentario."
PASO_AYUDA[2]="Anclá al principio de la línea (^) y reemplazá todo lo que viene después del =
(.*)."
PASO_AYUDA2[2]="'PORT=' aparece en tres líneas: PORT=, ADMIN_PORT= y OTHER_PORT=. Lo que
distingue a la tuya es que EMPIEZA con PORT=: con ^ adelante, solo coincide ahí. Y .*
después del = agarra todo el valor viejo, sea cual sea, para reemplazar la línea
entera por PORT=8080."
PASO_SOL[2]="sed -i 's/^PORT=.*/PORT=8080/' app.env"
PASO_OK[2]="Solo cambió PORT. ^PORT= coincide si la línea EMPIEZA así: el comentario '# PORT…' y
ADMIN_PORT quedan a salvo.
Sin el ^, ADMIN_PORT, OTHER_PORT y hasta EXPORT (EX-PORT=) también cambiaban (lo viste en
el demo 1): una configuración rota, sin errores.
El .* hizo que no importe cuál era el valor anterior: reemplazaste la línea entera."
verificar_2() { check_contenido "app.env tiene PORT=8080 y el resto igual" app.env "${ENV/PORT=3000/PORT=8080}"$'\n'; }

PASO_TXT[4]="Comentá la línea EXPORT=si de app.env (agregale un # al principio), editando en el
lugar pero dejando una copia de respaldo app.env.bak con cómo estaba antes."
PASO_AYUDA[4]="-i acepta un sufijo pegado: -i.bak. Y para comentar: reemplazá ^EXPORT= por
#EXPORT=."
PASO_AYUDA2[4]="Con -i.bak, antes de reemplazar app.env sed guarda el original como app.env.bak
(el sufijo va pegado a la -i, sin espacio). Para comentar una línea, se sustituye su
principio: ^EXPORT= pasa a ser #EXPORT=, y el resto de la línea queda igual."
PASO_SOL[4]="sed -i.bak 's/^EXPORT=/#EXPORT=/' app.env"
PASO_OK[4]="EXPORT quedó comentado, y app.env.bak tiene el archivo como estaba antes.
-i.bak es tu red de seguridad: si algo sale mal, mv app.env.bak app.env y listo.
Ojo con el espacio: -i .bak (separado) en GNU sed no es un sufijo: .bak pasa a ser el
programa de sed, y da error."
verificar_4() {
    local antes=${ENV/PORT=3000/PORT=8080}
    check_contenido "app.env tiene EXPORT comentado" app.env "${antes/EXPORT=si/#EXPORT=si}"$'\n'
    check_contenido "app.env.bak tiene cómo estaba antes" app.env.bak "$antes"$'\n'
}

PASO_TIPO[1]=uso
PASO_RC_LIBRE[1]=1
PASO_TXT[1]="Antes de tocar nada: mostrá con diff qué cambiaría en app.env el comando
sed 's/^PORT=.*/PORT=8080/' (sin -i)."
PASO_USO[1]='sed .*app\.env.*\| *diff'
PASO_AYUDA[1]="La salida de sed va por un pipe a diff, que la compara con el archivo. El - le dice a diff
que el segundo 'archivo' es lo que le llega por el pipe."
PASO_AYUDA2[1]="sed imprime cómo QUEDARÍA el archivo; diff lo compara con cómo ESTÁ:
sed 's/^PORT=.*/PORT=8080/' app.env | diff app.env -"
PASO_SOL[1]="sed 's/^PORT=.*/PORT=8080/' app.env | diff app.env -"
PASO_OK[1]="diff muestra una sola línea que cambia: PORT=3000 sale y PORT=8080 entra. Nada más.
Si hubiera mostrado ADMIN_PORT o EXPORT, sabías que el patrón agarraba de más, ANTES de
romper el archivo. app.env no cambió: sin -i, sed solo imprime."

cierre() {
    cat <<'EOF'
  1. ¿Por qué  sed 's/…/' f > f  deja el archivo vacío?
  2. ¿Qué hace sed -i por dentro, y por qué después de usarlo un enlace duro queda con
     el contenido viejo?
  3. ¿Cómo probás un -i antes de hacerlo? ¿Y cómo te cubrís si sale mal?
EOF
}
