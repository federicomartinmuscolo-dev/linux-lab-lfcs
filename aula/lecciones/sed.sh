# Lección del Aula · sed, parte 1 de 3: sustituir (sin desafío propio: lo desbloquea sed-en-el-lugar)
# Versión 4 (cápsula). Parte 2: elegir líneas (sed-direcciones). Parte 3: -i (sed-en-el-lugar).
LECCION_ID=sed
LECCION_VERSION=4
LECCION_TITULO="sed 1/3: el ciclo, y sustituir con s///"
LECCION_ATOMO=
LECCION_MINUTOS=25
LECCION_COMANDOS="sed"
LECCION_APRENDES="el ciclo de sed: lee una línea, la cambia, la imprime; s/VIEJO/NUEVO/ cambia la primera, con g todas; otro separador: s#/x#/y#; & y los grupos \1 \2 con -E; la trampa del 'adentro de': httpss"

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

TEORIA_TIT[2]="Sustituir: s/VIEJO/NUEVO/ por dentro"
teoria_2() {
    cat <<'EOF'
El comando que más vas a usar:

   sed 's/VIEJO/NUEVO/' f

   VIEJO es una REGEX, como en grep (lección de grep): . * [ ] ^ $ funcionan igual.
   NUEVO es texto (con dos comodines, abajo).

En cada línea, s busca la PRIMERA coincidencia de VIEJO, de izquierda a derecha, y
la reemplaza. Solo la primera:

   $ echo banana | sed 's/a/A/'        →  bAnana       (la primera a)
   $ echo banana | sed 's/a/A/g'       →  bAnAnA       (g: TODAS las de la línea)
   $ echo banana | sed 's/a/A/2'       →  banAna       (2: solo la segunda)

El separador puede ser cualquier carácter. Con rutas, la / molesta:
   sed 's/\/usr\/local/\/opt/'     ≡     sed 's#/usr/local#/opt#'

Lo que va en NUEVO, además de texto:
   &        TODO lo que coincidió:     sed -E 's/[0-9]+/[&]/'  → el puerto [42]
   \1 \2    lo que capturó cada ( ) en VIEJO (necesita -E, o \( \) sin -E):
            sed -E 's/^([^,]+), (.+)$/\2 \1/'     "Pérez, Ana"  →  "Ana Pérez"
              ([^,]+)  grupo 1: todo hasta la coma        (.+)  grupo 2: el resto

La trampa del "adentro de":

   $ echo 'seguro=https://pagos' | sed 's/http/https/'
   seguro=httpss://pagos                      ← ✘

   ¿Por qué? 'http' aparece ADENTRO de 'https'. s encontró las primeras cuatro
   letras, las cambió por 'https', y la s que ya estaba quedó atrás: httpss.
   Para verlo, marcá lo que coincide con &:

   $ echo 'https://pagos' | sed 's/http/[&]/'
   [http]s://pagos                            ← eso es lo que s "agarró"

   La solución es buscar algo MÁS ESPECÍFICO, que solo esté donde querés cambiar:
   'http://' (con los dos puntos y las barras) no aparece adentro de 'https://'.

      sed 's#http://#https://#g'              ✔

Lo mismo con  's/PORT=/…/' , que también agarra ADMIN_PORT=, OTHER_PORT= y hasta
EXPORT= (EX-PORT=). Anclá:
   's/^PORT=.*/PORT=8080/'     ^ = al principio de la línea · .* = todo el resto

Demos 1 a 4: la primera o todas, el separador, los grupos, y el httpss visto
por dentro.
EOF
}

