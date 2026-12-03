# Lección del Aula · dueños y grupos, parte 1 de 2: tu identidad, chgrp y chown (sin desafío propio:
# lo desbloquea umask). Versión 4 (cápsula). Parte 2: con qué nace lo que creás (umask y sg).
LECCION_ID=identidad
LECCION_VERSION=4
LECCION_TITULO="Dueños y grupos 1/2: tu identidad, chgrp y chown"
LECCION_ATOMO=
LECCION_MINUTOS=20
LECCION_COMANDOS="id chgrp chown"
# getent (la demo de /etc/passwd y /etc/group) se explica en la parte 1; su lección es la de
# usuarios y grupos
LECCION_ADELANTA="getent"
LECCION_APRENDES='tu identidad (usuario, grupo primario y secundarios) viaja con cada proceso; id, id -gn, id -Gn; lo que creás es tuyo y de tu grupo primario; chgrp a un grupo tuyo sí; chown a otro dueño, solo root'

# ── teoría ──────────────────────────────────────────────────────────────────
TEORIA_TIT[1]="El modelo: tu identidad viaja con cada proceso"
teoria_1() {
    cat <<'EOF'
Para el kernel no sos un nombre: sos un NÚMERO. Tu usuario es un UID, y además
pertenecés a uno o más grupos, cada uno con su GID.

   $ id
   uid=1000(alumno) gid=1000(alumno) groups=1000(alumno),4(adm),27(sudo),100(users)
   └──── vos ────┘ └─ grupo PRIMARIO ┘ └──────── TODOS tus grupos ─────────────┘

   uid      tu usuario, como número (el nombre es para los humanos)
   gid      tu grupo PRIMARIO: el que reciben los archivos que creás
   groups   todos los grupos en los que estás: el primario y los secundarios

Dónde está escrito:

   /etc/passwd   una línea por usuario. El campo 3 es el UID y el 4 el GID del grupo
                 primario (lo viste en la lección de buscar ayuda:  man 5 passwd ).
   /etc/group    una línea por grupo:  nombre:x:GID:miembros
                 los miembros son los que lo tienen como grupo SECUNDARIO

   getent passwd alumno     getent group users     (getent: lección de usuarios. Leen
                                                     esos archivos, y también directorios
                                                     de red si los hay)

La idea clave: cada PROCESO lleva tu identidad. Cuando abrís una terminal, el shell
corre con tu UID y tus grupos; todo lo que lanzás desde ahí los hereda. Cuando un
proceso quiere abrir un archivo, el kernel compara la identidad del PROCESO con el
dueño, el grupo y los permisos del archivo (lección anterior).

   Por eso, si te agregan a un grupo nuevo, no lo vas a ver en la terminal que ya
   tenías abierta: tu shell arrancó con la lista vieja. Hace falta volver a entrar
   (o usar newgrp / sg: lo ves en la parte 2).

Esta lección es todo lo que pasa con dueños y grupos SIN ser root: de quién son los
archivos que creás, qué permisos tienen al nacer (umask, en la parte 2), y qué podés cambiar
vos. Crear usuarios y grupos pide root: lo ves en las lecciones de usuarios y de cuentas.

Demo 1: id, y las líneas de /etc/passwd y /etc/group que lo explican.
EOF
}

