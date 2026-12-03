# Lección del Aula · LXD, parte 1 de 2: el contenedor lab (sin desafío propio: lo desbloquea
# snapshots). Versión 4 (cápsula). Se trabaja desde la VM, con lxc. Parte 2: snapshots.
LECCION_ID=lxd
LECCION_VERSION=4
LECCION_TITULO="LXD 1/2: un Ubuntu adentro de tu Ubuntu, el contenedor lab"
LECCION_ATOMO=
LECCION_MINUTOS=25
LECCION_COMANDOS="lxc lxd whoami snap"
LECCION_REQUIERE="lxc"
LECCION_INSTALAR="sudo snap install lxd && sudo usermod -aG lxd \$USER (salir y volver a entrar) && lxd init --auto --storage-backend=btrfs"
LECCION_APRENDES='contenedor, máquina virtual y contenedor de aplicación; el grupo lxd equivale a root; lxc launch, list e info; lxc exec lab -- comando: correr adentro; lxc file push y pull: copiar entre la VM y lab'

# ── teoría ──────────────────────────────────────────────────────────────────
TEORIA_TIT[1]="El modelo: contenedor, máquina virtual y contenedor de aplicación"
teoria_1() {
    cat <<'EOF'
Para practicar como root sin miedo a romper tu VM, hace falta OTRO Linux donde romper.
Hay tres maneras de tener 'otro Linux', y conviene no confundirlas:

   MÁQUINA VIRTUAL (tu VM en VMware)
      una computadora entera simulada: su propio kernel, su BIOS, sus discos virtuales.
      Aislamiento total, pero pesada: GBs de disco, arranca en un minuto.

   CONTENEDOR DE SISTEMA (LXD)
      un Ubuntu completo —usuarios, systemd, sudo, apt, ssh (lección de ssh)— pero que
      USA EL KERNEL de la máquina donde corre. No simula hardware: el kernel le arma una
      'burbuja' aparte.
      Liviano: arranca en un segundo y ocupa unos cientos de MB.

   CONTENEDOR DE APLICACIÓN (Docker: lección de docker)
      UN programa (nginx, una base de datos) con lo justo para correr. No tiene usuarios
      ni systemd adentro: es para distribuir y correr servicios, no para 'vivir' adentro.

   ┌──────────── tu VM (Ubuntu, kernel 6.x) ─────────────────────┐
   │  tus procesos        ┌── contenedor lab ──┐   ┌─ nginx ─┐   │
   │  bash, aula, rogue   │ su /, sus usuarios │   │ (docker)│   │
   │                      │ su systemd, su red │   └─────────┘   │
   │                      └────────────────────┘                 │
   └──────────────── UN solo kernel para todos ──────────────────┘

¿Cómo arma el kernel esa burbuja? Con dos herramientas que también usa Docker:

   · NAMESPACES (espacios de nombres): el contenedor ve SUS procesos (su propio PID 1), SU
     red, SUS usuarios, SU árbol de archivos. Para él, lo de afuera no existe.
   · CGROUPS: límites de CPU, memoria y disco para todo lo que corre adentro.

   Y un truco de usuarios: el root de adentro (UID 0) es, para el kernel, un usuario sin
   privilegios de afuera (UID 1000000 o similar). Si se escapara, no sería root en tu VM.

Por eso LXD es ideal para el Acto V: adentro sos root de verdad (crear cuentas, dar sudo, apt,
mount de imágenes), y si rompés algo, volvés atrás en un segundo con un snapshot.

Demo 1: LXD en tu VM: la versión, el almacenamiento y la red de los contenedores.
EOF
}

