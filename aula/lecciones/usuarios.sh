# Lección del Aula · usuarios y grupos, parte 1 de 2: los archivos de la identidad (sin desafío
# propio: lo desbloquea usuarios-cambios). Versión 4 (cápsula). Se practica con copias de otra
# máquina (passwd.txt, shadow.txt, group.txt). Parte 2: contraseñas que vencen y crear cuentas.
LECCION_ID=usuarios
LECCION_VERSION=4
LECCION_TITULO="Usuarios y grupos 1/2: /etc/passwd, /etc/shadow, /etc/group y getent"
LECCION_ATOMO=
LECCION_MINUTOS=25
LECCION_COMANDOS="getent id awk"
# "passwd" aparece en el patrón de un grep del demo 2 (no es el comando passwd: el control lo
# confunde); el comando tiene su lección con root
LECCION_ADELANTA="passwd"
LECCION_APRENDES='una cuenta es una línea de /etc/passwd, con 7 campos; UID menor que 1000: cuentas de sistema; la shell nologin no deja entrar; la contraseña está en /etc/shadow, que solo lee root; /etc/group y getent'

# ── teoría ──────────────────────────────────────────────────────────────────
TEORIA_TIT[1]="El modelo: una cuenta es una línea en /etc/passwd"
teoria_1() {
    cat <<'EOF'
Para el kernel no existen 'ana' ni 'alumno': existen NÚMEROS. Cada proceso lleva un UID
(user id) y una lista de GIDs (group ids), y cada archivo guarda el UID y el GID de su
dueño (lección de umask y grupos). Los nombres son una traducción que vive en archivos
de texto, y el más importante es /etc/passwd: una línea por cuenta, siete campos
separados por dos puntos.

   ana:x:1000:1000:Ana Pérez:/home/ana:/bin/bash
    │  │  │    │      │         │          └─ 7 shell: el programa que corre al entrar
    │  │  │    │      │         └──────────── 6 home: el directorio personal
    │  │  │    │      └────────────────────── 5 comentario (GECOS): nombre completo
    │  │  │    └───────────────────────────── 4 GID del grupo PRIMARIO
    │  │  └────────────────────────────────── 3 UID
    │  └───────────────────────────────────── 2 'x': la contraseña está en /etc/shadow
    └──────────────────────────────────────── 1 nombre de usuario

Todos pueden LEER /etc/passwd (ls -l: -rw-r--r--): programas como ls lo usan para
mostrar nombres en vez de números. Por eso la contraseña NO está acá (parte 2).

Los UID tienen rangos, por convención (/etc/login.defs):

   0            root: el superusuario. Para el kernel, 'root' es UID 0, se llame como se
                llame. Por eso una segunda cuenta con UID 0 es una alarma de seguridad.
   1 – 999      cuentas de SISTEMA: daemon, www-data, sshd (la del servidor de la lección de ssh)…
   1000 en más  cuentas de PERSONAS (UID_MIN en /etc/login.defs).
   65534        nobody: el 'nadie', para lo que no debe tener ningún permiso.

El campo 7 decide si se puede entrar: las cuentas de sistema tienen /usr/sbin/nologin
(o /bin/false), que rechaza el ingreso. Una persona con nologin es una cuenta cerrada
para entrar, aunque siga existiendo (sus archivos, sus procesos de cron…).

Y el home no siempre está en /home: es lo que diga el campo 6.

Demo 1: tu línea, y las cuentas de sistema de esta máquina.
EOF
}

