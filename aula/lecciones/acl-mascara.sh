# Lección del Aula · ACL, parte 2 de 2: la máscara, ACL por defecto y las copias (desbloquea "acl")
# Versión 4 (cápsula). Cierra la serie acl → acl-mascara. El sandbox trae informe.txt como quedó al
# final de la parte 1: con una entrada para el grupo users (rw).
LECCION_ID=acl-mascara
LECCION_VERSION=4
LECCION_TITULO="ACL 2/2: la máscara, la ACL por defecto y las copias"
LECCION_ATOMO=acl
LECCION_MINUTOS=25
LECCION_COMANDOS="setfacl chmod cp"
LECCION_REQUIERE="setfacl getfacl"
LECCION_APRENDES='la máscara es el TOPE de las entradas extra: mirá el #effective; con ACL, chmod g mueve la máscara; setfacl -m m::rw la sube; la ACL por defecto (-d) la heredan los nuevos; cp la pierde, cp -a la conserva'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: la máscara, el tope de las entradas extra"
teoria_1() {
    cat <<'EOF'
Esta es la parte de las ACL que más confunde, y la que más se pregunta.

La MÁSCARA (mask::) es un TOPE. Los permisos de las entradas extra (usuarios con nombre,
grupos con nombre) y los del grupo del archivo nunca pueden ser más que la máscara:

   user:nobody:rw-     y    mask::r--     →    nobody, en la práctica, solo puede LEER
   getfacl te lo marca:   user:nobody:rw-     #effective:r--

   El dueño y otros NO pasan por la máscara: solo las entradas "del medio".

¿Por qué existe? Para que chmod siga funcionando en archivos con ACL. El truco:

   cuando un archivo tiene ACL, la columna del GRUPO en ls -l y en chmod ya no es el
   grupo del archivo: es la MÁSCARA.

   $ ls -l informe.txt
   -rw-rw----+  …        ← ese rw- del medio es la mask, no group::

   $ chmod g-w informe.txt       ← no le saca la w al grupo: baja la MÁSCARA a r--
   $ getfacl informe.txt
   user:nobody:rw-     #effective:r--
   group:users:rw-     #effective:r--      ← todos los "del medio" perdieron la w

   Así, un chmod 600 "de toda la vida" sigue cerrando el archivo para todos menos el
   dueño, aunque tenga ACL: la máscara queda en --- y apaga todas las entradas extra.

Cómo se maneja:

   · setfacl -m recalcula la máscara solo, para que entre la entrada que agregaste
     (salvo con -n)
   · si chmod la bajó, la subís con:   setfacl -m m::rw informe.txt
   · getfacl muestra #effective: cuando una entrada está recortada por la máscara

   La regla para recordar: si una entrada de la ACL "no funciona", mirá la máscara.

Demos 1 y 2: la máscara recortando, y chmod moviendo la máscara.
EOF
}

TEORIA_TIT[2]="ACL por defecto: que lo nuevo nazca con la ACL"
teoria_2() {
    cat <<'EOF'
Una ACL común se aplica a ESE archivo. Lo que creás después, adentro de una carpeta,
nace sin ella. Para una carpeta compartida eso no sirve: cada archivo nuevo habría que
arreglarlo a mano.

La ACL POR DEFECTO (default) es una ACL que tiene una CARPETA y que no se aplica a ella
misma: la heredan los archivos y carpetas que se CREAN adentro.

   setfacl -d -m g:users:rwx compartida/       la ACL por defecto
   setfacl    -m g:users:rwx compartida/       y la de la carpeta misma (para entrar)

   $ getfacl compartida
   …
   group:users:rwx                 ← la de la carpeta
   default:group:users:rwx         ← la que van a heredar los nuevos
   default:mask::rwx
   …

   $ touch compartida/nuevo.txt; getfacl compartida/nuevo.txt
   group:users:rwx       #effective:rw-     ← la heredó (recortada por su máscara)

   ¿Por qué rw- y no rwx? Porque touch pidió 666 (sin x, lección de umask): la máscara
   del archivo nuevo sale de lo que pidió el programa. Una carpeta nueva adentro sí
   tendría rwx, y además hereda la ACL por defecto para seguir pasándola.

Las dos cosas que siempre van juntas en una carpeta de equipo:

   1. setfacl -m … carpeta/       para que puedan entrar y usarla HOY
   2. setfacl -d -m … carpeta/    para que lo que se cree MAÑANA ya venga bien

   (La ACL por defecto no toca lo que ya está adentro: para eso, setfacl -R -m.)

Es el pariente del setgid en carpetas (lección anterior): setgid hace que lo nuevo
herede el GRUPO; la ACL por defecto, que herede PERMISOS para quien vos digas.

Demo 3: una carpeta con ACL por defecto, y lo que heredan sus hijos.
EOF
}