TEORIA_TIT[2]="Instalar e inicializar, y el grupo lxd (cuidado)"
teoria_2() {
    cat <<'EOF'
En Ubuntu, LXD viene como snap: otro sistema de paquetes, aparte de apt (lo ves con snap list):

   sudo snap install lxd                 instalarlo (si no lo hiciste al preparar la VM)
   sudo usermod -aG lxd $USER            entrar al grupo lxd (y volver a entrar a la sesión)
   lxd init --auto --storage-backend=btrfs     inicializar (una sola vez)
   lxd init                              lo mismo, preguntando cada cosa

lxd init crea dos cosas que después usan todos los contenedores:

   un ALMACENAMIENTO (storage pool)   dónde se guardan sus discos   →  lxc storage list
      ⚠ el tipo importa. Con 'dir' (el que elige --auto si no le decís nada), cada
      contenedor y cada SNAPSHOT es una copia completa (~1 GB). Con btrfs (o zfs), copian
      solo lo que cambia (copy-on-write): una foto cuesta casi nada y se hace en un
      instante. Con la guía del README queda un btrfs guardado en un archivo.
   una RED (lxdbr0)                   un puente interno, con DHCP y salida a internet por
                                      tu VM (NAT): los contenedores tienen IPs 10.x.x.x
                                                                    →  lxc network list

   (Y un PERFIL 'default' que dice qué disco y qué red recibe cada contenedor nuevo:
   lxc profile show default.)

LXD es un servicio (lxd, el demonio) y lxc es el CLIENTE con el que le hablás: todos los
comandos empiezan con lxc. (Hay otro proyecto llamado LXC, el 'abuelo' de LXD; no
confundir con el comando lxc.)

⚠ Lo más importante de esta parte: estar en el grupo lxd EQUIVALE A SER ROOT en tu VM.
   Cualquiera del grupo puede crear un contenedor que monte el disco de la VM y escribir lo
   que quiera. Por eso el grupo lxd (igual que el grupo docker: lección de docker) se trata
   como sudo: solo para quien ya tendría root. En una auditoría de seguridad es de lo
   primero que se mira:
   getent group lxd docker sudo

Demo 2: por dentro: el grupo lxd y el socket por el que lxc le habla al servicio.
EOF
}

TEORIA_TIT[3]="Imágenes y contenedores: launch, list, exec, stop, delete"
teoria_3() {
    cat <<'EOF'
Un contenedor nace de una IMAGEN, que se baja de un REMOTO (un servidor de imágenes):

   lxc remote list                     los remotos: ubuntu: (las oficiales de Ubuntu),
                                       images: (otras distros: debian, alpine, rocky…)
   lxc image list ubuntu: 26.04        imágenes disponibles   ·  lxc image list   las bajadas

   lxc launch ubuntu:26.04 lab         bajar la imagen (la primera vez), CREAR y ARRANCAR
   lxc launch images:debian/13 deb     otra distro, el mismo kernel
   lxc list                            los contenedores, su estado y su IP
   lxc info lab                        detalle: estado, PID, memoria, snapshots

Hablar con un contenedor sin 'entrar':

   lxc exec lab -- hostname            un comando adentro, como root (el -- separa: lo que
                                       sigue es el comando de adentro, no opciones de lxc)
   lxc exec lab -- bash                una shell de root adentro (exit para salir)
   lxc exec lab -- su - ubuntu         una shell como el usuario ubuntu (que tiene sudo)
   lxc shell lab                       atajo de 'entrar como root'

Copiar archivos entre tu VM y el contenedor:

   lxc file push nota.txt lab/root/    de la VM hacia adentro (lab/RUTA de adentro)
   lxc file pull lab/etc/hostname .    de adentro hacia la VM
   lxc file edit lab/etc/hosts         editar un archivo de adentro con tu editor

Ciclo de vida:

   lxc stop lab · lxc start lab · lxc restart lab
   lxc delete lab        borrarlo (tiene que estar parado; -f lo para y lo borra)

Demo 3: las imágenes que ya bajaste, y qué hay en un remoto.
EOF
}

TEORIA_TIT[4]="Errores típicos, machete y dónde leerlo"
teoria_4() {
    cat <<'EOF'
  ✘ 'permission denied' en el socket de lxd
    No estás en el grupo lxd (o no volviste a entrar después de agregarte).   → id
  ✘ lxc launch   y 'No storage pool found'
    Falta inicializar.   → lxd init --auto
  ✘ lxc exec lab bash -c 'ls -l'   y lxc se queja de la opción -l
    Faltó el --: lxc creyó que -c y -l eran para él.   → lxc exec lab -- bash -c 'ls -l'

Machete:

  lxc launch ubuntu:26.04 lab · lxc list · lxc info lab · lxc stop / start / delete lab
  lxc exec lab -- CMD · lxc exec lab -- su - ubuntu
  lxc file push ARCH lab/ruta/ · lxc file pull lab/ruta ARCH

Dónde leerlo:

  lxc help · lxc help exec · lxc help file   (man lxc no existe: su ayuda es lxc help)

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    printf 'nota que viene de la VM\n' > nota.txt
}

# ── demos ───────────────────────────────────────────────────────────────────
DEMO_TIT[1]="LXD en tu VM: la versión, el almacenamiento y la red"
DEMO_CMD[1]='lxc version
lxc storage list
lxc network list | grep -E "NAME|lxdbr0"'
DEMO_TXT[1]="lxc version muestra el cliente y el servidor (el demonio lxd). El almacenamiento 'default'
y la red lxdbr0 los creó lxd init: todos los contenedores van a usar esos dos. La red tiene
su propia IP (10.x.x.1): es la puerta de enlace de los contenedores."

