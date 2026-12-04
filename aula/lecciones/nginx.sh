# Lección del Aula · servicios de red, parte 1 de 2: nginx como proxy inverso (un sitio, las cabeceras
# y repartir entre dos apps). Versión 4 (cápsula). Abre la serie nginx → nfs (el desafío "proxy" lo
# desbloquea esta lección). Adentro del contenedor lab, como root; preparar levanta dos apps de prueba
# (solo en 127.0.0.1:8080 y :8081) que contestan su nombre y las cabeceras que reciben.
LECCION_ID=nginx
LECCION_VERSION=4
LECCION_LXD=1
LECCION_TITULO="Servicios 1/2: nginx como proxy inverso (sitios, proxy_pass, cabeceras y upstream)"
LECCION_ATOMO="proxy"
LECCION_MINUTOS=25
LECCION_COMANDOS="nginx"
LECCION_INSTALAR="hacé primero la lección lxd (aula empezar lxd); lab necesita salida a internet para apt"
LECCION_APRENDES='un proxy inverso recibe en el 80 y le pasa el pedido a una app que no se expone; un sitio: server, listen, server_name y location con proxy_pass, en sites-available con un enlace en sites-enabled; nginx -t antes de systemctl reload nginx; proxy_set_header para que la app sepa el nombre pedido y la IP del cliente; upstream: repartir entre varias apps'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: uno atiende la puerta, otro hace el trabajo"
teoria_1() {
    cat <<'EOF'
Una app (en Python, en Node, en Java) escucha en un puerto alto y solo en 127.0.0.1: no se
expone. Adelante se pone un PROXY INVERSO, que atiende el 80 (y el 443), y le pasa cada
pedido:

   navegador ──► nginx :80 ──(proxy_pass)──► app 127.0.0.1:8080

Así la app no se ocupa de HTTPS, de los nombres ni de los ataques, y detrás de un mismo
nginx pueden vivir muchas apps (una por nombre: server_name).

   /etc/nginx/nginx.conf               lo general (no hace falta tocarlo)
   /etc/nginx/sites-available/NOMBRE   un sitio, escrito…
   /etc/nginx/sites-enabled/NOMBRE     …y ACTIVADO con un enlace a sites-available

   server {
       listen 80;
       server_name app.lab;                     para pedidos con este nombre (Host)
       location / {                             para todas las rutas
           proxy_pass http://127.0.0.1:8080;     pasárselos a la app
       }
   }

Cada línea termina en ; y cada bloque va entre llaves. Antes de aplicar, SIEMPRE:

   nginx -t                     revisa la configuración (dice archivo y línea si falla)
   systemctl reload nginx       la aplica sin cortar las conexiones que hay

Demo 1: las dos apps de prueba, contestando adentro de lab (afuera no se ven).
EOF
}

