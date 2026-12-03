# Lección del Aula · crear y copiar, parte 1 de 2: crear (sin desafío propio: lo desbloquea
# mover-borrar). Versión 4 (cápsula). Parte 2: mover, copiar y borrar (mover-borrar).
LECCION_ID=crear-copiar
LECCION_VERSION=4
LECCION_TITULO="Archivos 1/2: una carpeta es una lista de nombres, y crear (mkdir, touch, llaves)"
LECCION_ATOMO=
LECCION_MINUTOS=20
LECCION_COMANDOS="mkdir touch rmdir"
# find (mostrar el árbol) y stat (la fecha) se usan en las demos con su explicación; sus lecciones
# vienen después
LECCION_ADELANTA="find stat"
LECCION_APRENDES='una carpeta es una lista de nombres que apuntan a archivos; mkdir y mkdir -p (con las de arriba); touch crea vacío, o actualiza la fecha si ya existe; las llaves {a,b} y {1..3} generan nombres'

# ── teoría ──────────────────────────────────────────────────────────────────
TEORIA_TIT[1]="El modelo: una carpeta es una lista de nombres"
teoria_1() {
    cat <<'EOF'
Para entender qué hacen de verdad mkdir y, en la parte 2, mv, cp y rm (y por qué unos son
instantáneos y otros tardan), hace falta una idea que la lección de enlaces desarrolla entera:

   Un archivo tiene dos partes separadas:
     · sus DATOS (el contenido, en el disco) más su ficha: tamaño, dueño, fechas.
       Esa ficha se llama INODO, y tiene un número.
     · su NOMBRE, que vive en otro lado: adentro de una carpeta.

   Una carpeta no "contiene" archivos: es una LISTA de nombres, y cada nombre apunta a
   un inodo.

        carpeta docs/                       el disco
        ┌──────────────────────┐
        │ notas.txt   → 3681 ──┼──────►  inodo 3681: "ideas para el año"
        │ plan.md     → 3702 ──┼──────►  inodo 3702: "# Plan"
        └──────────────────────┘

Con ese dibujo, cada comando es otra cosa:

   mkdir    crea una carpeta nueva (una lista vacía) y anota su nombre en la de arriba
   touch    si el nombre no existe, crea un inodo vacío y lo anota; si existe, solo
            le actualiza la fecha en la ficha
   mv       en el MISMO disco, no toca los datos: borra el nombre de una lista y lo
            escribe en otra (o con otro nombre). Por eso es INSTANTÁNEO aunque el
            archivo pese 10 GB: el inodo es el mismo.
   cp       crea un inodo NUEVO y copia los datos byte por byte. Tarda según el
            tamaño, y el resultado es independiente: cambiar uno no cambia el otro.
   rm       saca el nombre de la lista. Cuando un inodo se queda sin nombres, el
            sistema libera su espacio. No hay papelera: no hay "deshacer".

¿Y "el mismo disco"? En realidad es "el mismo sistema de archivos" (la misma
partición). Entre dos particiones distintas no se puede mover un nombre a otra lista:
mv tiene que copiar los datos y después borrar el original. Ahí sí tarda.

Este modelo explica la trampa principal de la lección: cp y mv deciden qué hacer
según si el destino EXISTE como carpeta o no (parte 2).

Para verlo, en la parte 2:  aula demo 4  muestra que mv conserva el inodo y cp no.
EOF
}

