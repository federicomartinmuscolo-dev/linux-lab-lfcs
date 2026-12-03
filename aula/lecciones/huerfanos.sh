# Lección del Aula · dueños con root, parte 2 de 2: enlaces y archivos huérfanos (desbloquea
# "duenos"). Versión 4 (cápsula). Cierra la serie duenos → huerfanos. Adentro del contenedor lab.
LECCION_ID=huerfanos
LECCION_VERSION=4
LECCION_LXD=1
LECCION_TITULO="Dueños con root 2/2: chown en enlaces, y los archivos huérfanos"
LECCION_ATOMO=duenos
LECCION_MINUTOS=20
LECCION_COMANDOS="chown find su"
LECCION_INSTALAR="hacé primero la lección lxd (aula empezar lxd)"
LECCION_APRENDES='chown en un enlace cambia el DESTINO, y -h cambia el enlace; un usuario común no puede regalar sus archivos; un huérfano: un archivo cuyo dueño ya no existe (ls muestra el número); find -nouser y -nogroup los encuentra'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: chown y los enlaces simbólicos, ¿al enlace o al destino?"
teoria_1() {
    cat <<'EOF'
Un enlace simbólico es un archivo chiquito con una RUTA adentro (lección de enlaces). Tiene
su propio dueño, pero casi nunca importa: los permisos que valen son los del destino.

   chown bruno actual            cambia el dueño del DESTINO (sigue el enlace)
   chown -h bruno actual         cambia el dueño del ENLACE mismo (no lo sigue)

   Con -R, por defecto chown NO entra a las carpetas a las que apuntan los enlaces que
   encuentra (es -P). Con -L sí las sigue: ⚠ un enlace a / y -R -L te cambia todo el
   sistema. Por eso -R solo, sin -L.

   ¿Cuándo importa el dueño del enlace? En carpetas con sticky bit (como /tmp): ahí el
   kernel no deja seguir un enlace si su dueño no es el mismo que el de la carpeta o el de
   quien lo sigue (fs.protected_symlinks). Es una protección contra ataques.

Demo 1: chown con y sin -h sobre un enlace.
EOF
}

TEORIA_TIT[2]="Archivos huérfanos: cuando el dueño ya no existe"
teoria_2() {
    cat <<'EOF'
Si borrás una cuenta con userdel (sin -r), o sus archivos estaban fuera de su home, esos
archivos siguen ahí con el UID de una cuenta que ya no existe: ls -l muestra el NÚMERO.

   -rw-r--r-- 1 1005 1005  300 nov 20 informe.txt      ← nadie con UID 1005

   El peligro: si mañana creás una cuenta nueva y recibe el UID 1005, HEREDA todos esos
   archivos. Por eso en una auditoría se buscan:

   find / -xdev -nouser               archivos sin dueño existente
   find / -xdev -nogroup              sin grupo existente
   find / -xdev \( -nouser -o -nogroup \) -ls     las dos cosas, con detalle

   -xdev: no cruzar a otros sistemas de archivos (lección de la FHS: /proc, /sys…).
   Sin -xdev, find entra también a /proc y a los discos montados: tarda mucho más y muestra
   cosas que no te interesan.

   Qué hacer con ellos: dárselos a alguien (chown bruno …), archivarlos, o borrarlos. Y
   para que no vuelva a pasar: antes de userdel, find / -xdev -user CUENTA.

   Y al revés: find / -xdev -user ana     todo lo de ana, en cualquier lado.

Demo 2: crear un huérfano a propósito y encontrarlo.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
Los errores que más aparecen, y POR QUÉ pasan:

  ✘ chown bruno archivo   como usuario común   →  Operation not permitted
    Regalar archivos es solo de root.

  ✘ chown -R ana:web /srv/web   y no cambió lo de adentro de /srv/web/actual
    actual es un enlace a otra carpeta: -R no lo sigue (está bien así).

  ✘ chmod -R 2775 /srv/web   y los archivos quedaron ejecutables
    -R no distingue.   → find -type d / -type f, o chmod -R g+rwX

  ✘ chown ana:web /srv/web   y lo de adentro sigue siendo de root
    Sin -R, solo la carpeta.

  ✘ chown -R www-data / srv/web      (un espacio de más)
    Le cambiaste el dueño a TODO el sistema. No hay deshacer: snapshot o reinstalar.
    → leé dos veces cualquier -R antes del Enter

  ✘ ls -l muestra un número en vez de un nombre
    Archivo huérfano.   → find -nouser, y chown

  ✘ chown -R bruno: carpeta   y el grupo quedó como estaba (o UNKNOWN)
    El chown de uutils ignora el grupo vacío.   → chown -R bruno:bruno carpeta

  ✘ chgrp web archivo   como usuario común   →  Operation not permitted
    Solo podés pasarlo a un grupo en el que ESTÉS.   → id (¿estás en web?)

Machete:

  chown USR ARCH · chown USR:GRP ARCH · chown :GRP ARCH · chown USR: ARCH · chgrp GRP ARCH
  chown -R … · -h (el enlace) · -c (qué cambió) · --reference=OTRO
  stat -c '%U:%G %a %n' X · ls -ln (números)
  find D -type d -exec chmod 2775 {} + · find D -type f -exec chmod 664 {} + · chmod -R g+rwX
  find / -xdev -nouser · -nogroup · -user USR · -group GRP

Dónde leerlo:

  man chown  →  /-h, --no-dereference   /-R, --recursive   (y la sección de -H -L -P)
  man chgrp · man find → /-nouser   /-xdev
  man 7 capabilities → /CAP_CHOWN   (por qué solo root)

Con esto ya podés ir a los pasos: aula paso   (y entrá a lab: lxc exec lab -- bash)
EOF
}

