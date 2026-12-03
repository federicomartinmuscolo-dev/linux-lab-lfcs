# Lección del Aula · red, parte 1 de 3: interfaz, dirección, ruta y prefijo (sin desafío propio: lo
# desbloquea puertos). Versión 4 (cápsula). Parte 2: nombres y DNS (nombres). Parte 3: puertos.
LECCION_ID=red
LECCION_VERSION=4
LECCION_TITULO="Red 1/3: interfaz, dirección, ruta por defecto, y qué es /24"
LECCION_ATOMO=
LECCION_MINUTOS=25
LECCION_COMANDOS="ip ping"
LECCION_REQUIERE="ip"
LECCION_INSTALAR="sudo apt install iproute2"
LECCION_APRENDES='los cinco datos: interfaz, dirección, ruta, nombre y puerto; ip -br a: las interfaces y sus direcciones; ip r: la ruta por defecto (la puerta de enlace); /24: los primeros 24 bits son la RED; la dirección de red y cuántas máquinas caben'

# ── teoría ──────────────────────────────────────────────────────────────────
TEORIA_TIT[1]="El modelo: interfaz, dirección, ruta, nombre y puerto"
teoria_1() {
    cat <<'EOF'
Para que un programa hable con otro por la red hacen falta cinco piezas. Casi todo problema
de red es UNA de ellas fallando, así que conviene revisarlas en orden:

   1. INTERFAZ     la 'placa' por donde sale: eth0, ens33, wlan0… y lo, la de loopback
                   (la máquina hablando consigo misma)
   2. DIRECCIÓN IP la de esta máquina en esa red: 192.168.1.50/24
                   (el /24 dice qué parte es la RED y qué parte es la máquina: hoy)
   3. RUTA         por dónde mandar lo que no es de mi red: la PUERTA DE ENLACE (gateway,
                   el router). 'default via 192.168.1.1' = todo lo demás, por ahí
   4. NOMBRE       DNS traduce www.ejemplo.com → 93.184.216.34 (parte 2)
   5. PUERTO       en la máquina de destino, qué programa atiende: 80 http, 443 https,
                   53 dns, 22 ssh (lección de ssh). Un programa ESCUCHA en un puerto (parte 3)

   Una conexión es: mi IP:un puerto cualquiera  →  su IP:su puerto
   Por ejemplo:     192.168.1.50:51734  →  140.82.112.3:443   (un navegador y GitHub)

127.0.0.1 (y todo 127.x.x.x) es loopback: nunca sale de la máquina. Un servidor que escucha
en 127.0.0.1 solo atiende conexiones de la misma máquina; uno que escucha en 0.0.0.0 atiende
en todas las interfaces.

TCP y UDP son las dos formas de mandar datos: TCP arma una conexión y garantiza que todo
llegue en orden (web, ssh); UDP manda paquetes sueltos, sin garantía (DNS, video).

Demo 1: las interfaces y sus direcciones, en corto y en largo.
EOF
}

TEORIA_TIT[2]="Direcciones y prefijos: qué es /24"
teoria_2() {
    cat <<'EOF'
Una IPv4 son 32 bits, escritos como cuatro números de 0 a 255. El PREFIJO (/24) dice cuántos
de esos bits, desde la izquierda, son la RED; el resto identifica a cada máquina en ella.

   192.168.1.50/24
   11000000.10101000.00101000.10000011
   └──────── 24 bits: la red ────────┘└ 8: la máquina ┘

   Con /24, las máquinas de la red son 192.168.1.X: 2^8 = 256 direcciones.
   · la primera (192.168.1.0) es la dirección DE LA RED
   · la última (192.168.1.255) es BROADCAST (a todos)
   · las del medio (1 a 254: 256 - 2 = 254) son para máquinas

   El prefijo también se escribe como MÁSCARA: los bits de red en 1.
      /8 = 255.0.0.0     /16 = 255.255.0.0     /24 = 255.255.255.0
      /25 = 255.255.255.128   /26 = .192   /27 = .224   /28 = .240   /30 = .252

Calcular la red con un prefijo que no es múltiplo de 8 (por ejemplo /26):

   32 - 26 = 6 bits de máquina → bloques de 2^6 = 64 direcciones
   las redes empiezan en .0, .64, .128, .192 (múltiplos de 64)
   10.1.1.77/26 → 77 cae en el bloque que empieza en 64:
      red 10.1.1.64 · broadcast 10.1.1.127 · máquinas .65 a .126 (62)

   Dos máquinas están en la MISMA red si su parte de red coincide: entonces se hablan
   directo. Si no, el paquete va a la puerta de enlace.

Rangos privados (no salen a internet tal cual; los traduce el router):
   10.0.0.0/8 · 172.16.0.0/12 · 192.168.0.0/16

Demo 2: ip route, la ruta por defecto, y qué ruta usaría para un destino.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ ifconfig   y 'command not found'
    Es la herramienta vieja.   → ip a (y ip r para las rutas)
  ✘ confundir la dirección de la máquina con la de la red
    192.168.1.50/24 es una máquina; su red es 192.168.1.0/24.
  ✘ 'Network is unreachable': no hay ruta para ese destino   → ip r (¿hay default?)

Machete:

  ip -br a · ip a show dev X · ip r · ip r get 1.1.1.1
  ping -c1 IP          un paquete de prueba, y espera la respuesta: ¿llega?
  /24 = 255.255.255.0: 254 máquinas · /16 = 255.255.0.0 · /32 una sola dirección

Dónde leerlo:

  man ip-address · man ip-route   (ip a es ip address, ip r es ip route)

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    printf '<h1>Servidor de práctica del Aula</h1>\n' > index.html
    printf 'clave-del-aula-7731\n' > clave.txt
}

