# Lección del Aula · ssh, parte 1 de 2: el par de claves e instalar la pública (sin desafío propio:
# lo desbloquea ssh-config). Versión 4 (cápsula). El servidor es el contenedor lab.
# Parte 2: conectarse, ~/.ssh/config, scp y el servidor (ssh-config).
LECCION_ID=ssh
LECCION_VERSION=4
LECCION_TITULO="ssh 1/2: una clave con dos mitades, generarla e instalar la pública"
LECCION_ATOMO=
LECCION_MINUTOS=20
LECCION_COMANDOS="ssh ssh-keygen ssh-copy-id sshd"
LECCION_REQUIERE="ssh ssh-keygen scp"
LECCION_INSTALAR="sudo apt install openssh-client (y hacé primero la lección lxd)"
LECCION_APRENDES='el par: la privada se queda con vos, la pública va al servidor; ssh-keygen -t ed25519; la privada en 600, y ~/.ssh en 700; ~/.ssh/authorized_keys en el servidor: las públicas que pueden entrar; ssh-copy-id la instala por vos'

# ── teoría ──────────────────────────────────────────────────────────────────
TEORIA_TIT[1]="El modelo: una clave con dos mitades"
teoria_1() {
    cat <<'EOF'
ssh abre una terminal en OTRA máquina, por la red y cifrado. Es como entrás a tu VM desde
Windows, y como se administra cualquier servidor.

Hay dos formas de demostrar quién sos:

   CONTRASEÑA   la tipeás cada vez; viaja (cifrada) al servidor; se puede adivinar o robar
   CLAVE        un PAR de archivos que generás vos, y que funcionan juntos:

      clave privada   (id_ed25519)      queda en TU máquina. NUNCA se copia ni se comparte
      clave pública   (id_ed25519.pub)  se copia a cada servidor donde querés entrar

   El servidor guarda tu clave pública en ~/.ssh/authorized_keys (del usuario con el que
   entrás). Al conectarte, te manda un desafío que solo puede contestar quien tenga la
   privada que corresponde: la privada nunca viaja.

   tu VM                                         servidor (lab)
   ~/.ssh/id_ed25519      ──── ssh ────▶        /home/ubuntu/.ssh/authorized_keys
   (privada, 600)         ◀── desafío ──        (las públicas que pueden entrar)

La primera vez que te conectás a un servidor, ssh te muestra su HUELLA (fingerprint) y te
pregunta si confiás. Si decís que sí, la guarda en ~/.ssh/known_hosts. Las próximas veces
compara: si la huella cambió, te avisa en grande (puede ser un servidor reinstalado… o
alguien en el medio).

En lab, sshd ya corre y el usuario ubuntu NO tiene contraseña (PasswordAuthentication no):
la única forma de entrar es con una clave. Por eso no vas a poder usar ssh-copy-id, que pide
la contraseña una vez: la vas a instalar a mano, que es lo que hace ssh-copy-id por dentro.

Demo 1: el servidor por dentro: sshd corriendo en lab y su configuración.
EOF
}

TEORIA_TIT[2]="Generar el par e instalar la pública"
teoria_2() {
    cat <<'EOF'
   ssh-keygen -t ed25519 -C "alumno@vm"           genera el par en ~/.ssh/id_ed25519 (y .pub)
   ssh-keygen -t ed25519 -f ./clave -N ""         en otro archivo, sin frase (-N "")
      -t ed25519   el tipo de clave (moderno y corto; rsa -b 4096 es el viejo confiable)
      -C texto     un comentario, para reconocerla (queda al final de la .pub)
      -N frase     una frase que la protege: si te roban la privada, sin la frase no sirve
                   (para entrar a mano, conviene ponerle; para un script, -N "")

   Lo que hay en una .pub: una sola línea, 'ssh-ed25519 AAAAC3Nza… comentario'.

Instalarla en el servidor (lo que hace ssh-copy-id usuario@servidor):

   1. en el servidor, la carpeta ~/.ssh con permisos 700 (solo el dueño)
   2. agregar la línea de la .pub al FINAL de ~/.ssh/authorized_keys (sin borrar las que había)
   3. authorized_keys con permisos 600

   Si los permisos son más abiertos (que el grupo u otros puedan escribir), sshd IGNORA el
   archivo, por seguridad: alguien podría agregar su clave. Es el error más común.

   ssh-copy-id -i ./clave.pub ubuntu@IP     hace los tres pasos, pidiendo la contraseña una vez
   (en lab no hay contraseña: lo hacés con lxc exec, como root del contenedor)

Del lado tuyo, la privada también tiene que ser 600: si no, ssh se niega a usarla
('UNPROTECTED PRIVATE KEY FILE').

Demo 2: un par de claves por dentro: qué hay en cada archivo y sus permisos.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ UNPROTECTED PRIVATE KEY FILE   y ssh se niega
    Tu clave privada se puede leer por otros.   → chmod 600 clave
  ✘ copiar la clave PRIVADA al servidor
    La privada no sale nunca de tu máquina. Al servidor va la .pub.
  ✘ Permission denied (publickey) después de instalarla
    Los permisos de ~/.ssh (700) o de authorized_keys (600) en el servidor son flojos.

Machete:

  ssh-keygen -t ed25519 [-f archivo] [-C comentario] · ssh-keygen -lf clave.pub (la huella)
  ~/.ssh/authorized_keys (600) · ~/.ssh (700) · ssh-copy-id [-i clave.pub] usuario@servidor

Dónde leerlo:

  man ssh-keygen  →  /-t   /-f   /-C      man ssh-copy-id
  man sshd  →  /AUTHORIZED_KEYS FILE FORMAT

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    lab_restaurar || return 1
    printf 'informe que viaja por ssh\n' > informe.txt
}

