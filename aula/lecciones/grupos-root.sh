# Lección del Aula · cuentas con root, parte 2 de 2: grupos, cuentas de sistema y borrar (desbloquea
# "cuentas"). Versión 4 (cápsula). Cierra la serie cuentas → grupos-root. Adentro del contenedor lab.
LECCION_ID=grupos-root
LECCION_VERSION=4
LECCION_LXD=1
LECCION_TITULO="Cuentas con root 2/2: grupos, cuentas de sistema y borrar"
LECCION_ATOMO=cuentas
LECCION_MINUTOS=20
LECCION_COMANDOS="groupadd gpasswd userdel"
LECCION_INSTALAR="hacé primero la lección lxd (aula empezar lxd)"
LECCION_APRENDES='groupadd -g GID; sumar a un grupo: usermod -aG o gpasswd -a; userdel -r borra la cuenta y su home; una cuenta de sistema: useradd -r, sin home y con nologin; useradd -D y /etc/login.defs'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: grupos, cuentas de sistema y borrar"
teoria_1() {
    cat <<'EOF'
   groupadd devs                 un grupo (GID siguiente libre)
   groupadd -g 2000 devs         con GID elegido      groupadd -r svc   de sistema
   groupmod -n nuevo viejo       renombrar            groupdel devs     borrar (si no es
                                                      el primario de nadie)
   gpasswd -a bruno devs         sumar a bruno        gpasswd -d bruno devs   sacarlo
   gpasswd -M ana,bruno devs     la lista ENTERA de miembros (reemplaza)

   Sumar a alguien: usermod -aG devs bruno  =  gpasswd -a bruno devs  (los dos sirven).
   Sacarlo de UNO solo: gpasswd -d (con usermod habría que reescribir la lista).

Cuentas de SISTEMA, para servicios (no para personas):

   useradd -r -s /usr/sbin/nologin -d /var/lib/backup -M svc-backup
      -r        UID < 1000 (SYS_UID_MIN..SYS_UID_MAX de login.defs)
      -s nologin  nadie entra con ella      -M  no crear home   (-d: dónde 'vive' igual)

   Así corren www-data o sshd (el servidor de la lección de ssh): su identidad, y sin entrar.

Borrar:

   userdel bruno         saca la cuenta, DEJA /home/bruno y sus archivos (que quedan con
                         un UID sin nombre: 'huérfanos', lección de dueños)
   userdel -r bruno      saca también el home y su casilla de correo
   ⚠ antes, fijate qué procesos tiene (pgrep -u bruno) y qué archivos fuera de su home
     (find / -xdev -user bruno): userdel -r no los busca.

Demo 1: gpasswd, y una cuenta de sistema. Demo 2: los cuatro archivos, otra vez.
EOF
}

