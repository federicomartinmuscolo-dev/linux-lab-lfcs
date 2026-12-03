# Lección del Aula · sudo, parte 1 de 2: el portero, la regla y el grupo sudo (sin desafío propio: lo
# desbloquea visudo). Versión 4 (cápsula). Adentro del contenedor lab. Parte 2: visudo y sudoers.d.
LECCION_ID=sudoers
LECCION_VERSION=4
LECCION_LXD=1
LECCION_TITULO="sudo 1/2: el portero con una lista, cómo se lee una regla, y el grupo sudo"
LECCION_ATOMO=
LECCION_MINUTOS=20
LECCION_COMANDOS="sudo su sudo-rs sudo.ws"
LECCION_INSTALAR="hacé primero la lección lxd (aula empezar lxd)"
LECCION_APRENDES='sudo es un portero: mira /etc/sudoers y te deja (o no) correr algo como otro; una regla es QUIÉN DÓNDE=(COMO QUIÉN) QUÉ; %grupo: la regla vale para todo el grupo; en Ubuntu, el grupo sudo; sudo -l -U: qué puede alguien'

# ── teoría ──────────────────────────────────────────────────────────────────
TEORIA_TIT[1]="El modelo: sudo es un portero con una lista"
teoria_1() {
    cat <<'EOF'
sudo es un programa con setuid de root (lección de bits especiales): cuando lo corrés,
arranca como root, mira una LISTA de quién puede qué, y si estás, corre tu comando como
root (o como otro usuario). Si no estás, te rechaza y deja constancia en el log.

   ana$ sudo systemctl restart cron
        │      └── el comando que ana quiere correr como root
        └── sudo: ¿ana puede correr ESTE comando, en ESTA máquina, como root?
             · lee /etc/sudoers y los archivos de /etc/sudoers.d/
             · si hay una regla que lo permite, pide la contraseña DE ANA (no la de root)
             · corre el comando como root y anota en el log quién, cuándo y qué

¿Por qué sudo y no entrar como root?

   · cada persona usa SU contraseña: no hay una clave de root compartida
   · se puede dar un permiso CHICO (solo reiniciar cron, solo leer logs), no todo
   · queda registrado quién hizo qué (en /var/log/auth.log y en el journal)

   su   en cambio, te convierte en otro usuario (root, si no decís cuál) pidiendo la
        contraseña DE ESE usuario. sudo -i o sudo su - te dan una shell de root usando
        sudo (con tu contraseña).

Mirar qué podés:

   sudo -l               qué te permite sudo a vos (te pide tu contraseña)
   sudo -l -U ana        qué le permite a ana (solo root)
   sudo -v               renovar el 'recordatorio' de tu contraseña (por defecto, 15 min)
   sudo -k               olvidarlo ya

En lab sos root, así que podés armar las reglas y probarlas con sudo -l -U, o entrando como
la persona: su - bruno, y ahí sudo.

Ubuntu 26.04 trae como sudo a sudo-rs (una versión nueva, en Rust). El sudo clásico, el de
casi todos los demás sistemas, está instalado como sudo.ws. Las reglas son las mismas (y
visudo, de la lección siguiente); cambian detalles: sudo-rs no muestra los Defaults en sudo -l.

Demo 1: sudo -l -U de ubuntu y de alguien sin permisos, y el archivo que se lo da a ubuntu.
EOF
}