TEORIA_TIT[3]="Copias y respaldos, errores típicos y dónde leerlo"
teoria_3() {
    cat <<'EOF'
La ACL vive en el inodo del archivo (como los rwx). Por eso:
   mv archivo otra/        se conserva: mismo inodo (lección de crear y copiar)
   cp archivo copia        ✘ se PIERDE: la copia es un archivo nuevo, sin ACL
   cp -a · tar --acls      ✔ se conserva
   getfacl -R d > r.txt · setfacl --restore=r.txt     respaldar y restaurar solo las ACL

Errores típicos:
  ✘ setfacl -m u:ana:rw f   y ana igual no puede escribir
    La máscara está más baja (chmod la bajó).  → getfacl f (#effective) · setfacl -m m::rw f
  ✘ le diste r a un archivo y el otro igual no puede leerlo
    Le falta x en alguna carpeta del camino.   → setfacl -m u:ana:x en cada carpeta
  ✘ la ACL por defecto no hace nada con lo que ya estaba
    Solo actúa al CREAR.                       → setfacl -R -m … para lo existente
  ✘ copiaste con cp y desapareció el +        → cp -a
  ✘ setfacl -x u:ana:r f   y error             → -x va sin permisos: setfacl -x u:ana f

Machete:
  getfacl f · setfacl -m u:USR:rw f · g:GRP:rwx · -x u:USR · -b (borrar todas) · m::rw
  setfacl -d -m g:GRP:rwx d    ACL por defecto (la heredan los nuevos)

Dónde leerlo:

  man setfacl  →  /-m  /-x  /-b  /-d  /--restore   y la sección ACL ENTRIES
  man 5 acl    →  /ACCESS CHECK ALGORITHM   (cómo decide el kernel, y la máscara)

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    printf 'informe de ventas\n' > informe.txt; chmod 640 informe.txt
    mkdir -p compartida; chmod 770 compartida
    setfacl -m g:users:rw informe.txt   # como quedó al final de la parte 1
}

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="por dentro: la máscara es el tope"
DEMO_CMD[1]='cp informe.txt d4.txt
setfacl -m u:nobody:rw d4.txt
setfacl -m m::r d4.txt
getfacl --omit-header d4.txt'
DEMO_TXT[1]="nobody tiene rw-, pero la máscara quedó en r--: getfacl marca user:nobody:rw-
#effective:r--. Lo que vale es lo recortado. El dueño y otros no pasan por la
máscara; las entradas del medio, sí."

DEMO_TIT[2]="por dentro: con ACL, chmod g mueve la máscara"
DEMO_CMD[2]='cp informe.txt d5.txt; setfacl -m u:nobody:rw,g:users:rw d5.txt
ls -l d5.txt
chmod g-w d5.txt
ls -l d5.txt
getfacl --omit-header d5.txt
chmod 600 d5.txt; getfacl --omit-header d5.txt'
DEMO_TXT[2]="Con ACL, la columna del grupo en ls -l es la MÁSCARA. chmod g-w la bajó a r--, y todas
las entradas del medio quedaron recortadas (#effective). chmod 600 la puso en ---: el
archivo quedó cerrado para todos menos el dueño, aunque la ACL siga escrita. Así chmod
sigue funcionando como siempre."

DEMO_TIT[3]="ACL por defecto: la heredan los nuevos"
DEMO_CMD[3]='mkdir equipo
setfacl -m g:users:rwx equipo; setfacl -d -m g:users:rwx equipo
getfacl --omit-header equipo
touch equipo/nuevo.txt; mkdir equipo/sub
getfacl --omit-header equipo/nuevo.txt
getfacl --omit-header equipo/sub | grep default'
DEMO_TXT[3]="La carpeta tiene la entrada de users para ella y una default: para sus hijos.
nuevo.txt heredó group:users, recortada a rw- por su máscara (touch no pidió x). sub/
heredó también las default: va a seguir pasándolas para abajo."

DEMO_TIT[4]="cp pierde la ACL, cp -a no"
DEMO_CMD[4]='cp informe.txt d7.txt; setfacl -m u:nobody:r d7.txt
cp d7.txt copia-cp.txt
cp -a d7.txt copia-a.txt
ls -l d7.txt copia-cp.txt copia-a.txt'
DEMO_TXT[4]="La copia con cp no tiene el +: es un archivo nuevo, y cp sin opciones no copia la ACL.
Con cp -a (o -p) se conservó. Lo mismo en un respaldo con tar: hace falta --acls."

DEMO_TIT[5]="respaldar y restaurar las ACL"
DEMO_CMD[5]='mkdir r; touch r/a; setfacl -m u:nobody:rw r/a
getfacl -R r > acl.txt; cat acl.txt
setfacl -b r/a; ls -l r/a
setfacl --restore=acl.txt; ls -l r/a'
DEMO_TXT[5]="getfacl -R guardó todas las ACL del árbol como texto (el mismo formato que muestra).
Después de borrarla con -b, setfacl --restore la volvió a poner. Se restaura parado en
el mismo lugar, porque las rutas del respaldo son relativas."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TIPO[1]=respuesta
PASO_TXT[1]="El error típico. Corré  chmod g-w informe.txt  y mirá getfacl. ¿Qué permisos
EFECTIVOS tiene ahora el grupo users? (en letras, como rw-)"
PASO_RESP[1]='r--|r'
PASO_AYUDA[1]="Buscá la línea de group:users en getfacl: al lado aparece #effective."
PASO_AYUDA2[1]="Con ACL, la columna del grupo que toca chmod no es group:: sino la MÁSCARA. chmod
g-w bajó la máscara a r--, y la máscara es el tope de las entradas del medio:
group:users sigue escrita con rw-, pero vale lo recortado."
PASO_SOL[1]="chmod g-w informe.txt; getfacl -p informe.txt 2>/dev/null | grep '^group:users' | grep -o 'effective:...' | cut -d: -f2"
PASO_OK[1]="r--: la entrada sigue diciendo rw-, pero la máscara la recorta (#effective:r--).
chmod g-w no le sacó la w a 'el grupo': bajó la máscara, y con ella a todas las entradas
del medio (users, nobody, y el grupo del archivo).
Es el 'le di permiso con setfacl y no funciona' de siempre: mirá la máscara."

PASO_TXT[2]="Arreglalo: subí la máscara de informe.txt para que users vuelva a poder escribir (sin
tocar las entradas)."
PASO_AYUDA[2]="La máscara también es una entrada: m::PERMISOS."
PASO_AYUDA2[2]="La entrada de users sigue siendo rw-; lo que la recorta es la máscara. setfacl
-m m::rw la sube a rw-, y entonces lo efectivo de users vuelve a ser rw-. (Con chmod g+w
también la subías: con ACL, chmod g es la máscara.)"
PASO_SOL[2]='setfacl -m m::rw informe.txt'
PASO_OK[2]="mask::rw- de nuevo, y group:users ya no tiene #effective recortado: puede escribir.
chmod g+w informe.txt hacía lo mismo, porque con ACL la columna del grupo de chmod es la
máscara.
Regla: si una entrada de la ACL 'no funciona', lo primero es mirar la máscara."
verificar_2() {
    if getfacl -p informe.txt 2>/dev/null | grep -qx 'mask::rw-'; then pass "la máscara de informe.txt es rw-"
    else fail "la máscara de informe.txt es rw-" "mask::rw-" "$(getfacl -p informe.txt 2>/dev/null | grep '^mask::' || echo 'ninguna')"; fi
}

PASO_TXT[3]="Hacé que compartida/ sea de users también: que los de users puedan entrar y escribir
en ella HOY, y que todo lo que se cree adentro de ahora en más les dé rwx (ACL por
defecto)."
PASO_AYUDA[3]="Dos setfacl: uno con -d (la que heredan los nuevos) y otro sin -d (la de la
carpeta misma). Con g:users:rwx en los dos."
PASO_AYUDA2[3]="La ACL por defecto (-d) no se aplica a la carpeta: es la plantilla para lo que se
cree adentro. Para que users pueda entrar ya mismo, la carpeta necesita su propia
entrada. Son dos comandos, o uno solo con las dos entradas:
setfacl -m g:users:rwx,d:g:users:rwx compartida"
PASO_SOL[3]='setfacl -m g:users:rwx compartida
setfacl -d -m g:users:rwx compartida'
PASO_OK[3]="compartida/ tiene group:users:rwx (para usarla hoy) y default:group:users:rwx (para lo
que se cree mañana).
Con solo -d, users no podía ni entrar: la por defecto no se aplica a la carpeta misma.
Es la versión con ACL del setgid de la lección anterior: el setgid hereda el grupo; la
ACL por defecto hereda permisos para quien digas."
verificar_3() {
    local acl; acl=$(getfacl -p --omit-header compartida 2>/dev/null)
    if grep -q '^group:users:rwx' <<< "$acl"; then pass "compartida/ tiene group:users:rwx"; else fail "compartida/ tiene group:users:rwx" "la entrada para la carpeta misma" "no está"; fi
    if grep -q '^default:group:users:rwx' <<< "$acl"; then pass "compartida/ tiene la ACL por defecto para users"; else fail "compartida/ tiene la ACL por defecto para users" "default:group:users:rwx" "no está"; fi
}