TEORIA_TIT[2]="Errores típicos, machete y dónde leerlo"
teoria_2() {
    cat <<'EOF'
Los errores que más aparecen, y POR QUÉ pasan:

  ✘ useradd ana   y ana no tiene home, y su shell es /bin/sh
    useradd hace lo mínimo.   → useradd -m -s /bin/bash ana

  ✘ usermod -G devs bruno   y bruno salió de todos sus otros grupos
    -G reemplaza.   → usermod -aG devs bruno  (o gpasswd -a bruno devs)

  ✘ useradd -G devs ana   y 'group devs does not exist'
    Primero el grupo.   → groupadd devs

  ✘ 'user ana is currently used by process 1234'   al borrar o renombrar
    Tiene algo corriendo.   → pkill -u ana (o esperar), y después userdel

  ✘ nano /etc/passwd   y un : de menos deja una cuenta rota (o a todos sin entrar)
    → los comandos, o vipw

  ✘ echo 'ana:clave' | chpasswd   en un servidor compartido
    Queda en tu historial.   → passwd ana (la pide sin mostrarla)

  ✘ passwd -l ana   y ana igual entra por ssh
    Bloquea la CONTRASEÑA, no la cuenta.   → usermod -s /usr/sbin/nologin o chage -E 1

Machete:

  useradd -m -s /bin/bash [-c TXT] [-G a,b] [-u UID] USR · useradd -r -s /usr/sbin/nologin -M SVC
  usermod -aG GRP USR · -G GRP (reemplaza) · -s SHELL · -L / -U · -l NUEVO · -e FECHA
  passwd USR · chpasswd · passwd -S / -l / -u / -e · chage -M -m -W -E -d · chage -l
  groupadd [-g GID] [-r] GRP · groupmod -n · groupdel · gpasswd -a / -d / -M
  userdel [-r] USR · id · getent passwd/group · useradd -D · /etc/skel · /etc/login.defs

Dónde leerlo:

  man useradd  →  /-m, --create-home   /-r, --system   /-G, --groups
  man usermod  →  /-a, --append   /-L, --lock
  man chage · man passwd → /-S · man gpasswd · man userdel → /-r
  man 5 shadow · man login.defs → /SYS_UID_MIN

Con esto ya podés ir a los pasos: aula paso   (y entrá a lab: lxc exec lab -- bash)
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
DEMO_TIT[2]="los cuatro archivos y los valores por defecto"
DEMO_CMD[2]='lxc exec $LAB -- ls -l /etc/passwd /etc/shadow /etc/group /etc/gshadow
lxc exec $LAB -- useradd -D
lxc exec $LAB -- grep -E "^(UID_MIN|UID_MAX|SYS_UID_MAX|USERGROUPS_ENAB|PASS_MAX_DAYS)" /etc/login.defs'
DEMO_TXT[2]="passwd y group los lee cualquiera; shadow y gshadow, solo root (y el grupo shadow).
useradd -D muestra lo que usa si no le decís nada (la shell, el /etc/skel). login.defs, los
rangos de UID y si crea un grupo por persona."

DEMO_TIT[1]="gpasswd, y una cuenta de sistema"
DEMO_CMD[1]='lxc exec $LAB -- bash -c "groupadd demo-g; gpasswd -a dario demo-g; getent group demo-g; gpasswd -d dario demo-g; getent group demo-g; groupdel demo-g"
lxc exec $LAB -- bash -c "useradd -r -s /usr/sbin/nologin -M svc-demo; getent passwd svc-demo; ls -d /home/svc-demo 2>&1; userdel svc-demo"'
DEMO_TXT[1]="gpasswd -a y -d suman y sacan a una persona de un grupo, sin tocar los demás. La cuenta de
sistema recibió un UID menor que 1000, nologin, y no tiene home: así corren los servicios."

# ── pasos (adentro de lab, como root) ───────────────────────────────────────

PASO_TXT[1]="Creá el grupo devs con el GID 2000."
PASO_AYUDA[1]="groupadd, con la opción del número."
PASO_AYUDA2[1]="groupadd NOMBRE usa el siguiente GID libre; -g lo elige: groupadd -g 2000 devs. Sirve para que
un grupo tenga el MISMO número en varias máquinas (por ejemplo, con carpetas compartidas por red)."
PASO_SOL[1]='groupadd -g 2000 devs'
PASO_OK[1]="getent group devs → devs:x:2000: (todavía sin miembros).
Elegir el GID importa cuando hay archivos compartidos entre máquinas: lo que viaja es el
número, y en cada máquina tiene que significar el mismo grupo."
verificar_1() { check_eq "devs existe con el GID 2000" 2000 "$(en_lab 'getent group devs | cut -d: -f3' 2>/dev/null)"; }

PASO_TXT[2]="bruno está en el grupo ventas. Sumalo también a devs, sin sacarlo de ventas."
PASO_AYUDA[2]="usermod, con -G y la opción que suma (o gpasswd)."
PASO_AYUDA2[2]="usermod -G sola REEMPLAZA la lista de secundarios (bruno saldría de ventas). Con -a, suma:
usermod -aG devs bruno. O: gpasswd -a bruno devs."
PASO_SOL[2]='usermod -aG devs bruno'
PASO_OK[2]="id bruno: ventas y devs. Con usermod -G devs bruno (sin -a), habría quedado solo en devs.
Si bruno estuviera conectado, el grupo nuevo le valdría recién al volver a entrar (o con
newgrp devs)."
verificar_2() { check_eq "bruno está en devs y en ventas" "devs ventas " "$(_secundarios bruno)"; }

PASO_TXT[3]="Borrá la cuenta viejo JUNTO con su carpeta personal."
PASO_AYUDA[3]="userdel, con la opción que también saca el home."
PASO_AYUDA2[3]="userdel viejo saca la cuenta pero deja /home/viejo (con dueño 'huérfano'). userdel -r viejo
saca también el home."
PASO_SOL[3]='userdel -r viejo 2>/dev/null'
PASO_OK[3]="viejo ya no está en passwd, shadow ni group, y /home/viejo desapareció.
Sin -r, /home/viejo habría quedado con dueño 'un número sin nombre': cualquier cuenta nueva
que recibiera ese UID heredaría sus archivos. Antes de borrar, find / -xdev -user viejo."
verificar_3() {
    check_eq "viejo ya no existe" "" "$(en_lab 'getent passwd viejo' 2>/dev/null)"
    if en_lab 'test -e /home/viejo' 2>/dev/null; then fail "/home/viejo ya no está" "borrado" "sigue ahí"; else pass "/home/viejo ya no está"; fi
}

PASO_TXT[4]="Creá la cuenta de sistema svc-backup para un servicio: UID de sistema, sin poder entrar y
SIN carpeta en /home."
PASO_AYUDA[4]="useradd tiene una opción de 'cuenta de sistema'; y otra para no crear el home."
PASO_AYUDA2[4]="useradd -r da un UID menor que 1000. -s /usr/sbin/nologin para que nadie entre. -M para
no crear home. La forma: useradd -r -s /usr/sbin/nologin -M svc-backup"
PASO_SOL[4]='useradd -r -s /usr/sbin/nologin -M svc-backup'
PASO_OK[4]="svc-backup tiene un UID de sistema (menor que 1000), nologin y no tiene /home.
El servicio de respaldo correría con esa identidad: si alguien lo explota, no es root y no
puede entrar como persona. Así están www-data, sshd o postgres."
verificar_4() {
    local u; u=$(en_lab 'id -u svc-backup' 2>/dev/null)
    if [ -n "$u" ] && (( u < 1000 )); then pass "svc-backup tiene UID de sistema ($u)"; else fail "svc-backup tiene UID de sistema" "menor que 1000" "${u:-no existe}"; fi
    check_eq "svc-backup no puede entrar" /usr/sbin/nologin "$(en_lab 'getent passwd svc-backup | cut -d: -f7' 2>/dev/null)"
    if en_lab 'test -e /home/svc-backup' 2>/dev/null; then fail "svc-backup no tiene carpeta en /home" "sin /home/svc-backup" "existe"; else pass "svc-backup no tiene carpeta en /home"; fi
}

cierre() {
    cat <<'EOF'
  1. ¿Qué diferencia hay entre usermod -aG y gpasswd -a?
  2. ¿Qué hace userdel sin -r? ¿Qué queda?
  3. ¿Qué tiene de distinto una cuenta de sistema?
EOF
}