preparar() {
    lab_restaurar || return 1
    en_lab "groupadd web && useradd -m -s /bin/bash -G web ana && useradd -m -s /bin/bash bruno
        mkdir -p /srv/web/css /srv/web/img /srv/compartida /srv/viejo
        echo '<h1>hola</h1>' > /srv/web/index.html; echo 'body{}' > /srv/web/css/estilo.css; echo png > /srv/web/img/logo.png
        ln -s index.html /srv/web/actual
        echo 'informe de ana' > /home/ana/informe.txt && chown ana:ana /home/ana/informe.txt
        useradd -u 4321 -M -s /usr/sbin/nologin temporal
        echo uno > /srv/viejo/a.txt; echo dos > /srv/viejo/b.txt; mkdir /srv/viejo/sub; echo tres > /srv/viejo/sub/c.txt
        chown -R temporal:temporal /srv/viejo && userdel temporal" >/dev/null 2>&1
    en_lab "chown -R ana:web /srv/web" >/dev/null 2>&1   # como quedó al final de la parte 1
}

_due() { en_lab "stat -c '%U:%G' $1" 2>/dev/null; }
_huerfanos() { en_lab "find / -xdev \\( -nouser -o -nogroup \\) 2>/dev/null | sort" 2>/dev/null; }

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="chown con y sin -h sobre un enlace"
DEMO_CMD[1]='lxc exec $LAB -- bash -c "cd /tmp; echo x > dest; ln -sf dest enl; chown bruno enl; ls -l dest enl"
lxc exec $LAB -- bash -c "cd /tmp; chown root dest; chown -h bruno enl; ls -l dest enl; rm -f dest enl"'
DEMO_TXT[1]="Sin -h, chown siguió el enlace y le cambió el dueño al DESTINO (dest pasó a bruno; enl,
no). Con -h cambió el ENLACE mismo, y dest quedó como estaba."

DEMO_TIT[2]="crear un huérfano a propósito y encontrarlo"
DEMO_CMD[2]='lxc exec $LAB -- bash -c "useradd -M fantasma; touch /tmp/del-fantasma; chown fantasma /tmp/del-fantasma; userdel fantasma; ls -l /tmp/del-fantasma"
lxc exec $LAB -- bash -c "find / -xdev -nouser 2>/dev/null | head; rm -f /tmp/del-fantasma"'
DEMO_TXT[2]="Después del userdel, el archivo muestra un número en vez de un nombre: es huérfano.
find -nouser lo encuentra (y también lo de /srv/viejo, del escenario de esta lección)."

# ── pasos (adentro de lab, como root) ───────────────────────────────────────