TEORIA_TIT[2]="La regla: quién, dónde, como quién, qué"
teoria_2() {
    cat <<'EOF'
Cada línea de sudoers es una regla con cuatro partes:

   QUIÉN   DÓNDE = (COMO_QUIÉN)   QUÉ
   ana     ALL   = (ALL:ALL)      ALL
   │       │        │   │         └ los comandos (ALL: todos)
   │       │        │   └ como qué grupo (opcional)
   │       │        └ como qué usuario (ALL: cualquiera; root si se omite)
   │       └ en qué máquinas (casi siempre ALL: sirve para un sudoers compartido)
   └ un usuario, o %grupo para un grupo entero

Ejemplos de todos los días:

   %sudo   ALL=(ALL:ALL) ALL                el grupo sudo puede todo (así viene Ubuntu)
   %soporte ALL=(root) /usr/bin/systemctl restart cron, /usr/bin/journalctl
                                            solo esos dos comandos, como root
   bruno   ALL=(root) NOPASSWD: /usr/bin/journalctl
                                            sin pedirle contraseña (solo eso)
   ana     ALL=(www-data) /usr/bin/php      ana puede correr php como www-data:
                                            sudo -u www-data php …

   Los comandos van con RUTA COMPLETA (/usr/bin/systemctl, no systemctl): si no, cualquiera
   podría poner su propio 'systemctl' antes en el PATH. which systemctl te la da.
   Con argumentos, la regla permite SOLO esos argumentos; sin argumentos, cualquiera.

Alias, para no repetir (en mayúsculas):

   Cmnd_Alias REDES = /usr/sbin/ip, /usr/bin/ping
   User_Alias ADMINS = ana, bruno
   ADMINS ALL=(root) REDES

⚠ Cuidado con lo que regalás: 'sudo vim' o 'sudo less' dan una shell de root (desde vim,
  :!bash). Lo mismo con find -exec, tar, awk, python… Dar sudo a un editor o a un intérprete
  es dar sudo a todo. (Es un clásico de las auditorías: GTFOBins.)

Demo 2: una regla por comando, y qué ve sudo -l.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ agregaste a ana al grupo sudo y 'sudo dice que no'
    El grupo vale en la PRÓXIMA sesión.   → que vuelva a entrar (o sudo -l -U ana)
  ✘ le diste a alguien sudo sobre vim, less, find o python
    Desde ahí se abre una shell de root.   → solo comandos que no 'escapen'
  ✘ NOPASSWD: ALL   'para no escribir la contraseña'
    Cualquier programa que corra como vos puede ser root sin preguntar.

Machete:

  sudo CMD · sudo -u USR CMD · sudo -i (shell de root) · sudo -l · sudo -l -U USR · sudo -k
  QUIÉN DÓNDE=(COMO) [NOPASSWD:] /ruta/cmd [args], … · %grupo
  usermod -aG sudo USR · gpasswd -d USR sudo

Dónde leerlo:

  man sudoers  →  /User specification   /NOPASSWD
  man sudo     →  /-l, --list   /-U, --other-user

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    lab_restaurar || return 1
    en_lab "groupadd soporte && useradd -m -s /bin/bash ana && useradd -m -s /bin/bash -G soporte bruno
        echo 'ana:Ana123!' | chpasswd; echo 'bruno:Bruno123!' | chpasswd" >/dev/null 2>&1
}

_sudo_l() { en_lab "sudo -l -U $1 2>&1" 2>/dev/null; }

# ── demos ───────────────────────────────────────────────────────────────────
DEMO_TIT[1]="sudo -l -U de ubuntu y de alguien sin permisos"
DEMO_CMD[1]='lxc exec $LAB -- sudo -l -U ubuntu
lxc exec $LAB -- sudo -l -U ana
lxc exec $LAB -- bash -c "ls -l /etc/sudoers.d; grep -v ^# /etc/sudoers.d/90-cloud-init-users"'
DEMO_TXT[1]="ubuntu puede todo, sin contraseña (NOPASSWD: ALL), por un archivo que dejó cloud-init en
/etc/sudoers.d. ana, ninguna regla: 'not allowed'. sudo -l -U es la forma de mirar sin tener
que entrar como cada persona."

DEMO_TIT[2]="por dentro: una regla por comando, y qué ve sudo -l"
DEMO_CMD[2]='lxc exec $LAB -- bash -c "echo \"ana ALL=(root) /usr/bin/journalctl\" > /etc/sudoers.d/demo; chmod 0440 /etc/sudoers.d/demo; sudo -l -U ana | tail -2"
lxc exec $LAB -- su - ana -c "sudo -n journalctl -n 1 >/dev/null 2>&1 && echo journalctl: sí; sudo -n ls /root >/dev/null 2>&1 || echo ls: no"
lxc exec $LAB -- rm /etc/sudoers.d/demo'
DEMO_TXT[2]="La regla deja a ana correr journalctl como root, y nada más. (-n: no preguntar la
contraseña; en la demo falla por eso, pero sudo -l muestra la regla.) Fuera de la lista, sudo
la rechaza y lo anota."

