# Lección del Aula · red, parte 3 de 3: puertos, probar un servicio y configurar (desbloquea "red")
# Versión 4 (cápsula). Cierra la serie red → nombres → puertos.
LECCION_ID=puertos
LECCION_VERSION=4
LECCION_TITULO="Red 3/3: puertos, quién escucha, probar un servicio y configurar la red"
LECCION_ATOMO=red
LECCION_MINUTOS=25
LECCION_COMANDOS="ss curl python3 netplan"
LECCION_REQUIERE="ip ss curl python3"
LECCION_INSTALAR="sudo apt install iproute2 curl python3"
LECCION_APRENDES='un programa ESCUCHA en un puerto: ss -tln; 127.0.0.1 solo desde la máquina, 0.0.0.0 desde afuera; curl prueba un servicio web (-o, -I); ip addr add es temporal, netplan permanente; el orden para diagnosticar'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: un puerto, y quién escucha en él"
teoria_1() {
    cat <<'EOF'
ss (socket statistics) muestra las conexiones y los puertos abiertos:

   ss -tln          TCP (-t), solo los que ESCUCHAN (-l), números sin traducir (-n)
   ss -uln          lo mismo en UDP
   ss -tlnp         + qué programa (-p). Los de otros usuarios solo los ves con root
   ss -tn           las conexiones TCP establecidas
   ss -tln sport = :22     filtrar por puerto
   ss -Htln         sin la línea de títulos (-H): mejor para pasarlo a awk o a sort

   Local Address:Port  dice dónde escucha:  0.0.0.0:22 en todas las IPv4 · [::]:22 en todas
   las IPv6 · 127.0.0.1:631 solo desde esta máquina.

   (netstat -tlnp es el viejo; hace lo mismo, y en muchos sistemas ya no viene.)

Los nombres de los puertos conocidos están en /etc/services (80 http, 22 ssh: lección de ssh).
Los puertos menores que 1024 solo los puede abrir root: por eso tus pruebas van en 8000, 8080, 8088…

Probar un servicio web:

   curl http://127.0.0.1:8088/          la página, en la terminal
   curl -o pagina.html URL              a un archivo  (-O: con el nombre de la URL)
   curl -I URL                          solo los encabezados de la respuesta
   curl -s -o /dev/null -w '%{http_code}\n' URL     solo el código: 200 bien, 404 no
                                        existe, 301/302 redirección, 500 error del servidor
   curl -v URL                          todo el diálogo (para diagnosticar)

Un servidor web de prueba, sin instalar nada:

   python3 -m http.server 8088 --bind 127.0.0.1     sirve la carpeta actual

Demo 1: un servidor de prueba, ss y curl.
EOF
}

