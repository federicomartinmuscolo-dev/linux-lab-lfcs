# Lección del Aula · kernel y NAT, parte 2 de 2: redirección de puertos y NAT con nftables (desbloquea
# "kernel-red"). Versión 4 (cápsula). Cierra la serie sysctl → nat. Adentro del contenedor lab, como
# root. preparar levanta una "app" de prueba en el 8080 (python3 -m http.server).
LECCION_ID=nat
LECCION_VERSION=4
LECCION_LXD=1
LECCION_TITULO="Kernel y NAT 2/2: redirigir puertos y hacer NAT con nftables"
LECCION_ATOMO=kernel-red
LECCION_MINUTOS=25
LECCION_COMANDOS="nft"
LECCION_INSTALAR="hacé primero la lección lxd (aula empezar lxd)"
LECCION_APRENDES='NAT cambia direcciones en el camino: prerouting (el destino) y postrouting (el origen); redirect to :8080: el 80 de afuera llega al 8080 de adentro; dnat to IP:PUERTO manda a otra máquina (con ip_forward en 1); masquerade: salir con la IP de la interfaz; lo que nace adentro no pasa por prerouting'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: el camino de un paquete, y dónde se cambian las direcciones"
teoria_1() {
    cat <<'EOF'
Repaso: un parámetro de red se cambia con sysctl (parte 1), y las reglas del kernel se
escriben con nft en tablas y cadenas enganchadas a un punto del camino (lección de nftables).

Ese camino tiene más puntos que input. Un paquete que llega a lab hace esto:

   entra por eth0
        │
   PREROUTING   ← acá se puede cambiar el DESTINO (DNAT, redirect)
        │
   ¿es para esta máquina?
      sí → INPUT → el programa que escucha (el firewall de la lección de nftables)
      no → FORWARD → sale hacia otra máquina (solo si net.ipv4.ip_forward = 1)
        │
   POSTROUTING  ← acá se puede cambiar el ORIGEN (SNAT, masquerade)
        │
   sale

NAT (traducción de direcciones) es eso: reescribir la IP o el puerto de un paquete en
el camino. Tres usos que pide el examen:

   REDIRECCIÓN   la app escucha en el 8080 (sin root), pero afuera tiene que verse en el 80
                 → en prerouting: lo que llega al 80 va al 8080 de esta misma máquina
   DNAT          lo que llega al 80 de esta máquina va al 80 de OTRA (un "port forward")
                 → en prerouting, y la máquina reenvía: ip_forward = 1
   MASQUERADE    otras máquinas salen a internet a través de esta, con SU IP
                 → en postrouting (es lo que hace tu router de casa, y lxdbr0 con lab)

Demo 1: desde tu VM, la app en el 8080 y nada en el 80.
EOF
}

