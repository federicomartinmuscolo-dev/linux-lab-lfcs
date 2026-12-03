# Lección del Aula · dueños con root, parte 1 de 2: chown y chgrp (sin desafío propio: lo desbloquea
# huerfanos). Versión 4 (cápsula). Adentro del contenedor lab. Parte 2: enlaces y huérfanos.
LECCION_ID=duenos
LECCION_VERSION=4
LECCION_LXD=1
LECCION_TITULO="Dueños con root 1/2: chown, chgrp y -R"
LECCION_ATOMO=
LECCION_MINUTOS=25
LECCION_COMANDOS="chown chgrp stat"
LECCION_INSTALAR="hacé primero la lección lxd (aula empezar lxd)"
LECCION_APRENDES='el dueño es un NÚMERO en el inodo, y solo root lo regala; chown USR · USR:GRP · :GRP · USR:; chown -R: la carpeta y todo lo de adentro; la carpeta de equipo: dueño, grupo y 2775; ls -n: los números de verdad'

# ── teoría ──────────────────────────────────────────────────────────────────
TEORIA_TIT[1]="El modelo: el dueño es un número en el inodo, y solo root lo regala"
teoria_1() {
    cat <<'EOF'
Cada archivo guarda en su inodo (lección de enlaces) dos números: el UID del DUEÑO y el GID
de su GRUPO. ls -l los traduce a nombres con /etc/passwd y /etc/group:

   -rw-r--r-- 1 ana web 1240 nov 27 10:00 index.html
                │   └── GID → 'web'
                └────── UID → 'ana'

Esos dos números deciden qué clase de permisos te toca (dueño, grupo u otros: lección de
permisos). Cambiarlos es cambiar QUIÉN puede qué.

Quién puede cambiar qué (y por qué):

                          el dueño             root
   chmod (los permisos)   sí, en lo suyo       sí, en todo
   chgrp (el grupo)       sí, pero solo a un   sí, a cualquier grupo
                          grupo en el que esté
   chown (el dueño)       NO                   sí

   ¿Por qué el dueño no puede regalar un archivo? Porque podría 'regalarle' a otra persona
   un archivo enorme (y llenarle la cuota), o hacer aparecer un programa con setuid de
   otro. Por eso chown a otro usuario es solo de root (en Linux: CAP_CHOWN).

En el Acto III viste chgrp como usuario común. Acá, adentro de lab, sos root: podés darle
cualquier archivo a cualquiera. Ese poder es justamente el que hay que usar con cuidado:
un chown -R mal tipeado en / deja el sistema sin arrancar.

Para entrar:   lxc exec lab -- bash        (y para ser ana:  su - ana)

Demo 1: ls -l, stat y los números de verdad (ls -n).
EOF
}

TEORIA_TIT[2]="chown y chgrp: la sintaxis completa"
teoria_2() {
    cat <<'EOF'
   chown ana archivo              el dueño
   chown ana:web archivo          dueño y grupo a la vez
   chown :web archivo             solo el grupo (= chgrp web archivo)
   chown ana: archivo             en GNU: dueño ana y, como grupo, el PRIMARIO de ana
   chgrp web archivo              solo el grupo
   chown 1001:2000 archivo        con números (sirve aunque la cuenta no exista)

   ⚠ Ubuntu 26.04 trae el chown de uutils (en Rust), y ahí 'chown ana:' NO cambia el grupo:
     deja el que tenía. El de GNU sí (está instalado como gnuchown). Para que funcione igual
     en cualquier sistema, escribí el grupo: chown ana:ana archivo. (Comprobá siempre con
     ls -l: es la diferencia entre lo que creés que hiciste y lo que hiciste.)

   -R          recursivo: la carpeta y TODO lo de adentro
   -v / -c     muestra qué cambió (-c: solo lo que cambió de verdad)
   --reference=OTRO   copiar el dueño y el grupo de OTRO archivo

   Comprobar:
      ls -l archivo · ls -ld carpeta      (-d: la carpeta misma, no lo de adentro)
      stat -c '%U:%G %a %n' archivo      dueño:grupo, permisos en octal y nombre

El combo de siempre para una carpeta de equipo (como en bits especiales, pero ahora el
dueño también lo elegís vos):

   chown -R ana:web /srv/web
   find /srv/web -type d -exec chmod 2775 {} +       carpetas: rwx para el grupo + setgid
   find /srv/web -type f -exec chmod 664 {} +        archivos: rw para el grupo

   ¿Por qué no chmod -R 2775 /srv/web? Porque les daría x (y setgid) también a los
   ARCHIVOS. Con find separás carpetas de archivos (o con chmod -R g+rwX, la X mayúscula).

Demos 2 y 3: chown en sus formas, y el combo de la carpeta de equipo.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ chown ana:web /srv/web   y lo de adentro sigue siendo de root
    Sin -R, solo la carpeta.
  ✘ chmod -R 2775 /srv/web   y los archivos quedaron ejecutables
    -R no distingue.   → find -type d / -type f, o chmod -R g+rwX
  ✘ chown -R www-data / srv/web      (un espacio de más)
    Le cambiaste el dueño a TODO el sistema. No hay deshacer: snapshot o reinstalar.
    → leé dos veces cualquier -R antes del Enter

Machete:

  chown USR ARCH · chown USR:GRP ARCH · chown :GRP ARCH · chgrp GRP ARCH
  chown -R … · -c (qué cambió) · stat -c '%U:%G %a %n' X · ls -ln (números)
  find D -type d -exec chmod 2775 {} + · find D -type f -exec chmod 664 {} +

Dónde leerlo:

  man chown  →  /-R, --recursive   ·   man chgrp

Con esto ya podés ir a los pasos: aula paso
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
}

