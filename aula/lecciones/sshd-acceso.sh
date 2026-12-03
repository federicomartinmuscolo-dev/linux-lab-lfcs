# Lección del Aula · servidor ssh, parte 2 de 2: quién puede entrar (AllowGroups, AllowUsers, Match)
# y el registro (desbloquea "sshd"). Versión 4 (cápsula). Cierra la serie sshd → sshd-acceso. Adentro
# del contenedor lab; arranca con el 10-seguridad.conf de la parte 1 (el puerto vuelve al 22).
LECCION_ID=sshd-acceso
LECCION_VERSION=4
LECCION_LXD=1
LECCION_TITULO="Servidor ssh 2/2: quién puede entrar (AllowGroups, Match) y el registro"
LECCION_ATOMO=sshd
LECCION_MINUTOS=25
LECCION_COMANDOS="sshd"
LECCION_INSTALAR="hacé primero la lección lxd (aula empezar lxd)"
LECCION_APRENDES='AllowGroups y AllowUsers: la lista de quién SÍ entra (el resto queda afuera, tu cuenta también); Match Address o Match Group: excepciones, al final del archivo; sshd -T -C user=…,addr=… prueba sin conectarse; el registro: journalctl -u ssh (Invalid user, not allowed)'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: una lista de quién entra, y tu propia cuenta adentro"
teoria_1() {
    cat <<'EOF'
Repaso de la parte 1: lo tuyo va en /etc/ssh/sshd_config.d/ con número bajo (el primero gana),
sshd -T muestra lo que aplica, y sshd -t antes de systemctl reload ssh.

Además de CÓMO se entra (clave o contraseña), sshd decide QUIÉN. Cuatro opciones, que se
revisan en este orden, y basta que una diga no:

   DenyUsers   ana bruno        estos nunca
   AllowUsers  ana bruno        SOLO estos (todos los demás, afuera)
   DenyGroups  practicantes     los de este grupo nunca
   AllowGroups remoto           SOLO los de estos grupos

   (los nombres separados por espacio; también aceptan comodines: AllowUsers adm-*)

AllowUsers y AllowGroups son listas blancas: en cuanto existe una, el que no está, no entra.
La trampa clásica es dejar afuera la propia cuenta de administración:

   AllowGroups remoto      y tu usuario no está en remoto
   → reload → cerrás la sesión → no volvés a entrar nunca más (salvo por la consola)

Por eso la lista se arma con GRUPOS (agregar a alguien es usermod -aG, sin tocar sshd) y,
antes de aplicarla, se comprueba que tu cuenta esté: id -nG TU_USUARIO.

El que no pasa ve lo mismo que con una clave mala: Permission denied. El motivo de verdad
queda en el registro del servidor:

   journalctl -u ssh            (en otras distribuciones, /var/log/auth.log o secure)
      Invalid user soporte-viejo from 10.83.3.1        un usuario que no existe
      User carla from … not allowed because none of user's groups are listed in AllowGroups
      Accepted publickey for ana from …                entró

Demo 2: un intento de afuera, y lo que queda en el registro.
EOF
}

TEORIA_TIT[2]="Match: excepciones por red, usuario o grupo, y probarlas con -C"
teoria_2() {
    cat <<'EOF'
A veces la regla general tiene excepciones: "solo con clave, salvo desde la red de la oficina".
Para eso está Match: lo que viene debajo vale SOLO para las conexiones que cumplen la
condición, hasta el próximo Match o el final de ESE archivo.

   PasswordAuthentication no              (lo general: ya lo dice 60-cloudimg-settings.conf)

   Match Address 192.168.1.0/24           desde la red de la oficina (prefijo: lección de red)
       PasswordAuthentication yes         la excepción: con sangría, para que se lea
   Match Group practicantes
       ForceCommand /usr/bin/false        a estos, aunque entren, no les da terminal

   Condiciones: User, Group, Address (IP o red), Host. Y se combinan:
   Match Group remoto Address 10.0.0.0/8

Dos reglas para no equivocarse:
   · los Match van al FINAL del archivo: todo lo que esté debajo queda adentro del Match
   · adentro de un Match la excepción sí pisa a lo general (el "primero gana" es para lo general)

¿Cómo probar una excepción sin conectarse desde la oficina? sshd -T con -C, que le dice
quién se conecta y desde dónde:

   sshd -T -C user=ana,host=pc,addr=192.168.1.50 | grep ^passwordauthentication   → yes
   sshd -T -C user=ana,host=pc,addr=203.0.113.9  | grep ^passwordauthentication   → no

Demo 1: lo mismo, contra lab, antes de cambiar nada.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ AllowGroups remoto, reload, y tu cuenta no estaba en remoto
    Afuera para siempre.   → id -nG TU_USUARIO antes; y siempre una segunda sesión abierta
  ✘ AllowUsers ana y AllowUsers bruno en dos líneas
    Vale la primera (el primero gana).   → AllowUsers ana bruno, en una sola
  ✘ un Match en el medio del archivo
    Todo lo de abajo quedó adentro del Match.   → los Match, al final
  ✘ Permission denied y no sabés por qué
    El cliente no lo dice: el servidor sí.   → journalctl -u ssh, y ssh -v del lado tuyo

Machete:

  AllowGroups G1 G2 · AllowUsers u1 u2 · DenyUsers u · DenyGroups g
  Match Address RED/PREFIJO | User u | Group g     (excepciones, al final, con sangría)
  sshd -T -C user=U,host=H,addr=IP | grep ^opción  probar una excepción
  id -nG usuario · usermod -aG grupo usuario       (lección de cuentas)
  journalctl -u ssh [-n 20] [-f]                   el registro (-f: en vivo)

Dónde leerlo:

  man sshd_config   →  /AllowGroups   /DenyUsers   /^ +Match   (las condiciones y qué se
                       puede poner adentro)
  man sshd          →  /-C connection_spec
EOF
}

