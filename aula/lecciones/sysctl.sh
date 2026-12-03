# Lección del Aula · kernel y NAT, parte 1 de 2: los parámetros del kernel con sysctl (temporal y
# permanente). Versión 4 (cápsula). Abre la serie sysctl → nat (el desafío "kernel-red" lo desbloquea
# la parte 2). Adentro del contenedor lab, como root: ahí solo los parámetros de RED son de lab.
LECCION_ID=sysctl
LECCION_VERSION=4
LECCION_LXD=1
LECCION_TITULO="Kernel y NAT 1/2: los parámetros del kernel con sysctl (ahora y para siempre)"
LECCION_ATOMO=""
LECCION_MINUTOS=25
LECCION_COMANDOS="sysctl ping"
LECCION_INSTALAR="hacé primero la lección lxd (aula empezar lxd)"
LECCION_APRENDES='sysctl lee y cambia parámetros del kernel: son archivos de /proc/sys; sysctl -w cambia AHORA (se pierde al reiniciar); /etc/sysctl.d/NN-nombre.conf y sysctl --system: para siempre, y ahí el ÚLTIMO archivo gana; en un contenedor solo cambian los de red: el resto es del kernel de tu VM'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: perillas del kernel, que son archivos"
teoria_1() {
    cat <<'EOF'
El kernel tiene cientos de perillas: si reenvía paquetes entre redes, si contesta el ping,
cuánta memoria usa como caché… Se ven como ARCHIVOS en /proc/sys (lección de la FHS: /proc
no está en el disco, lo inventa el kernel), y sysctl las nombra con puntos:

   net.ipv4.ip_forward          =   /proc/sys/net/ipv4/ip_forward
   net.ipv4.icmp_echo_ignore_all =  /proc/sys/net/ipv4/icmp_echo_ignore_all
   vm.swappiness                =   /proc/sys/vm/swappiness

   sysctl net.ipv4.ip_forward              leer una          (= cat del archivo)
   sysctl -a | grep icmp                   todas, y filtrar
   sysctl -w net.ipv4.icmp_echo_ignore_all=1      cambiarla AHORA

0 y 1 casi siempre son apagado y encendido. Las más vistas en un servidor:

   net.ipv4.ip_forward              1: reenviar paquetes entre interfaces (un router, NAT)
   net.ipv4.icmp_echo_ignore_all    1: no contestar el ping
   net.core.somaxconn               cuántas conexiones en espera acepta un puerto
   vm.swappiness                    cuánto prefiere usar swap (0 a 100)

En un contenedor hay una sutileza: lab tiene su PROPIA red (lección de lxd), así que los
parámetros net.* son de lab. Los demás (vm.*, kernel.*) son del kernel de tu VM, que lab
comparte: lab no los puede cambiar. Y sysctl -w igual imprime el valor pedido, con un
"permission denied" arriba: leé siempre el error, no solo la última línea.

Demo 1: el mismo parámetro, como archivo y con sysctl. Demo 2: el ping, antes y después.
EOF
}