TEORIA_TIT[2]="Crear: mkdir, touch y las llaves"
teoria_2() {
    cat <<'EOF'
mkdir CARPETA…        crea una o varias carpetas

   mkdir uno/dos/tres         falla si uno/ o uno/dos/ no existen: mkdir crea UNA
                              carpeta por nombre, y no inventa las de arriba
   mkdir -p uno/dos/tres      -p (parents) crea los padres que falten, y si la
                              carpeta ya existe NO da error. Por eso en los scripts
                              casi siempre se usa -p: el script se puede correr dos
                              veces sin romperse.

touch ARCHIVO…        crea archivos vacíos

   Si el archivo no existe, lo crea vacío. Si YA existe, no lo toca por dentro: solo
   le pone la fecha de modificación de ahora (para eso se inventó, en realidad).
   touch -d '2020-01-15' f    le pone esa fecha (útil para probar respaldos)

Las llaves: generar muchos nombres de una (lección de comodines)

   bash las expande ANTES de ejecutar, así que el comando recibe todas las rutas:

   mkdir -p sitio/{css,js,img}        →  sitio/css  sitio/js  sitio/img
   mkdir -p backup/2026/{01..12}      →  los 12 meses, con el cero adelante
   mkdir -p a/{x,y}/{1,2}             →  a/x/1  a/x/2  a/y/1  a/y/2  (se multiplican)
   touch log{1..3}.txt                →  log1.txt  log2.txt  log3.txt

   Probalo antes con echo:   echo a/{x,y}/{1,2}   te muestra las 4 rutas.

rmdir: el borrado seguro de carpetas

   rmdir CARPETA      borra la carpeta solo si está VACÍA. Si tiene algo, se niega.
   rmdir -p a/b/c     borra c, y después b y a si quedaron vacías

   Es la forma de limpiar carpetas sin riesgo: si te equivocaste de carpeta y tenía
   cosas, rmdir te frena.

Demos 1, 2 y 3: las llaves, mkdir con y sin -p, y touch sobre un archivo que ya
existe.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ mkdir a/b/c   y "No such file or directory"                    → mkdir -p a/b/c
  ✘ mkdir sitio/{css, js}   (con espacio)   y aparecen carpetas raras
    Dentro de las llaves no va ningún espacio.                      → sitio/{css,js}
  ✘ creer que touch vacía un archivo que ya existe: solo le cambia la fecha

Machete:

  mkdir d · mkdir -p a/b/c · mkdir -p x/{a,b} · touch f · touch {a,b,c}.txt
  {1..5} · {01..12} · {a,b}{1,2}     las llaves se combinan

Dónde leerlo:

  man mkdir → /-p · man touch → /-d · man bash → /Brace Expansion

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    mkdir -p proyecto/src deploy fotos_viejas basura/sub
    echo "# Proyecto" > proyecto/README.md
    echo "modo=produccion" > proyecto/.config
    echo 'int main(void) { return 0; }' > proyecto/src/main.c
    echo 'int suma(int a, int b) { return a + b; }' > proyecto/src/util.c
    echo "ideas para el año" > notas.txt
    echo "foto" > fotos_viejas/viaje.jpg
    echo "mapa" > fotos_viejas/mapa.png
    touch -d @1579100000 fotos_viejas/viaje.jpg fotos_viejas/mapa.png   # enero de 2020
    touch basura/temp1 basura/temp2 basura/sub/temp3
}

# ── demos ───────────────────────────────────────────────────────────────────
DEMO_TIT[1]="las llaves se combinan (el árbol lo muestra find: lo ves en la lección de find)"
DEMO_CMD[1]='echo sitio/{css,js}/{a,b}.txt
mkdir -p arbol/{x,y}/{1,2}
find arbol'
DEMO_TXT[1]="bash generó las cuatro combinaciones antes de ejecutar nada (2 × 2), y mkdir -p
recibió 4 rutas. find muestra el árbol que quedó, con las carpetas intermedias que -p
creó en el camino."

DEMO_TIT[2]="mkdir con y sin -p"
DEMO_CMD[2]='mkdir uno/dos/tres
mkdir -p uno/dos/tres
mkdir -p uno/dos/tres
find uno'
DEMO_TXT[2]="Sin -p, mkdir no crea los padres que faltan (uno y uno/dos) y falla. Con -p sí. Y la
segunda vez con -p, aunque ya existe, no da error: por eso -p es lo normal en
scripts."

DEMO_TIT[3]="touch sobre un archivo que ya existe (la fecha la muestra stat: lección de enlaces)"
DEMO_CMD[3]='stat -c "%y  %n" fotos_viejas/mapa.png
cat fotos_viejas/mapa.png
touch fotos_viejas/mapa.png
stat -c "%y  %n" fotos_viejas/mapa.png
cat fotos_viejas/mapa.png'
DEMO_TXT[3]="touch no vació el archivo ni lo cambió por dentro: el contenido sigue siendo 'mapa'.
Solo le actualizó la fecha de modificación a ahora. Crear archivos vacíos es su uso
más común, pero es un efecto secundario."