TEORIA_TIT[2]="Con nft: la tabla nat, sus dos cadenas, y la trampa de lo local"
teoria_2() {
    cat <<'EOF'
Las reglas de NAT van en cadenas de tipo nat (no filter), en una tabla de familia ip:

   nft add table ip nat
   nft add chain ip nat previa '{ type nat hook prerouting priority dstnat; }'
   nft add chain ip nat salida '{ type nat hook postrouting priority srcnat; }'

   nft add rule ip nat previa tcp dport 80 redirect to :8080         redirección local
   nft add rule ip nat previa tcp dport 80 dnat to 10.83.3.50:80     a otra máquina
   nft add rule ip nat salida oifname "eth0" masquerade              salir con la IP de eth0

   sysctl -w net.ipv4.ip_forward=1   (y en /etc/sysctl.d, parte 1) para DNAT y masquerade

Lo que el programa ve: después de un redirect, la conexión le llega al 8080 como si el otro
lado hubiera pedido el 8080. Nadie escucha en el 80 (ss -tln no lo muestra): el 80 existe
solo en la regla.

La trampa de lo local: prerouting es para lo que ENTRA por una interfaz. Un curl desde
adentro de lab a su propio 80 no pasa por prerouting (sale por output), así que el redirect
no lo ve: adentro, curl localhost:80 falla aunque desde afuera ande. (Para lo local hace
falta la misma regla en una cadena con hook output.)

   ¿Cómo se prueba? Siempre desde AFUERA: curl desde tu VM a la IP de lab.

Demo 2: el redirect, desde afuera y desde adentro (en una tabla aparte, que después se borra).
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ la cadena de NAT con type filter
    Un redirect solo vale en una cadena type nat.   → type nat hook prerouting priority dstnat
  ✘ "lo probé desde el servidor y no anda"
    Lo local no pasa por prerouting.   → probalo desde afuera (o agregá la regla en output)
  ✘ dnat a otra máquina y no llega
    Sin ip_forward = 1, el kernel no reenvía.   → sysctl, y en /etc/sysctl.d para que dure
  ✘ ss -tln no muestra el 80 y creés que no anda
    Es así: nadie escucha en el 80, la regla lo cambia antes.   → curl desde afuera
  ✘ masquerade en prerouting
    Cambiar el ORIGEN es al salir.   → postrouting, con oifname "INTERFAZ"

Machete:

  nft add table ip nat
  nft add chain ip nat previa '{ type nat hook prerouting priority dstnat; }'
  nft add chain ip nat salida '{ type nat hook postrouting priority srcnat; }'
  … tcp dport 80 redirect to :8080 · … tcp dport 80 dnat to IP:PUERTO
  … oifname "eth0" masquerade · sysctl net.ipv4.ip_forward
  que dure: /etc/nftables.conf y systemctl enable nftables (lección de nftables)

Dónde leerlo:

  man nft   →  /^NAT STATEMENTS   (redirect, dnat, snat, masquerade)   /^ +nat$   (prioridades)
EOF
}

preparar() {
    lab_restaurar || return 1
    en_lab "mkdir -p /srv/app && echo 'hola desde la app (8080)' > /srv/app/index.html
        setsid python3 -m http.server 8080 --directory /srv/app </dev/null >/dev/null 2>&1 &
        sleep 1" >/dev/null 2>&1
}

_ip() { lab_ip; }
_llega() { curl -s --max-time 3 "http://$(_ip):$1/" 2>/dev/null | grep -q 'hola desde la app' && echo sí || echo no; }
_nat() { en_lab 'nft list table ip nat' 2>/dev/null; }

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="desde tu VM: la app en el 8080, y nada en el 80"
DEMO_UNO[1]=1
DEMO_CMD[1]='ip=$(lxc list $LAB -c 4 -f csv | cut -d" " -f1)
lxc exec $LAB -- ss -tln
curl -s --max-time 3 http://$ip:8080/
curl -s --max-time 3 http://$ip:80/ || echo "al 80: nada (código $?)"'
DEMO_TXT[1]="La app atiende en el 8080; en el 80 no escucha nadie, así que curl dice que no (código 7:
connection refused). Un programa común no puede escuchar en un puerto menor que 1024 sin root
(lección de puertos): por eso las apps usan 8080 y el NAT las muestra en el 80."