TEORIA_TIT[2]="Para siempre: sysctl.d, y el último gana"
teoria_2() {
    cat <<'EOF'
Lo de sysctl -w vive en el kernel: al reiniciar, vuelve al valor de fábrica. Para que dure,
va en un archivo:

   /etc/sysctl.d/60-ping.conf          lo tuyo (una línea por parámetro, sin -w)
       net.ipv4.icmp_echo_ignore_all = 1

   sysctl --system                     aplica todos los archivos ahora (lo mismo que al arrancar;
                                       en lab se queja de dos kernel.apparmor_…: son de tu VM)
   sysctl -p /etc/sysctl.d/60-ping.conf    aplica uno solo

Al arrancar, systemd-sysctl lee /etc/sysctl.d/*.conf (y otras carpetas) EN ORDEN
alfabético, y cada archivo pisa lo anterior. Entonces, al revés que sshd (lección de sshd,
donde el primero gana), acá el ÚLTIMO gana:

   60-ping.conf      net.ipv4.icmp_echo_ignore_all = 1
   90-viejo.conf     net.ipv4.icmp_echo_ignore_all = 0     ← se lee después: gana el 0

   sysctl --system te muestra el orden: "* Applying /etc/sysctl.d/60-ping.conf ..."

Por eso, antes de agregar, mirá qué hay: grep -r ip_forward /etc/sysctl.d /etc/sysctl.conf.

(Hay otra vieja conocida: /etc/sysctl.conf, un solo archivo para todo. Sigue andando, pero
lo prolijo es un archivo por tema en sysctl.d.)

Demo 3: sysctl --system y el orden en que aplica.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ sysctl -w, reiniciás, y volvió al valor de antes
    -w es solo ahora.   → un archivo en /etc/sysctl.d y sysctl --system
  ✘ el archivo está, pero al reiniciar gana otro valor
    Un archivo posterior (90-…, 99-…) lo pisa.   → grep -r en /etc/sysctl.d, el último gana
  ✘ sysctl -w net.ipv4.ip_forward = 1   (con espacios)
    Con -w va pegado: clave=valor.   (en los archivos, los espacios sí se permiten)
  ✘ "permission denied" y creés que cambió
    En un contenedor, lo que no es de red es de la VM.   → sysctl CLAVE otra vez, y mirá

Machete:

  sysctl CLAVE · sysctl -a | grep PALABRA · cat /proc/sys/RUTA/CON/BARRAS
  sysctl -w CLAVE=VALOR                     ahora
  /etc/sysctl.d/NN-tema.conf  +  sysctl --system      para siempre (el último gana)
  sysctl -p ARCHIVO                         aplicar un archivo
  ping -c 1 -W 2 IP                         un paquete, 2 segundos de espera (lección de red)

Dónde leerlo:

  man sysctl        →  /-w   /--system   /-p
  man sysctl.d      →  /CONFIGURATION DIRECTORIES AND PRECEDENCE   (el orden)
EOF
}

preparar() {
    lab_restaurar || return 1
    # un archivo viejo que, al reiniciar, deshace lo que pide el paso 4
    en_lab "printf '# heredado: que conteste el ping\nnet.ipv4.icmp_echo_ignore_all = 0\n' > /etc/sysctl.d/90-viejo.conf" >/dev/null 2>&1
}

_ip() { lab_ip; }
_ping() { ping -c 1 -W 2 "$(_ip)" >/dev/null 2>&1 && echo contesta || echo "no contesta"; }
_valor() { en_lab "sysctl -n $1" 2>/dev/null; }
_swappiness() { en_lab 'sysctl -n vm.swappiness' 2>/dev/null; }

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="el mismo parámetro, como archivo y con sysctl"
DEMO_CMD[1]='lxc exec $LAB -- cat /proc/sys/net/ipv4/icmp_echo_ignore_all
lxc exec $LAB -- sysctl net.ipv4.icmp_echo_ignore_all
lxc exec $LAB -- bash -c "sysctl -a 2>/dev/null | grep -c ."'
DEMO_TXT[1]="El archivo dice 0 y sysctl dice lo mismo, con su nombre: son la misma perilla. La última
línea cuenta cuántos parámetros ve lab: cientos (y los de vm.* y kernel.* son los de tu VM)."

DEMO_TIT[2]="por dentro: el ping desde tu VM, antes y después (y la demo lo deja como estaba)"
DEMO_UNO[2]=1
DEMO_CMD[2]='ip=$(lxc list $LAB -c 4 -f csv | cut -d" " -f1)
v=$(lxc exec $LAB -- sysctl -n net.ipv4.icmp_echo_ignore_all)
ping -c 1 -W 2 $ip | grep -E "transmitted|100%"
lxc exec $LAB -- sysctl -w net.ipv4.icmp_echo_ignore_all=1
ping -c 1 -W 2 $ip | grep -E "transmitted|100%"
lxc exec $LAB -- sysctl -qw net.ipv4.icmp_echo_ignore_all=$v'
DEMO_TXT[2]="Primero, 1 paquete enviado y 1 recibido. Con el parámetro en 1, el kernel de lab sigue
recibiendo el ping pero no contesta: 0 received, 100% packet loss. Al final la demo lo vuelve
al valor que tenía, para no tocar tus pasos."

DEMO_TIT[3]="sysctl --system: qué archivos aplica, y en qué orden"
DEMO_CMD[3]='lxc exec $LAB -- ls /etc/sysctl.d
lxc exec $LAB -- bash -c "sysctl --system 2>&1 | grep Applying"'
DEMO_TXT[3]="Uno por uno, en orden alfabético (las carpetas del sistema primero, /etc/sysctl.conf al final).
90-viejo.conf se aplica después que cualquier 60-…: lo que diga sobre un parámetro, gana."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TIPO[1]=respuesta
PASO_TXT[1]="¿Qué archivo de /proc/sys corresponde al parámetro net.ipv4.ip_forward? (La ruta completa.)"
PASO_RESP[1]='/proc/sys/net/ipv4/ip_forward'
PASO_AYUDA[1]="El nombre de sysctl es la ruta adentro de /proc/sys, con puntos en vez de barras."
PASO_AYUDA2[1]="net.ipv4.ip_forward → net/ipv4/ip_forward, colgado de /proc/sys. Probalo adentro de lab:
cat /proc/sys/net/ipv4/ip_forward"
PASO_SOL[1]="echo /proc/sys/net/ipv4/ip_forward"
PASO_OK[1]="/proc/sys/net/ipv4/ip_forward: cat lo lee y echo 1 > lo cambia, igual que sysctl. sysctl es
más cómodo (nombres con puntos, -a para buscar, -w para cambiar) y es lo que leen los
archivos de sysctl.d. Pero saber que es un archivo explica por qué se pierde al reiniciar."

PASO_TXT[2]="Que lab deje de contestar el ping, AHORA (sin archivos todavía). Probalo desde tu VM."
PASO_AYUDA[2]="sysctl -w, con el parámetro que ignora los pedidos de eco (el ping)."
PASO_AYUDA2[2]="sysctl -w net.ipv4.icmp_echo_ignore_all=1 (pegado, sin espacios). Desde la VM:
ping -c 1 -W 2 IP_DE_LAB (tiene que dar 100% packet loss)."
PASO_SOL[2]="sysctl -qw net.ipv4.icmp_echo_ignore_all=1"
PASO_OK[2]="lab no contesta: el ping llega, pero el kernel lo ignora. Es el cambio más rápido que hay, y
el más frágil: vive en el kernel, y al reiniciar lab vuelve a 0.
Con espacios (… = 1), sysctl -w lo habría rechazado."
verificar_2() {
    check_eq "el parámetro está en 1" 1 "$(_valor net.ipv4.icmp_echo_ignore_all)"
    check_eq "desde tu VM, lab no contesta el ping" "no contesta" "$(_ping)"
}

PASO_TXT[3]="Que dure: escribí el parámetro en /etc/sysctl.d/60-ping.conf y que, después de reiniciar lab,
siga sin contestar el ping. (El check reinicia lab para comprobarlo.)"
PASO_AYUDA[3]="El archivo lleva la línea sin -w. Pero ¿qué otros archivos hablan del mismo parámetro?"
PASO_AYUDA2[3]="echo 'net.ipv4.icmp_echo_ignore_all = 1' > /etc/sysctl.d/60-ping.conf. Después:
grep -r icmp_echo /etc/sysctl.d. 90-viejo.conf dice 0 y se lee después: gana. Sacalo, y
sysctl --system para aplicar."
PASO_SOL[3]="echo 'net.ipv4.icmp_echo_ignore_all = 1' > /etc/sysctl.d/60-ping.conf && rm /etc/sysctl.d/90-viejo.conf && sysctl -q -p /etc/sysctl.d/60-ping.conf"
PASO_OK[3]="Después de reiniciar, lab sigue sin contestar: al arrancar, systemd-sysctl leyó tu 60-ping.conf
y ya nadie lo pisa. Con 90-viejo.conf en su lugar, el 0 habría ganado (el último gana) y lab
volvía a contestar: andaba hasta el primer reinicio, el peor momento para enterarse."
verificar_3() {
    if en_lab 'grep -qE "^ *net\.ipv4\.icmp_echo_ignore_all *= *1" /etc/sysctl.d/60-ping.conf' 2>/dev/null; then pass "60-ping.conf tiene el parámetro"; else fail "60-ping.conf tiene el parámetro" "net.ipv4.icmp_echo_ignore_all = 1" "no está"; return; fi
    # el reinicio de verdad (solo si ya está el archivo: si no, se perdería lo que hiciste con -w)
    lab_reiniciar
    check_eq "después de reiniciar, sigue en 1" 1 "$(_valor net.ipv4.icmp_echo_ignore_all)"
    check_eq "y lab no contesta el ping" "no contesta" "$(_ping)"
}

PASO_TIPO[4]=respuesta
PASO_TXT[4]="Ahora un parámetro que no es de red: probá sysctl -w vm.swappiness=10 en lab. ¿Qué valor
tiene vm.swappiness después? (Preguntáselo otra vez a sysctl.)"
PASO_RESP[4]='@_swappiness'
PASO_AYUDA[4]="Leé TODA la salida de sysctl -w, no solo la última línea. Y después leelo de nuevo."
PASO_AYUDA2[4]="sysctl -w vm.swappiness=10 dice 'permission denied' y abajo igual imprime 10. Pero
sysctl vm.swappiness (o -n) muestra el que quedó de verdad."
PASO_SOL[4]="sysctl -w vm.swappiness=10 >/dev/null 2>&1; sysctl -n vm.swappiness"
PASO_OK[4]="No cambió: vm.swappiness es del kernel de tu VM, que lab comparte, y lab no lo puede tocar
(si pudiera, un contenedor manejaría la memoria de todos). Sus parámetros de red sí son suyos.
La trampa: sysctl -w imprimió el 10 igual, debajo del error."

PASO_TXT[5]="Un último parámetro de red, para siempre y aplicado ya: que net.core.somaxconn (las conexiones en
espera por puerto) sea 1024. En un archivo tuyo de /etc/sysctl.d."
PASO_AYUDA[5]="Otro archivo (o el mismo 60-…), y aplicarlo sin reiniciar."
PASO_AYUDA2[5]="echo 'net.core.somaxconn = 1024' > /etc/sysctl.d/60-red.conf && sysctl --system
(o sysctl -p /etc/sysctl.d/60-red.conf). Comprobalo: sysctl net.core.somaxconn"
PASO_SOL[5]="echo 'net.core.somaxconn = 1024' > /etc/sysctl.d/60-red.conf && sysctl -q -p /etc/sysctl.d/60-red.conf"
PASO_OK[5]="somaxconn 1024, ahora y después de reiniciar. Un servidor web con mucho tráfico lo sube para
no rechazar conexiones en los picos.
Si lo ponías solo con -w, el próximo reinicio lo devolvía a 4096 (o al de fábrica)."
verificar_5() {
    check_eq "net.core.somaxconn es 1024 ahora" 1024 "$(_valor net.core.somaxconn)"
    if en_lab 'grep -rqE "^ *net\.core\.somaxconn *= *1024" /etc/sysctl.d' 2>/dev/null; then pass "y está en /etc/sysctl.d"; else fail "y está en /etc/sysctl.d" "net.core.somaxconn = 1024 en un archivo" "no está"; fi
}

cierre() {
    cat <<'EOF'
  1. ¿Por qué un cambio con sysctl -w no sobrevive a un reinicio?
  2. En /etc/sysctl.d, ¿qué archivo gana si dos hablan del mismo parámetro? ¿Y en sshd_config.d?
  3. ¿Por qué un contenedor puede cambiar net.* pero no vm.swappiness?
  4. ¿Qué te dice sysctl --system que te ayuda a encontrar un archivo que te pisa?
EOF
}
