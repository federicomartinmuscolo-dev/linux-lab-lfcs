# Lección del Aula · bits especiales, parte 2 de 2: setgid en carpetas y sticky bit (desbloquea
# "bits-especiales"). Versión 4 (cápsula). Cierra la serie setuid → setgid-sticky.
LECCION_ID=setgid-sticky
LECCION_VERSION=4
LECCION_TITULO="Bits especiales 2/2: la carpeta del equipo (setgid) y la carpeta pública (sticky)"
LECCION_ATOMO=bits-especiales
LECCION_MINUTOS=25
LECCION_COMANDOS="chmod find"
LECCION_APRENDES='setgid en una carpeta: lo nuevo hereda su grupo; mv conserva el grupo viejo, cp no; chmod 755 no le saca el setgid a una carpeta: g-s; sticky bit: todos crean, cada uno borra solo lo suyo; find -perm -4000: buscar los bits'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: setgid en una carpeta, la carpeta del equipo"
teoria_1() {
    cat <<'EOF'
Este es el que más vas a usar como sysadmin.

El problema: un equipo comparte /srv/proyecto. Cada uno crea archivos, y cada archivo
nace con el grupo PRIMARIO de quien lo crea (lección anterior). Al rato, la carpeta
es un mosaico de grupos y nadie puede editar lo de los demás.

La solución: setgid en la carpeta. Todo lo que se cree ADENTRO nace con el GRUPO DE
LA CARPETA, no con el de quien lo crea. Y las subcarpetas que se creen heredan
también el bit, así que funciona en todo el árbol.

   La receta completa de una carpeta de equipo:

   mkdir proyecto
   chgrp equipo proyecto        1. la carpeta es del grupo del equipo
   chmod 2775 proyecto          2. setgid (2) + rwx para el grupo
                                3. y cada miembro con umask 002, para que lo que
                                   cree nazca con g+w (664 / 775)

   $ ls -ld proyecto
   drwxrwsr-x 2 alumno equipo … proyecto     ← la s en la x del grupo

⚠ Lo que setgid NO hace:

   · no cambia el grupo de lo que ya estaba adentro (para eso, chgrp -R)
   · mv NO cambia el grupo: mover es cambiar el nombre de lugar (lección de crear y
     copiar), el inodo es el mismo, con su grupo de siempre. Un archivo que traés con
     mv conserva su grupo viejo. cp crea uno nuevo, que sí hereda el grupo de la carpeta (demo 2).
   · no da permisos: si alguien crea un archivo 644, el grupo igual no lo puede
     escribir. Por eso la umask 002 es parte de la receta.

Demos 1 y 2: la herencia del grupo, y mv contra cp.
EOF
}

TEORIA_TIT[2]="El sticky bit: /tmp, donde todos escriben"
teoria_2() {
    cat <<'EOF'
El problema, de la lección de permisos: borrar un archivo depende de la w de la
CARPETA, no del archivo. En una carpeta donde todos tienen w, cualquiera podría borrar
lo de cualquiera.

/tmp es justamente así: todos tienen que poder crear archivos temporales ahí.

   $ ls -ld /tmp
   drwxrwxrwt 18 root root … /tmp       ← la t en la x de otros: sticky   (1777)

Con el sticky bit, en esa carpeta un archivo solo lo pueden BORRAR o RENOMBRAR:
   · su dueño
   · el dueño de la carpeta
   · root

Los demás pueden crear archivos propios, y leer o escribir los ajenos si los permisos
de ESOS archivos lo dejan, pero no borrarlos ni cambiarles el nombre.

   La receta de una carpeta pública:
   mkdir publica
   chmod 1777 publica           sticky (1) + rwx para todos

   O una carpeta de entregas, donde un grupo deja archivos y nadie borra los de otro:
   chgrp alumnos entregas
   chmod 3770 entregas          setgid (2) + sticky (1) = 3, y rwx para el grupo

El nombre viene de cuando se usaba en programas, para que quedaran "pegados" en la
memoria. Hoy en archivos no hace nada: solo importa en carpetas.

Demo 5: una carpeta pública, y /tmp.
EOF
}