DEMO_TIT[2]="por dentro: un redirect, desde afuera y desde adentro (tabla aparte, se borra al final)"
DEMO_UNO[2]=1
DEMO_CMD[2]='ip=$(lxc list $LAB -c 4 -f csv | cut -d" " -f1)
lxc exec $LAB -- bash -c "nft add table ip demo; nft add chain ip demo previa \"{ type nat hook prerouting priority dstnat; }\"; nft add rule ip demo previa tcp dport 81 redirect to :8080"
echo "desde tu VM, al 81:"; curl -s --max-time 3 http://$ip:81/
echo "desde adentro de lab, al 81:"; lxc exec $LAB -- bash -c "curl -s --max-time 3 http://127.0.0.1:81/ || echo nada, código \$?"
lxc exec $LAB -- nft delete table ip demo'
DEMO_TXT[2]="Desde tu VM, el 81 contesta la app del 8080: el paquete entró por eth0 y prerouting le cambió
el puerto. Desde adentro, el mismo pedido no pasa por prerouting y nadie atiende en el 81.
La demo usa el 81 (no el 80 de tus pasos) y borra su tabla al final."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TXT[1]="Adentro de lab: creá la tabla ip nat, con una cadena previa de tipo nat enganchada a
prerouting (priority dstnat)."
PASO_AYUDA[1]="Como en la lección de nftables, pero la familia es ip y la cadena es de type nat."
PASO_AYUDA2[1]="nft add table ip nat
nft add chain ip nat previa '{ type nat hook prerouting priority dstnat; }'"
PASO_SOL[1]="nft add table ip nat && nft add chain ip nat previa '{ type nat hook prerouting priority dstnat; }'"
PASO_OK[1]="La cadena previa ya está en el camino de todo lo que entra a lab, antes de decidir a dónde va.
Vacía no cambia nada. Con type filter en vez de type nat, nft habría aceptado la cadena,
pero un redirect adentro te daría error: cada tipo de cadena admite sus acciones."
verificar_1() {
    if grep -qE 'type nat hook prerouting' <<< "$(_nat)"; then pass "hay una cadena nat en prerouting"; else fail "hay una cadena nat en prerouting" "type nat hook prerouting" "no está"; fi
}

PASO_TXT[2]="Que lo que llegue al puerto 80 de lab lo atienda la app del 8080. Probalo desde tu VM:
curl a la IP de lab, al 80."
PASO_AYUDA[2]="Una regla en previa: el puerto destino 80, y la acción que lo manda a otro puerto de esta
misma máquina."
PASO_AYUDA2[2]="nft add rule ip nat previa tcp dport 80 redirect to :8080. Desde la VM:
curl --max-time 3 http://IP_DE_LAB/   (sin puerto: http usa el 80)"
PASO_SOL[2]="nft add rule ip nat previa tcp dport 80 redirect to :8080"
PASO_OK[2]="Desde tu VM, http://IP_DE_LAB/ contesta la app. El paquete entró al 80; prerouting le
cambió el destino al 8080 antes de buscar quién escucha. Así se publica en el 80 una app que
corre sin root. Sin la cadena previa del paso 1, nft no tenía dónde poner la regla."
verificar_2() { check_eq "desde tu VM, el 80 de lab contesta la app" sí "$(_llega 80)"; }

PASO_TIPO[3]=respuesta
PASO_TXT[3]="Ahora, desde ADENTRO de lab: ¿curl http://127.0.0.1:80/ contesta la app? Probalo y respondé
sí o no."
PASO_RESP[3]='no'
PASO_AYUDA[3]="Probalo. ¿Por qué cadena pasa algo que nace adentro de lab?"
PASO_AYUDA2[3]="curl -s --max-time 3 http://127.0.0.1:80/; echo \$?. Lo local sale por output, no entra por
prerouting: la regla del paso 2 no lo ve."
PASO_SOL[3]="curl -s --max-time 3 http://127.0.0.1:80/ >/dev/null 2>&1 && echo sí || echo no"
PASO_OK[3]="No: desde adentro, nadie atiende en el 80. La regla está en prerouting, y un pedido que nace
en lab nunca pasa por ahí. Es la causa número uno de 'el NAT no anda': se prueba desde el
mismo servidor. Probá siempre desde afuera (o agregá la regla también en una cadena output)."