TEORIA_TIT[2]="Configurar (con root), diagnosticar, errores típicos y dónde leerlo"
teoria_2() {
    cat <<'EOF'
Cambiar la red pide root. Dos maneras, que no hay que confundir:

TEMPORAL, con ip (se pierde al reiniciar):
   sudo ip addr add 10.20.30.40/24 dev eth1       agregar una dirección (del: sacarla)
   sudo ip link set eth1 up    (o down)           levantar o bajar la interfaz
   sudo ip route add default via 10.20.30.1       la puerta de enlace

PERMANENTE, en Ubuntu con netplan (YAML en /etc/netplan/):
   network:
     version: 2
     ethernets:
       eth1:
         addresses: [10.20.30.40/24]
         routes: [{to: default, via: 10.20.30.1}]
         nameservers: {addresses: [1.1.1.1]}
   sudo netplan try   (si no confirmás en 120 s, vuelve atrás)   ·   sudo netplan apply
   sudo hostnamectl set-hostname servidor1    cambiar el nombre de la máquina
   Demo 2: lo que diría el simulador con unos comandos de ip.

Diagnosticar, en orden:  ip -br a  →  ip r  →  ping -c1 1.1.1.1  →  getent hosts NOMBRE
(si la IP anda y el nombre no, es DNS)  →  ss -tln · curl -v

Errores típicos:
  ✘ 'Connection refused': nadie escucha en ese puerto          → ss -tln en el destino
  ✘ anda en la máquina pero no desde afuera: escucha en 127.0.0.1  → 0.0.0.0 (o su IP)
  ✘ 'Temporary failure in name resolution': DNS                → resolvectl status
  ✘ 'Permission denied' en el puerto 80: los < 1024 son de root → otro puerto, o sudo
  ✘ ip addr add …   y después de reiniciar no está: es temporal  → netplan

Machete:
  ip -br a · ip a show dev X · ip r · ip r get 1.1.1.1 · ss -tln · ss -tlnp
  getent hosts N · resolvectl query N · dig N +short
  curl -o f URL · curl -I · curl -s -o /dev/null -w '%{http_code}' URL
  /etc/hosts · /etc/resolv.conf · /etc/services · /etc/netplan/

Dónde leerlo:

  man ip-address · man ip-route · man ss → /-l /-t /-p · man curl → /-o /-w /-I
  man resolvectl · man 5 hosts · man netplan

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

DEMO_TIT[1]="por dentro: un servidor de prueba, ss y curl"
DEMO_UNO[1]=1
DEMO_CMD[1]='python3 -m http.server 8099 --bind 127.0.0.1 >/dev/null 2>&1 & s=$!
sleep 1
ss -tln | grep -E "State|:8099"
curl -s http://127.0.0.1:8099/clave.txt
curl -s -o /dev/null -w "código: %{http_code}\n" http://127.0.0.1:8099/no-existe
kill $s'
DEMO_TXT[1]="python3 levantó un servidor web que sirve esta carpeta en 127.0.0.1:8099. ss lo mostró
escuchando (LISTEN). curl bajó un archivo, y para una ruta que no existe el servidor
contestó 404. Al terminar el proceso, el puerto se cerró."

DEMO_TIT[2]="lo que diría el simulador con unos comandos de ip"
DEMO_UNO[2]=1
DEMO_CMD[2]='printf "sudo ip addr add 10.20.30.40/24 dev eth9\nsudo ip link set eth9 up\n" > prueba.sh
cat prueba.sh
ip() { echo "  ip recibió: $*"; }; sudo() { "$@"; }; source prueba.sh'
DEMO_TXT[2]="Con ip y sudo reemplazados por grabadoras, no se tocó la red: solo se anotaron los
argumentos. Así revisa el Aula el último paso. En una máquina de verdad (con root), eso le
pondría una dirección a eth9 hasta el próximo reinicio."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TXT[1]="Levantá un servidor web de prueba que sirva ESTA carpeta en 127.0.0.1, puerto 8088, en
segundo plano."
PASO_AYUDA[1]="python3 trae un servidor web en el módulo http.server; con & queda en segundo plano."
PASO_AYUDA2[1]="python3 -m http.server PUERTO sirve la carpeta actual. Con --bind 127.0.0.1 escucha solo
en loopback (nadie de afuera lo ve). Redirigí su salida para que no te llene la terminal:
python3 -m http.server 8088 --bind 127.0.0.1 >/dev/null 2>&1 &"
PASO_SOL[1]='python3 -m http.server 8088 --bind 127.0.0.1 >/dev/null 2>&1 & sleep 1'
PASO_RC_LIBRE[1]=1
PASO_OK[1]="Hay un programa escuchando en 127.0.0.1:8088 (TCP).
Es un servicio como cualquier otro: un proceso con un puerto abierto. Con --bind 0.0.0.0
se vería desde otras máquinas (si el firewall deja).
Si el puerto estaba ocupado, python3 dice 'Address already in use': elegí otro."
verificar_1() { if _escucha 8088; then pass "algo escucha en el puerto 8088"; else fail "algo escucha en el puerto 8088" "un servidor en 127.0.0.1:8088" "nadie escucha ahí"; fi; }

PASO_TXT[2]="Guardá en puertos.txt los números de puerto TCP que están escuchando en esta máquina (solo
los números, sin repetir, ordenados de menor a mayor)."
PASO_AYUDA[2]="ss muestra los que escuchan; después hay que recortar el número y ordenar."
PASO_AYUDA2[2]="ss -tln: TCP, escuchando, en números. La cuarta columna es DIRECCIÓN:PUERTO (también
[::]:22). Con -H no imprime el título; con awk tomás la columna; con sed 's/.*://' te quedás
con el puerto; sort -un ordena como números y saca repetidos."
PASO_SOL[2]="ss -Htln | awk '{print \$4}' | sed 's/.*://' | sort -un > puertos.txt"
PASO_OK[2]="Ahí está el 8088 de tu servidor, y los de los servicios de la máquina (53 de DNS local,
22 si hay ssh…).
Con ss -tlnp verías también qué programa tiene cada uno (los de otros usuarios, con sudo).
Un puerto que no esperabas escuchando es lo primero que mira una auditoría de seguridad."
verificar_2() { check_conjunto "puertos.txt tiene los puertos TCP que escuchan" puertos.txt "$(ss -Htln 2>/dev/null | awk '{print $4}' | sed 's/.*://' | sort -un)"; }