# ── pasos (adentro de lab, como root) ───────────────────────────────────────
PASO_TIPO[1]=respuesta
PASO_TXT[1]="Adentro de lab: ¿qué archivo le da sudo al usuario ubuntu? (la ruta completa)"
PASO_RESP[1]='/etc/sudoers.d/90-cloud-init-users'
PASO_AYUDA[1]="No está en /etc/sudoers: buscá en la carpeta de agregados."
PASO_AYUDA2[1]="Las reglas extra van en /etc/sudoers.d/. grep -r ubuntu /etc/sudoers.d te dice en qué
archivo aparece ubuntu."
PASO_SOL[1]='grep -rl ubuntu /etc/sudoers.d'
PASO_OK[1]="/etc/sudoers.d/90-cloud-init-users: lo dejó cloud-init al crear la máquina, con
'ubuntu ALL=(ALL) NOPASSWD:ALL'.
Es el patrón de siempre: /etc/sudoers casi no se toca, y cada regla va en su archivo."

PASO_TXT[2]="Dale a ana sudo completo, de la forma estándar de Ubuntu (sin escribir ninguna regla)."
PASO_AYUDA[2]="Ubuntu ya trae una regla para un grupo. Sumá a ana a ese grupo."
PASO_AYUDA2[2]="/etc/sudoers tiene '%sudo ALL=(ALL:ALL) ALL': todos los del grupo sudo pueden todo. Sumá a
ana sin sacarla de sus grupos: usermod -aG sudo ana. Comprobá: sudo -l -U ana"
PASO_SOL[2]='usermod -aG sudo ana'
PASO_OK[2]="sudo -l -U ana: (ALL : ALL) ALL. Puede todo, pidiendo SU contraseña.
Es lo que hiciste con tu usuario en la VM (estás en el grupo sudo).
Si ana estaba conectada, le vale en la próxima sesión."
verificar_2() { if _sudo_l ana | grep -q '(ALL : ALL) ALL'; then pass "ana puede todo con sudo"; else fail "ana puede todo con sudo" "(ALL : ALL) ALL en sudo -l -U ana" "no lo tiene"; fi; }

PASO_TIPO[3]=respuesta
PASO_TXT[3]="Leé esta regla:  bruno ALL=(root) /usr/bin/journalctl   ¿Como qué usuario puede bruno
correr el comando?"
PASO_RESP[3]='root'
PASO_AYUDA[3]="La regla es QUIÉN DÓNDE=(COMO QUIÉN) QUÉ. Lo que va entre paréntesis es el 'como quién'."
PASO_AYUDA2[3]="bruno es quién, ALL es dónde (en cualquier máquina), (root) es como quién, y lo último,
qué comando."
PASO_SOL[3]='echo root'
PASO_OK[3]="root: sudo journalctl corre como root. Con (ALL) podría elegir cualquier usuario con
sudo -u USR. Y con (ALL:ALL), también cualquier grupo.
Es la parte que más se olvida al leer una regla."

PASO_TIPO[4]=respuesta
PASO_TXT[4]="En la misma regla, ¿qué comando puede correr bruno? (la ruta completa)"
PASO_RESP[4]='/usr/bin/journalctl'
PASO_AYUDA[4]="Es lo último de la regla."
PASO_AYUDA2[4]="Después de (root) viene la lista de comandos permitidos, con su ruta completa."
PASO_SOL[4]='echo /usr/bin/journalctl'
PASO_OK[4]="/usr/bin/journalctl, y nada más: sudo systemctl o sudo bash le dicen que no.
La ruta completa es obligatoria: si dijera solo journalctl, alguien podría poner un
'journalctl' trucho antes en su PATH. Eso lo escribís con visudo, en la parte 2."

cierre() {
    cat <<'EOF'
  1. ¿Qué hace sudo antes de correr un comando como root?
  2. ¿Qué significa cada parte de  %sudo ALL=(ALL:ALL) ALL ?
  3. ¿Por qué darle sudo sobre vim a alguien es casi darle root?
EOF
}
