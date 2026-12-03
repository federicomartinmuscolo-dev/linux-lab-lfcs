# Lección del Aula · firewall, parte 2 de 2: nftables por dentro (desbloquea "firewall"). Versión 4
# (cápsula). Cierra la serie ufw → nftables. Adentro del contenedor lab, como root; ufw queda apagado
# (en esta parte se escriben las reglas a mano). preparar levanta los servidores de prueba 8080 y 9090.
LECCION_ID=nftables
LECCION_VERSION=4
LECCION_LXD=1
LECCION_TITULO="Firewall 2/2: nftables por dentro (tablas, cadenas, el orden y que dure)"
LECCION_ATOMO=firewall
LECCION_MINUTOS=25
LECCION_COMANDOS="nft"
LECCION_INSTALAR="hacé primero la lección lxd (aula empezar lxd)"
LECCION_APRENDES='nftables: una tabla, una cadena enganchada a input, y reglas que se leen en orden; nft add table, add chain y add rule; add agrega al final e insert al principio: el orden decide; counter muestra qué regla coincide; /etc/nftables.conf y systemctl enable nftables: que quede al reiniciar'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: tablas, cadenas enganchadas al kernel, y reglas"
teoria_1() {
    cat <<'EOF'
Repaso de la parte 1: un firewall mira cada conexión que entra; la primera regla que
coincide decide, y si ninguna coincide, la política. ufw escribe esas reglas por vos.

El que de verdad filtra es el kernel, con nftables. nft es el comando para hablarle
directo (ufw, por debajo, termina en lo mismo). Se arma en tres niveles:

   TABLA      un cajón con nombre y FAMILIA:  ip (IPv4) · ip6 · inet (las dos)
     └─ CADENA   una lista de reglas ENGANCHADA a un punto del camino del paquete:
                    hook input     lo que llega a ESTA máquina      ← lo de un servidor
                    hook output    lo que sale de ella
                    hook forward   lo que pasa a través (un router)
                 con una POLÍTICA: accept o drop, para lo que ninguna regla decidió
          └─ REGLAS    condición + acción, en orden:   tcp dport 9090 drop

   nft add table inet filtro
   nft add chain inet filtro entrada '{ type filter hook input priority 0; policy accept; }'
   nft add rule  inet filtro entrada tcp dport 9090 counter drop

   (las llaves y el ; son de nft: entre comillas simples, para que bash no los toque)

   nft list ruleset                 todo lo que hay
   nft list chain inet filtro entrada
   nft delete table inet filtro     borrar una tabla entera (con sus cadenas y reglas)

Acciones: accept (pasa), drop (se descarta en silencio: timeout del otro lado), reject
(se rechaza avisando: "refused"). counter cuenta paquetes y bytes de cada regla.

Demo 1: el ruleset de lab hoy. Demo 2: un counter que cuenta tu curl.
EOF
}

TEORIA_TIT[2]="El orden: add contra insert, y los handles"
teoria_2() {
    cat <<'EOF'
Las reglas de una cadena se leen de arriba abajo, y la primera que decide (accept o drop)
termina la búsqueda. Entonces el LUGAR de una regla importa tanto como la regla:

   nft add rule …        la agrega al FINAL
   nft insert rule …     la agrega al PRINCIPIO

   cadena entrada:   1. tcp dport 9090 drop
   nft add rule inet filtro entrada ip saddr 10.83.3.1 tcp dport 9090 accept
                     2. ip saddr 10.83.3.1 tcp dport 9090 accept    ← nunca llega: el 1 ya descartó

   nft insert rule inet filtro entrada ip saddr 10.83.3.1 tcp dport 9090 accept
                     1. ip saddr 10.83.3.1 tcp dport 9090 accept    ← primero: la excepción
                     2. tcp dport 9090 drop                          ← después: los demás

Para borrar o ubicar una regla puntual, cada una tiene un número fijo, el handle:

   nft -a list chain inet filtro entrada       … tcp dport 9090 drop # handle 3
   nft delete rule inet filtro entrada handle 3
   nft add rule inet filtro entrada position 3 …   (después de la del handle 3)

Condiciones más usadas: tcp dport 22 · tcp dport { 80, 443 } · ip saddr 192.168.1.0/24 ·
iif lo (lo local) · ct state established,related (las respuestas de lo que vos abriste).

Demo 2 muestra el counter subiendo con cada curl.
EOF
}