PASO_TXT[3]="Con curl, bajá el archivo clave.txt de tu servidor a la carpeta descargas/ (creala), con
el mismo nombre."
PASO_AYUDA[3]="curl con una URL de tu servidor, y una opción para guardar en un archivo."
PASO_AYUDA2[3]="La URL es http://127.0.0.1:8088/clave.txt. curl -o RUTA guarda en ese archivo (-O lo
guardaría con el nombre de la URL, en la carpeta actual). Algo así:
mkdir -p descargas && curl -s -o descargas/clave.txt http://127.0.0.1:8088/clave.txt"
PASO_SOL[3]='mkdir -p descargas && curl -s -o descargas/clave.txt http://127.0.0.1:8088/clave.txt'
PASO_OK[3]="descargas/clave.txt llegó por la red (aunque sea la misma máquina): pasó por TCP, por el
puerto 8088, y el servidor lo leyó de esta carpeta.
Con curl -s no muestra la barra de progreso; con -v ves todo el diálogo HTTP.
Es la forma de probar un servicio web desde la terminal, sin navegador."
verificar_3() { check_eq "descargas/clave.txt es el archivo del servidor" "clave-del-aula-7731" "$(head -n1 descargas/clave.txt 2>/dev/null)"; }

PASO_TXT[4]="Apagá tu servidor de prueba (que el puerto 8088 deje de escuchar)."
PASO_AYUDA[4]="Es un proceso: terminalo como en la lección de procesos."
PASO_AYUDA2[4]="Si sigue siendo un trabajo de esta terminal: kill %1 (o el número que diga jobs).
Si no: pkill -f 'http.server 8088' busca en la línea de comando (-f) y le manda TERM."
PASO_SOL[4]="pkill -f 'http.server 8088'; sleep 0.5"
PASO_OK[4]="El proceso terminó y el puerto se cerró: ss -tln ya no lo muestra.
Un curl a esa dirección ahora daría 'Connection refused': nadie escucha.
Apagar un servicio es eso: que su proceso suelte el puerto."
verificar_4() { if _escucha 8088; then fail "nadie escucha en el 8088" "el puerto cerrado" "sigue abierto"; else pass "nadie escucha en el 8088"; fi; }

PASO_TXT[5]="Para el día que tengas root: escribí en red.sh (con sudo) los comandos TEMPORALES para
ponerle la dirección 10.20.30.40/24 a la interfaz eth1 y levantarla. (Se revisa simulado.)"
PASO_AYUDA[5]="Dos comandos de ip: uno de address y uno de link."
PASO_AYUDA2[5]="ip addr add IP/PREFIJO dev INTERFAZ agrega la dirección; ip link set INTERFAZ up la
levanta. Uno por línea:
sudo ip addr add 10.20.30.40/24 dev eth1  /  sudo ip link set eth1 up"
PASO_SOL[5]="printf 'sudo ip addr add 10.20.30.40/24 dev eth1\nsudo ip link set eth1 up\n' > red.sh"
PASO_OK[5]="Con root, eso le pondría la dirección a eth1 hasta el próximo reinicio.
Para que quede, va en /etc/netplan/*.yaml (addresses: [10.20.30.40/24]) y sudo netplan try.
Sacarla: sudo ip addr del 10.20.30.40/24 dev eth1."
verificar_5() {
    [ -f red.sh ] || { fail "existe red.sh" "el script" "no existe"; return; }
    local c r dir=0 lev=0 l
    while IFS=$'\t' read -r c r; do
        l=" ${r//$'\t'/ } "
        [[ $l =~ \ (a|addr|address)\ add\ 10\.20\.30\.40/24\ .*dev\ eth1\  ]] && dir=1
        [[ $l =~ \ (l|link)\ set\ (dev\ )?eth1\ .*up\  ]] && lev=1
    done < <(simular red.sh ip)
    [ $dir = 1 ] && pass "le pone 10.20.30.40/24 a eth1" || fail "le pone 10.20.30.40/24 a eth1" "ip addr add 10.20.30.40/24 dev eth1" "no está"
    [ $lev = 1 ] && pass "levanta eth1" || fail "levanta eth1" "ip link set eth1 up" "no está"
}

cierre() {
    cat <<'EOF'
  1. ¿Qué es un puerto? ¿Cómo ves quién escucha?
  2. ¿Qué diferencia hay entre escuchar en 127.0.0.1 y en 0.0.0.0?
  3. ¿En qué orden diagnosticás 'no anda la red'?
EOF
}