_ip() { local r; r=$(lxc list "$LAB" -c 4 -f csv 2>/dev/null); echo "${r%% *}"; }
_ssh() { ssh -F /dev/null -i ./clave -o BatchMode=yes -o ConnectTimeout=5 -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile=./known_hosts ubuntu@"$(_ip)" "$@"; }

# ── demos ───────────────────────────────────────────────────────────────────
DEMO_TIT[1]="el servidor por dentro: sshd en lab"
DEMO_CMD[1]='lxc exec $LAB -- systemctl is-active ssh
lxc exec $LAB -- bash -c "cat /etc/ssh/sshd_config.d/*.conf"
lxc exec $LAB -- ls -la /home/ubuntu/.ssh'
DEMO_TXT[1]="sshd corre en lab, y su configuración dice PasswordAuthentication no: solo claves. El usuario
ubuntu tiene ~/.ssh (700) con un authorized_keys vacío (600): todavía nadie puede entrar."

DEMO_TIT[2]="por dentro: un par de claves"
DEMO_UNO[2]=1
DEMO_CMD[2]='ssh-keygen -q -t ed25519 -f demo_clave -N "" -C "demo"
ls -l demo_clave demo_clave.pub
head -c 70 demo_clave; echo " …"
cat demo_clave.pub
ssh-keygen -l -f demo_clave.pub'
DEMO_TXT[2]="La privada (600) es un bloque que empieza con BEGIN OPENSSH PRIVATE KEY: nunca sale de tu
máquina. La pública es UNA línea (tipo, la clave y el comentario): esa se copia. ssh-keygen -l
muestra su huella, la misma que ve el servidor."

# ── pasos ───────────────────────────────────────────────────────────────────
PASO_TXT[1]="En el sandbox, generá un par de claves ed25519 en el archivo clave (y clave.pub), sin frase."
PASO_AYUDA[1]="ssh-keygen, con el tipo, el archivo y la frase vacía."
PASO_AYUDA2[1]="ssh-keygen -t ed25519 -f ./clave -N \"\". Sin -f, la guardaría en ~/.ssh/id_ed25519 (tu clave de
siempre: no la toques acá)."
PASO_SOL[1]="ssh-keygen -q -t ed25519 -f ./clave -N '' -C aula-ssh"
PASO_OK[1]="clave (la privada, 600) y clave.pub (la pública, 644). La privada no sale nunca del sandbox.
Sin -N '', ssh-keygen te pedía una frase: para entrar a mano conviene; para scripts, no.
cat clave.pub: una sola línea, 'ssh-ed25519 AAAA… aula-ssh'."
verificar_1() {
    check_existe "existe clave (la privada)" clave f
    check_existe "existe clave.pub (la pública)" clave.pub f
    check_eq "la privada tiene permisos 600" 600 "$(stat -c %a clave 2>/dev/null)"
    if grep -q '^ssh-ed25519 ' clave.pub 2>/dev/null; then pass "es de tipo ed25519"; else fail "es de tipo ed25519" "ssh-ed25519 …" "$(cut -d' ' -f1 clave.pub 2>/dev/null)"; fi
}

PASO_TIPO[2]=respuesta
PASO_TXT[2]="¿Cuál de los dos archivos se copia al servidor? (el nombre)"
PASO_RESP[2]='clave.pub|.pub|la pub|la publica|la pública'
PASO_AYUDA[2]="Una se comparte, la otra no sale nunca de tu máquina."
PASO_AYUDA2[2]="El servidor guarda las PÚBLICAS de quienes pueden entrar. La privada es la que prueba que
sos vos: si alguien la tiene, ES vos."
PASO_SOL[2]='echo clave.pub'
PASO_OK[2]="clave.pub. La privada (clave) no se copia a ningún lado: si la perdés o te la roban,
generás un par nuevo y sacás la pública vieja de los authorized_keys.
Podés poner la misma pública en todos los servidores que quieras."

