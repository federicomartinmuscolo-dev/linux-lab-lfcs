# Lección del Aula · cuentas con root, parte 1 de 2: crear, cambiar y contraseñas (sin desafío
# propio: lo desbloquea grupos-root). Versión 4 (cápsula). Todo adentro del contenedor lab.
# Parte 2: grupos, cuentas de sistema y borrar (grupos-root).
LECCION_ID=cuentas
LECCION_VERSION=4
LECCION_LXD=1
LECCION_TITULO="Cuentas con root 1/2: crear y cambiar cuentas, y sus contraseñas"
LECCION_ATOMO=
LECCION_MINUTOS=25
LECCION_COMANDOS="useradd usermod passwd chpasswd chage id getent deluser vipw vigr"
# userdel en los demos (para limpiar la cuenta de ejemplo): su lección es la parte 2
LECCION_ADELANTA="userdel"
LECCION_INSTALAR="hacé primero la lección lxd (aula empezar lxd)"
LECCION_APRENDES='los comandos escriben en passwd, shadow, group, gshadow (y /home); useradd -m -s /bin/bash: con home y shell; usermod -G reemplaza los grupos, -aG suma; passwd y chpasswd; chage -M -W y bloquear (usermod -L)'

# ── teoría ──────────────────────────────────────────────────────────────────
TEORIA_TIT[1]="El modelo: los comandos escriben en cuatro archivos (y en /home)"
teoria_1() {
    cat <<'EOF'
En la lección de cuentas (Acto III) LEÍSTE los archivos de las cuentas. Ahora los vas a
CAMBIAR, como root, adentro del contenedor lab. Para entrar:

   lxc exec lab -- bash          una shell de root adentro (el prompt dice root@lab)

Todo lo de esta lección es, en el fondo, escribir en cuatro archivos:

   /etc/passwd    una línea por cuenta: nombre, UID, GID primario, home, shell
   /etc/shadow    el hash de la contraseña y su vencimiento (solo root lo lee)
   /etc/group     una línea por grupo, con sus miembros secundarios
   /etc/gshadow   lo mismo que shadow, para grupos (casi nunca se toca)

   + la carpeta /home/USUARIO, que se crea copiando /etc/skel (los .bashrc y .profile
     iniciales: lo que pongas en /etc/skel lo reciben todas las cuentas nuevas)

Los comandos existen para no editar esos archivos a mano: los escriben bien, los bloquean
mientras tanto (si dos procesos los tocaran a la vez, se corrompen) y hacen lo de alrededor
(crear el home, el grupo, copiar skel).

   useradd · usermod · userdel      cuentas            (shadow-utils: los del examen)
   groupadd · groupmod · groupdel   grupos
   passwd · chpasswd · chage        contraseñas y vencimientos
   gpasswd                          miembros de un grupo
   adduser · deluser                las versiones 'amables' de Debian (preguntan todo)

   Si alguna vez hay que editar a mano: vipw (passwd) y vigr (group), que bloquean el
   archivo y revisan el formato. Nunca nano /etc/passwd.

Los valores por defecto (UID desde 1000, home sí o no, shell) salen de /etc/login.defs y de
/etc/default/useradd (useradd -D los muestra).

Demo 1: los cuatro archivos y los valores por defecto, dentro de lab.
EOF
}