TEORIA_TIT[3]="Que dure, errores típicos y dónde leerlo"
teoria_3() {
    cat <<'EOF'
Lo que hacés con nft vive en el kernel: al reiniciar, desaparece. Para que dure:

   echo 'flush ruleset' > /etc/nftables.conf      empezar de cero al cargar
   nft list ruleset >> /etc/nftables.conf         y lo que hay ahora
   nft -c -f /etc/nftables.conf                   revisar (-c: sin aplicar)
   systemctl enable nftables                      el servicio que lo carga al arrancar

  ✘ ufw y nft a mano a la vez
    Los dos escriben en el mismo kernel y se pisan.   → elegí uno por servidor
  ✘ la excepción con add, detrás del drop
    Nunca llega.   → insert (o position), y nft -a list para ver el orden
  ✘ policy drop en input sin una regla para el 22
    Te cortás la sesión de ssh.   → primero tcp dport 22 accept, después la política
  ✘ /etc/nftables.conf sin flush ruleset
    Cada recarga suma las reglas otra vez.   → flush ruleset arriba de todo
  ✘ funciona, reiniciás, y no está
    No se guardó, o el servicio no está habilitado.   → nftables.conf y enable

Machete:

  nft list ruleset · nft -a list chain FAMILIA TABLA CADENA
  nft add table inet T
  nft add chain inet T C '{ type filter hook input priority 0; policy accept; }'
  nft add|insert rule inet T C [ip saddr IP] tcp dport N [counter] accept|drop|reject
  nft delete rule inet T C handle N · nft delete table inet T · nft flush ruleset
  /etc/nftables.conf · nft -c -f ARCHIVO · systemctl enable nftables

Dónde leerlo:

  man nft   →  /^ +ADD, CHANGE, CREATE   (insert, position, handle)   /^RULES   /^STATEMENTS
EOF
}

_servidores() {
    en_lab "mkdir -p /srv/web && echo 'hola desde lab' > /srv/web/index.html
        for p in 8080 9090; do setsid python3 -m http.server \$p --directory /srv/web </dev/null >/dev/null 2>&1 & done
        sleep 1" >/dev/null 2>&1
}

preparar() {
    lab_restaurar || return 1
    _servidores
}

_ip() { local r; r=$(lxc list "$LAB" -c 4 -f csv 2>/dev/null); echo "${r%% *}"; }
_llega() { curl -s --max-time 3 "http://$(_ip):$1/" >/dev/null 2>&1 && echo sí || echo no; }
_tablas() { en_lab 'nft list tables | wc -l' 2>/dev/null; }
_cadena() { en_lab 'nft list chain inet filtro entrada' 2>/dev/null; }

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="el ruleset de lab hoy"
DEMO_CMD[1]='lxc exec $LAB -- bash -c "echo tablas: \$(nft list tables | wc -l); nft list ruleset"
lxc exec $LAB -- ufw status'
DEMO_TXT[1]="Si no hiciste nada, el ruleset está vacío (o casi): sin tablas, el kernel deja pasar todo.
ufw está inactivo: en esta parte las reglas las escribís vos con nft."

