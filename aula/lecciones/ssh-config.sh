# Lección del Aula · ssh, parte 2 de 2: conectarse, ~/.ssh/config, scp y el servidor (desbloquea
# "ssh"). Versión 4 (cápsula). Cierra la serie ssh → ssh-config. El sandbox trae el par de claves ya
# generado e instalado en lab, como quedó al final de la parte 1.
LECCION_ID=ssh-config
LECCION_VERSION=4
LECCION_TITULO="ssh 2/2: conectarse, ~/.ssh/config, scp y el servidor (sshd_config)"
LECCION_ATOMO=ssh
LECCION_MINUTOS=25
LECCION_COMANDOS="ssh scp rsync ssh-keyscan"
LECCION_REQUIERE="ssh ssh-keygen scp"
LECCION_INSTALAR="sudo apt install openssh-client (y hacé primero la lección lxd)"
LECCION_APRENDES='ssh -i clave usuario@ip; known_hosts: la huella del servidor; ~/.ssh/config: un apodo con su IP, usuario y clave; scp copia por ssh; sshd_config: PasswordAuthentication no y PermitRootLogin no'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: conectarse, y un apodo en ~/.ssh/config"
teoria_1() {
    cat <<'EOF'
   ssh usuario@servidor                    una terminal en el servidor
   ssh -i ./clave ubuntu@10.83.3.24        con una clave que no es la de siempre
   ssh -p 2222 usuario@servidor            otro puerto (el 22 es el de siempre)
   ssh ubuntu@IP 'df -h /'                 correr UN comando y volver (la salida llega acá)

~/.ssh/config: un apodo para no escribir todo cada vez.

   Host lab
       HostName 10.83.3.24
       User ubuntu
       IdentityFile ~/.ssh/id_ed25519
       Port 22

   Después:  ssh lab   (y scp, rsync y git también entienden el apodo)
   ssh -F ./otro_config lab     usar otro archivo de configuración (lo que hacés en la práctica)

Copiar archivos por ssh:

   scp informe.txt lab:/tmp/              de acá al servidor
   scp lab:/var/log/syslog .              del servidor a acá
   scp -r carpeta lab:~/                  una carpeta entera
   rsync -av carpeta/ lab:~/carpeta/      mejor para mucho: copia solo lo que cambió
                                          (lección de crear y copiar)

known_hosts, la huella del servidor:

   ssh-keyscan IP >> ~/.ssh/known_hosts    agregarla sin conectarse (para scripts)
   ssh-keygen -R IP                        borrar la de un servidor (cuando lo reinstalaste)
   -o StrictHostKeyChecking=accept-new     aceptar las nuevas, rechazar las que cambiaron

Demos 1 y 2: ssh con -F y un config propio, y un comando remoto.
EOF
}

TEORIA_TIT[2]="El servidor: sshd_config y lo mínimo de seguridad"
teoria_2() {
    cat <<'EOF'
El servidor es el servicio sshd, configurado en /etc/ssh/sshd_config (y en archivos de
/etc/ssh/sshd_config.d/, que van primero). Lo que se cambia casi siempre, con root:

   PasswordAuthentication no        solo claves (como en lab): adiós a los ataques que prueban
                                    contraseñas
   PermitRootLogin no               nadie entra directo como root (se entra como persona y sudo)
   PubkeyAuthentication yes         las claves habilitadas (ya viene así)
   Port 2222                        otro puerto (reduce el ruido de los robots, no es seguridad)
   AllowUsers ana bruno             solo esas cuentas

   Después de cambiarlo:
      sudo sshd -t                  revisar la configuración (como visudo -c)
      sudo systemctl reload ssh     aplicarla sin cortar las sesiones abiertas

   ⚠ antes de cerrar la sesión con la que cambiaste la configuración, abrí OTRA y probá que
     podés entrar. Si te equivocaste, la primera sigue abierta para arreglarlo.

Los intentos de entrada quedan en el registro: journalctl -u ssh, o /var/log/auth.log
('Accepted publickey for …', 'Failed password for …'). Mirarlo en un servidor con ssh
abierto a internet es la primera lección práctica de ciberseguridad.

Demo 3: el registro de sshd en lab, después de tus conexiones.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
Los errores que más aparecen, y POR QUÉ pasan:

  ✘ Permission denied (publickey)
    El servidor no acepta tu clave: no está en authorized_keys, los permisos de ~/.ssh o de
    authorized_keys son flojos, o estás usando otra clave.   → ssh -v (te dice qué intenta)

  ✘ UNPROTECTED PRIVATE KEY FILE   y ssh se niega
    Tu clave privada se puede leer por otros.   → chmod 600 clave

  ✘ WARNING: REMOTE HOST IDENTIFICATION HAS CHANGED!
    La huella del servidor no es la que guardaste.   → si sabés que se reinstaló:
    ssh-keygen -R IP; si no, NO sigas (puede ser un ataque)

  ✘ copiaste la clave PRIVADA al servidor
    La privada no se comparte nunca.   → solo la .pub; y generá un par nuevo

  ✘ authorized_keys > en vez de >>
    Borraste las claves que ya había (incluso la tuya de antes).   → >> para agregar

  ✘ Connection refused · Connection timed out
    No hay sshd en ese puerto, o un firewall en el medio.   → ss -tln en el servidor (lección
    de red), y el puerto

Machete:

  ssh-keygen -t ed25519 [-f archivo] [-N frase] [-C comentario] · ssh-keygen -R IP
  ssh-copy-id -i clave.pub usuario@servidor · authorized_keys: 600, ~/.ssh: 700, privada: 600
  ssh [-i clave] [-p puerto] [-F config] usuario@servidor ['comando'] · ssh -v (diagnóstico)
  ~/.ssh/config: Host / HostName / User / IdentityFile / Port
  scp [-r] origen destino · rsync -av · ssh-keyscan · known_hosts
  sshd: /etc/ssh/sshd_config · sshd -t · systemctl reload ssh · journalctl -u ssh

Dónde leerlo:

  man ssh · man ssh-keygen · man scp
  man ssh_config    →  /IdentityFile   /HostName   (las opciones del config del cliente)
  man sshd_config   →  /PasswordAuthentication   /PermitRootLogin
  man sshd          →  /AUTHORIZED_KEYS FILE FORMAT

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    lab_restaurar || return 1
    printf 'informe que viaja por ssh\n' > informe.txt
    # el par de claves, generado e instalado en lab: como quedó al final de la parte 1
    ssh-keygen -q -t ed25519 -f ./clave -N '' -C aula-ssh
    lxc exec "$LAB" -- su - ubuntu -c 'mkdir -p ~/.ssh && chmod 700 ~/.ssh && cat >> ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys' < clave.pub
}

