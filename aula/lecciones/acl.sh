# Lección del Aula · ACL, parte 1 de 2: la lista de excepciones y setfacl (sin desafío propio: lo
# desbloquea acl-mascara). Versión 4 (cápsula). Parte 2: la máscara, ACL por defecto y las copias.
LECCION_ID=acl
LECCION_VERSION=4
LECCION_TITULO="ACL 1/2: cuando rwx no alcanza, una lista de excepciones"
LECCION_ATOMO=
LECCION_MINUTOS=20
LECCION_COMANDOS="getfacl setfacl"
LECCION_REQUIERE="setfacl getfacl"
LECCION_APRENDES='rwx tiene UN grupo; la ACL suma entradas para otros usuarios y grupos; getfacl la muestra, y el + en ls -l avisa que hay; setfacl -m u:NOMBRE:rw y g:NOMBRE:r; setfacl -x saca una entrada y -b todas'

# ── teoría ──────────────────────────────────────────────────────────────────
TEORIA_TIT[1]="El modelo: los rwx no alcanzan, y la ACL es una lista de excepciones"
teoria_1() {
    cat <<'EOF'
Los permisos de siempre (lección de permisos) describen a TRES: el dueño, UN grupo y
todos los demás. En la vida real eso queda corto:

   · "el informe es mío y del grupo de ventas, pero ANA, que está en otro equipo,
     también tiene que poder leerlo"
   · "esta carpeta la escriben los de desarrollo Y los de soporte" (dos grupos)

Con rwx solo, tendrías que crear un grupo nuevo para cada combinación. La solución es
la ACL (Access Control List, lista de control de acceso): una lista de entradas
EXTRA, una por usuario o grupo, cada una con sus propios rwx.

   $ getfacl informe.txt
   # file: informe.txt
   # owner: alumno
   # group: alumno
   user::rw-              ← el dueño (los rwx de siempre)
   user:nobody:r--        ← una entrada para el USUARIO nobody
   group::r--             ← el grupo del archivo (los de siempre)
   group:users:rw-        ← una entrada para el GRUPO users
   mask::rw-              ← la máscara: el TOPE de las entradas extra (parte 2)
   other::---             ← otros (los de siempre)

   Las líneas con dos puntos seguidos (user::, group::, other::) son los permisos
   clásicos. Las que tienen un nombre en el medio son las extra.

Cuando un archivo tiene ACL, ls -l lo avisa con un + al final de los permisos:

   -rw-rw----+ 1 alumno alumno … informe.txt

El kernel las revisa así: si sos el dueño, valen los del dueño; si hay una entrada con
TU usuario, vale esa; si no, se juntan las de tus grupos (el del archivo y los que
tengan entrada); si nada coincide, valen los de otros. Igual que antes: una sola
categoría decide.

No hace falta ser root: el DUEÑO de un archivo puede ponerle ACL (como con chmod).
Lo que necesitás es el paquete acl (getfacl y setfacl) y un sistema de archivos que
las soporte (ext4, xfs y tmpfs, sí).

Demo 1: una ACL, mirada con getfacl y con ls -l.
EOF
}