_due() { en_lab "stat -c '%U:%G' $1" 2>/dev/null; }
_huerfanos() { en_lab "find / -xdev \\( -nouser -o -nogroup \\) 2>/dev/null | sort" 2>/dev/null; }

# ── demos ───────────────────────────────────────────────────────────────────
DEMO_TIT[1]="ls -l, stat y los números de verdad"
DEMO_CMD[1]='lxc exec $LAB -- ls -l /etc/passwd /home
lxc exec $LAB -- ls -ln /home
lxc exec $LAB -- stat -c "%U(%u):%G(%g) %a %n" /etc/shadow /home/ubuntu'
DEMO_TXT[1]="ls -l traduce los números a nombres; ls -n muestra los números que de verdad guarda el
inodo. stat da los dos (%U el nombre, %u el número), y los permisos en octal."

DEMO_TIT[2]="chown en sus formas"
DEMO_CMD[2]='lxc exec $LAB -- bash -c "touch /tmp/d1 /tmp/d2 /tmp/d3; chown ana /tmp/d1; chown ana:web /tmp/d2; chown :web /tmp/d3; ls -l /tmp/d1 /tmp/d2 /tmp/d3"
lxc exec $LAB -- bash -c "chown -c bruno: /tmp/d1 /tmp/d2; rm -f /tmp/d1 /tmp/d2 /tmp/d3"'
DEMO_TXT[2]="Solo el dueño, dueño y grupo, solo el grupo. Con bruno: (dos puntos y nada después), el
chown de uutils de Ubuntu 26.04 cambió el dueño pero NO el grupo (el de GNU le habría puesto
el primario de bruno). -c avisa qué cambió: mirá qué dice de verdad."

DEMO_TIT[3]="por dentro: el combo de la carpeta de equipo"
DEMO_UNO[3]=1
DEMO_CMD[3]='lxc exec $LAB -- bash -c "cp -r /srv/web /tmp/web-demo; chmod -R 2775 /tmp/web-demo; ls -l /tmp/web-demo/index.html; rm -rf /tmp/web-demo"
lxc exec $LAB -- bash -c "cp -r /srv/web /tmp/web-demo; find /tmp/web-demo -type d -exec chmod 2775 {} +; find /tmp/web-demo -type f -exec chmod 664 {} +; ls -l /tmp/web-demo/index.html; ls -ld /tmp/web-demo/css; rm -rf /tmp/web-demo"'
DEMO_TXT[3]="Con chmod -R 2775, el ARCHIVO index.html quedó -rwxrwsr-x: ejecutable y con setgid, que no
tiene sentido. Con find separando carpetas (2775) de archivos (664), cada uno quedó como
corresponde."

# ── pasos (adentro de lab, como root) ───────────────────────────────────────
PASO_TIPO[1]=respuesta
PASO_TXT[1]="Adentro de lab: ¿de quién es /srv/web/index.html? (el dueño)"
PASO_RESP[1]='root'
PASO_AYUDA[1]="ls -l o stat te lo dicen."
PASO_AYUDA2[1]="ls -l /srv/web/index.html: la tercera columna es el dueño, la cuarta el grupo. stat -c %U
da solo el dueño."
PASO_SOL[1]="stat -c %U /srv/web/index.html"
PASO_OK[1]="root: lo creó el escenario, que corre como root. Todo lo que crea root es de root.
Si la web la va a mantener ana, así no puede ni editarla: hay que dársela (paso 2).
stat -c '%U:%G' da dueño y grupo juntos, cómodo para comparar."