_ip() { local r; r=$(lxc list "$LAB" -c 4 -f csv 2>/dev/null); echo "${r%% *}"; }
_ssh() { ssh -F /dev/null -i ./clave -o BatchMode=yes -o ConnectTimeout=5 -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile=./known_hosts ubuntu@"$(_ip)" "$@"; }

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="ssh con -F y un config propio (si ya instalaste la clave)"
DEMO_UNO[1]=1
DEMO_CMD[1]='[ -f clave ] || { echo "(todavía no generaste la clave: es el paso 1)"; exit 0; }
ip=$(lxc list $LAB -c 4 -f csv | cut -d" " -f1)
printf "Host demo-lab\n    HostName %s\n    User ubuntu\n    IdentityFile %s/clave\n    UserKnownHostsFile %s/known_hosts\n    StrictHostKeyChecking accept-new\n" "$ip" "$PWD" "$PWD" > demo_config
cat demo_config
ssh -F demo_config -o BatchMode=yes demo-lab "echo conectado a \$(hostname) como \$(whoami)" 2>&1 | tail -1'
DEMO_TXT[1]="Con un config, ssh demo-lab reemplaza a ssh -i … ubuntu@10.x.x.x. Si la clave todavía no está
en authorized_keys, la conexión dice Permission denied (publickey): es lo esperado antes del
paso 3."

DEMO_TIT[2]="un comando remoto, y la salida que vuelve"
DEMO_UNO[2]=1
DEMO_CMD[2]='[ -f clave ] || { echo "(todavía no generaste la clave: es el paso 1)"; exit 0; }
ip=$(lxc list $LAB -c 4 -f csv | cut -d" " -f1)
ssh -F /dev/null -i ./clave -o BatchMode=yes -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile=./known_hosts ubuntu@$ip "df -h / | tail -1; uptime" 2>&1 | tail -2'
DEMO_TXT[2]="El comando corrió en lab y su salida llegó acá: así se revisa un servidor desde un script (o
desde cron) sin abrir una sesión."

DEMO_TIT[3]="el registro de sshd en lab"
DEMO_CMD[3]='lxc exec $LAB -- journalctl -u ssh --no-pager -n 8 -o cat'
DEMO_TXT[3]="Cada intento queda anotado: 'Accepted publickey for ubuntu' cuando entraste con la clave, y
'Connection closed … [preauth]' o 'Failed' cuando no. En un servidor abierto a internet vas a ver
cientos de intentos de robots."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TXT[1]="Conectate a lab como ubuntu con tu clave y guardá en quien.txt (acá, en el sandbox) lo que responde
hostname ALLÁ. (La IP de lab te la da lxc list; aceptá la huella la primera vez.)"
PASO_AYUDA[1]="ssh -i ./clave ubuntu@IP 'COMANDO' corre el comando allá y la salida vuelve acá."
PASO_AYUDA2[1]="ssh -i ./clave ubuntu@IP hostname > quien.txt. La primera vez pregunta si confiás en la huella:
yes. (Se guarda en ~/.ssh/known_hosts; con -o UserKnownHostsFile=./known_hosts queda en el sandbox.)"
PASO_SOL[1]='ssh -F /dev/null -i ./clave -o BatchMode=yes -o LogLevel=ERROR -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile=./known_hosts ubuntu@$(lxc list $LAB -c 4 -f csv | cut -d" " -f1) hostname > quien.txt'
PASO_OK[1]="quien.txt dice el nombre de lab: el comando corrió ALLÁ y la salida volvió por ssh.
Sin 'hostname' al final, ssh te habría abierto una terminal en lab (exit para volver).
Si decía Permission denied (publickey): la clave no está en authorized_keys, o los permisos son flojos."
verificar_1() { check_eq "quien.txt tiene el hostname de lab" "$(en_lab hostname 2>/dev/null)" "$(head -n1 quien.txt 2>/dev/null | tr -d '\r')"; }

