# Lección del Aula · permisos, parte 2 de 3: rwx en carpetas (sin desafío propio: lo desbloquea
# chmod-letras). Versión 4 (cápsula). Parte 1: leer permisos y el octal. Parte 3: chmod con letras.
LECCION_ID=permisos-carpetas
LECCION_VERSION=4
LECCION_TITULO="Permisos 2/3: r, w y x en una carpeta no son lo mismo que en un archivo"
LECCION_ATOMO=
LECCION_MINUTOS=20
LECCION_COMANDOS="chmod namei"
LECCION_APRENDES='en una carpeta, r es listar, x es entrar y w es crear o borrar adentro; sin x no llegás a lo de adentro, aunque tenga r; borrar un archivo depende de la CARPETA, no del archivo; ./script necesita x, bash script solo r'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="r, w y x no significan lo mismo en un archivo y en una carpeta"
teoria_1() {
    cat <<'EOF'
En un ARCHIVO es lo intuitivo:

   r   leer el contenido                   cat, less, cp (para copiarlo)
   w   cambiar el contenido                editar, >, >>
   x   ejecutarlo como programa            ./script.sh

En una CARPETA, acordate de la lección de crear y copiar: una carpeta es una LISTA de
nombres. Los permisos son sobre esa lista:

   r   LEER la lista: ver qué nombres hay              ls
   w   CAMBIAR la lista: crear, borrar, renombrar      touch, rm, mv adentro
   x   ATRAVESAR: entrar y usar lo que hay adentro     cd, y abrir cualquier
                                                       archivo de adentro

   Las combinaciones que sorprenden:

   r sin x    ves los nombres, pero nada más: ls -l muestra ?????, y no podés
              leer ni entrar (demo 1)
   x sin r    no podés listar, pero si sabés el nombre exacto, podés abrir el
              archivo (como una puerta sin ventana)
   w sin x    no sirve para nada: para tocar la lista hay que poder atravesar

Dos consecuencias que hay que tener presentes:

   1. BORRAR un archivo no depende del archivo: depende de la CARPETA. Borrar es
      sacar un nombre de la lista, y eso es escribir en la carpeta.
         · un archivo 444 (solo lectura) en una carpeta 755 tuya: lo podés borrar
         · tu archivo 666 en una carpeta 555: NO lo podés borrar (demo 2)

   2. Para usar un archivo, hacen falta permisos en él Y x en TODAS las carpetas
      del camino. Si /home/ana es 700, nadie más puede abrir nada de adentro, aunque
      los archivos sean 644.   namei -l /ruta/al/archivo  te muestra el camino entero.

Y una sobre los scripts:

   ./script.sh       el kernel lo ejecuta: necesita x
   bash script.sh    el que corre es bash, que LEE el script: alcanza con r (demo 3)

Demos 1, 2 y 3: la carpeta sin x, el borrado que depende de la carpeta, y el script.
EOF
}