PASO_TXT[2]="Hacé que /srv/web/index.html sea de ana (solo el dueño)."
PASO_AYUDA[2]="chown con el nombre del nuevo dueño."
PASO_AYUDA2[2]="chown USUARIO ARCHIVO cambia el dueño (el grupo queda como estaba). Solo root puede hacerlo.
chown ana /srv/web/index.html"
PASO_SOL[2]='chown ana /srv/web/index.html'
PASO_OK[2]="index.html es de ana (el grupo sigue siendo root). Ahora ana puede editarlo y cambiarle
los permisos.
Como ana (su - ana), un chown bruno sobre ese archivo daría Operation not permitted: lo
vas a comprobar en la parte 2."
verificar_2() { check_eq "/srv/web/index.html es de ana" ana "$(en_lab 'stat -c %U /srv/web/index.html')"; }

PASO_TXT[3]="Ahora toda la web: que /srv/web y TODO lo de adentro sea de ana y del grupo web."
PASO_AYUDA[3]="chown con dueño:grupo, y recursivo."
PASO_AYUDA2[3]="chown USUARIO:GRUPO cambia los dos; -R lo aplica a la carpeta y a todo lo de adentro.
chown -R ana:web /srv/web"
PASO_SOL[3]='chown -R ana:web /srv/web'
PASO_OK[3]="Todo /srv/web es ana:web: la carpeta, las subcarpetas y los archivos. El enlace actual
también (chown -R cambia el enlace mismo, sin seguirlo).
Sin -R, solo /srv/web habría cambiado: lo de adentro seguía siendo de root."
verificar_3() {
    local n; n=$(en_lab "find /srv/web ! -user ana -o ! -group web | wc -l" 2>/dev/null)
    check_eq "todo /srv/web es ana:web" 0 "$n"
}

PASO_TXT[4]="Dale la carpeta /srv/compartida al grupo web, sin cambiar su dueño."
PASO_AYUDA[4]="Solo el grupo: chgrp, o chown con los dos puntos adelante."
PASO_AYUDA2[4]="chgrp GRUPO CARPETA cambia solo el grupo. chown :GRUPO CARPETA hace lo mismo (sin nada antes
de los dos puntos, el dueño no cambia)."
PASO_SOL[4]='chgrp web /srv/compartida'
PASO_OK[4]="/srv/compartida es root:web. Es lo de siempre para una carpeta de equipo: el dueño puede
seguir siendo root, y el grupo da el acceso.
chown :web /srv/compartida era lo mismo."
verificar_4() { check_eq "/srv/compartida es de root y del grupo web" root:web "$(_due /srv/compartida)"; }

PASO_TXT[5]="Dejá los permisos de /srv/web como en una carpeta de equipo: todas las carpetas en 2775 y
todos los archivos en 664 (sin tocar el enlace)."
PASO_AYUDA[5]="Hay que distinguir carpetas de archivos: chmod -R no lo hace."
PASO_AYUDA2[5]="find /srv/web -type d -exec chmod 2775 {} +  para las carpetas, y lo mismo con -type f y 664
para los archivos. (-type f no incluye enlaces: el enlace no se toca.)"
PASO_SOL[5]='find /srv/web -type d -exec chmod 2775 {} + ; find /srv/web -type f -exec chmod 664 {} +'
PASO_OK[5]="Carpetas drwxrwsr-x (2775: el setgid hace que lo nuevo nazca del grupo web) y archivos
-rw-rw-r-- (664).
Con chmod -R 2775 los archivos habrían quedado ejecutables y con setgid (la demo 3)."
verificar_5() {
    check_eq "todas las carpetas en 2775" 0 "$(en_lab "find /srv/web -type d ! -perm 2775 | wc -l" 2>/dev/null)"
    check_eq "todos los archivos en 664" 0 "$(en_lab "find /srv/web -type f ! -perm 664 | wc -l" 2>/dev/null)"
}

cierre() {
    cat <<'EOF'
  1. ¿Por qué solo root puede cambiar el dueño de un archivo?
  2. ¿Qué cambia cada forma de chown: USR, USR:GRP, :GRP?
  3. ¿Por qué chmod -R 2775 está mal para una carpeta con archivos adentro?
EOF
}