TEORIA_TIT[2]="Crear y cambiar cuentas: useradd y usermod"
teoria_2() {
    cat <<'EOF'
   useradd -m -s /bin/bash -c "Ana Pérez" ana
      -m            crea /home/ana (copiando /etc/skel). SIN -m no hay home
      -s SHELL      la shell (sin -s, la de /etc/default/useradd)
      -c "texto"    el comentario (el nombre completo)
      -G a,b        grupos secundarios (deben existir)
      -g GRUPO      el grupo primario (sin -g: se crea uno con su nombre, USERGROUPS_ENAB)
      -u UID        un UID elegido     -d HOME   otro home    -e FECHA   la cuenta vence
      -r            cuenta de SISTEMA: UID < 1000, sin home (salvo -m), para un servicio

   usermod: lo mismo sobre una cuenta que ya existe
      usermod -aG devs bruno      SUMAR a un grupo (sin -a: REEMPLAZA todos los secundarios)
      usermod -G soporte carla    dejarla SOLO en soporte (a veces es lo que querés)
      usermod -s /usr/sbin/nologin dario     que no pueda entrar (la cuenta sigue)
      usermod -L bruno · -U bruno            bloquear / desbloquear la contraseña (el !)
      usermod -l nuevo viejo                 renombrar (el home no cambia solo: -d -m)
      usermod -e 2027-01-31 ana              que la cuenta venza ese día

   Comprobar SIEMPRE después:
      id bruno                  uid, gid y grupos
      getent passwd bruno       su línea
      grep bruno /etc/group     en qué grupos figura

   ⚠ Los grupos nuevos valen en la PRÓXIMA sesión de esa persona: si bruno ya estaba
     conectado, su shell sigue con los grupos de antes (newgrp, o volver a entrar).

Demo 2: useradd con y sin -m, y lo que copia /etc/skel.
EOF
}

TEORIA_TIT[3]="Contraseñas y vencimientos: passwd, chpasswd, chage"
teoria_3() {
    cat <<'EOF'
   passwd ana                  ponerle (o cambiarle) la contraseña: la pide dos veces
   passwd                      sin nombre, la tuya
   echo 'ana:S3cret0!' | chpasswd     sin preguntar: para scripts (¡queda en el historial!)
   passwd -l ana · passwd -u ana      bloquear / desbloquear (lo mismo que usermod -L/-U)
   passwd -S ana               el estado: P (tiene), L (bloqueada), NP (sin contraseña)
   passwd -e ana               vencerla YA: la tiene que cambiar al próximo ingreso

   Lo que pasa en /etc/shadow, campo 2:
      sin contraseña      !    (o *)
      con contraseña      $y$j9T$…    (yescrypt; $6$ si es SHA-512)
      bloqueada           !$y$j9T$…   (el mismo hash con un ! adelante: no coincide nunca)

chage cambia los campos 3 a 8 de shadow (la 'edad' de la contraseña):

   chage -M 90 ana         máximo 90 días (campo 5)          -m 1   mínimo entre cambios
   chage -W 7 ana          avisar 7 días antes (campo 6)     -I 10  días de gracia
   chage -E 2027-06-30 ana la CUENTA vence ese día (campo 8)
   chage -d 0 ana          forzar el cambio en el próximo ingreso
   chage -l ana            verlos (sin root, solo los tuyos)

   Bloquear la contraseña NO impide entrar con una clave de ssh (lección de ssh). Para cortar:
   usermod -s /usr/sbin/nologin, o chage -E 1 (la cuenta venció en 1970).

Demo 3: el campo 2 de shadow antes, con contraseña y bloqueada.
EOF
}

TEORIA_TIT[4]="Errores típicos, machete y dónde leerlo"
teoria_4() {
    cat <<'EOF'
  ✘ useradd ana   y ana no tiene home, y su shell es /bin/sh
    useradd hace lo mínimo.   → useradd -m -s /bin/bash ana
  ✘ usermod -G devs bruno   y bruno salió de todos sus otros grupos
    -G reemplaza.   → usermod -aG devs bruno
  ✘ echo 'ana:clave' | chpasswd   en un servidor compartido
    Queda en tu historial.   → passwd ana (la pide sin mostrarla)
  ✘ passwd -l ana   y ana igual entra por ssh
    Bloquea la CONTRASEÑA, no la cuenta.   → usermod -s /usr/sbin/nologin o chage -E 1

Machete:

  useradd -m -s /bin/bash [-c TXT] [-G a,b] [-u UID] USR
  usermod -aG GRP USR · -G GRP (reemplaza) · -s SHELL · -L / -U
  passwd USR · chpasswd · passwd -S / -l / -u · chage -M -W -E · chage -l

Dónde leerlo:

  man useradd  →  /-m, --create-home   /-G, --groups
  man usermod  →  /-a, --append   /-L, --lock
  man chage · man passwd → /-S · man 5 shadow

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    lab_restaurar || return 1
    en_lab "groupadd ventas && groupadd soporte \
        && useradd -m -s /bin/bash -G ventas bruno && echo 'bruno:Bruno123!' | chpasswd \
        && useradd -m -s /bin/bash -G ventas,soporte carla \
        && useradd -m -s /bin/bash dario \
        && useradd -m -s /bin/bash viejo && echo 'cosas de viejo' > /home/viejo/notas.txt" >/dev/null 2>&1
}