PASO_TXT[4]="Instalá clave.pub para el usuario ubuntu de lab: agregala al final de /home/ubuntu/.ssh/
authorized_keys (sin borrar lo que haya), con los permisos correctos y de dueño ubuntu."
PASO_AYUDA[4]="Como no hay contraseña (no sirve ssh-copy-id), entrás como root de lab con lxc exec y hacés
lo que haría ssh-copy-id."
PASO_AYUDA2[4]="La pública entra por la entrada estándar de un comando adentro, como ubuntu:
cat clave.pub | lxc exec lab -- su - ubuntu -c 'mkdir -p ~/.ssh && chmod 700 ~/.ssh &&
cat >> ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys'   (>> para agregar)"
PASO_SOL[4]="cat clave.pub | lxc exec \$LAB -- su - ubuntu -c 'mkdir -p ~/.ssh && chmod 700 ~/.ssh && cat >> ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys'"
PASO_OK[4]="authorized_keys de ubuntu tiene tu clave, con ~/.ssh en 700 y el archivo en 600, de ubuntu.
Es exactamente lo que hace ssh-copy-id (entrando con la contraseña una vez).
Con > en vez de >>, habrías borrado las claves que ya había. Con permisos flojos, sshd la ignora."
verificar_4() {
    if en_lab "grep -qF '$(cut -d' ' -f2 clave.pub 2>/dev/null)' /home/ubuntu/.ssh/authorized_keys" 2>/dev/null && [ -s clave.pub ]; then pass "tu clave está en authorized_keys de ubuntu"
    else fail "tu clave está en authorized_keys de ubuntu" "la línea de clave.pub" "no está"; fi
    check_eq "~/.ssh de ubuntu en 700" "700 ubuntu" "$(en_lab 'stat -c "%a %U" /home/ubuntu/.ssh' 2>/dev/null)"
    check_eq "authorized_keys en 600, de ubuntu" "600 ubuntu" "$(en_lab 'stat -c "%a %U" /home/ubuntu/.ssh/authorized_keys' 2>/dev/null)"
}

PASO_TIPO[3]=respuesta
PASO_TXT[3]="¿Qué permisos (en octal) tiene que tener tu clave privada para que ssh acepte usarla?"
PASO_RESP[3]='600|0600|400|0400'
PASO_AYUDA[3]="Solo vos tenés que poder leerla."
PASO_AYUDA2[3]="Si el grupo u otros pueden leerla, ssh dice UNPROTECTED PRIVATE KEY FILE y no la usa.
rw------- en octal (lección de permisos)."
PASO_SOL[3]='echo 600'
PASO_OK[3]="600 (rw-------), o 400 (solo lectura para vos). ssh-keygen ya la crea así.
Si la copiás a otro lado con cp, o la bajás de algún lugar, revisá con ls -l y chmod 600.
Del lado del servidor: ~/.ssh en 700 y authorized_keys en 600."

PASO_TIPO[5]=respuesta
PASO_TXT[5]="¿Qué archivo, en el SERVIDOR, lista las claves públicas que pueden entrar con un usuario? (la ruta,
desde el home de ese usuario)"
PASO_RESP[5]='~/.ssh/authorized_keys|.ssh/authorized_keys|authorized_keys|/home/ubuntu/.ssh/authorized_keys'
PASO_AYUDA[5]="Lo usaste en el paso 4."
PASO_AYUDA2[5]="Está en la carpeta .ssh del usuario con el que entrás; cada línea es una clave pública."
PASO_SOL[5]="echo '~/.ssh/authorized_keys'"
PASO_OK[5]="~/.ssh/authorized_keys: una clave pública por línea. Sacar a alguien es borrar su línea.
En una auditoría se revisan todos (find /home -name authorized_keys): una clave que nadie
reconoce es una puerta trasera.
Y del lado del cliente, ~/.ssh/known_hosts guarda las huellas de los servidores."

PASO_TIPO[6]=respuesta
PASO_TXT[6]="Para cerrar: ¿qué comando copia tu clave pública a un servidor, pidiéndote la contraseña una sola
vez (lo que hiciste a mano en el paso 4)?"
PASO_RESP[6]='ssh-copy-id'
PASO_AYUDA[6]="Su nombre dice lo que hace: copiar el id de ssh."
PASO_AYUDA2[6]="Hace los tres pasos del 3 (carpeta 700, agregar con >>, archivo 600) entrando con la
contraseña. Después, ya entrás con la clave."
PASO_SOL[6]='echo ssh-copy-id'
PASO_OK[6]="ssh-copy-id -i ~/.ssh/id_ed25519.pub usuario@servidor. En un servidor nuevo, es lo primero que
se hace; después, PasswordAuthentication no en sshd_config, y solo se entra con clave.
Así entrás a tu VM desde Windows, y así se administra cualquier servidor."

cierre() {
    cat <<'EOF'
  1. ¿Qué mitad de la clave va al servidor, y cuál no sale nunca de tu máquina?
  2. ¿Qué es authorized_keys, y dónde está?
  3. ¿Por qué ssh se niega a usar una clave privada con permisos 644?
EOF
}