TEORIA_TIT[2]="setfacl: agregar, sacar y borrar entradas"
teoria_2() {
    cat <<'EOF'
   setfacl -m ENTRADA archivo      modificar: agrega o cambia una entrada
   setfacl -x ENTRADA archivo      sacar una entrada (sin los permisos)
   setfacl -b archivo              borrar TODA la ACL (vuelve a los rwx de siempre)
   setfacl -R …                    recursivo, en una carpeta y todo lo de adentro

Cómo se escribe una entrada:

   u:USUARIO:PERMISOS      user:   un usuario       u:ana:rw    u:nobody:r
   g:GRUPO:PERMISOS        group:  un grupo         g:users:rwx
   m::PERMISOS             mask:   la máscara       m::rw
   o::PERMISOS             other:  otros            o::-

   Los permisos se escriben como en ls (rwx, r, rw) o con - para nada.
   Varias entradas a la vez, con coma:   setfacl -m u:ana:r,g:users:rw informe.txt

   Para -x no van los permisos:    setfacl -x u:ana informe.txt

Ejemplos de todos los días:

   setfacl -m u:ana:r informe.txt           ana puede leer, aunque no sea del grupo
   setfacl -m g:soporte:rwx proyecto/       un segundo grupo con todo en la carpeta
   setfacl -x u:ana informe.txt             ana ya no
   setfacl -b informe.txt                   sin ACL, como al principio

Ojo con las carpetas: para que alguien use algo de adentro, necesita x en la carpeta
(como siempre). Darle r a un archivo no sirve si no puede atravesar el camino.

   setfacl -m u:ana:x /home/alumno          ana puede ATRAVESAR tu home (no listarlo)
   setfacl -m u:ana:r /home/alumno/informe.txt   y leer ese archivo

Demos 2 y 3: setfacl -m, -x y -b, y una carpeta con dos grupos.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ ls -l no muestra las entradas de la ACL
    Solo avisa con un + al final de los permisos.   → getfacl f
  ✘ setfacl -m nobody:r f
    Falta la clase: u: para un usuario, g: para un grupo.   → setfacl -m u:nobody:r f
  ✘ setfacl -b f   para sacar UNA entrada
    -b borra TODAS.                                → setfacl -x u:nobody f

Machete:

  getfacl f · ls -l (el +)
  setfacl -m u:NOMBRE:rw f · setfacl -m g:GRUPO:r f · varias con coma
  setfacl -x u:NOMBRE f · setfacl -b f

Dónde leerlo:

  man setfacl   →  /-m   /-x   /-b
  man acl       →  cómo decide el sistema con una ACL

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    printf 'informe de ventas\n' > informe.txt; chmod 640 informe.txt
    mkdir -p compartida; chmod 770 compartida
}

# ── demos ───────────────────────────────────────────────────────────────────
DEMO_TIT[1]="una ACL, con getfacl y con ls -l"
DEMO_CMD[1]='cp informe.txt d1.txt
getfacl d1.txt
setfacl -m u:nobody:r d1.txt
getfacl d1.txt
ls -l d1.txt'
DEMO_TXT[1]="Sin ACL, getfacl muestra los tres de siempre (user::, group::, other::). Con setfacl
-m apareció user:nobody:r-- y una mask::. ls -l lo avisa con el + al final de los
permisos."

DEMO_TIT[2]="setfacl -m, -x y -b"
DEMO_CMD[2]='cp informe.txt d2.txt
setfacl -m u:nobody:r,g:users:rw d2.txt; getfacl --omit-header d2.txt
setfacl -x u:nobody d2.txt; getfacl --omit-header d2.txt
setfacl -b d2.txt; getfacl --omit-header d2.txt; ls -l d2.txt'
DEMO_TXT[2]="-m agregó dos entradas de una (con coma). -x sacó solo la de nobody (sin los
permisos: -x u:nobody). -b borró toda la ACL: quedaron los tres clásicos y se fue el +."

DEMO_TIT[3]="dos grupos en la misma carpeta"
DEMO_CMD[3]='mkdir dos; setfacl -m g:users:rwx,g:adm:rx dos
getfacl --omit-header dos
ls -ld dos'
DEMO_TXT[3]="La carpeta tiene su grupo de siempre y, además, users con todo y adm con lectura y
entrada. Con rwx solos, habría que crear un grupo nuevo con los dos equipos adentro."

# ── pasos ───────────────────────────────────────────────────────────────────
PASO_TIPO[1]=uso
PASO_TXT[1]="Mirá la ACL de informe.txt con getfacl (todavía no tiene entradas extra)."
PASO_USO[1]='getfacl'
PASO_AYUDA[1]="getfacl ARCHIVO."
PASO_AYUDA2[1]="getfacl muestra la ACL completa: arriba el nombre, el dueño y el grupo, y abajo
una línea por entrada. Sin entradas extra, solo aparecen las tres clásicas: user::,
group:: y other::."
PASO_SOL[1]='getfacl informe.txt'
PASO_OK[1]="Ahí están los permisos de siempre, escritos como ACL: user::rw-, group::r--, other::---
(640).
Sin entradas extra no hay mask:: ni + en ls -l: es un archivo común.
Todo archivo 'tiene' ACL en este sentido; lo que cambia es si tiene entradas EXTRA."