DEMO_TIT[2]="por dentro: el grupo lxd y el socket del servicio"
DEMO_CMD[2]='id -nG
getent group lxd
ls -l /var/snap/lxd/common/lxd/unix.socket'
DEMO_TXT[2]="lxc le habla al servicio por un socket de Unix, que es de root y del grupo lxd (srw-rw----).
Estar en ese grupo es lo que te deja usar lxc sin sudo, y por eso es como tener root: el
servicio corre como root y hace lo que el grupo le pida."

DEMO_TIT[3]="las imágenes que ya bajaste, y los remotos"
DEMO_CMD[3]='lxc image list -c lfsu
lxc remote list -c nu | head -6'
DEMO_TXT[3]="lxc image list muestra las imágenes en tu caché (la de Ubuntu que se bajó la primera vez):
la próxima vez que lances un contenedor de esa imagen, no baja nada. Los remotos son de dónde
salen: ubuntu: para Ubuntu, images: para el resto de las distribuciones."

# ── pasos ───────────────────────────────────────────────────────────────────
_ip_lab() { local r; r=$(lxc list "$LAB" -c 4 -f csv 2>/dev/null); echo "${r%% *}"; }

PASO_TXT[1]="Creá y arrancá el contenedor lab, con Ubuntu 26.04."
PASO_AYUDA[1]="Hay un subcomando que baja la imagen, crea el contenedor y lo arranca, todo junto."
PASO_AYUDA2[1]="lxc launch REMOTO:IMAGEN NOMBRE. La imagen de Ubuntu 26.04 en el remoto ubuntu: se
llama ubuntu:26.04. La primera vez la baja (unos cientos de MB): esperá. La forma:
lxc launch ubuntu:26.04 lab"
PASO_SOL[1]='lxc launch ubuntu:26.04 $LAB >/dev/null 2>&1; sleep 3'
PASO_OK[1]="lab está RUNNING: un Ubuntu completo, con su systemd como PID 1, corriendo sobre el kernel
de tu VM. Tardó un par de segundos en arrancar (después de bajar la imagen, si fue la primera).
lxc launch = lxc init (crear) + lxc start (arrancar)."
verificar_1() { check_eq "lab existe y está corriendo" RUNNING "$(lxc list "$LAB" -c s -f csv 2>/dev/null)"; }

PASO_TIPO[2]=respuesta
PASO_TXT[2]="¿Qué dirección IPv4 tiene lab?"
PASO_RESP[2]='@_ip_lab'
PASO_AYUDA[2]="lxc list te la muestra (si está vacía, esperá unos segundos: está pidiendo IP)."
PASO_AYUDA2[2]="La columna IPV4 de lxc list dice 'IP (interfaz)'. Es de la red lxdbr0 que armó lxd init,
la misma 10.x.x.x de la demo 1. Respondé solo la IP."
PASO_SOL[2]='for i in $(seq 30); do r=$(lxc list $LAB -c 4 -f csv); [ -n "$r" ] && break; sleep 1; done; echo "${r%% *}"'
PASO_OK[2]="Esa IP la dio el DHCP de lxdbr0. Desde tu VM le llegás (ping, ssh); desde afuera de tu VM,
no: está detrás de la VM, como una red de casa detrás del router (NAT).
Adentro, ip -br a mostraría eth0 con esa misma dirección."

PASO_TXT[3]="Sin entrar al contenedor, creá adentro el archivo /root/hola.txt con el texto
'hola desde afuera'."
PASO_AYUDA[3]="lxc exec corre un comando adentro. Para una redirección, el comando de adentro tiene que
ser una shell."
PASO_AYUDA2[3]="lxc exec lab -- COMANDO lo corre adentro como root. Pero si escribís lxc exec lab -- echo
hola > /root/hola.txt, el > lo procesa TU shell, afuera (lección de redirecciones). Hay que
pasarle todo a una shell de adentro: lxc exec lab -- bash -c 'echo ... > /root/hola.txt'"
PASO_SOL[3]="lxc exec \$LAB -- bash -c 'echo \"hola desde afuera\" > /root/hola.txt'"
PASO_OK[3]="El archivo está ADENTRO del contenedor: en tu VM no hay ningún /root/hola.txt nuevo.
Si hubieras puesto el > sin bash -c, el archivo se habría intentado crear en tu VM (y como
/root de tu VM no es tuyo, habría dado Permission denied). El -- separa lo de lxc de lo
de adentro."
verificar_3() { check_eq "adentro de lab, /root/hola.txt dice lo pedido" "hola desde afuera" "$(en_lab 'cat /root/hola.txt' 2>/dev/null)"; }