TEORIA_TIT[2]="shadow, group y getent: el resto de la identidad"
teoria_2() {
    cat <<'EOF'
/etc/shadow guarda las contraseñas (el hash, no el texto) y su vencimiento. Solo lo lee
root (-rw-r----- root shadow): por eso passwd tiene setuid (lección de bits especiales).

   ana:$6$Xy3…$9fQ…:20410:0:90:7:::
    │      │          │   │ │  └─ 6 días de AVISO antes de que venza
    │      │          │   │ └──── 5 MÁXIMO de días que dura (99999: nunca vence)
    │      │          │   └────── 4 MÍNIMO de días entre cambios
    │      │          └────────── 3 último cambio (en días desde el 1/1/1970)
    │      └───────────────────── 2 el hash ($6$ = SHA-512, $y$ = yescrypt)
    └──────────────────────────── 1 nombre
   (7 días de gracia después de vencer · 8 fecha en que vence la CUENTA · 9 reservado)

   El campo 2 dice mucho:
      un hash          tiene contraseña
      ! adelante       BLOQUEADA (usermod -L, en la parte 2, agrega el !; el hash queda atrás)
      ! o * solos      sin contraseña con la que se pueda entrar (lo normal en cuentas de
                       sistema; en Ubuntu, también en una persona creada sin contraseña)
      vacío            ¡sin contraseña! entra cualquiera: una alarma

/etc/group: una línea por grupo, cuatro campos.

   devs:x:1500:ana,bruno
    │   │  │     └─ los miembros SECUNDARIOS, separados por coma
    │   │  └─────── GID
    │   └────────── la contraseña del grupo (en /etc/gshadow, casi nunca se usa)
    └────────────── nombre

   El grupo PRIMARIO de alguien no aparece en esa lista: sale del campo 4 de passwd.

getent: preguntar como pregunta el sistema.

   getent passwd ana         la línea de ana       getent group devs   la de devs
   getent passwd             todas las cuentas

   ¿Por qué no grep ana /etc/passwd? Porque las cuentas pueden venir de otro lado: un
   servidor LDAP, Active Directory, systemd. El sistema las busca según
   /etc/nsswitch.conf, y getent pregunta por el mismo camino. grep solo ve el archivo.
   (Y grep ana también encontraría 'mariana'.)

   id ana   →  uid=1000(ana) gid=1000(ana) groups=1000(ana),4(adm),1500(devs)

Demos 2 y 3: getent contra grep, y id de otras cuentas.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ buscar la contraseña en /etc/passwd
    La x del campo 2 dice 'está en /etc/shadow'.
  ✘ grep usuario /etc/passwd   para saber si existe
    Si las cuentas vienen de otro lado (LDAP), grep no las ve.   → getent passwd usuario
  ✘ creer que nologin borra la cuenta
    La cuenta existe (es dueña de archivos, corre servicios): solo no puede entrar.

Machete:

  usuario:x:UID:GID:descripción:home:shell       los 7 campos de /etc/passwd
  usuario:$hash:último-cambio:min:max:aviso:…     /etc/shadow (! o * = no entra)
  grupo:x:GID:miembros                             /etc/group
  getent passwd X · getent group X · id X

Dónde leerlo:

  man 5 passwd · man 5 shadow · man 5 group · man getent

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    cat > passwd.txt <<'EOF'
root:x:0:0:root:/root:/bin/bash
daemon:x:1:1:daemon:/usr/sbin:/usr/sbin/nologin
bin:x:2:2:bin:/bin:/usr/sbin/nologin
www-data:x:33:33:www-data:/var/www:/usr/sbin/nologin
backup:x:34:34:backup:/var/backups:/usr/sbin/nologin
sshd:x:105:65534::/run/sshd:/usr/sbin/nologin
nobody:x:65534:65534:nobody:/nonexistent:/usr/sbin/nologin
ana:x:1000:1000:Ana Pérez:/home/ana:/bin/bash
bruno:x:1001:1001:Bruno Díaz:/home/bruno:/bin/zsh
carla:x:1002:1002:Carla Ruiz:/home/carla:/usr/sbin/nologin
dario:x:1003:100::/srv/dario:/bin/bash
EOF
    cat > shadow.txt <<'EOF'
root:*:20400:0:99999:7:::
daemon:*:20400:0:99999:7:::
ana:$6$Xy3kQ$9fQhB2lW0c1v8yQ4eT7uNw:20410:0:90:7:::
bruno:!$6$Ab9pZ$0kLm2Rt5Vw8xYz1cD4fGh:20390:0:99999:7:::
carla:!:20400:0:99999:7:::
dario:$6$Qw7eR$5tYu8iOp1aSd4fGh7jKl:20415:1:30:14::20800:
EOF
    cat > group.txt <<'EOF'
root:x:0:
adm:x:4:ana
sudo:x:27:ana,dario
users:x:100:
ana:x:1000:
bruno:x:1001:
carla:x:1002:
devs:x:1500:ana,bruno
proyecto:x:1501:bruno
EOF
}