PASO_TXT[2]="Dale al usuario nobody permiso de LECTURA sobre informe.txt, sin cambiar el dueño, el
grupo ni los permisos de siempre."
PASO_AYUDA[2]="setfacl -m con una entrada de usuario: u:NOMBRE:PERMISOS."
PASO_AYUDA2[2]="Con rwx solos no se puede: nobody no es el dueño ni está en el grupo, y darle a
'otros' sería darle a todos. Una entrada de ACL para ese usuario resuelve: -m agrega o
modifica entradas. La forma:  setfacl -m u:___:___ informe.txt"
PASO_SOL[2]='setfacl -m u:nobody:r informe.txt'
PASO_OK[2]="getfacl informe.txt muestra ahora user:nobody:r-- y una mask::r--.
nobody puede leer el archivo aunque no sea el dueño ni esté en el grupo, y 'otros'
sigue sin poder nada.
setfacl recalculó la máscara para que la entrada nueva entre (la parte 2 explica por
qué existe)."
verificar_2() {
    if getfacl -p informe.txt 2>/dev/null | grep -qx 'user:nobody:r--'; then pass "informe.txt tiene la entrada user:nobody:r--"
    else fail "informe.txt tiene la entrada user:nobody:r--" "una entrada de ACL para nobody, solo lectura" "$(getfacl -p --omit-header informe.txt 2>/dev/null | grep '^user:nobody' || echo 'ninguna')"; fi
}

PASO_TXT[3]="Dale al GRUPO users permiso de lectura y escritura sobre informe.txt, sin cambiar el
grupo del archivo."
PASO_AYUDA[3]="Igual que el paso 2, con una entrada de grupo: g:NOMBRE:PERMISOS."
PASO_AYUDA2[3]="El grupo del archivo sigue siendo el tuyo; users se suma como un SEGUNDO grupo con
sus propios permisos. -m agrega la entrada sin tocar la de nobody. La forma:
setfacl -m g:___:___ informe.txt"
PASO_SOL[3]='setfacl -m g:users:rw informe.txt'
PASO_OK[3]="Ahora informe.txt tiene group:users:rw-, además de nobody. La máscara subió a rw- para
que la nueva entrada entre.
Con chgrp users, el archivo habría dejado de ser de tu grupo; con la ACL, tiene dos
grupos a la vez.
Es lo que resuelve 'dos equipos en el mismo archivo' sin inventar un grupo nuevo."
verificar_3() {
    if getfacl -p informe.txt 2>/dev/null | grep -q '^group:users:rw-'; then pass "informe.txt tiene la entrada group:users:rw-"
    else fail "informe.txt tiene la entrada group:users:rw-" "una entrada para el grupo users con rw" "$(getfacl -p --omit-header informe.txt 2>/dev/null | grep '^group:users' || echo 'ninguna')"; fi
    check_eq "el grupo del archivo no cambió" "$(id -gn)" "$(stat -c %G informe.txt 2>/dev/null)"
}

PASO_TXT[4]="Sacale a nobody el acceso a informe.txt (solo esa entrada: la de users se queda)."
PASO_AYUDA[4]="-x saca una entrada. Se escribe sin los permisos."
PASO_AYUDA2[4]="-m es agregar o cambiar; -x es sacar UNA entrada, nombrando a quién: u:nobody (sin
:r al final, porque no importa qué permisos tenía). -b borraría todas, incluida la de
users."
PASO_SOL[4]='setfacl -x u:nobody informe.txt'
PASO_OK[4]="La entrada de nobody desapareció y la de users quedó.
Con setfacl -x u:nobody:r daba error: -x va sin los permisos.
Si quisieras dejar el archivo sin ninguna ACL: setfacl -b (el paso final)."
verificar_4() {
    local acl; acl=$(getfacl -p --omit-header informe.txt 2>/dev/null)
    if grep -q '^user:nobody' <<< "$acl"; then fail "no queda la entrada de nobody" "sin user:nobody" "sigue estando"; else pass "no queda la entrada de nobody"; fi
    if grep -q '^group:users:' <<< "$acl"; then pass "la entrada de users sigue"; else fail "la entrada de users sigue" "group:users" "se borró"; fi
}

cierre() {
    cat <<'EOF'
  1. ¿Qué problema resuelve una ACL que rwx no puede?
  2. ¿Cómo sabés si un archivo tiene ACL con ls -l?
  3. ¿Qué diferencia hay entre setfacl -x y setfacl -b?
EOF
}