PASO_TXT[4]="Copiá nota.txt (está en tu sandbox de la VM) a /root/ adentro de lab."
PASO_AYUDA[4]="lxc file tiene un subcomando para mandar archivos hacia adentro."
PASO_AYUDA2[4]="lxc file push ARCHIVO_DE_LA_VM CONTENEDOR/RUTA_DE_ADENTRO. La ruta de adentro va pegada
al nombre del contenedor: lab/root/ (con la barra final, a esa carpeta)."
PASO_SOL[4]='lxc file push nota.txt $LAB/root/'
PASO_OK[4]="nota.txt está en /root/ adentro de lab: lxc exec lab -- cat /root/nota.txt
El al revés es lxc file pull. Sirve para pasar scripts, configuraciones o logs entre la VM y
el contenedor sin montar nada."
verificar_4() { check_eq "adentro de lab está /root/nota.txt" "nota que viene de la VM" "$(en_lab 'cat /root/nota.txt' 2>/dev/null)"; }

PASO_TXT[5]="Traé a tu sandbox el os-release de ADENTRO de lab (el que dice qué distribución es), con el
nombre os-release-lab. Tiene que quedar un ARCHIVO común, no un enlace."
PASO_AYUDA[5]="El opuesto del paso anterior. Y mirá con ls -l qué trajiste: en Ubuntu, /etc/os-release
es un enlace."
PASO_AYUDA2[5]="lxc file pull CONTENEDOR/RUTA DESTINO. Si traés /etc/os-release, pull copia el ENLACE (que
apunta a /usr/lib/os-release), y en tu VM ese enlace lee el os-release DE LA VM, no el de
adentro. Traé el archivo real: lxc file pull lab/usr/lib/os-release os-release-lab"
PASO_SOL[5]='lxc file pull $LAB/usr/lib/os-release os-release-lab'
PASO_OK[5]="os-release-lab es el archivo de adentro. Si hubieras traído /etc/os-release, te quedaba un
enlace que, en tu VM, apunta al os-release de la VM: como las dos son Ubuntu, ni lo notabas
(con un contenedor Debian, habría dicho Ubuntu). Lección de enlaces, en vivo: un enlace
simbólico es una ruta, y se resuelve en la máquina donde lo leés."
verificar_5() {
    [ -e os-release-lab ] || [ -L os-release-lab ] || { fail "existe os-release-lab" "el archivo traído del contenedor" "no existe"; return; }
    if [ -L os-release-lab ]; then fail "os-release-lab es un archivo común" "un archivo con el contenido de adentro" "un enlace (a $(readlink os-release-lab))"; return; fi
    if grep -q '^NAME=' os-release-lab; then pass "os-release-lab es el os-release del contenedor"
    else fail "os-release-lab es el os-release del contenedor" "líneas NAME=…, VERSION=…" "otra cosa"; fi
}

PASO_TIPO[6]=respuesta
PASO_TXT[6]="Entrá a lab como el usuario ubuntu (no como root) y corré sudo whoami. ¿Qué responde?"
PASO_RESP[6]='root'
PASO_AYUDA[6]="lxc exec entra como root; para ser otro usuario, adentro se usa su."
PASO_AYUDA2[6]="lxc exec lab -- su - ubuntu te da una shell de login como ubuntu (el - carga su entorno).
Adentro, whoami dice ubuntu; con sudo adelante, el comando corre como root. exit para salir."
PASO_SOL[6]="lxc exec \$LAB -- su - ubuntu -c 'sudo whoami'"
PASO_OK[6]="root: el usuario ubuntu tiene sudo (en las imágenes de Ubuntu, sin contraseña, por un
archivo en /etc/sudoers.d/). En el Acto V vas a usar las dos entradas: como root directo
para administrar, y como un usuario con sudo para practicar sudo de verdad
(y visudo: lección de sudo)."

cierre() {
    cat <<'EOF'
  1. ¿Qué diferencia hay entre un contenedor LXD, una máquina virtual y un contenedor Docker?
  2. ¿Por qué estar en el grupo lxd es casi como ser root?
  3. ¿Para qué sirve el -- en  lxc exec lab -- comando ?
EOF
}
