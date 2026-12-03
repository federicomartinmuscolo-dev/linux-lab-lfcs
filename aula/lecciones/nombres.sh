# Lección del Aula · red, parte 2 de 3: nombres y DNS (sin desafío propio: lo desbloquea puertos)
# Versión 4 (cápsula). Parte 1: direcciones y rutas (red). Parte 3: puertos (puertos).
LECCION_ID=nombres
LECCION_VERSION=4
LECCION_TITULO="Red 2/3: nombres, /etc/hosts y DNS"
LECCION_ATOMO=
LECCION_MINUTOS=20
LECCION_COMANDOS="getent dig resolvectl hostname hostnamectl"
LECCION_APRENDES='el orden de búsqueda: la línea hosts: de /etc/nsswitch.conf; /etc/hosts gana sobre el DNS; /etc/resolv.conf: a qué DNS preguntar (127.0.0.53, systemd-resolved); getent hosts pregunta como el sistema; dig pregunta directo al DNS'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: un nombre se busca en orden, /etc/hosts y después DNS"
teoria_1() {
    cat <<'EOF'
Cuando un programa pide la IP de un nombre, el sistema busca en el orden que dice
/etc/nsswitch.conf (línea hosts:). En Ubuntu, normalmente:

   hosts: files dns        primero /etc/hosts, después DNS

   /etc/hosts        una tabla a mano: '127.0.0.1 localhost'. Gana sobre DNS
   /etc/resolv.conf  a qué servidor DNS preguntar (nameserver X). En Ubuntu suele decir
                     127.0.0.53: es systemd-resolved, un intermediario local que a su
                     vez pregunta a los DNS de verdad (resolvectl status los muestra)

Preguntar:

   getent hosts localhost     como pregunta el SISTEMA (hosts + DNS, en el orden de nsswitch)
   resolvectl query ejemplo.com   a través de systemd-resolved
   dig ejemplo.com            directo al DNS (no mira /etc/hosts). +short: solo la IP
   dig ejemplo.com MX         otros tipos de registro: MX (correo), NS, TXT, AAAA (IPv6)
   dig @1.1.1.1 ejemplo.com   a un servidor DNS elegido

   Si getent resuelve y dig no (o al revés), el nombre está en /etc/hosts. Si nada resuelve
   pero ping a la IP anda, el problema es DNS, no la red.

El nombre de esta máquina: hostname (o hostnamectl, que lo cambia con root).

Demos 1 y 2: /etc/hosts, resolv.conf y getent.
EOF
}

TEORIA_TIT[2]="Por dentro: qué pasa cuando escribís ping ejemplo.com"
teoria_2() {
    cat <<'EOF'
   1. ping no sabe de nombres: le pide al sistema 'la IP de ejemplo.com'
   2. el sistema lee la línea hosts: de /etc/nsswitch.conf → files dns
   3. files: busca ejemplo.com en /etc/hosts. Si está, listo: no sale a la red
   4. dns: le pregunta al servidor de /etc/resolv.conf (127.0.0.53, systemd-resolved)
   5. systemd-resolved le pregunta a los DNS de verdad (los que te dio el router, o los
      de netplan, en la parte 3) y guarda la respuesta un rato (caché)
   6. con la IP en la mano, ping recién ahí manda los paquetes

   Por eso hay dos clases de problemas: 'no resuelve' (pasos 2 a 5: nombres) y 'no
   llega' (paso 6: la red de la parte 1). ping 1.1.1.1 los separa: si la IP anda y el
   nombre no, es DNS.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ 'Temporary failure in name resolution': DNS                → resolvectl status
  ✘ dig no encuentra un nombre que sí anda: está en /etc/hosts, y dig no lo mira
  ✘ si la IP anda (ping 1.1.1.1) y el nombre no, el problema es DNS, no la red

Machete:

  getent hosts N · resolvectl query N · dig N +short · dig N MX · dig @1.1.1.1 N
  /etc/hosts · /etc/resolv.conf · /etc/nsswitch.conf · hostname

Dónde leerlo:

  man 5 hosts · man resolv.conf · man nsswitch.conf · man resolvectl · man dig

Con esto ya podés ir a los pasos: aula paso
EOF
}
_primero() { awk '$1 == "hosts:" {print $2; exit}' /etc/nsswitch.conf 2>/dev/null; }
_local() { getent ahostsv4 localhost 2>/dev/null | awk '{print $1; exit}'; }

preparar() {
    printf '<h1>Servidor de práctica del Aula</h1>\n' > index.html
    printf 'clave-del-aula-7731\n' > clave.txt
}