preparar() {
    lab_restaurar || return 1
    # como quedó la parte 1 (sin el cambio de puerto)
    en_lab "printf 'PermitRootLogin no\nMaxAuthTries 3\n' > /etc/ssh/sshd_config.d/10-seguridad.conf
        groupadd remoto; useradd -m -s /bin/bash -G remoto ana; useradd -m -s /bin/bash -G remoto bruno
        useradd -m -s /bin/bash carla; systemctl reload ssh" >/dev/null 2>&1
    # un intento de entrada con un usuario que no existe (para el paso 5)
    local ip; ip=$(lxc list "$LAB" -c 4 -f csv 2>/dev/null); ip=${ip%% *}
    ssh -F /dev/null -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
        -o ConnectTimeout=5 -o LogLevel=QUIET soporte-viejo@"$ip" true </dev/null >/dev/null 2>&1
    return 0
}

_efectiva() { en_lab "sshd -T ${2:-} 2>/dev/null | grep -i '^$1 ' | cut -d' ' -f2-" 2>/dev/null; }

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="sshd -T -C: preguntar por una conexión que todavía no existe"
DEMO_CMD[1]='lxc exec $LAB -- bash -c "sshd -T -C user=ana,host=pc,addr=192.168.1.50 | grep -E \"^(passwordauthentication|allowgroups) \""
lxc exec $LAB -- bash -c "sshd -T -C user=carla,host=pc,addr=203.0.113.9 | grep -E \"^(passwordauthentication|permitrootlogin) \""'
DEMO_TXT[1]="Hoy, para cualquiera y desde cualquier lado: passwordauthentication no, y ninguna línea
allowgroups (no hay lista: entra cualquier cuenta que tenga una clave). Cuando escribas el
Match del paso 4, la primera respuesta va a cambiar y la segunda no."

DEMO_TIT[2]="por dentro: un intento de afuera, y lo que queda en el registro"
DEMO_UNO[2]=1
DEMO_CMD[2]='ip=$(lxc list $LAB -c 4 -f csv | cut -d" " -f1)
ssh -F /dev/null -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 carla@$ip hostname 2>&1 | tail -1
lxc exec $LAB -- journalctl -u ssh --no-pager -n 4 -o cat'
DEMO_TXT[2]="Del lado tuyo, solo 'Permission denied (publickey)': el servidor no le cuenta al de afuera por
qué lo rechazó (sería darle pistas). En el registro, sí: el intento de carla, y antes el de
soporte-viejo, una cuenta que no existe (así se ven los robots que prueban nombres)."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TXT[1]="Adentro de lab: que solo puedan entrar por ssh los miembros del grupo remoto. Escribilo en
/etc/ssh/sshd_config.d/20-acceso.conf (todavía sin aplicar)."
PASO_AYUDA[1]="Una lista blanca de grupos, en un agregado. sshd -T te dice si quedó."
PASO_AYUDA2[1]="echo 'AllowGroups remoto' > /etc/ssh/sshd_config.d/20-acceso.conf, y después
sshd -T | grep ^allowgroups"
PASO_SOL[1]="echo 'AllowGroups remoto' > /etc/ssh/sshd_config.d/20-acceso.conf"
PASO_OK[1]="sshd -T dice allowgroups remoto: desde que lo apliques, ana y bruno entran, y carla no
(aunque tenga una clave válida). Ojo con todavía no aplicarlo: falta revisar algo
importante, en el paso que sigue."
verificar_1() { check_eq "sshd -T dice allowgroups remoto" remoto "$(_efectiva allowgroups)"; }

PASO_TIPO[2]=respuesta
PASO_TXT[2]="Antes de aplicar: con esa regla, ¿podría entrar ubuntu, la cuenta con la que se administra
lab? Respondé sí o no."
PASO_RESP[2]='no'
PASO_AYUDA[2]="¿ubuntu está en el grupo remoto? Hay un comando que lista los grupos de una cuenta."
PASO_AYUDA2[2]="id -nG ubuntu. Si remoto no aparece, AllowGroups remoto lo deja afuera."
PASO_SOL[2]="id -nG ubuntu | grep -qw remoto && echo sí || echo no"
PASO_OK[2]="No: ubuntu no está en remoto. Con un reload y la sesión cerrada, nadie que administre lab
podría volver a entrar por ssh. Es el error que deja servidores reales sin acceso (y alguien
yendo al centro de datos, o pidiendo la consola del proveedor)."