TEORIA_TIT[3]="Poner, sacar y buscar los bits; errores típicos y dónde leerlo"
teoria_3() {
    cat <<'EOF'
Poner y sacar:  chmod u+s · g+s · +t  (u-s · g-s · -t)   o el cuarto dígito adelante:
   chmod 4755 programa (setuid) · 2775 carpeta (setgid) · 1777 carpeta (sticky)
   stat -c %a te da los cuatro dígitos cuando hay bits (2775); si no hay, tres (755).

⚠ En una CARPETA, chmod con tres dígitos NO saca el setgid: chmod 755 equipo deja 2755.
  Para sacarlo: chmod g-s equipo (o chmod 00755). En un ARCHIVO, 755 sí lo saca.

Buscar por bits, con find -perm (2>/dev/null tira los "Permission denied"):
   find / -perm -4000 -type f      los que tienen setuid
   -perm -MODO  TODOS esos bits · -perm /MODO  ALGUNO · -perm MODO  EXACTAMENTE esos

Errores típicos:
  ✘ drwxrwSr-x (S mayúscula): setgid sin x del grupo, nadie entra   → chmod g+x
  ✘ chmod u+s mi-script.sh   esperando que corra como otro: Linux lo ignora en scripts
  ✘ mv a la carpeta de equipo y queda el grupo viejo: mv no crea un archivo nuevo
  ✘ setgid en la carpeta, y el grupo igual no puede editar: el grupo se hereda, los
    permisos no                                                      → umask 002
  ✘ carpeta pública 777 sin sticky, y alguien borró todo             → chmod 1777
  ✘ find / -perm 4000   y no encuentra nada: es "exactamente"        → -perm -4000

Dónde leerlo:

  man gnuchmod  →  /SETUID AND SETGID   ·   /RESTRICTED DELETION
  man find      →  /-perm mode          (la diferencia entre -, / y nada)

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    printf '#!/bin/bash\necho "corro como el UID $(id -u)"\n' > script.sh; chmod 755 script.sh
    printf 'apuntes\n' > traido.txt; chmod 664 traido.txt
}

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="setgid en una carpeta: lo de adentro hereda el grupo"
DEMO_CMD[1]='mkdir equipo; chgrp users equipo; chmod 2775 equipo
ls -ld equipo
touch fuera.txt equipo/dentro.txt; mkdir equipo/sub
stat -c "%G %a %n" fuera.txt equipo/dentro.txt equipo/sub'
DEMO_TXT[1]="fuera.txt nació con tu grupo primario. equipo/dentro.txt, con users: el grupo de la
carpeta. Y la subcarpeta nació con users Y con el setgid (2775): el bit se hereda, así
que funciona en todo el árbol."

DEMO_TIT[2]="por dentro: mv conserva el grupo, cp no"
DEMO_CMD[2]='mkdir eq; chgrp users eq; chmod 2775 eq
touch a.txt b.txt; stat -c "%G %n" a.txt b.txt
mv a.txt eq/; cp b.txt eq/
stat -c "%G %n" eq/a.txt eq/b.txt'
DEMO_TXT[2]="a.txt llegó con mv y siguió con tu grupo: mv no crea un archivo, solo cambia el nombre
de lugar (mismo inodo, mismo grupo). b.txt llegó con cp: la copia es un archivo NUEVO,
creado adentro de la carpeta, y heredó users."

DEMO_TIT[3]="la S y la T mayúsculas: el bit sin la x"
DEMO_CMD[3]='mkdir s1; chmod 2770 s1; ls -ld s1
chmod g-x s1; ls -ld s1
mkdir t1; chmod 1777 t1; ls -ld t1
chmod o-x t1; ls -ld t1'
DEMO_TXT[3]="Con la x, el bit se ve en minúscula (s, t). Al sacarle la x, en MAYÚSCULA (S, T): el
bit sigue, pero sin la x no sirve (los del grupo no pueden ni entrar a s1). Una
mayúscula en ls -l casi siempre es un error."

DEMO_TIT[4]="por dentro: chmod 755 no le saca el setgid a una carpeta"
DEMO_CMD[4]='mkdir d; chmod 2775 d; stat -c "%a %n" d
chmod 755 d; stat -c "%a %n" d
chmod g-s d; stat -c "%a %n" d
touch f; chmod 4755 f; chmod 755 f; stat -c "%a %n" f'
DEMO_TXT[4]="En la carpeta, chmod 755 dejó 2755: chmod respeta el setgid de las carpetas si no lo
nombrás. g-s lo sacó. En el archivo, en cambio, chmod 755 sí sacó el setuid (4755 →
755). La diferencia es a propósito: un chmod de rutina no rompe una carpeta de equipo."

DEMO_TIT[5]="el sticky bit: la carpeta pública"
DEMO_CMD[5]='mkdir publica; chmod 1777 publica
ls -ld publica /tmp
touch publica/mio.txt; rm publica/mio.txt && echo "lo mío lo borro"'
DEMO_TXT[5]="publica/ quedó como /tmp: drwxrwxrwt. Cualquiera crea archivos ahí, y cada uno borra lo
suyo. Lo que no puede es borrar el de OTRO usuario (no lo podemos mostrar con un solo
usuario: probalo en /tmp con un archivo de root, solo mirando)."