TEORIA_TIT[2]="Las cabeceras, y repartir entre varias apps"
teoria_2() {
    cat <<'EOF'
Detrás del proxy, la app ve que el pedido viene de 127.0.0.1, con el nombre 127.0.0.1:8080.
Para que sepa lo que pidió el cliente de verdad, nginx se lo agrega en cabeceras:

   proxy_set_header Host $host;                    el nombre que pidió el cliente
   proxy_set_header X-Real-IP $remote_addr;        la IP del cliente
   proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;   la cadena de proxies

($host y $remote_addr son variables de nginx, no de tu shell: en el archivo van tal cual.)

Para repartir entre varias copias de la app, un upstream (afuera de server, al principio
del archivo) y proxy_pass a su nombre:

   upstream apps {
       server 127.0.0.1:8080;
       server 127.0.0.1:8081;
   }
   …  proxy_pass http://apps;       de a uno cada pedido (round robin)

Si una app no contesta, el cliente ve 502 Bad Gateway: nginx anda, la app no. El detalle
está en /var/log/nginx/error.log.

Demo 2: el sitio que trae nginx de fábrica, con sus comentarios.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ el archivo en sites-available y nada en sites-enabled
    No está activado.   → ln -s ../sites-available/NOMBRE sites-enabled/
  ✘ reload sin nginx -t
    Con un error, reload falla y te enterás tarde.   → nginx -t && systemctl reload nginx
  ✘ un ; que falta o una llave sin cerrar
    nginx -t dice archivo:línea.   → leé la línea anterior también
  ✘ la app sin Host ni X-Real-IP
    Cree que todos son 127.0.0.1.   → proxy_set_header
  ✘ 502 Bad Gateway
    La app está caída o en otro puerto.   → ss -tlnp y error.log

Machete:

  apt install nginx · nginx -t · systemctl reload nginx · systemctl enable --now nginx
  /etc/nginx/sites-available/X + ln -s en sites-enabled · rm sites-enabled/default (si molesta)
  server { listen 80; server_name N; location / { proxy_pass http://127.0.0.1:P; } }
  upstream NOMBRE { server A; server B; } · proxy_set_header Host $host;
  curl -H 'Host: N' http://IP/ (probar un nombre sin DNS) · /var/log/nginx/error.log

Dónde leerlo:

  man nginx                              →  /-t   (las opciones del programa)
  /etc/nginx/sites-available/default     un sitio de ejemplo, comentado
  /etc/nginx/proxy_params                las cabeceras de siempre, listas para include
EOF
}

preparar() {
    lab_restaurar || return 1
    lab_app_eco 8080 uno
    lab_app_eco 8081 dos
}

_sitio=/etc/nginx/sites-available/app
_pedir() { curl -s -m 5 -H 'Host: app.lab' "http://$(lab_ip)/" 2>/dev/null; }

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="las dos apps de prueba, contestando adentro de lab (afuera no se ven)"
DEMO_CMD[1]='lxc exec $LAB -- curl -s http://127.0.0.1:8080/
lxc exec $LAB -- curl -s http://127.0.0.1:8081/
lxc exec $LAB -- ss -tln | grep -E ":(8080|8081)"'
DEMO_TXT[1]="Cada una dice su nombre y las cabeceras que recibió: Host es 127.0.0.1:PUERTO y no hay
X-Real-IP (None). Escuchan en 127.0.0.1: desde tu VM no se llega. Ese es el trabajo de nginx."

DEMO_TIT[2]="el sitio que trae nginx de fábrica, con sus comentarios"
DEMO_CMD[2]='lxc exec $LAB -- bash -c "test -f /etc/nginx/sites-available/default && grep -v \"^\s*$\" /etc/nginx/sites-available/default | head -n 25 || echo \"(nginx todavía no está instalado: volvé a esta demo después del paso 1)\""'
DEMO_TXT[2]="server, listen (default_server: el que atiende cuando ningún server_name coincide), root y
location. Los comentarios (#) son el manual de bolsillo: en el examen, este archivo y
proxy_params son tu ayuda."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TXT[1]="Adentro de lab: instalá nginx, y que quede andando y habilitado al arrancar."
PASO_AYUDA[1]="apt (primero actualizá la lista). El paquete arranca y se habilita solo; comprobalo con systemctl."
PASO_AYUDA2[1]="apt update && apt install -y nginx. Después: systemctl is-active nginx; systemctl is-enabled nginx"
PASO_SOL[1]="apt-get update -qq >/dev/null && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq nginx >/dev/null 2>&1"
PASO_OK[1]="nginx ya atiende el 80 de lab con su página de bienvenida (curl http://IP-DE-LAB/ desde tu VM).
En Ubuntu, el paquete lo deja enabled y active; en otras distribuciones hay que hacer
systemctl enable --now nginx. Sin servicio, el resto de la lección no tenía quién atienda."
verificar_1() {
    check_eq "nginx activo" active "$(en_lab 'systemctl is-active nginx' 2>/dev/null)"
    check_eq "y habilitado" enabled "$(en_lab 'systemctl is-enabled nginx' 2>/dev/null)"
}

PASO_TXT[2]="Un sitio /etc/nginx/sites-available/app: que los pedidos al nombre app.lab vayan a la app del 8080.
Activalo, revisá la configuración y aplicala."
PASO_AYUDA[2]="Un bloque server con listen, server_name y un location con proxy_pass; el enlace en sites-enabled;
nginx -t y reload."
PASO_AYUDA2[2]="El server de la teoría en /etc/nginx/sites-available/app;
ln -s /etc/nginx/sites-available/app /etc/nginx/sites-enabled/; nginx -t && systemctl reload nginx.
Desde tu VM: curl -H 'Host: app.lab' http://IP-DE-LAB/"
PASO_SOL[2]="printf 'server {\n    listen 80;\n    server_name app.lab;\n    location / {\n        proxy_pass http://127.0.0.1:8080;\n    }\n}\n' > $_sitio && ln -sf $_sitio /etc/nginx/sites-enabled/app && nginx -t 2>/dev/null && systemctl reload nginx"
PASO_OK[2]="Con Host: app.lab contesta 'app uno': nginx eligió tu server por el nombre y le pasó el pedido
a la app, que desde afuera no se ve. Sin el enlace en sites-enabled, nginx ni leía el
archivo, y contestaba su página de bienvenida (el sitio default)."
verificar_2() {
    case $(_pedir) in "app uno"*) pass "app.lab llega a la app del 8080" ;; *) fail "app.lab llega a la app del 8080" "app uno" "$(_pedir | head -n1 | cut -c1-60)" ;; esac
    if en_lab "test -L /etc/nginx/sites-enabled/app" >/dev/null 2>&1; then pass "activado con un enlace en sites-enabled"; else fail "activado con un enlace en sites-enabled" "/etc/nginx/sites-enabled/app → sites-available/app" "no hay enlace"; fi
    if en_lab 'nginx -t' >/dev/null 2>&1; then pass "nginx -t no tiene quejas"; else fail "nginx -t no tiene quejas" "syntax is ok" "con errores"; fi
}

PASO_TIPO[3]=respuesta
PASO_TXT[3]="La app ve la cabecera Host como 127.0.0.1:8080. ¿Qué variable de nginx tiene el nombre que pidió el cliente?
(Con el $.)"
PASO_RESP[3]='$host|$http_host'
PASO_AYUDA[3]="Pedile a la app que te muestre lo que recibe (curl), y mirá la teoría: la primera proxy_set_header."
PASO_AYUDA2[3]="proxy_set_header Host … ; está también en /etc/nginx/proxy_params"
PASO_SOL[3]="echo '\$host'"
PASO_OK[3]="\$host: el nombre del pedido (app.lab). Sin pasarlo, la app arma mal los enlaces y las
redirecciones (le saldrían a 127.0.0.1:8080, que el navegador no alcanza). \$http_host es
casi lo mismo pero con el puerto, si lo hubo."

PASO_TXT[4]="Que la app reciba el nombre pedido (Host) y la IP del cliente (X-Real-IP). Aplicalo."
PASO_AYUDA[4]="Dos proxy_set_header adentro del location, al lado de proxy_pass. nginx -t y reload."
PASO_AYUDA2[4]="        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
(o include proxy_params;) — después nginx -t && systemctl reload nginx, y el curl de antes."
PASO_SOL[4]="printf 'server {\n    listen 80;\n    server_name app.lab;\n    location / {\n        proxy_pass http://127.0.0.1:8080;\n        proxy_set_header Host \$host;\n        proxy_set_header X-Real-IP \$remote_addr;\n    }\n}\n' > $_sitio && nginx -t 2>/dev/null && systemctl reload nginx"
PASO_OK[4]="Ahora la app ve Host: app.lab y X-Real-IP con la IP de tu VM (de donde salió el curl). Para la
app, el cliente dejó de ser 127.0.0.1: sus registros y sus límites por IP vuelven a tener
sentido. include proxy_params trae estas dos y X-Forwarded-For."
verificar_4() {
    local r; r=$(_pedir)
    case $r in *"Host: app.lab"*) pass "la app recibe Host: app.lab" ;; *) fail "la app recibe Host: app.lab" "Host: app.lab" "$(grep '^Host' <<< "$r")" ;; esac
    case $r in *"X-Real-IP: None"*|"") fail "la app recibe la IP del cliente" "X-Real-IP: (la IP de tu VM)" "$(grep '^X-Real-IP' <<< "$r")" ;; *) pass "la app recibe la IP del cliente" ;; esac
}

