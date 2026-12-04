# Lección del Aula · configurar la red con netplan (una dirección fija, DNS y una ruta, que duren).
# Versión 4 (cápsula). Lección sola: desbloquea el desafío "netplan". Adentro del contenedor lab, como
# root (si la red de lab se rompe, lxc exec igual entra, y la lección empieza desde el snapshot).
LECCION_ID=netplan
LECCION_VERSION=4
LECCION_LXD=1
LECCION_TITULO="La red con netplan: dirección fija, DNS y rutas que duran (generate, apply y try)"
LECCION_ATOMO="netplan"
LECCION_MINUTOS=25
LECCION_COMANDOS="netplan resolvectl"
LECCION_INSTALAR="hacé primero la lección lxd (aula empezar lxd)"
LECCION_APRENDES='en Ubuntu la red se describe en YAML, en /etc/netplan/*.yaml (en orden, y las listas se suman); un archivo propio, con permisos 600, en vez de tocar el de cloud-init; addresses, nameservers y routes de una interfaz; netplan generate valida, apply aplica, try aplica y vuelve atrás si no confirmás; comprobar con ip y resolvectl'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: un YAML que se traduce"
teoria_1() {
    cat <<'EOF'
En la lección de red miraste la red con ip. Lo que hagas con ip dura hasta reiniciar. Para
que DURE, Ubuntu la describe en YAML, y netplan la traduce para quien la aplica (en un
servidor, systemd-networkd):

   /etc/netplan/*.yaml   ──  netplan generate  ──►  /run/systemd/network/…  ──  apply  ──► la red

Los archivos se leen en orden alfabético y se JUNTAN: lo que es un valor, gana el último; lo
que es una lista (addresses, routes), se suma. Por eso no hace falta tocar el de cloud-init
(50-cloud-init.yaml, que lo puede regenerar): un archivo tuyo, con un número mayor, agrega.

   network:
     version: 2
     ethernets:
       eth0:                         la interfaz (ip -br link)
         addresses: [192.168.1.50/24]       una dirección fija, con su prefijo
         nameservers:
           addresses: [1.1.1.1]             servidores DNS
           search: [lab.local]              dominio de búsqueda
         routes:
           - to: 10.99.0.0/16               una red…
             via: 192.168.1.1               …por este router

YAML va con ESPACIOS (nunca tabs) y la sangría es la estructura: eth0 adentro de
ethernets, addresses adentro de eth0. Y el archivo va con permisos 600: netplan avisa si
otros pueden leerlo (puede tener claves de wifi o de VPN).

Demo 1: lo que hay hoy en /etc/netplan, y lo que netplan entiende de todo junto.
EOF
}

TEORIA_TIT[2]="Aplicar sin quedarte afuera, y comprobar"
teoria_2() {
    cat <<'EOF'
   netplan generate        solo traduce: si el YAML está mal, dice el archivo, la línea y la
                           columna (sin tocar la red)
   netplan apply           traduce y aplica
   netplan try             aplica, y si en 120 segundos no apretás Enter, VUELVE ATRÁS
   netplan get eth0        lo que quedó de todos los archivos juntos (ethernets.eth0)

Por ssh, try: si el cambio te deja sin conexión, a los dos minutos vuelve solo. Con apply,
si te equivocás de dirección, te quedás afuera (y a la consola).

Comprobar lo que aplicó:

   ip -br addr show eth0      las direcciones (la fija, y la de DHCP si seguía)
   ip route                   la ruta nueva: 10.99.0.0/16 via 192.168.1.1
   resolvectl dns eth0        los DNS de esa interfaz
   resolvectl domain eth0     los dominios de búsqueda

Ojo con netplan set: escribe la configuración por vos, pero puede JUNTAR los archivos en
uno y borrar el de cloud-init. En el examen, escribí el YAML con el editor (o con cat > y
un heredoc, lección de entrada).

Demo 2: un YAML con un error, y lo que dice generate.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ un tab en la sangría, o eth0 al mismo nivel que ethernets
    generate marca la línea.   → espacios, y cada cosa adentro de la que corresponde
  ✘ 192.168.1.50 sin /24
    Sin prefijo no hay red.   → DIRECCIÓN/PREFIJO
  ✘ el archivo con 644
    netplan avisa: "too open".   → chmod 600
  ✘ apply por ssh con una dirección equivocada
    Te quedás afuera.   → try
  ✘ editar 50-cloud-init.yaml
    cloud-init lo puede reescribir.   → tu propio 60-algo.yaml

Machete:

  ls -l /etc/netplan · netplan get [ethernets.eth0] · netplan generate · netplan apply
  netplan try [--timeout 60] · chmod 600 ARCHIVO.yaml
  ip -br addr · ip route · resolvectl dns IFAZ · resolvectl domain IFAZ

Dónde leerlo:

  ls /usr/share/doc/netplan/examples   static.yaml, static-routes.yaml… (el formato, con ejemplos)
  man netplan-try   →  /--timeout   ·   man netplan-apply   ·   man netplan-get
  man resolvectl    →  /^ +dns   /^ +domain
EOF
}

preparar() {
    lab_restaurar || return 1
}

_yaml=/etc/netplan/60-practica.yaml
_ip_tiene() { en_lab "ip -4 -o addr show eth0" 2>/dev/null | grep -q " $1 "; }

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="lo que hay hoy en /etc/netplan, y lo que netplan entiende de todo junto"
DEMO_CMD[1]='lxc exec $LAB -- ls -l /etc/netplan
lxc exec $LAB -- cat /etc/netplan/50-cloud-init.yaml
lxc exec $LAB -- netplan get ethernets.eth0'
DEMO_TXT[1]="Un solo archivo, de cloud-init, con permisos rw------- (600): eth0 por DHCP y nada más. netplan
get muestra lo que queda de TODOS los archivos juntos; cuando sumes el tuyo, lo vas a ver ahí."

DEMO_TIT[2]="un YAML con un error, y lo que dice generate"
DEMO_CMD[2]='lxc exec $LAB -- bash -c "printf \"network:\n  version: 2\n  ethernets:\n    eth0:\n      dhcp4: si\n\" > /tmp/mal.yaml; chmod 600 /tmp/mal.yaml; cp /tmp/mal.yaml /etc/netplan/99-mal.yaml; netplan generate; rm /etc/netplan/99-mal.yaml"'
DEMO_TXT[2]="generate dice el archivo, la línea, la columna y qué esperaba (un booleano: true o false, no
si). Sin aplicar nada: por eso conviene generate antes que apply. La demo borró el archivo
malo al terminar."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TIPO[1]=respuesta
PASO_TXT[1]="Adentro de lab: ¿qué archivo de /etc/netplan configura hoy eth0? (El nombre del archivo.)"
PASO_RESP[1]='50-cloud-init.yaml|/etc/netplan/50-cloud-init.yaml'
PASO_AYUDA[1]="Listá la carpeta: hay uno solo."
PASO_AYUDA2[1]="ls /etc/netplan"
PASO_SOL[1]="ls /etc/netplan"
PASO_OK[1]="50-cloud-init.yaml: lo escribió cloud-init al crear el contenedor. No lo vas a tocar: tu
configuración va en un archivo propio que se lee después. Si lo editaras, cloud-init podría
volver a escribirlo y te llevaría el cambio."

PASO_TXT[2]="Sumale a eth0 la dirección fija 192.168.1.50/24 (sin sacarle la de DHCP), en /etc/netplan/60-practica.yaml
con los permisos que pide netplan, y aplicalo."
PASO_AYUDA[2]="Un YAML con network, version 2, ethernets, eth0 y addresses. chmod para los permisos, y apply."
PASO_AYUDA2[2]="cat > /etc/netplan/60-practica.yaml con las líneas de la teoría (hasta addresses), chmod 600 y
netplan apply. ip -br addr show eth0: dos direcciones."
PASO_SOL[2]="printf 'network:\n  version: 2\n  ethernets:\n    eth0:\n      addresses: [192.168.1.50/24]\n' > /etc/netplan/60-practica.yaml && chmod 600 /etc/netplan/60-practica.yaml && netplan apply"
PASO_OK[2]="eth0 tiene dos direcciones: la de DHCP (del archivo de cloud-init) y la tuya (las listas se
suman). Está en un archivo, así que vuelve sola al reiniciar. Con 644, apply funcionaba igual,
pero con un aviso: la configuración de red no debe ser legible por cualquiera."
verificar_2() {
    if _ip_tiene 192.168.1.50/24; then pass "eth0 tiene 192.168.1.50/24"; else fail "eth0 tiene 192.168.1.50/24" "en ip addr" "no está"; fi
    check_eq "y sigue con la de DHCP" 2 "$(en_lab 'ip -4 -o addr show eth0' 2>/dev/null | grep -c .)"
    check_eq "60-practica.yaml con permisos 600" 600 "$(en_lab "stat -c %a $_yaml" 2>/dev/null)"
    case $(en_lab 'netplan get ethernets.eth0.addresses' 2>/dev/null) in *192.168.1.50/24*) pass "y está en el YAML (dura)" ;; *) fail "y está en el YAML (dura)" "en netplan get" "no está" ;; esac
}

PASO_TXT[3]="En el mismo archivo: que eth0 use el DNS 1.1.1.1 y el dominio de búsqueda lab.local. Aplicalo."
PASO_AYUDA[3]="nameservers, adentro de eth0 (a la altura de addresses), con su addresses y su search."
PASO_AYUDA2[3]="Agregá, con la sangría de addresses:  nameservers:  y adentro  addresses: [1.1.1.1]  y
search: [lab.local]. netplan apply; resolvectl dns eth0."
PASO_SOL[3]="printf 'network:\n  version: 2\n  ethernets:\n    eth0:\n      addresses: [192.168.1.50/24]\n      nameservers:\n        addresses: [1.1.1.1]\n        search: [lab.local]\n' > /etc/netplan/60-practica.yaml && netplan apply"
PASO_OK[3]="resolvectl dns eth0 lista 1.1.1.1 junto al DNS de DHCP, y domain suma lab.local: un nombre
corto como servidor se va a buscar como servidor.lab.local. Con nameservers a la altura de
ethernets, generate habría dicho dónde estaba mal la sangría."
verificar_3() {
    case $(en_lab 'resolvectl dns eth0' 2>/dev/null) in *1.1.1.1*) pass "DNS 1.1.1.1 en eth0" ;; *) fail "DNS 1.1.1.1 en eth0" "en resolvectl dns eth0" "$(en_lab 'resolvectl dns eth0' 2>/dev/null | cut -d: -f2-)" ;; esac
    case $(en_lab 'resolvectl domain eth0' 2>/dev/null) in *lab.local*) pass "dominio lab.local" ;; *) fail "dominio lab.local" "en resolvectl domain eth0" "$(en_lab 'resolvectl domain eth0' 2>/dev/null | cut -d: -f2-)" ;; esac
    if _ip_tiene 192.168.1.50/24; then pass "la dirección del paso 2 sigue"; else fail "la dirección del paso 2 sigue" "192.168.1.50/24" "se perdió"; fi
}

PASO_TXT[4]="Que la red 10.99.0.0/16 se alcance por el router 192.168.1.1 (en el mismo archivo). Aplicalo."
PASO_AYUDA[4]="routes, adentro de eth0: una lista con to y via."
PASO_AYUDA2[4]="      routes:
        - to: 10.99.0.0/16
          via: 192.168.1.1
netplan apply; ip route | grep 10.99"
PASO_SOL[4]="printf 'network:\n  version: 2\n  ethernets:\n    eth0:\n      addresses: [192.168.1.50/24]\n      nameservers:\n        addresses: [1.1.1.1]\n        search: [lab.local]\n      routes:\n        - to: 10.99.0.0/16\n          via: 192.168.1.1\n' > /etc/netplan/60-practica.yaml && netplan apply"
PASO_OK[4]="ip route muestra 10.99.0.0/16 via 192.168.1.1 dev eth0 proto static: netplan la agregó y la
va a volver a agregar en cada arranque. El router tiene que estar en una red que eth0 ya
alcance (192.168.1.0/24): sin la dirección del paso 2, la ruta no se podía poner."
verificar_4() {
    case $(en_lab 'ip route' 2>/dev/null) in *"10.99.0.0/16 via 192.168.1.1"*) pass "la ruta a 10.99.0.0/16" ;; *) fail "la ruta a 10.99.0.0/16" "10.99.0.0/16 via 192.168.1.1" "no está en ip route" ;; esac
    case $(en_lab 'resolvectl dns eth0' 2>/dev/null) in *1.1.1.1*) pass "el DNS del paso 3 sigue" ;; *) fail "el DNS del paso 3 sigue" "1.1.1.1" "se perdió" ;; esac
}

PASO_TIPO[5]=respuesta
PASO_TXT[5]="Por ssh: ¿qué subcomando de netplan aplica el cambio y lo deshace solo si no confirmás?"
PASO_RESP[5]='try|netplan try'
PASO_AYUDA[5]="Uno que prueba: lo aplica a término."
PASO_AYUDA2[5]="man netplan-try"
PASO_SOL[5]="echo try"
PASO_OK[5]="netplan try: si a los 120 segundos (o los de --timeout) no apretaste Enter, vuelve a la
configuración anterior. Si el cambio te cortó el ssh, no podés confirmar, y vuelve solo.
Con apply, una dirección equivocada te deja afuera hasta llegar a la consola."

cierre() {
    cat <<'EOF'
  1. ¿Por qué un archivo propio (60-…) y no editar el de cloud-init?
  2. Si dos archivos de /etc/netplan tienen addresses para eth0, ¿qué queda?
  3. ¿Qué diferencia hay entre generate, apply y try?
  4. ¿Por qué el archivo va con permisos 600?
EOF
}