DEMO_TIT[6]="find -perm: -, / y nada"
DEMO_CMD[6]='touch u g ug; chmod 4755 u; chmod 2755 g; chmod 6755 ug
find . -maxdepth 1 -type f -perm -4000
find . -maxdepth 1 -type f -perm /6000
find . -maxdepth 1 -type f -perm -6000
find . -maxdepth 1 -type f -perm 4000'
DEMO_TXT[6]="-4000: los que tienen setuid (u y ug). /6000: los que tienen setuid O setgid (los
tres). -6000: los que tienen LOS DOS (ug). Y 4000 sin signo: exactamente 4000, o sea
setuid sin ningún permiso más. Ninguno."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TXT[1]="Armá la carpeta de equipo: creá equipo/, que sea del grupo users, con setgid, y con
rwx para el dueño y el grupo y r-x para otros."
PASO_AYUDA[1]="Tres pasos: mkdir, chgrp y un chmod con cuatro dígitos (el primero es el de los
bits especiales)."
PASO_AYUDA2[1]="El setgid vale 2 en el dígito de adelante. Los permisos que te piden son rwx (7),
rwx (7), r-x (5). Juntos: 2 y 775. El chgrp va porque lo de adentro va a heredar el
grupo de la CARPETA: tiene que ser el del equipo."
PASO_SOL[1]='mkdir equipo
chgrp users equipo
chmod 2775 equipo'
PASO_OK[1]="equipo/ quedó drwxrwsr-x, del grupo users: la s en la x del grupo es el setgid.
Todo lo que se cree adentro va a nacer con el grupo users, lo cree quien lo cree.
Es la receta de una carpeta compartida: chgrp + 2775 (+ umask 002 en los miembros)."
verificar_1() {
    check_existe "existe equipo/" equipo d
    check_eq "equipo/ es del grupo users" users "$(stat -c %G equipo 2>/dev/null)"
    check_eq "equipo/ tiene 2775" 2775 "$(stat -c %a equipo 2>/dev/null)"
}