PASO_TXT[5]="Que app.lab reparta los pedidos entre las dos apps (8080 y 8081), sin perder las cabeceras. Aplicalo."
PASO_AYUDA[5]="Un upstream con dos server, arriba del bloque server, y proxy_pass a su nombre."
PASO_AYUDA2[5]="upstream apps { server 127.0.0.1:8080; server 127.0.0.1:8081; }  y en el location:
proxy_pass http://apps;  — nginx -t && systemctl reload nginx; varios curl seguidos."
PASO_SOL[5]="printf 'upstream apps {\n    server 127.0.0.1:8080;\n    server 127.0.0.1:8081;\n}\nserver {\n    listen 80;\n    server_name app.lab;\n    location / {\n        proxy_pass http://apps;\n        proxy_set_header Host \$host;\n        proxy_set_header X-Real-IP \$remote_addr;\n    }\n}\n' > $_sitio && nginx -t 2>/dev/null && systemctl reload nginx"
PASO_OK[5]="Con varios curl seguidos aparecen las dos: 'app uno' y 'app dos'. (nginx tiene varios
procesos worker y cada uno lleva su propia cuenta, así que dos pedidos seguidos pueden caer
en la misma.) Si una se cae, nginx la saltea y lo anota en error.log. Sin el Host del paso
4, la app habría recibido el nombre del upstream (apps) como si fuera el sitio."
verificar_5() {
    local vistas r
    vistas=$(for _ in 1 2 3 4 5 6 7 8; do _pedir | head -n1; done | sort -u | tr '\n' ' '); r=$(_pedir)
    case $vistas in *"app dos"*"app uno"*|*"app uno"*"app dos"*) pass "ocho pedidos, las dos apps contestan" ;; *) fail "ocho pedidos, las dos apps contestan" "app uno y app dos" "${vistas:-nada}" ;; esac
    case $r in *"Host: app.lab"*) pass "con el Host del cliente" ;; *) fail "con el Host del cliente" "Host: app.lab" "$(grep '^Host' <<< "$r")" ;; esac
}

cierre() {
    cat <<'EOF'
  1. ¿Para qué sirve un proxy inverso, si la app ya sabe contestar HTTP?
  2. ¿Qué diferencia hay entre sites-available y sites-enabled?
  3. ¿Por qué nginx -t antes de reload?
  4. ¿Qué ve la app si no le pasás Host ni X-Real-IP?
EOF
}