# ── demos ───────────────────────────────────────────────────────────────────
DEMO_TIT[1]="tu línea de /etc/passwd, y las cuentas de sistema"
DEMO_CMD[1]='getent passwd "$USER"
ls -l /etc/passwd /etc/shadow
awk -F: '"'"'$3 < 1000 {print $3, $1, $7}'"'"' /etc/passwd | head -8'
DEMO_TXT[1]="Tu línea tiene los siete campos: nombre, x, UID, GID, comentario, home y shell.
/etc/passwd lo lee cualquiera; /etc/shadow, no. Las cuentas con UID menor que 1000 son de
sistema, y casi todas tienen nologin: existen para que un servicio corra con ellas,
no para que alguien entre."

DEMO_TIT[2]="por dentro: getent pregunta como el sistema, grep solo mira el archivo"
DEMO_CMD[2]='grep -c . /etc/passwd; getent passwd | grep -c .
grep "^root:" /etc/passwd
getent passwd root
grep -E "^(passwd|group|shadow):" /etc/nsswitch.conf'
DEMO_TXT[2]="Acá dan lo mismo, porque las cuentas solo vienen del archivo ('files' en
nsswitch.conf). En una empresa, nsswitch suele decir también 'ldap' o 'sss', y entonces
getent ve cuentas que en /etc/passwd no están. getent es la pregunta que hace el sistema."

DEMO_TIT[3]="id: UID, grupo primario y secundarios, de cualquier cuenta"
DEMO_CMD[3]='id
id root
id nobody
groups'
DEMO_TXT[3]="id sin nada habla de vos (de tu proceso); con un nombre, de esa cuenta. El primer
grupo (gid=) es el primario, del campo 4 de passwd; los de groups= incluyen los
secundarios, que salen de las listas de /etc/group."

# ── pasos ───────────────────────────────────────────────────────────────────
PASO_TIPO[1]=respuesta
PASO_TXT[1]="¿Cuál es TU UID en esta máquina? (el número)"
PASO_RESP[1]='@id -u'
PASO_AYUDA[1]="id te lo dice, o el campo 3 de tu línea en /etc/passwd."
PASO_AYUDA2[1]="Para el kernel sos un número: el UID. id muestra uid=NÚMERO(nombre); con id -u, solo
el número. También está en el tercer campo de getent passwd \$USER."
PASO_SOL[1]='id -u'
PASO_OK[1]="Ese número es lo que el kernel guarda como dueño de cada archivo que creás.
Si tu cuenta es la primera persona de la máquina, es 1000 (UID_MIN de /etc/login.defs).
Si alguien renombrara tu cuenta, tus archivos seguirían siendo tuyos: van por el número."

PASO_TIPO[2]=respuesta
PASO_TXT[2]="En passwd.txt (una copia de otra máquina): ¿qué shell tiene bruno?"
PASO_RESP[2]='/bin/zsh|zsh'
PASO_AYUDA[2]="Es el último campo de su línea."
PASO_AYUDA2[2]="Los campos se separan con dos puntos y la shell es el séptimo. Buscá la línea que
EMPIEZA con bruno: (con el ^ y los dos puntos, para no encontrar otro nombre que lo
contenga)."
PASO_SOL[2]="grep '^bruno:' passwd.txt | cut -d: -f7"
PASO_OK[2]="/bin/zsh: es lo que corre cuando bruno entra.
grep '^bruno:' es la forma segura: grep bruno solo también encontraría a 'brunoso'.
Para cambiarla (con root): usermod -s /bin/bash bruno."