DEMO_TIT[2]="por dentro: un counter que cuenta tu curl (en una tabla aparte, que después se borra)"
DEMO_UNO[2]=1
DEMO_CMD[2]='ip=$(lxc list $LAB -c 4 -f csv | cut -d" " -f1)
lxc exec $LAB -- bash -c "nft add table inet demo; nft add chain inet demo entrada \"{ type filter hook input priority 0; policy accept; }\"; nft add rule inet demo entrada tcp dport 8080 counter"
curl -s --max-time 3 http://$ip:8080/
curl -s --max-time 3 http://$ip:8080/
lxc exec $LAB -- nft list chain inet demo entrada
lxc exec $LAB -- nft delete table inet demo'
DEMO_TXT[2]="La regla no acepta ni descarta: solo cuenta (sin acción, la búsqueda sigue y decide la
política, accept). Cada curl son varios paquetes: la conexión, el pedido, el cierre. Con
counter en tus reglas de drop sabés si de verdad les está pegando el tráfico que creés."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TIPO[1]=respuesta
PASO_TXT[1]="Adentro de lab: ¿cuántas tablas tiene hoy nftables? (Respondé con un número.)"
PASO_RESP[1]='@_tablas'
PASO_AYUDA[1]="nft puede listar solo las tablas, una por línea."
PASO_AYUDA2[1]="nft list tables, y contá las líneas (wc -l, lección de ver archivos)."
PASO_SOL[1]="nft list tables | wc -l"
PASO_OK[1]="Ese es el punto de partida: sin tablas tuyas ni de ufw, nada filtra. Todo lo que hagas en
los pasos que siguen se va a ver en nft list ruleset.
Si el número no es 0, alguien ya escribió reglas: mirá nft list ruleset antes de agregar
las tuyas (dos tablas pueden contradecirse)."

PASO_TXT[2]="Creá la tabla inet filtro, con una cadena entrada enganchada al input (type filter, priority
0) y política accept."
PASO_AYUDA[2]="Primero la tabla, después la cadena con su definición entre llaves (y comillas)."
PASO_AYUDA2[2]="nft add table inet filtro
nft add chain inet filtro entrada '{ type filter hook input priority 0; policy accept; }'"
PASO_SOL[2]="nft add table inet filtro && nft add chain inet filtro entrada '{ type filter hook input priority 0; policy accept; }'"
PASO_OK[2]="nft list ruleset ya muestra table inet filtro con su chain entrada. Todavía no filtra nada:
sin reglas, decide la política (accept). Con policy drop, en cambio, habrías cerrado TODO
de golpe, ssh incluido."
verificar_2() {
    local c; c=$(_cadena)
    if grep -q 'hook input' <<< "$c"; then pass "la cadena entrada está enganchada al input"; else fail "la cadena entrada está enganchada al input" "type filter hook input" "${c:+otra cosa}${c:-no existe}"; fi
    if grep -q 'policy accept' <<< "$c"; then pass "con política accept"; else fail "con política accept" "policy accept" "otra"; fi
}

PASO_TXT[3]="Agregá una regla que descarte en silencio las conexiones al 9090/tcp, con contador. Comprobá
desde tu VM que el 9090 ya no contesta y el 8080 sí."
PASO_AYUDA[3]="add rule, con la condición del puerto destino, counter, y la acción que descarta sin avisar."
PASO_AYUDA2[3]="nft add rule inet filtro entrada tcp dport 9090 counter drop. Desde la VM:
curl --max-time 3 http://IP_DE_LAB:9090/ (timeout) y :8080/ (contesta)."
PASO_SOL[3]="nft add rule inet filtro entrada tcp dport 9090 counter drop"
PASO_OK[3]="El 9090 no contesta (drop: timeout) y el 8080 sí (ninguna regla lo nombra: decide la
política). nft list chain inet filtro entrada muestra el contador del drop: subió con tu curl.
Con reject en vez de drop, curl habría dicho 'refused' al instante."
verificar_3() {
    check_eq "el 9090 ya no llega desde tu VM" no "$(_llega 9090)"
    check_eq "el 8080 sí" sí "$(_llega 8080)"
    if grep -qE 'tcp dport 9090 counter .*drop' <<< "$(_cadena)"; then pass "la regla tiene contador"; else fail "la regla tiene contador" "tcp dport 9090 counter … drop" "sin counter"; fi
}