PASO_TXT[2]="Escribí en el sandbox un archivo ssh_config con el apodo lab-aula: la IP de lab, el usuario ubuntu
y tu clave (con su ruta completa), para que ssh -F ssh_config lab-aula entre sin nada más."
PASO_AYUDA[2]="Host, y abajo HostName, User e IdentityFile (con sangría)."
PASO_AYUDA2[2]="Host lab-aula / HostName LA_IP / User ubuntu / IdentityFile RUTA/clave. Para no pelearte con la
huella acá: UserKnownHostsFile RUTA/known_hosts. Probalo: ssh -F ssh_config lab-aula hostname"
PASO_SOL[2]='printf "Host lab-aula\n    HostName %s\n    User ubuntu\n    IdentityFile %s/clave\n    UserKnownHostsFile %s/known_hosts\n    StrictHostKeyChecking accept-new\n" "$(lxc list $LAB -c 4 -f csv | cut -d" " -f1)" "$PWD" "$PWD" > ssh_config'
PASO_OK[2]="ssh -F ssh_config lab-aula entra sin IP, sin usuario y sin -i. En tu ~/.ssh/config real, el
apodo valdría directo: ssh lab-aula (y scp, rsync y git lo entienden).
Es la forma de no acordarte de veinte IPs."
verificar_2() {
    [ -f ssh_config ] || { fail "existe ssh_config" "el archivo" "no existe"; return; }
    check_eq "ssh -F ssh_config lab-aula entra" ubuntu "$(ssh -F ./ssh_config -o BatchMode=yes -o ConnectTimeout=5 lab-aula whoami 2>/dev/null)"
}

PASO_TXT[3]="Con scp (usando tu ssh_config), copiá informe.txt al home de ubuntu en lab."
PASO_AYUDA[3]="scp ORIGEN DESTINO, donde el destino es APODO:RUTA. scp también acepta -F."
PASO_AYUDA2[3]="scp -F ssh_config informe.txt lab-aula:~/   (o lab-aula:/home/ubuntu/). Al revés,
scp -F ssh_config lab-aula:~/algo . lo traería."
PASO_SOL[3]='scp -q -F ssh_config informe.txt lab-aula:/home/ubuntu/'
PASO_OK[3]="informe.txt está en /home/ubuntu de lab, de ubuntu (llegó por ssh, cifrado).
Para muchos archivos o para sincronizar, rsync -av -e 'ssh -F ssh_config' carpeta/ lab-aula:~/carpeta/
manda solo lo que cambió.
scp y rsync usan la misma clave y el mismo config que ssh."
verificar_3() { check_eq "informe.txt llegó a lab" "informe que viaja por ssh" "$(en_lab 'cat /home/ubuntu/informe.txt' 2>/dev/null)"; }

PASO_TIPO[4]=respuesta
PASO_TXT[4]="Para cerrar: ¿qué línea de /etc/ssh/sshd_config hace que el servidor NO acepte entrar con
contraseña (solo con clave)?"
PASO_RESP[4]='PasswordAuthentication no'
PASO_AYUDA[4]="Es una opción del SERVIDOR (sshd_config, con d), con valor no."
PASO_AYUDA2[4]="La opción se llama como lo que permite: la autenticación por contraseña. Mirá
man sshd_config, /PasswordAuthentication."
PASO_SOL[4]='echo PasswordAuthentication no'
PASO_OK[4]="PasswordAuthentication no: con eso, ni la contraseña correcta sirve; solo una clave que
esté en authorized_keys. Es lo primero que se hace en un servidor expuesto a internet.
Su compañera: PermitRootLogin no. Y después de cambiarlas: sudo systemctl reload ssh."

cierre() {
    cat <<'EOF'
  1. ¿Qué guarda known_hosts, y por qué ssh te avisa si cambia?
  2. ¿Qué ganás con un apodo en ~/.ssh/config?
  3. ¿Qué dos líneas de sshd_config son lo mínimo de seguridad en un servidor?
EOF
}