_shadow() { en_lab "getent shadow '$1' | cut -d: -f$2" 2>/dev/null; }
_secundarios() { en_lab "id -nG '$1' 2>/dev/null | tr ' ' '\n' | grep -vx '$1' | sort | tr '\n' ' '" 2>/dev/null; }

# ── demos (corren adentro de lab, desde tu VM) ──────────────────────────────
DEMO_TIT[1]="los cuatro archivos y los valores por defecto"
DEMO_CMD[1]='lxc exec $LAB -- ls -l /etc/passwd /etc/shadow /etc/group /etc/gshadow
lxc exec $LAB -- useradd -D
lxc exec $LAB -- grep -E "^(UID_MIN|UID_MAX|SYS_UID_MAX|USERGROUPS_ENAB|PASS_MAX_DAYS)" /etc/login.defs'
DEMO_TXT[1]="passwd y group los lee cualquiera; shadow y gshadow, solo root (y el grupo shadow).
useradd -D muestra lo que usa si no le decís nada (la shell, el /etc/skel). login.defs, los
rangos de UID y si crea un grupo por persona."

DEMO_TIT[2]="por dentro: useradd con y sin -m, y lo que copia /etc/skel"
DEMO_CMD[2]='lxc exec $LAB -- bash -c "useradd demo1; useradd -m demo2; ls -d /home/demo*; ls -A /etc/skel; ls -A /home/demo2"
lxc exec $LAB -- bash -c "getent passwd demo1 demo2; userdel demo1; userdel -r demo2"'
DEMO_TXT[2]="demo1 no tiene home (ni carpeta, ni .bashrc); demo2 sí, con una copia de /etc/skel.
Las dos tienen /bin/sh de shell: es lo que dice useradd -D. Por eso, para personas, siempre
-m y -s /bin/bash."

DEMO_TIT[3]="el campo 2 de shadow: sin contraseña, con contraseña y bloqueada"
DEMO_CMD[3]='lxc exec $LAB -- bash -c "useradd -m demo3; getent shadow demo3 | cut -d: -f1,2"
lxc exec $LAB -- bash -c "echo demo3:Prueba123! | chpasswd; getent shadow demo3 | cut -c1-30"
lxc exec $LAB -- bash -c "passwd -l demo3 >/dev/null; getent shadow demo3 | cut -c1-30; passwd -S demo3; userdel -r demo3"'
DEMO_TXT[3]="Sin contraseña: '!'. Con contraseña: el hash (\$y\$ es yescrypt). Bloqueada: el MISMO hash
con un ! adelante, por eso desbloquear (passwd -u) devuelve la contraseña de antes.
passwd -S lo resume: P, L o NP."

# ── pasos (adentro de lab, como root) ───────────────────────────────────────
PASO_TXT[1]="Adentro de lab: creá la cuenta ana, CON su carpeta personal y con /bin/bash como shell."
PASO_AYUDA[1]="useradd, con una opción para el home y otra para la shell."
PASO_AYUDA2[1]="useradd sin opciones no crea el home y usa /bin/sh. -m crea /home/ana copiando /etc/skel;
-s elige la shell. La forma: useradd -m -s /bin/bash ana"
PASO_SOL[1]='useradd -m -s /bin/bash ana'
PASO_OK[1]="ana existe: una línea en /etc/passwd, otra en /etc/shadow (todavía con '!': sin contraseña),
un grupo ana en /etc/group y /home/ana con los archivos de /etc/skel.
Sin -m, la cuenta existiría igual, pero al entrar no tendría dónde estar."
verificar_1() {
    check_eq "ana tiene /bin/bash" /bin/bash "$(en_lab 'getent passwd ana | cut -d: -f7' 2>/dev/null)"
    if en_lab 'test -d /home/ana && test -e /home/ana/.bashrc' 2>/dev/null; then pass "ana tiene su carpeta personal (con lo de /etc/skel)"
    else fail "ana tiene su carpeta personal (con lo de /etc/skel)" "/home/ana con .bashrc" "no está"; fi
}