TEORIA_TIT[2]="Errores típicos, machete y dónde leerlo"
teoria_2() {
    cat <<'EOF'
  ✘ "tengo r en el archivo y no lo puedo leer"
    Falta x en alguna carpeta del camino.     → namei -l /ruta/completa
  ✘ "el archivo es de solo lectura y lo borraron igual"
    Borrar depende de w en la CARPETA (la lección de bits especiales lo protege).
  ✘ ./script.sh   y "Permission denied"       → falta x (o bash script.sh, con r)

Machete:

  carpeta: r listar · x entrar (y llegar a lo de adentro) · w crear, borrar, renombrar
  700 privada · 755 todos entran · 555 nadie crea ni borra adentro
  namei -l /ruta                              los permisos de todo el camino

Dónde leerlo:

  man namei   →  /-l
  info coreutils 'Mode Structure'    (qué significa cada letra)

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    printf 'ideas para el proyecto\n' > notas.txt; chmod 644 notas.txt
    mkdir -p privado compartida bloqueada solo-lectura
    printf 'clave=secreta\n' > privado/clave.txt; chmod 664 privado/clave.txt
    printf '#!/bin/bash\necho "el script corrió"\n' > script.sh; chmod 644 script.sh
    printf 'informe del equipo\n' > compartida/informe.txt; chmod 644 compartida/informe.txt
    printf 'dato importante\n' > bloqueada/dato.txt; chmod 644 bloqueada/dato.txt; chmod 755 bloqueada
    printf 'no me borres\n' > solo-lectura/archivo.txt; chmod 644 solo-lectura/archivo.txt; chmod 755 solo-lectura
    mkdir -p web/css web/img/fondos
    printf '<h1>hola</h1>\n' > web/index.html; chmod 600 web/index.html
    printf 'body{}\n' > web/css/estilo.css; chmod 666 web/css/estilo.css
    printf 'png\n' > web/img/logo.png; chmod 640 web/img/logo.png
    printf 'jpg\n' > web/img/fondos/mar.jpg; chmod 600 web/img/fondos/mar.jpg
    chmod 700 web/css; chmod 777 web/img; chmod 700 web/img/fondos; chmod 750 web
}

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="por dentro: una carpeta sin x, y una sin r"
DEMO_CMD[1]='chmod u=rw bloqueada
ls bloqueada
ls -l bloqueada
cat bloqueada/dato.txt
chmod u=wx bloqueada
ls bloqueada
cat bloqueada/dato.txt
chmod 755 bloqueada'
DEMO_TXT[1]="Con r pero sin x: ls muestra el NOMBRE (leyó la lista), pero ls -l muestra ????? y
cat falla: sin x no se puede atravesar la carpeta para llegar al archivo. Con x pero
sin r: ls falla (no puede leer la lista), pero cat del nombre exacto funciona. La
puerta sin ventana."

DEMO_TIT[2]="por dentro: borrar depende de la carpeta"
DEMO_CMD[2]='chmod 444 solo-lectura/archivo.txt
ls -l solo-lectura/archivo.txt
rm -f solo-lectura/archivo.txt && echo "borrado, aunque era de solo lectura"
touch solo-lectura/nuevo.txt
chmod 555 solo-lectura
rm -f solo-lectura/nuevo.txt
chmod 755 solo-lectura'
DEMO_TXT[2]="El archivo era 444, pero la carpeta era 755: borrarlo es sacar un nombre de la
lista, y para eso alcanza con w en la carpeta. Al revés, con la carpeta en 555 (sin w),
nuevo.txt no se pudo borrar aunque era tuyo y escribible."

DEMO_TIT[3]="ejecutar un script: ./ necesita x, bash solo r"
DEMO_CMD[3]='ls -l script.sh
./script.sh
bash script.sh
chmod u+x script.sh; ./script.sh'
DEMO_TXT[3]="Sin x, ./script.sh da 'Permission denied': el kernel se niega a ejecutarlo. Con
bash script.sh funciona igual: el programa que corre es bash, y bash solo LEE el
script (r). Con u+x, ./ funciona."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TIPO[1]=respuesta
PASO_TXT[1]="El error típico: una carpeta sin x. Corré:
    chmod 644 bloqueada
    cat bloqueada/dato.txt
¿Pudiste leer el archivo? (si o no)"
PASO_RESP[1]='no'
PASO_AYUDA[1]="Corrélo y fijate el mensaje. El archivo es 644: ¿qué le falta a la carpeta?"
PASO_AYUDA2[1]="Para abrir bloqueada/dato.txt hay que ATRAVESAR la carpeta bloqueada, y en una
carpeta atravesar es la x. 644 es rw-: el dueño puede leer la lista y cambiarla, pero
no entrar. No importa que el archivo de adentro tenga r."
PASO_SOL[1]='chmod 644 bloqueada; cat bloqueada/dato.txt > /dev/null 2>&1 && echo si || echo no'
PASO_OK[1]="No: 'Permission denied'. dato.txt es 644, pero para llegar a él hay que atravesar
bloqueada, y 644 en una carpeta no tiene x.
Es el error clásico de chmod -R 644 sobre un proyecto: todas las carpetas quedan sin
x y nada se puede abrir.
Para un archivo que 'tiene permisos pero no se puede leer', mirá todo el camino:
namei -l bloqueada/dato.txt"