_dev_def() { ip -4 route show default 2>/dev/null | awk '{for (i = 1; i < NF; i++) if ($i == "dev") {print $(i+1); exit}}'; }
_ip_def() { ip -4 -o addr show dev "$(_dev_def)" 2>/dev/null | awk '{print $4}' | cut -d/ -f1 | head -n1; }
_escucha() { ss -Htln 2>/dev/null | awk '{print $4}' | grep -qE "[:.]$1\$"; }

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="/etc/hosts, resolv.conf y getent"
DEMO_CMD[1]='grep -v "^#" /etc/hosts | grep .
grep -E "^(nameserver|search)" /etc/resolv.conf
grep "^hosts:" /etc/nsswitch.conf
getent hosts localhost'
DEMO_TXT[1]="/etc/hosts tiene la tabla a mano (localhost, el nombre de la máquina). resolv.conf dice a
qué DNS preguntar. nsswitch.conf, en qué orden: 'files dns' es primero /etc/hosts. getent
siguió ese camino y resolvió localhost desde el archivo, sin tocar la red."

DEMO_TIT[2]="getent contra los archivos"
DEMO_CMD[2]='getent hosts localhost
getent hosts "$(hostname)"
grep -c . /etc/hosts'
DEMO_TXT[2]="getent resolvió localhost y el nombre de esta máquina sin salir a la red: los dos están en
/etc/hosts (o los arma systemd). Un nombre de internet, en cambio, iría al DNS."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TIPO[1]=respuesta
PASO_TXT[1]="¿Qué servidor DNS usa este sistema según /etc/resolv.conf?"
PASO_RESP[1]='@mapfile -t a < <(grep -m1 "^nameserver" /etc/resolv.conf); x=${a[0]#nameserver}; echo $x'
PASO_AYUDA[1]="Es la línea nameserver."
PASO_AYUDA2[1]="resolv.conf dice a qué servidor preguntar los nombres. En Ubuntu suele ser 127.0.0.53
(systemd-resolved, un intermediario local); en WSL, uno que arma Windows."
PASO_SOL[1]="grep -m1 '^nameserver' /etc/resolv.conf | awk '{print \$2}'"
PASO_OK[1]="Si es 127.0.0.53, es systemd-resolved: los DNS de verdad los ves con resolvectl status.
Si los nombres no resuelven pero la red anda, mirá esto primero.
/etc/hosts gana sobre DNS: una línea ahí 'tapa' lo que diga el DNS."

PASO_TIPO[2]=respuesta
PASO_TXT[2]="¿Qué mira PRIMERO este sistema para resolver un nombre? Respondé con la primera palabra
después de hosts: en /etc/nsswitch.conf."
PASO_RESP[2]='@_primero'
PASO_AYUDA[2]="grep '^hosts:' /etc/nsswitch.conf y mirá la primera palabra después de hosts:."
PASO_AYUDA2[2]="files es /etc/hosts; dns es el servidor DNS. El orden de la línea es el orden en que se
pregunta."
PASO_SOL[2]="awk '\$1 == \"hosts:\" {print \$2}' /etc/nsswitch.conf"
PASO_OK[2]="files: primero /etc/hosts, después el DNS. Por eso una línea a mano en /etc/hosts 'gana'
sobre lo que diga el DNS: sirve para probar un servidor nuevo antes de cambiar el DNS.
Y por eso, cuando un nombre resuelve 'raro', /etc/hosts es lo primero que se mira."

PASO_TIPO[3]=respuesta
PASO_TXT[3]="¿Qué dirección IPv4 le da getent al nombre localhost?"
PASO_RESP[3]='@_local'
PASO_AYUDA[3]="getent pregunta como el sistema. ahostsv4 pide solo IPv4."
PASO_AYUDA2[3]="getent ahostsv4 localhost (o getent hosts localhost, que puede dar la de IPv6 primero)."
PASO_SOL[3]="getent ahostsv4 localhost | awk '{print \$1; exit}'"
PASO_OK[3]="127.0.0.1: la propia máquina, siempre (lección de la FHS: /etc/hosts).
getent no fue a la red: lo encontró en /etc/hosts, porque files va primero.
dig localhost, en cambio, le preguntaría al DNS."

PASO_TIPO[4]=respuesta
PASO_TXT[4]="Si getent resuelve un nombre y dig no lo encuentra, ¿dónde está ese nombre, seguramente?
(la ruta del archivo)"
PASO_RESP[4]='/etc/hosts'
PASO_AYUDA[4]="getent mira los archivos y el DNS; dig, solo el DNS."
PASO_AYUDA2[4]="Si dig no lo ve, no está en el DNS. getent lo encontró en el otro lugar que mira: files."
PASO_SOL[4]='echo /etc/hosts'
PASO_OK[4]="/etc/hosts: lo agregó alguien a mano. Es una pista típica de diagnóstico: si en una
máquina un nombre anda y en otra no, compará sus /etc/hosts.
Al revés (dig resuelve y getent no): mirá nsswitch.conf o resolv.conf."

cierre() {
    cat <<'EOF'
  1. ¿En qué orden busca el sistema un nombre? ¿Dónde se configura ese orden?
  2. ¿Qué diferencia hay entre getent hosts y dig?
  3. ¿Para qué sirve /etc/resolv.conf? ¿Qué es el 127.0.0.53?
EOF
}