TEORIA_TIT[2]="De quién es lo que creás, y quién puede cambiarlo"
teoria_2() {
    cat <<'EOF'
Cuando creás un archivo o una carpeta:

   DUEÑO   tu UID
   GRUPO   tu grupo PRIMARIO (salvo en una carpeta con setgid: lección siguiente)

   $ touch nuevo.txt; stat -c '%U %G' nuevo.txt
   alumno alumno

Para cambiarlos:

   chgrp GRUPO archivo        cambia el grupo
   chown USUARIO archivo      cambia el dueño
   chown USUARIO:GRUPO a      los dos a la vez
   chown :GRUPO archivo       solo el grupo (= chgrp)
   -R                         recursivo, como en chmod

Lo que podés hacer sin ser root, y por qué:

   chgrp   sí, si sos el DUEÑO del archivo y el grupo nuevo es UNO DE LOS TUYOS.
           Pasarle un archivo a tu equipo es razonable.
           chgrp root mi-archivo   →  "Operation not permitted": no estás en root

   chown   NO, nunca, salvo root. Ni siquiera a un archivo tuyo.
           ¿Por qué? Si pudieras regalarle archivos a otro usuario, podrías llenarle
           la cuota de disco, o hacerle aparecer archivos que no creó (y que tal vez
           lo comprometen). Solo el administrador decide quién es dueño de qué.

Lo que necesitás para usar el archivo después del chgrp:

   Cambiar el grupo no cambia los PERMISOS. Si querés que tu grupo pueda escribir,
   además del chgrp hace falta  chmod g+w . Grupo y permisos son dos cosas que se
   ajustan por separado.

      chgrp users informe.txt      el archivo pasa a ser "del grupo users"
      chmod g+rw informe.txt       y los de users lo pueden leer y escribir

Ver dueño y grupo:   ls -l   ·   stat -c '%U %G %n'   ·   con números:  ls -n

Demo 2: chgrp a un grupo tuyo, a uno ajeno, y chown.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ chown otro-usuario archivo   y "Operation not permitted"
    Solo root puede cambiar el dueño.          → pedíselo a root
  ✘ chgrp root archivo   y "Operation not permitted"
    Solo a grupos en los que estás.            → id -Gn para ver cuáles
  ✘ chgrp equipo informe.txt   y el grupo sigue sin poder escribir
    El grupo cambió, los permisos no.          → chmod g+w informe.txt
  ✘ me agregaron a un grupo y sigo sin acceso  → newgrp GRUPO, o salir y volver a entrar

Machete:

  id · id -un · id -gn · id -Gn         todo · usuario · grupo primario · grupos
  chgrp GRUPO f · chown :GRUPO f        cambiar el grupo (a uno tuyo)

Dónde leerlo:

  man id · man chgrp · man chown · man 5 group

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    printf 'informe del proyecto\n' > proyecto.txt; chmod 644 proyecto.txt
}

# ── demos ───────────────────────────────────────────────────────────────────
DEMO_TIT[1]="id, y de dónde sale"
DEMO_CMD[1]='id
getent passwd "$(id -un)"
getent group users
id -gn; id -Gn'
DEMO_TXT[1]="id te muestra tu UID, tu grupo primario (gid) y todos tus grupos. La línea de
/etc/passwd tiene tu UID en el campo 3 y el GID del primario en el 4. La de
/etc/group de users termina con sus miembros: ahí estás vos, como secundario."

DEMO_TIT[2]="chgrp sí (a un grupo tuyo), chown no"
DEMO_CMD[2]='touch mio.txt; stat -c "%U %G %n" mio.txt
chgrp users mio.txt; stat -c "%U %G %n" mio.txt
chgrp root mio.txt
chown root mio.txt'
DEMO_TXT[2]="chgrp users funcionó: el archivo es tuyo y users es uno de tus grupos. chgrp root
falló (no estás en root) y chown root también, aunque el archivo sea tuyo: cambiar el
dueño es solo para root."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TIPO[1]=respuesta
PASO_TXT[1]="¿Cómo se llama tu grupo PRIMARIO? (el nombre)"
PASO_RESP[1]='@id -gn'
PASO_AYUDA[1]="id te lo muestra en la parte gid=…; id -gn te da solo el nombre."
PASO_AYUDA2[1]="En la salida de id hay tres partes: uid (vos), gid (tu grupo primario) y groups
(todos). El primario es el que reciben los archivos que creás. id tiene opciones para
cada parte: -g el grupo primario, y -n para el nombre en vez del número."
PASO_SOL[1]='id -gn'
PASO_OK[1]="Ese es tu grupo primario: el que reciben los archivos que creás (fijate con stat -c %G
informe.txt).
En Ubuntu cada usuario tiene un grupo propio con su mismo nombre: por eso la umask 002
no expone nada, ese grupo sos solo vos.
El primario sale del campo 4 de tu línea en /etc/passwd."