PASO_TXT[2]="Arreglá bloqueada: que VOS puedas entrar, listar y crear cosas, y que nadie más
pueda ni listar ni entrar."
PASO_AYUDA[2]="Para vos: rwx. Para el grupo y otros: nada."
PASO_AYUDA2[2]="En una carpeta, r es listar, w es crear o borrar adentro y x es entrar. Vos
necesitás las tres (7). El grupo y otros, ninguna (0 y 0): sin r no ven los nombres y
sin x no pueden entrar."
PASO_SOL[2]='chmod 700 bloqueada'
PASO_OK[2]="700: rwx------. Ahora entrás y leés dato.txt, y nadie más ve ni los nombres.
Es el permiso típico de una carpeta privada. Muchas distribuciones crean el home de
cada usuario con 700 o 750.
Si los archivos de adentro fueran 644, igual quedan protegidos: para llegar a ellos
hay que atravesar la carpeta."
verificar_2() {
    check_eq "bloqueada tiene 700" 700 "$(stat -c %a bloqueada 2>/dev/null)"
    if cat bloqueada/dato.txt >/dev/null 2>&1; then pass "podés leer bloqueada/dato.txt"; else fail "podés leer bloqueada/dato.txt" "que se pueda leer" "no se puede"; fi
}

PASO_TXT[3]="Dejá solo-lectura/ para que se pueda entrar y leer lo de adentro, pero que NADIE
(ni vos) pueda crear ni borrar archivos ahí."
PASO_AYUDA[3]="Para todos: r y x, sin w."
PASO_AYUDA2[3]="r para listar, x para entrar, y ninguna w, que es la que permite crear y borrar
entradas en la lista. Las tres clases iguales: r-x = 4+1 = 5."
PASO_SOL[3]='chmod 555 solo-lectura'
PASO_OK[3]="555: r-xr-xr-x. Se puede entrar y leer, y nadie crea ni borra nada adentro (salvo
root).
Ojo: el archivo de adentro sigue siendo 644, así que su CONTENIDO lo podés cambiar
(echo >> archivo.txt funciona). Lo que no podés es crear, borrar o renombrar.
Proteger la carpeta y proteger el archivo son dos cosas distintas."
verificar_3() {
    check_eq "solo-lectura tiene 555" 555 "$(stat -c %a solo-lectura 2>/dev/null)"
    check_existe "solo-lectura/archivo.txt sigue ahí" solo-lectura/archivo.txt f
}

PASO_TIPO[4]=respuesta
PASO_TXT[4]="Para cerrar: solo-lectura/archivo.txt tiene permisos 644 (vos podés escribirlo). ¿Lo podés
BORRAR ahora? (si o no)"
PASO_RESP[4]='no'
PASO_AYUDA[4]="Borrar un archivo es sacar su nombre de la lista de la carpeta. ¿Qué permiso tiene la
carpeta?"
PASO_AYUDA2[4]="Probalo: rm solo-lectura/archivo.txt. La carpeta quedó en 555 (sin w para nadie): nadie
puede sacar ni agregar nombres en su lista, aunque el archivo diga rw."
PASO_SOL[4]='rm -f solo-lectura/archivo.txt 2>/dev/null && echo si || echo no'
PASO_OK[4]="No: 'Permission denied'. El archivo sigue siendo tuyo y lo podés modificar, pero no
borrarlo: eso lo decide la w de la CARPETA.
Al revés también pasa: en una carpeta con w, se puede borrar un archivo que no podés leer."

cierre() {
    cat <<'EOF'
  1. ¿Qué significan r, w y x en una carpeta?
  2. ¿Por qué una carpeta sin x no te deja leer un archivo de adentro, aunque tenga r?
  3. ¿De qué depende poder borrar un archivo?
EOF
}