# ── pasos ───────────────────────────────────────────────────────────────────
PASO_TXT[1]="Creá la carpeta sitio con tres subcarpetas adentro: css, js e img. Un solo comando."
PASO_AYUDA[1]="mkdir acepta varias rutas, y las llaves {a,b,c} generan varias rutas a partir de
una: sitio/{a,b} se convierte en sitio/a sitio/b. Si sitio no existe, mkdir necesita
-p para crearla en el camino."
PASO_AYUDA2[1]="bash expande las llaves antes de ejecutar: mkdir recibe tres rutas,
sitio/css sitio/js sitio/img. Para crear sitio/css, mkdir necesita que sitio/ exista,
y todavía no existe: -p crea los padres que falten. La forma:  mkdir -p sitio/{_,_,_}"
PASO_SOL[1]='mkdir -p sitio/{css,js,img}'
PASO_OK[1]="bash convirtió sitio/{css,js,img} en tres rutas, y mkdir -p creó también sitio, que
no existía.
Sin -p, mkdir fallaba en las tres: no puede crear sitio/css si sitio/ no está.
Probá  echo sitio/{css,js,img}  para ver lo que recibió mkdir: tres palabras, ninguna
llave."
verificar_1() {
    local d
    for d in css js img; do check_existe "existe sitio/$d" "sitio/$d" d; done
}

PASO_TXT[2]="Creá backup/2026/01, backup/2026/02 y backup/2026/03 (backup todavía no existe)."
PASO_AYUDA[2]="Son tres carpetas a dos niveles de profundidad, y los padres no existen: llaves
para los meses y -p para los padres."
PASO_AYUDA2[2]="Las llaves generan los tres meses (también podés usar la secuencia {01..03},
que respeta el cero). Para cada una, -p va creando lo que falte en el camino: backup,
después backup/2026, después el mes. Si una carpeta del camino ya existe, -p la usa y
sigue."
PASO_SOL[2]='mkdir -p backup/2026/{01,02,03}'
PASO_OK[2]="Los tres meses, con backup/ y backup/2026/ creadas en el camino.
Sin -p habría fallado: backup y backup/2026 no existían.
Si corrés el mismo comando otra vez, no da error: -p acepta que la carpeta ya exista.
Esa es la razón por la que en los scripts siempre se usa."
verificar_2() {
    local d
    for d in 01 02 03; do check_existe "existe backup/2026/$d" "backup/2026/$d" d; done
}

PASO_TXT[3]="Creá en notas/ (creala) los archivos vacíos lunes.txt, martes.txt y miercoles.txt, con un
solo comando."
PASO_AYUDA[3]="mkdir para la carpeta y touch para los archivos. Las llaves te ahorran escribir notas/ tres
veces."
PASO_AYUDA2[3]="mkdir notas && touch notas/{lunes,martes,miercoles}.txt. bash convierte las llaves en
tres nombres antes de que touch arranque (como los comodines, pero inventando nombres)."
PASO_SOL[3]='mkdir notas && touch notas/{lunes,martes,miercoles}.txt'
PASO_OK[3]="Tres archivos vacíos. echo notas/{lunes,martes,miercoles}.txt te muestra en qué los
convirtió bash: las llaves no buscan nada, generan los nombres aunque no existan.
Por eso sirven para CREAR; los comodines, para lo que ya existe."
verificar_3() {
    local f; for f in lunes martes miercoles; do check_existe "existe notas/$f.txt" "notas/$f.txt" f; done
}

PASO_TIPO[4]=respuesta
PASO_TXT[4]="Pensalo (o probalo): si hacés touch sobre un archivo que YA existe y tiene texto, ¿lo vacía?
(si o no)"
PASO_RESP[4]='no'
PASO_AYUDA[4]="Mirá el demo 3: touch sobre un archivo que ya existe."
PASO_AYUDA2[4]="touch nació para cambiar la FECHA de un archivo. Si no existe, lo crea vacío; si existe, no
toca el contenido."
PASO_SOL[4]='echo no'
PASO_OK[4]="No: solo le actualiza la fecha de modificación a ahora. El contenido queda igual.
Para vaciar un archivo se usa > archivo (lección de redirecciones), o truncate -s 0.
make y otras herramientas usan la fecha: touch es la forma de decir 'esto cambió'."

cierre() {
    cat <<'EOF'
  1. ¿Qué es una carpeta, por dentro?
  2. ¿Qué agrega -p a mkdir?
  3. ¿Qué diferencia hay entre las llaves y los comodines?
EOF
}