TEORIA_TIT[1]="El modelo: sed es una cinta transportadora"
teoria_1() {
    cat <<'EOF'
sed ("stream editor", editor de flujo) edita texto SIN abrir un editor. Es la forma
de cambiar una línea de una configuración en un script, o en 100 servidores a la vez.

Su CICLO es siempre el mismo:

        ┌──────────────────────────────────────────────────────────┐
        │  1. lee UNA línea y la pone en su mesa de trabajo        │
        │  2. le aplica tus comandos, en orden                     │
        │  3. IMPRIME lo que quedó en la mesa      ← automático    │
        │  4. tira la mesa y vuelve al 1 con la línea siguiente    │
        └──────────────────────────────────────────────────────────┘

Dos consecuencias, para hoy:

   1. sed imprime TODAS las líneas, las hayas cambiado o no (el paso 3 del ciclo).
   2. sed NO toca el archivo: lo lee y escribe el resultado en la pantalla. Para
      cambiar el archivo de verdad está -i (parte 3).

El programa de sed va entre comillas simples, como el patrón de grep.

Es una serie de tres partes chicas: sustituir (hoy), elegir a qué líneas (parte 2) y
editar el archivo en el lugar (parte 3).
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ sed 's/http/https/'   y aparecen httpss
    'http' está adentro de 'https'.     → más específico: 's#http://#https://#g'
  ✘ sed 's/x/y/'   y en algunas líneas quedan x  → sin g, solo la PRIMERA: 's/x/y/g'
  ✘ sed 's/\/usr\/local/…/'   y te perdés en las barras  → otro separador: 's#/usr/local#…#'

Machete:

  sed 's/a/b/' f   la primera de cada línea · s/a/b/g todas · s/a/b/2 la segunda
  sed 's#/x#/y#g' f                otro separador
  sed -E 's/(..)(..)/\2\1/' f      grupos            &   todo lo que coincidió

Dónde leerlo:

  man sed    →  /-E     (corto: lista las opciones)
  info sed   →  el manual con ejemplos: "The s Command" (n sigue, q sale)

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
DEMO_TIT[1]="la primera, la segunda o todas"
DEMO_CMD[1]="echo banana | sed 's/a/A/'
echo banana | sed 's/a/A/2'
echo banana | sed 's/a/A/g'"
DEMO_TXT[1]="Sin nada al final, s cambia solo la primera coincidencia de CADA línea. Con un número,
solo esa (la segunda). Con g, todas."

DEMO_TIT[2]="otro separador para las rutas"
DEMO_CMD[2]="echo /usr/local/bin | sed 's/\\/usr\\/local/\\/opt/'
echo /usr/local/bin | sed 's#/usr/local#/opt#'"
DEMO_TXT[2]="Mismo resultado. Con / de separador hay que escapar cada barra de la ruta (\\/); con #
no hace falta. sed toma como separador el carácter que va justo después de la s."

DEMO_TIT[3]="grupos y &"
DEMO_CMD[3]="echo 'Pérez, Ana' | sed -E 's/^([^,]+), (.+)\$/\\2 \\1/'
echo 'el puerto 42' | sed -E 's/[0-9]+/[&]/'
echo 'pérez ñandú' | sed 's/.*/\\U&/'"
DEMO_TXT[3]="\\1 y \\2 son lo que capturó cada par de paréntesis: el apellido y el nombre, que se
reescriben al revés. & es todo lo que coincidió. \\U pasa a mayúsculas, y a diferencia
de tr, con la é y la ñ incluidas."

DEMO_TIT[4]="por dentro: el httpss, visto"
DEMO_CMD[4]="echo 'https://pagos' | sed 's/http/[&]/'
echo 'https://pagos' | sed 's/http/https/'
echo 'http://web https://pagos' | sed 's#http://#[&]#g'"
DEMO_TXT[4]="El primero marca con corchetes lo que s 'agarró': [http], y la s que ya estaba queda
afuera, después. Por eso al reemplazar por https queda httpss. Con 'http://' el
patrón solo coincide en la dirección que de verdad es http."

# ── pasos ───────────────────────────────────────────────────────────────────
PASO_TIPO[1]=respuesta
PASO_TXT[1]="Probá SIN -i (solo en pantalla):  sed 's/http/https/' sitio.conf
¿Cómo quedó la línea que empieza con seguro= ?"
PASO_RESP[1]='seguro=httpss://pagos.ejemplo.com|httpss://pagos.ejemplo.com'
PASO_AYUDA[1]="Corrélo tal cual y buscá esa línea en la salida (o agregale | grep seguro)."
PASO_AYUDA2[1]="En cada línea, s busca la PRIMERA aparición de 'http', de izquierda a derecha.
En 'seguro=https://…' las letras h-t-t-p están al principio de https. s reemplaza esas
cuatro letras por 'https', y la s que venía después sigue ahí. Fijate qué queda."
PASO_SOL[1]="sed 's/http/https/' sitio.conf | grep '^seguro='"
PASO_OK[1]="httpss: el patrón 'http' también está ADENTRO de 'https'. s agarró esas 4 letras,
las cambió por 'https', y la s de antes quedó atrás.
Si lo hacías con -i, rompías la única dirección que ya estaba bien, sin ningún aviso.
Por eso hay que buscar algo más específico (http://, que no está adentro de https://)
y probar siempre sin -i primero."

PASO_TIPO[2]=respuesta
PASO_TXT[2]="Ahora con el patrón específico y SIN la g:  sed 's#http://#https://#' sitio.conf
En la línea espejo= hay dos direcciones. ¿Cuántas quedaron con https?"
PASO_RESP[2]='1|una'
PASO_AYUDA[2]="Corrélo y mirá la línea espejo=."
PASO_AYUDA2[2]="s cambia la PRIMERA coincidencia de cada línea y pasa a la línea siguiente. En
'espejo=http://a.com http://b.com' hay dos coincidencias: la primera cambia, ¿y la
segunda?"
PASO_SOL[2]="sed 's#http://#https://#' sitio.conf | grep '^espejo=' | grep -o 'https://' | wc -l"
PASO_OK[2]="Una: sin g, sed cambia solo la primera de cada línea. La segunda dirección de
espejo= quedó con http://.
Es fácil no darse cuenta, porque en las otras líneas hay una sola dirección y ahí
funciona perfecto.
La g (global) dice 'todas las de la línea'. Es lo que falta en el paso siguiente."

PASO_TXT[4]="personas.txt tiene 'Apellido, Nombre'. Guardá en invertido.txt cada persona como
'Nombre Apellido' (sin coma), en el mismo orden."
PASO_AYUDA[4]="sed -E con dos grupos: ([^,]+) captura todo hasta la coma, después ', ' y (.+)
el resto. En el reemplazo, \\2 \\1."
PASO_AYUDA2[4]="Los paréntesis en VIEJO 'guardan' lo que coincidió, numerado: el primer par es
\\1 y el segundo \\2. [^,]+ es 'uno o más caracteres que no sean coma': el apellido. La
coma y el espacio quedan afuera de los grupos (se pierden), y (.+) agarra el nombre.
En NUEVO los escribís en el orden que quieras."
PASO_SOL[4]="sed -E 's/^([^,]+), (.+)\$/\\2 \\1/' personas.txt > invertido.txt"
PASO_OK[4]="Ana Pérez, Beto Gómez y Carla Ruiz. Cada grupo guardó un pedazo, y el reemplazo los
escribió al revés.
La coma y el espacio no estaban en ningún grupo: por eso desaparecieron.
Sin -E, los paréntesis son caracteres comunes y había que escribir \\( \\). Los grupos
son la herramienta para reordenar campos sin awk (lección de awk)."
verificar_4() { check_contenido "invertido.txt tiene 'Nombre Apellido'" invertido.txt $'Ana Pérez\nBeto Gómez\nCarla Ruiz\n'; }

PASO_TIPO[3]=respuesta
PASO_TXT[3]="Ahora con la g:  sed 's#http://#https://#g' sitio.conf
¿Cuántas veces aparece https:// en la salida?"
PASO_RESP[3]='@_https'
_https() { sed 's#http://#https://#g' sitio.conf | grep -o 'https://' | wc -l; }   # en PASO_RESP, | separa respuestas
PASO_AYUDA[3]="Contalas a mano, o pasá la salida por grep -o 'https://' | wc -l (grep -o pone cada
coincidencia en su propia línea)."
PASO_AYUDA2[3]="Con g, s cambia TODAS las coincidencias de cada línea: las dos de espejo= también. Y la
de seguro= ya era https://: no cambia, pero cuenta."
PASO_SOL[3]="sed 's#http://#https://#g' sitio.conf | grep -o 'https://' | wc -l"
PASO_OK[3]="5: url, api, seguro (que ya estaba), y las dos de espejo=. Y la palabra http suelta de la
nota quedó igual, porque no tiene ://.
Ese es el comando bueno: específico y con g. Ojo: sitio.conf no cambió, sed solo imprimió.
Para cambiar el archivo está -i, en la parte 3."

cierre() {
    cat <<'EOF'
  1. ¿Por qué  s/http/https/  rompe las direcciones que ya eran https?
  2. ¿Para qué sirve la g al final de s///?
  3. ¿Qué son & y \1 en el reemplazo?
EOF
}