PASO_TXT[3]="Guardá en sistema.txt los nombres de las cuentas de passwd.txt con UID MENOR que 1000
(uno por línea)."
PASO_AYUDA[3]="Comparar números en una columna: awk con -F:."
PASO_AYUDA2[3]="awk separa por dos puntos con -F:, y \$3 es el UID. Una condición sin acción imprime la
línea entera; con {print \$1}, solo el nombre. La forma:
awk -F: '\$3 ___ 1000 {print \$1}' passwd.txt > sistema.txt"
PASO_SOL[3]="awk -F: '\$3 < 1000 {print \$1}' passwd.txt > sistema.txt"
PASO_OK[3]="Seis: root, daemon, bin, www-data, backup y sshd.
nobody (65534) no entra, aunque también es una cuenta de sistema: el rango es una
convención, y nobody es la excepción famosa.
Con cut no se podía: cut corta, pero no compara números."
verificar_3() { check_conjunto "sistema.txt tiene las cuentas con UID < 1000" sistema.txt "$(awk -F: '$3 < 1000 {print $1}' passwd.txt)"; }

PASO_TXT[4]="Guardá en login.txt los nombres de las cuentas de passwd.txt que PUEDEN ENTRAR: las que
no tienen nologin ni false como shell."
PASO_AYUDA[4]="Una condición sobre el campo 7. En awk, !~ es 'no coincide con'."
PASO_AYUDA2[4]="nologin aparece como /usr/sbin/nologin (y a veces /sbin/nologin); false, como
/bin/false. Con una regex que mire el final del campo 7 cubrís todas:
awk -F: '\$7 !~ /(nologin|false)\$/ {print \$1}'  (también sirve un grep -v y un cut)"
PASO_SOL[4]="awk -F: '\$7 !~ /(nologin|false)\$/ {print \$1}' passwd.txt > login.txt"
PASO_OK[4]="Cuatro: root, ana, bruno y dario.
carla tiene UID de persona (1002) pero nologin: es una cuenta deshabilitada para entrar.
Y root sí puede: tener UID 0 no le cambia la shell. (En Ubuntu se le bloquea la
contraseña, que es otra cosa: el campo 2 de shadow, paso 5.)"
verificar_4() { check_conjunto "login.txt tiene las cuentas que pueden entrar" login.txt "$(awk -F: '$7 !~ /(nologin|false)$/ {print $1}' passwd.txt)"; }

PASO_TIPO[5]=respuesta
PASO_TXT[5]="En shadow.txt: ¿qué cuentas de PERSONAS (ana, bruno, carla, dario) no pueden entrar
con contraseña? (los nombres, separados por espacio)"
PASO_RESP[5]='bruno carla|carla bruno|bruno, carla|carla, bruno|bruno y carla|carla y bruno|bruno,carla|carla,bruno'
PASO_AYUDA[5]="Mirá el campo 2 de cada una: ¿con qué empieza?"
PASO_AYUDA2[5]="Un hash ( \$6\$… ) es una contraseña. Un ! adelante del hash es una cuenta BLOQUEADA
(usermod -L o passwd -l): el hash sigue ahí, pero no coincide nunca. Un ! solo es una
cuenta sin contraseña utilizable."
PASO_SOL[5]="awk -F: '\$2 ~ /^[!*]/ {print \$1}' shadow.txt | grep -vxE 'root|daemon'"
PASO_OK[5]="bruno y carla. bruno está bloqueado: tiene !\$6\$…, y usermod -U le sacaría el ! y
volvería a entrar con su contraseña de siempre.
carla tiene solo !: nunca le pusieron contraseña (y además tiene nologin).
Ojo: bloquear la contraseña no impide entrar con una clave SSH. Para eso, nologin o
chage -E (que la cuenta venza: en la parte 2)."

cierre() {
    cat <<'EOF'
  1. ¿Cuáles son los 7 campos de /etc/passwd?
  2. ¿Por qué la contraseña no está en /etc/passwd?
  3. ¿Qué diferencia hay entre getent passwd X y grep X /etc/passwd?
EOF
}