_dev_def() { ip -4 route show default 2>/dev/null | awk '{for (i = 1; i < NF; i++) if ($i == "dev") {print $(i+1); exit}}'; }
_ip_def() { ip -4 -o addr show dev "$(_dev_def)" 2>/dev/null | awk '{print $4}' | cut -d/ -f1 | head -n1; }
_escucha() { ss -Htln 2>/dev/null | awk '{print $4}' | grep -qE "[:.]$1\$"; }

# ── demos ───────────────────────────────────────────────────────────────────
DEMO_TIT[1]="las interfaces y sus direcciones, en corto y en largo"
DEMO_CMD[1]='ip -br a
ip -4 -o addr
ip link show lo'
DEMO_TXT[1]="ip -br a: una línea por interfaz, con su estado (UP, DOWN, UNKNOWN para lo) y sus
direcciones con prefijo. ip -4 -o addr: solo IPv4, una por línea (cómodo para awk). ip link:
la interfaz misma, sin direcciones (su dirección física, MAC, y si está up)."

DEMO_TIT[2]="por dentro: ip route, la ruta por defecto, y qué ruta usaría para un destino"
DEMO_CMD[2]='ip route
ip route get 1.1.1.1
ip route get 127.0.0.1'
DEMO_TXT[2]="La línea default via X es la puerta de enlace: todo lo que no es de una red conocida va
ahí. Las otras líneas son las redes 'pegadas' a cada interfaz. ip route get responde qué
haría el kernel con un destino: por qué interfaz, por qué router y con qué IP de origen."

# ── pasos ───────────────────────────────────────────────────────────────────
PASO_TIPO[1]=respuesta
PASO_TXT[1]="¿Cuál es la puerta de enlace (el router por defecto) de esta máquina?"
PASO_RESP[1]='@r=($(ip -4 route show default)); echo ${r[2]}'
PASO_AYUDA[1]="Es la ruta 'por defecto'."
PASO_AYUDA2[1]="ip route muestra la tabla de rutas. La línea que empieza con default dice 'default via
IP dev INTERFAZ': esa IP es la puerta de enlace."
PASO_SOL[1]="ip -4 route show default | awk '{print \$3}'"
PASO_OK[1]="Todo lo que no es de tu red va a esa IP, y ella lo reenvía.
Si no hay línea default, solo te podés hablar con tu propia red: es el primer sospechoso
cuando 'no hay internet'. ping -c1 a esa IP prueba el primer salto."

PASO_TXT[2]="Guardá en mi-ip.txt tu dirección IPv4 principal (la de la interfaz de la ruta por
defecto), sin el /prefijo."
PASO_AYUDA[2]="Primero, qué interfaz usa la ruta por defecto; después, la dirección de esa interfaz."
PASO_AYUDA2[2]="La ruta default dice dev INTERFAZ. ip -4 -o addr show dev INTERFAZ da una línea con
'inet IP/PREFIJO'. Con awk tomás ese campo y con cut -d/ -f1 sacás el prefijo."
PASO_SOL[2]="ip -4 -o addr show dev \$(ip -4 route show default | awk '{print \$5}') | awk '{print \$4}' | cut -d/ -f1 > mi-ip.txt"
PASO_OK[2]="Esa es la dirección con la que esta máquina habla en su red.
ip route get 1.1.1.1 también la muestra (después de src): es la que usaría para salir.
Si es privada (10.x, 172.16-31.x, 192.168.x), en internet te ven con la del router."
verificar_2() { check_eq "mi-ip.txt tiene tu IPv4 principal" "$(_ip_def)" "$(head -n1 mi-ip.txt 2>/dev/null | tr -d ' \r')"; }

PASO_TIPO[3]=respuesta
PASO_TXT[3]="Pensalo: con la dirección 192.168.1.50/24, ¿cuál es la dirección de la RED?"
PASO_RESP[3]='192.168.1.0|192.168.1.0/24'
PASO_AYUDA[3]="/24: los primeros 24 bits (tres números) son la red."
PASO_AYUDA2[3]="Con /24 los tres primeros números son la red y el último, la máquina. La dirección de la
red es la que tiene la parte de máquina en cero."
PASO_SOL[3]='echo 192.168.1.0'
PASO_OK[3]="192.168.1.0: la red. Las máquinas van de .1 a .254, y .255 es broadcast.
Todas las que empiezan con 192.168.1 se hablan directo; para el resto, el router.
ip route lo muestra: la línea '192.168.1.0/24 dev …' es tu red."

PASO_TIPO[4]=respuesta
PASO_TXT[4]="Pensalo: en una red /24, ¿cuántas direcciones quedan para máquinas? (sin contar la de la
red ni la de broadcast)"
PASO_RESP[4]='254'
PASO_AYUDA[4]="Con /24 quedan 8 bits para las máquinas: del .0 al .255."
PASO_AYUDA2[4]="2 a la 8 son 256 direcciones. La primera (.0) es la de la RED y la última (.255), la de
broadcast (para todas a la vez): esas dos no se le dan a ninguna máquina."
PASO_SOL[4]='echo 254'
PASO_OK[4]="254: de 192.168.1.1 a 192.168.1.254. Suele ser el tamaño de una red de casa o de oficina.
Con /16 serían 65534; con /30, solo 2 (un enlace entre dos routers).
Cada bit menos en el prefijo duplica el lugar para máquinas."

cierre() {
    cat <<'EOF'
  1. ¿Qué es la ruta por defecto? ¿Cómo la ves?
  2. ¿Qué significa el /24 de una dirección?
  3. Con 192.168.1.50/24, ¿cuál es la dirección de la red, y cuántas máquinas caben?
EOF
}