PASO_TXT[4]="lab va a hacer de router para otras máquinas: que reenvíe paquetes (ip_forward, ahora y para
siempre) y que lo que salga por eth0 salga con la IP de lab (en una cadena salida, postrouting)."
PASO_AYUDA[4]="Dos partes: el parámetro del kernel (parte 1) y una regla de masquerade en postrouting."
PASO_AYUDA2[4]="echo 'net.ipv4.ip_forward = 1' > /etc/sysctl.d/60-router.conf && sysctl --system
nft add chain ip nat salida '{ type nat hook postrouting priority srcnat; }'
nft add rule ip nat salida oifname \"eth0\" masquerade"
PASO_SOL[4]="echo 'net.ipv4.ip_forward = 1' > /etc/sysctl.d/60-router.conf && sysctl -q -p /etc/sysctl.d/60-router.conf && nft add chain ip nat salida '{ type nat hook postrouting priority srcnat; }' && nft add rule ip nat salida oifname eth0 masquerade"
PASO_OK[4]="Con ip_forward en 1, lab reenvía lo que no es para él; con masquerade, lo que sale por eth0
lleva la IP de lab como origen, y las respuestas vuelven a lab (que las devuelve a quien
corresponde). Sin masquerade, las respuestas irían a una IP que afuera nadie conoce."
verificar_4() {
    check_eq "ip_forward está en 1" 1 "$(en_lab 'sysctl -n net.ipv4.ip_forward' 2>/dev/null)"
    if en_lab 'grep -rqE "^ *net\.ipv4\.ip_forward *= *1" /etc/sysctl.d /etc/sysctl.conf' 2>/dev/null; then pass "y queda para siempre (sysctl.d)"; else fail "y queda para siempre (sysctl.d)" "net.ipv4.ip_forward = 1 en un archivo" "no está"; fi
    local n; n=$(_nat)
    if grep -qE 'type nat hook postrouting' <<< "$n"; then pass "hay una cadena nat en postrouting"; else fail "hay una cadena nat en postrouting" "type nat hook postrouting" "no está"; fi
    if grep -qE 'oifname "eth0" masquerade' <<< "$n"; then pass "masquerade al salir por eth0"; else fail "masquerade al salir por eth0" "oifname \"eth0\" masquerade" "no está"; fi
}

PASO_TXT[5]="Que el NAT sobreviva al reinicio: guardalo en /etc/nftables.conf (con flush ruleset arriba) y
habilitá el servicio. (El check reinicia lab y prueba el 80 desde tu VM; la app la vuelve a
levantar el check.)"
PASO_AYUDA[5]="Lo mismo que en la lección de nftables: el archivo, revisarlo con -c, y enable."
PASO_AYUDA2[5]="echo 'flush ruleset' > /etc/nftables.conf; nft list ruleset >> /etc/nftables.conf;
nft -c -f /etc/nftables.conf; systemctl enable nftables"
PASO_SOL[5]="echo 'flush ruleset' > /etc/nftables.conf && nft list ruleset >> /etc/nftables.conf && nft -c -f /etc/nftables.conf && systemctl enable -q nftables"
PASO_OK[5]="Después de reiniciar, el 80 sigue llegando a la app: nftables cargó tu tabla nat al arrancar, y
systemd-sysctl, tu ip_forward. Las dos mitades de un router (el parámetro y las reglas)
tienen que durar: con una sola, anda hasta el primer reinicio."
verificar_5() {
    local e; e=$(en_lab 'systemctl is-enabled nftables' 2>/dev/null)
    check_eq "el servicio nftables está habilitado" enabled "$e"
    if en_lab 'grep -q "table ip nat" /etc/nftables.conf' 2>/dev/null; then pass "nftables.conf tiene tu tabla nat"; else fail "nftables.conf tiene tu tabla nat" "table ip nat" "no está"; return; fi
    # el reinicio de verdad, solo con todo guardado (si no, se perderían tus reglas)
    [ "$e" = enabled ] || return 0
    lab_reiniciar
    # la app no es un servicio: se vuelve a levantar para probar
    en_lab "setsid python3 -m http.server 8080 --directory /srv/app </dev/null >/dev/null 2>&1 & sleep 1" >/dev/null 2>&1
    check_eq "después de reiniciar, el 80 llega a la app" sí "$(_llega 80)"
    check_eq "y ip_forward sigue en 1" 1 "$(en_lab 'sysctl -n net.ipv4.ip_forward' 2>/dev/null)"
}

cierre() {
    cat <<'EOF'
  1. ¿En qué punto del camino se cambia el destino de un paquete, y en cuál el origen?
  2. ¿Por qué un redirect no se ve con ss -tln?
  3. ¿Por qué probar el NAT desde el mismo servidor engaña?
  4. ¿Qué dos cosas tienen que durar al reiniciar para que una máquina siga siendo router?
EOF
}