PASO_TXT[2]="Creá adentro de equipo/ el archivo plan.txt y la subcarpeta docs/. Después mirá su
grupo (stat -c '%G %a %n')."
PASO_AYUDA[2]="touch y mkdir, como siempre. Lo interesante es lo que muestra stat después."
PASO_AYUDA2[2]="No hace falta ningún chgrp: el setgid de equipo/ hace que todo lo que se cree
adentro nazca con el grupo de la carpeta. Fijate también los permisos de docs/: el bit
se hereda a las subcarpetas."
PASO_SOL[2]='touch equipo/plan.txt
mkdir equipo/docs'
PASO_OK[2]="plan.txt y docs/ nacieron con el grupo users, sin ningún chgrp. Y docs/ nació con el
setgid (2775): el bit se hereda, así que funciona en todo el árbol.
Afuera de equipo/, el mismo touch daba tu grupo primario.
Ojo: si traés un archivo con mv, conserva su grupo viejo (paso que sigue)."
verificar_2() {
    check_eq "equipo/plan.txt nació con el grupo users" users "$(stat -c %G equipo/plan.txt 2>/dev/null)"
    check_eq "equipo/docs/ nació con el grupo users" users "$(stat -c %G equipo/docs 2>/dev/null)"
    if [ $(( 8#$(stat -c %a equipo/docs 2>/dev/null || echo 0) & 8#2000 )) != 0 ]; then pass "equipo/docs/ heredó el setgid"
    else fail "equipo/docs/ heredó el setgid" "una s en la x del grupo" "$(stat -c %A equipo/docs 2>/dev/null)"; fi
}

PASO_TIPO[3]=respuesta
PASO_TXT[3]="El error típico. Mové traido.txt adentro de equipo/ con mv, y mirá su grupo. ¿Es
users? (si o no)"
PASO_RESP[3]='no'
PASO_AYUDA[3]="mv traido.txt equipo/ y después stat -c %G equipo/traido.txt. ¿Qué hace mv por
dentro (lección de crear y copiar)?"
PASO_AYUDA2[3]="El setgid de la carpeta actúa cuando se CREA algo adentro. mv, en el mismo disco,
no crea nada: cambia el nombre de lugar y el inodo es el mismo, con el grupo que ya
tenía. cp sí crearía un archivo nuevo."
PASO_SOL[3]='mv traido.txt equipo/; [ "$(stat -c %G equipo/traido.txt)" = users ] && echo si || echo no'
PASO_OK[3]="No: traido.txt conservó tu grupo. mv no creó un archivo nuevo, así que el setgid no
tuvo nada que hacer.
Con cp sí se heredaba el grupo: la copia es un archivo nuevo, creado adentro.
Para arreglar lo que ya está:  chgrp users equipo/traido.txt  (o chgrp -R para todo)."

PASO_TIPO[4]=respuesta
PASO_TXT[4]="Otra trampa. Corré  chmod 755 equipo  y mirá stat -c %a equipo. ¿Se fue el setgid?
(si o no)"
PASO_RESP[4]='no'
PASO_AYUDA[4]="Corrélo y fijate cuántos dígitos muestra stat."
PASO_AYUDA2[4]="En las CARPETAS, chmod conserva el setgid que no nombrás explícitamente: un
chmod con tres dígitos solo toca los rwx. Si quedan cuatro dígitos con un 2 adelante,
el setgid sigue ahí."
PASO_SOL[4]='chmod 755 equipo; [ "$(stat -c %a equipo)" = 755 ] && echo si || echo no'
PASO_OK[4]="No: quedó 2755. En las carpetas, chmod respeta el setgid que no nombraste.
Es a propósito: así un chmod de rutina no rompe una carpeta de equipo. Pero sorprende
cuando querés sacarlo.
En un ARCHIVO es distinto: chmod 755 sí le saca el setuid (demo 4)."

PASO_TXT[5]="Ahora sí: sacale el setgid a equipo/ y dejala exactamente en 755."
PASO_AYUDA[5]="Hay que nombrar el bit para sacarlo: con letras, al grupo (g) sacale (-) la s."
PASO_AYUDA2[5]="Como chmod 755 no alcanza en una carpeta, la forma clara es la simbólica: g-s
saca solo el setgid y deja los rwx como estaban. (Con números también se puede, con
cinco dígitos: 00755.)"
PASO_SOL[5]='chmod g-s equipo'
PASO_OK[5]="equipo/ quedó en 755, sin setgid.
g-s nombró el bit: así chmod lo saca. La otra forma era chmod 00755 equipo (con
cinco dígitos).
Lo que ya estaba adentro conserva el grupo users; lo que se cree de ahora en más va a
nacer con el grupo primario de quien lo cree."
verificar_5() { check_eq "equipo/ quedó en 755 (sin setgid)" 755 "$(stat -c %a equipo 2>/dev/null)"; }

PASO_TXT[6]="Creá la carpeta publica/ como /tmp: que todos puedan crear archivos, pero que cada uno
solo pueda borrar los suyos."
PASO_AYUDA[6]="rwx para todos, más el bit que protege el borrado: el sticky (1, adelante)."
PASO_AYUDA2[6]="Si todos tienen w en una carpeta, cualquiera puede borrar cualquier cosa (borrar
es escribir en la carpeta). El sticky bit cambia esa regla: solo el dueño del archivo
(o de la carpeta, o root) lo puede borrar. rwx para todos es 777; el sticky es el 1
de adelante."
PASO_SOL[6]='mkdir publica
chmod 1777 publica'
PASO_OK[6]="publica/ quedó drwxrwxrwt (1777), como /tmp. La t en la x de otros es el sticky.
Todos crean archivos ahí, y nadie borra ni renombra los de otro.
Para una carpeta de entregas de un grupo: setgid + sticky = 3770."
verificar_6() { check_eq "publica/ tiene 1777" 1777 "$(stat -c %a publica 2>/dev/null)"; }

PASO_TXT[7]="Auditoría: guardá en con-setuid.txt la lista de los programas de /usr/bin que tienen
setuid, uno por línea (con la ruta completa)."
PASO_AYUDA[7]="find, con la opción que busca por permisos, el tipo archivo, y los errores a
/dev/null."
PASO_AYUDA2[7]="find -perm -4000 encuentra lo que tiene el bit setuid (y cualquier otro permiso
además). El - es importante: sin él sería 'exactamente 4000'. Buscá en /usr/bin, solo
archivos (-type f), y mandá el resultado a con-setuid.txt."
PASO_SOL[7]='find /usr/bin -perm -4000 -type f 2>/dev/null > con-setuid.txt'
PASO_OK[7]="Esa es la lista de programas que corren como su dueño (casi todos, como root).
En una auditoría se compara con una lista conocida: uno de más (en /home, en /tmp, un
bash con setuid) es una alarma de escalada de privilegios.
Para todo el sistema:  find / -perm -4000 -type f 2>/dev/null"
verificar_7() {
    [ -f con-setuid.txt ] || { fail "existe con-setuid.txt" "un archivo" "no existe"; return; }
    check_conjunto "con-setuid.txt tiene los setuid de /usr/bin" con-setuid.txt "$(find /usr/bin -perm -4000 -type f 2>/dev/null)"
}

cierre() {
    cat <<'EOF'
  1. ¿Qué hace el setgid en una carpeta? ¿Por qué mv no respeta la herencia?
  2. ¿Qué hace el sticky bit, y por qué /tmp lo tiene?
  3. ¿Qué diferencia hay entre find -perm -4000 y find -perm 4000?
EOF
}