PASO_TXT[3]="Arreglalo sin cambiar la regla: que ubuntu pueda entrar, y AllowGroups siga siendo remoto."
PASO_AYUDA[3]="La regla habla de un grupo: alcanza con poner a ubuntu adentro."
PASO_AYUDA2[3]="usermod -aG remoto ubuntu (con -a: sin -a, perdería sus otros grupos, sudo incluido).
Comprobalo con id -nG ubuntu."
PASO_SOL[3]="usermod -aG remoto ubuntu"
PASO_OK[3]="ubuntu está en remoto y conserva sudo: la regla queda igual y nadie se queda afuera. Esa es
la ventaja de la lista por grupos: dar o quitar acceso es usermod, sin tocar sshd.
Sin -a, usermod -G remoto le habría sacado el grupo sudo (lección de cuentas)."
verificar_3() {
    local g; g=" $(en_lab 'id -nG ubuntu' 2>/dev/null) "
    if [[ $g == *" remoto "* ]]; then pass "ubuntu está en remoto"; else fail "ubuntu está en remoto" "remoto en id -nG ubuntu" "no está"; fi
    if [[ $g == *" sudo "* ]]; then pass "ubuntu sigue en sudo"; else fail "ubuntu sigue en sudo" "sudo en id -nG ubuntu" "lo perdió"; fi
    check_eq "AllowGroups sigue siendo remoto" remoto "$(_efectiva allowgroups)"
}

PASO_TXT[4]="Una excepción: desde la red de la oficina, 192.168.1.0/24, se puede entrar con contraseña; desde
cualquier otro lado, solo con clave. Al final de tu 20-acceso.conf. Probalo con sshd -T -C y aplicá."
PASO_AYUDA[4]="Un Match Address, y adentro la opción de las contraseñas en yes."
PASO_AYUDA2[4]="printf 'Match Address 192.168.1.0/24\n    PasswordAuthentication yes\n' >> (el archivo). Probalo:
sshd -T -C user=ana,host=pc,addr=192.168.1.50 | grep ^passwordauth (yes) y con addr=203.0.113.9 (no).
Después: sshd -t && systemctl reload ssh"
PASO_SOL[4]="printf 'Match Address 192.168.1.0/24\n    PasswordAuthentication yes\n' >> /etc/ssh/sshd_config.d/20-acceso.conf && sshd -t && systemctl reload ssh"
PASO_OK[4]="Desde 192.168.1.50: yes. Desde 203.0.113.9: no. El Match quedó al final, así que no se
'comió' nada: AllowGroups sigue valiendo para todos.
Si lo ponías ANTES de AllowGroups, la lista blanca habría quedado adentro del Match: solo para la
oficina (y desde afuera, sin lista)."
verificar_4() {
    check_eq "desde 192.168.1.50, con contraseña" yes "$(_efectiva passwordauthentication '-C user=ana,host=pc,addr=192.168.1.50')"
    check_eq "desde 203.0.113.9, solo con clave" no "$(_efectiva passwordauthentication '-C user=ana,host=pc,addr=203.0.113.9')"
    check_eq "AllowGroups vale también desde afuera" remoto "$(_efectiva allowgroups '-C user=ana,host=pc,addr=203.0.113.9')"
}

PASO_TIPO[5]=respuesta
PASO_TXT[5]="Alguien intentó entrar a lab con una cuenta que no existe. ¿Con qué nombre? (Está en el
registro del servicio ssh.)"
_intruso() { en_lab 'journalctl -u ssh --no-pager -o cat | grep "Invalid user" | cut -d" " -f3 | head -n1' 2>/dev/null; }
PASO_RESP[5]='@_intruso'
PASO_AYUDA[5]="El registro de un servicio lo muestra journalctl. Los usuarios que no existen aparecen
como 'Invalid user'."
PASO_AYUDA2[5]="journalctl -u ssh --no-pager | grep 'Invalid user'. El nombre es la palabra que sigue."
PASO_SOL[5]='journalctl -u ssh --no-pager -o cat | grep "Invalid user" | cut -d" " -f3 | head -n1'
PASO_OK[5]="soporte-viejo: una cuenta que no existe en lab. En un servidor abierto a internet vas a ver
cientos por día (root, admin, test, oracle…): robots probando nombres. Con solo claves y una
lista de quién entra, son ruido. El paso siguiente es el firewall (lección de ufw)."

cierre() {
    cat <<'EOF'
  1. ¿Por qué conviene armar la lista de acceso con grupos y no con usuarios?
  2. ¿Qué revisás antes de aplicar un AllowGroups, y por qué?
  3. ¿Por qué los Match van al final del archivo?
  4. ¿Por qué el cliente solo dice Permission denied, y dónde está el motivo de verdad?
EOF
}