PASO_TXT[2]="Ponele una contraseña a ana (la que quieras)."
PASO_AYUDA[2]="passwd la pide dos veces; chpasswd la toma de la entrada."
PASO_AYUDA2[2]="passwd ana te la pide sin mostrarla. Para un script: echo 'ana:LaClave123!' | chpasswd
(pero queda en el historial). Después, el campo 2 de getent shadow ana es un hash."
PASO_SOL[2]="echo 'ana:Prueba123!' | chpasswd"
PASO_OK[2]="El '!' de shadow se convirtió en un hash (\$y\$…: yescrypt). La contraseña en sí no está en
ningún lado: al entrar, se calcula el hash de lo que tipeás y se compara.
passwd -S ana ahora dice P (tiene contraseña)."
verificar_2() { local h; h=$(_shadow ana 2); if [[ $h == \$* ]]; then pass "ana tiene contraseña (un hash en shadow)"; else fail "ana tiene contraseña (un hash en shadow)" "un hash que empieza con \$" "${h:-nada}"; fi; }

PASO_TXT[3]="carla está en ventas y en soporte. Pasó a soporte de tiempo completo: dejala SOLO en soporte."
PASO_AYUDA[3]="Acá sí sirve que -G reemplace. O sacarla de un grupo solo."
PASO_AYUDA2[3]="usermod -G soporte carla reemplaza la lista por 'soporte' (lo que querés ahora). Otra forma,
más precisa: gpasswd -d carla ventas (la saca de ventas y no toca nada más)."
PASO_SOL[3]='gpasswd -d carla ventas >/dev/null'
PASO_OK[3]="id carla: solo soporte (más su grupo primario, carla).
Las dos formas sirven: usermod -G reemplaza todo de una; gpasswd -d saca de un grupo solo
y es más seguro cuando la persona está en muchos."
verificar_3() { check_eq "carla está solo en soporte" "soporte " "$(_secundarios carla)"; }

PASO_TXT[4]="Hacé que la contraseña de ana venza cada 90 días, y que le avise 7 días antes."
PASO_AYUDA[4]="chage, con el máximo de días y el aviso."
PASO_AYUDA2[4]="chage -M DÍAS es el máximo (campo 5 de shadow); -W DÍAS, el aviso (campo 6). Se pueden juntar:
chage -M 90 -W 7 ana. chage -l ana los muestra."
PASO_SOL[4]='chage -M 90 -W 7 ana'
PASO_OK[4]="chage -l ana: Maximum 90, warning 7. Desde el último cambio, a los 83 días empieza a
avisar, y a los 90 la obliga a cambiarla al entrar.
Para todas las cuentas NUEVAS: PASS_MAX_DAYS y PASS_WARN_AGE en /etc/login.defs."
verificar_4() { check_eq "máximo 90 días, aviso 7" "90 7" "$(_shadow ana 5) $(_shadow ana 6)"; }

PASO_TXT[5]="dario ya no tiene que poder entrar al sistema, pero su cuenta tiene que seguir existiendo."
PASO_AYUDA[5]="Cambiale la shell por la que rechaza el ingreso."
PASO_AYUDA2[5]="La shell (campo 7) es lo que corre al entrar. /usr/sbin/nologin muestra un mensaje y corta.
usermod -s /usr/sbin/nologin dario"
PASO_SOL[5]='usermod -s /usr/sbin/nologin dario'
PASO_OK[5]="dario sigue existiendo (sus archivos, sus tareas de cron), pero no puede abrir una sesión: ni
con contraseña ni con ssh.
Es lo que se hace cuando alguien se va de la empresa y todavía hay que revisar sus cosas."
verificar_5() { check_eq "dario tiene nologin" /usr/sbin/nologin "$(en_lab 'getent passwd dario | cut -d: -f7' 2>/dev/null)"; }

cierre() {
    cat <<'EOF'
  1. ¿En qué archivos escribe useradd? ¿Qué agrega -m?
  2. ¿Qué diferencia hay entre usermod -G y usermod -aG?
  3. ¿Por qué passwd -l no alcanza para que alguien no entre?
EOF
}