PASO_TIPO[2]=respuesta
PASO_TXT[2]="¿En cuántos grupos estás, en total (el primario y los secundarios)?"
PASO_RESP[2]='@set -- $(id -G); echo $#'
PASO_AYUDA[2]="id -G te da todos los números de grupo en una línea; contalos (o groups)."
PASO_AYUDA2[2]="id -G imprime los GID de todos tus grupos, separados por espacios: el primario
primero y después los secundarios. Contá cuántos son, a mano o con wc -w."
PASO_SOL[2]='id -G | wc -w'
PASO_OK[2]="Esos son todos tus grupos. Cada uno te da acceso a lo que ese grupo tenga permitido:
adm te deja leer los logs del sistema, sudo te deja usar sudo, users es un grupo común.
Tu shell recibió esta lista al iniciar sesión: si te agregan a otro, hasta que no
vuelvas a entrar (o uses newgrp) no aparece."

PASO_TXT[3]="Pasale proyecto.txt al grupo users (que el archivo sea del grupo users), y dale a ese
grupo permiso de escritura."
PASO_AYUDA[3]="Dos cosas distintas: cambiar el grupo (chgrp) y cambiar los permisos (chmod)."
PASO_AYUDA2[3]="chgrp cambia a quién 'pertenece' el archivo por el lado del grupo, pero no toca
los permisos: proyecto.txt es 644, así que el grupo solo podría leer. Después, chmod
g+w le da la escritura. Podés hacer chgrp porque el archivo es tuyo y users es uno de
tus grupos."
PASO_SOL[3]='chgrp users proyecto.txt
chmod g+w proyecto.txt'
PASO_OK[3]="proyecto.txt es ahora del grupo users y tiene 664: los de users lo pueden leer y
escribir.
Con el chgrp solo, el grupo cambiaba pero seguía con r-- (644): grupo y permisos se
ajustan por separado.
Con  chown :users proyecto.txt  también cambiabas el grupo: chown con dos puntos y sin
usuario es un chgrp."
verificar_3() {
    check_eq "proyecto.txt es del grupo users" users "$(stat -c %G proyecto.txt 2>/dev/null)"
    if [ "$(( 8#$(stat -c %a proyecto.txt 2>/dev/null || echo 0) & 8#020 ))" != 0 ]; then pass "el grupo tiene permiso de escritura"
    else fail "el grupo tiene permiso de escritura" "una w en el grupo" "$(stat -c %A proyecto.txt 2>/dev/null)"; fi
}

PASO_TIPO[4]=respuesta
PASO_TXT[4]="El error típico. Probá regalarle proyecto.txt a root:  chown root proyecto.txt
¿Pudiste? (si o no)"
PASO_RESP[4]='no'
PASO_AYUDA[4]="Corrélo y leé el mensaje. ¿Quién puede cambiar el dueño de un archivo?"
PASO_AYUDA2[4]="El archivo es tuyo, pero cambiar el DUEÑO no es como cambiar los permisos o el
grupo: el kernel lo permite solo a root (técnicamente, a un proceso con la capacidad
CAP_CHOWN). La razón es de seguridad: pensá qué podrías hacerle a otro usuario si
pudieras regalarle archivos."
PASO_SOL[4]='chown root proyecto.txt > /dev/null 2>&1 && echo si || echo no'
PASO_OK[4]="No: 'Operation not permitted', aunque el archivo es tuyo. chown es solo para root.
Si los usuarios pudieran regalar archivos, podrían llenarle la cuota de disco a otro, o
hacerle aparecer archivos comprometedores que no creó.
Lo mismo te pasa con chgrp a un grupo en el que no estás (chgrp root proyecto.txt)."

cierre() {
    cat <<'EOF'
  1. ¿Qué es tu grupo primario, y qué son los secundarios?
  2. ¿De quién es un archivo que creás?
  3. ¿Por qué podés hacer chgrp a un grupo tuyo, pero no chown a otro usuario?
EOF
}