PASO_TXT[1]="El enlace /srv/web/actual apunta a index.html. Hacé que el ENLACE sea de bruno, sin cambiar
el dueño de index.html."
PASO_AYUDA[1]="chown sigue los enlaces, salvo que le digas que no."
PASO_AYUDA2[1]="chown bruno /srv/web/actual cambiaría el dueño de index.html (el destino). Con -h
(no-dereference) cambia el enlace mismo: chown -h bruno /srv/web/actual"
PASO_SOL[1]='chown -h bruno /srv/web/actual'
PASO_OK[1]="ls -l /srv/web muestra actual de bruno, e index.html sigue siendo de ana.
Sin -h, le habrías regalado index.html a bruno sin querer.
El dueño de un enlace casi nunca importa, salvo en carpetas con sticky bit como /tmp."
verificar_1() {
    check_eq "el enlace actual es de bruno" bruno "$(en_lab 'stat -c %U /srv/web/actual')"
    check_eq "index.html sigue siendo de ana" ana "$(en_lab 'stat -L -c %U /srv/web/actual')"
}

PASO_TIPO[2]=respuesta
PASO_TXT[2]="Entrá como ana (su - ana) e intentá chown bruno /home/ana/informe.txt. ¿Pudo? (si o no)"
PASO_RESP[2]='no'
PASO_AYUDA[2]="El archivo es de ana. ¿Alcanza con ser el dueño para regalarlo?"
PASO_AYUDA2[2]="su - ana te da una shell de ana. chown a otro usuario necesita la capacidad CAP_CHOWN, que
tiene root y nadie más. exit para volver a root."
PASO_SOL[2]="su - ana -c 'chown bruno /home/ana/informe.txt' >/dev/null 2>&1 && echo si || echo no"
PASO_OK[2]="No: Operation not permitted, aunque el archivo es de ana. Regalar archivos es de root.
Lo que ana SÍ puede: chmod sobre lo suyo, y chgrp a un grupo en el que esté (chgrp web
informe.txt, porque ana está en web)."

PASO_TXT[3]="Guardá en /root/huerfanos.txt (adentro de lab) la lista de archivos y carpetas que no tienen
dueño o grupo existente, buscando en todo el sistema de archivos de / (sin cruzar a otros)."
PASO_AYUDA[3]="find tiene condiciones para 'sin dueño' y 'sin grupo', y una para no cruzar de sistema de
archivos."
PASO_AYUDA2[3]="find / -xdev -nouser encuentra lo que tiene un UID sin cuenta; -nogroup, un GID sin grupo.
Juntas con -o, entre paréntesis escapados: find / -xdev \\( -nouser -o -nogroup \\) 2>/dev/null
y la salida a /root/huerfanos.txt."
PASO_SOL[3]="find / -xdev \\( -nouser -o -nogroup \\) 2>/dev/null | sort > /root/huerfanos.txt"
PASO_OK[3]="Ahí está /srv/viejo con todo lo de adentro: eran de 'temporal', una cuenta que se borró sin
-r y sin buscar sus archivos.
Si mañana creás una cuenta que recibe ese UID, hereda todo eso. Por eso se buscan."
verificar_3() {
    local esp enc; esp=$(_huerfanos); enc=$(en_lab "sort /root/huerfanos.txt" 2>/dev/null)
    check_conjunto_txt "/root/huerfanos.txt tiene los archivos sin dueño o sin grupo" "$enc" "$esp"
}

PASO_TXT[4]="Dale todo /srv/viejo a bruno (dueño y grupo bruno), para que no quede nada huérfano."
PASO_AYUDA[4]="Como con la web en la parte 1: chown -R, con dueño y grupo."
PASO_AYUDA2[4]="chown -R bruno:bruno /srv/viejo. Ojo con chown -R bruno: (sin el grupo): en Ubuntu 26.04
(uutils) no cambia el grupo, y el grupo de esos archivos también es huérfano."
PASO_SOL[4]='chown -R bruno:bruno /srv/viejo'
PASO_OK[4]="find / -xdev \\( -nouser -o -nogroup \\) ya no encuentra nada: /srv/viejo es bruno:bruno.
Si probaste con 'bruno:', viste que el grupo quedó UNKNOWN: el chown de uutils no completa
el grupo vacío (el de GNU, gnuchown, sí). Por eso conviene escribirlo siempre.
En una empresa, lo normal es dárselo al jefe del que se fue, o archivarlo y borrarlo."
verificar_4() {
    check_eq "no queda nada huérfano" "" "$(_huerfanos)"
    check_eq "/srv/viejo es de bruno" bruno:bruno "$(_due /srv/viejo/sub/c.txt)"
}

cierre() {
    cat <<'EOF'
  1. ¿Qué cambia chown sobre un enlace simbólico, con y sin -h?
  2. ¿Qué es un archivo huérfano? ¿Cómo aparece uno?
  3. ¿Cómo encontrás todos los huérfanos de un sistema?
EOF
}