PASO_TIPO[4]=respuesta
PASO_TXT[4]="Copiá informe.txt a copia.txt con cp, sin opciones. ¿La copia tiene ACL (el + en ls -l)?
(si o no)"
PASO_RESP[4]='no'
PASO_AYUDA[4]="Corrélo y compará ls -l de los dos."
PASO_AYUDA2[4]="La ACL vive en el inodo del archivo. cp crea un inodo NUEVO y, sin opciones, copia
el contenido y poco más: los permisos pasados por la umask, y nada de ACL."
PASO_SOL[4]='cp informe.txt copia.txt; ls -l copia.txt | grep -q "^.\{10\}+" && echo si || echo no'
PASO_OK[4]="No: copia.txt no tiene el +. cp sin opciones no copia la ACL.
Con cp -a (o -p) se conservaba. Y en un respaldo con tar, hace falta --acls al crear y
al extraer.
mv, en cambio, la conserva: mover no crea un archivo nuevo."

PASO_TXT[5]="Para terminar: dejá informe.txt sin NINGUNA ACL, como al principio."
PASO_AYUDA[5]="Hay una opción de setfacl que borra toda la ACL de una vez."
PASO_AYUDA2[5]="-x saca una entrada; -b (de 'base') saca todas las extra y deja solo los tres
permisos clásicos. Después, ls -l ya no muestra el +."
PASO_SOL[5]='setfacl -b informe.txt'
PASO_OK[5]="informe.txt volvió a ser un archivo común: sin +, con solo user::, group:: y other::.
Fijate en ls -l que el grupo quedó con los permisos que tenía la máscara: al borrar la
ACL, la máscara pasa a ser el group:: clásico.
Antes de un -b en algo importante: getfacl > respaldo, por las dudas."
verificar_5() {
    if getfacl -p --omit-header informe.txt 2>/dev/null | grep -qE '^(user|group):[^:]|^mask::'; then fail "informe.txt no tiene ACL extendida" "solo user::, group::, other::" "todavía tiene entradas extra"
    else pass "informe.txt no tiene ACL extendida"; fi
}

cierre() {
    cat <<'EOF'
  1. ¿Qué es la máscara de una ACL? ¿Por qué chmod g-w le recortó permisos a users?
  2. ¿Para qué sirve una ACL por defecto? ¿A quién se le aplica?
  3. ¿Por qué cp sin opciones pierde la ACL?
EOF
}