PASO_TXT[4]="Tu VM sí tiene que poder llegar al 9090 (solo ella, por su IP del lado de lab: ip route, adentro).
Sin borrar el drop."
PASO_AYUDA[4]="Una regla accept con ip saddr. Pero ¿dónde queda si la agregás con add?"
PASO_AYUDA2[4]="La IP: ip route show default (la que sigue a via). Con add, la regla queda DETRÁS del drop
y nunca llega: nft insert rule inet filtro entrada ip saddr ESA_IP tcp dport 9090 accept"
PASO_SOL[4]='nft insert rule inet filtro entrada ip saddr $(ip route show default | cut -d" " -f3) tcp dport 9090 accept'
PASO_OK[4]="Tu VM llega al 9090: la excepción está PRIMERA y decide antes que el drop. Cualquier otra
IP sigue cayendo en el drop. Si la agregaste con add y no andaba, ahí está el porqué: el drop
ya había decidido. nft -a list chain inet filtro entrada te muestra el orden y los handles."
verificar_4() {
    check_eq "desde tu VM llegás al 9090" sí "$(_llega 9090)"
    if grep -qE 'tcp dport 9090 .*drop' <<< "$(_cadena)"; then pass "el drop para los demás sigue"; else fail "el drop para los demás sigue" "tcp dport 9090 … drop" "no está"; fi
}

PASO_TXT[5]="Que dure al reiniciar: guardá el ruleset en /etc/nftables.conf (que empiece con flush ruleset),
revisalo sin aplicarlo, y habilitá el servicio que lo carga al arrancar."
PASO_AYUDA[5]="El archivo: flush ruleset y después lo que muestra nft list ruleset. Revisar: nft con -c."
PASO_AYUDA2[5]="echo 'flush ruleset' > /etc/nftables.conf; nft list ruleset >> /etc/nftables.conf;
nft -c -f /etc/nftables.conf (sin salida = bien); systemctl enable nftables"
PASO_SOL[5]="echo 'flush ruleset' > /etc/nftables.conf && nft list ruleset >> /etc/nftables.conf && nft -c -f /etc/nftables.conf && systemctl enable -q nftables"
PASO_OK[5]="Al arrancar, el servicio nftables corre nft -f /etc/nftables.conf: borra lo que haya y carga
tu tabla. Sin enable, el archivo estaría pero nadie lo leería. Sin flush ruleset, cada
systemctl restart nftables duplicaría las reglas. Probalo si querés: systemctl restart
nftables, y nft list ruleset tiene que quedar igual."
verificar_5() {
    check_eq "el servicio nftables está habilitado" enabled "$(en_lab 'systemctl is-enabled nftables' 2>/dev/null)"
    if en_lab 'nft -c -f /etc/nftables.conf' >/dev/null 2>&1; then pass "nftables.conf es válido"; else fail "nftables.conf es válido" "nft -c sin errores" "tiene errores"; fi
    if en_lab 'grep -q "^flush ruleset" /etc/nftables.conf && grep -q "table inet filtro" /etc/nftables.conf' 2>/dev/null; then pass "empieza con flush ruleset y tiene tu tabla"; else fail "empieza con flush ruleset y tiene tu tabla" "flush ruleset + table inet filtro" "falta algo"; fi
}

cierre() {
    cat <<'EOF'
  1. ¿Qué es una cadena "enganchada a input", y qué pasa con lo que ninguna regla decide?
  2. ¿Por qué una excepción agregada con add puede no hacer nada?
  3. ¿Qué diferencia ve el de afuera entre drop y reject?
  4. ¿Qué dos cosas hacen falta para que las reglas sigan después de reiniciar?
EOF
}
