# Lección del Aula · firewall, parte 1 de 2: ufw, qué entra y qué no. Versión 4 (cápsula). Abre la
# serie ufw → nftables (el desafío "firewall" lo desbloquea la parte 2). Adentro del contenedor lab,
# como root. preparar levanta dos servidores web de prueba en lab (8080 y 9090) para probar desde la VM.
LECCION_ID=ufw
LECCION_VERSION=4
LECCION_LXD=1
LECCION_TITULO="Firewall 1/2: ufw, qué entra y qué no (sin quedarte afuera)"
LECCION_ATOMO=""
LECCION_MINUTOS=25
LECCION_COMANDOS="ufw"
LECCION_INSTALAR="hacé primero la lección lxd (aula empezar lxd)"
LECCION_APRENDES='un firewall mira cada conexión que entra: las reglas en orden y, si ninguna aplica, la política; ufw default deny incoming y allow outgoing; ufw allow 22/tcp ANTES de ufw enable; ufw allow from IP to any port N: abrir solo para alguien; ufw status numbered y ufw delete N'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: un portero con una lista, y una regla para el resto"
teoria_1() {
    cat <<'EOF'
Un servicio que escucha en un puerto (ss -tln, lección de red) atiende a cualquiera que llegue.
El FIREWALL es el portero que está antes: mira cada conexión que entra y decide si pasa.

   conexión de 10.83.3.1 al puerto 8080/tcp
        │
        ▼
   reglas, EN ORDEN:   1. 22/tcp      ALLOW   desde cualquiera
                       2. 9090/tcp    ALLOW   desde 10.83.3.1     ← ninguna habla del 8080
        │  ¿ninguna aplica?
        ▼
   POLÍTICA por defecto:  deny (incoming)   → la conexión se descarta: del otro lado,
                                              un timeout (ni siquiera "refused")

La primera regla que coincide decide; si ninguna coincide, decide la política. Lo normal en
un servidor: negar todo lo que ENTRA y abrir solo lo que hace falta; dejar salir todo.

En Ubuntu, el firewall se maneja con ufw ("uncomplicated firewall"). Por debajo, ufw escribe
reglas para el firewall del kernel (nftables: lo ves en la parte 2).

   ufw status                       inactive / active, y las reglas
   ufw status verbose               además, la política (Default: deny (incoming), …)
   ufw default deny incoming        la política de lo que entra
   ufw default allow outgoing       la de lo que sale
   ufw allow 22/tcp                 una regla: dejar pasar el 22 por TCP
   ufw enable · ufw disable         encender (y que quede al reiniciar) · apagar

Demo 1: desde tu VM, los dos servidores de prueba de lab, sin firewall.
EOF
}

TEORIA_TIT[2]="Encender sin quedarte afuera, abrir para alguien, y borrar"
teoria_2() {
    cat <<'EOF'
El orden importa desde el primer minuto. Si estás conectado por ssh y hacés:

   ufw default deny incoming
   ufw enable                  ← tu ssh no estaba permitido: la sesión se congela, y afuera

Lo correcto es abrir ssh ANTES de encender:

   ufw allow 22/tcp            (o ufw allow OpenSSH: un "perfil" que trae el paquete;
   ufw enable                   ufw app list te los muestra)

(Si cambiaste el puerto de sshd, lección de sshd, el que abrís es ese.)

Abrir solo para alguien: con from.

   ufw allow from 10.83.3.1 to any port 9090 proto tcp     solo esa IP, a ese puerto
   ufw allow from 192.168.1.0/24 to any port 5432          toda una red
   ufw deny from 203.0.113.9                               a esa IP, nada

Borrar una regla: por su número (cambian al borrar: mirá siempre antes).

   ufw status numbered
        [ 1] 22/tcp       ALLOW IN    Anywhere
        [ 2] 8080/tcp     ALLOW IN    Anywhere
   ufw delete 2                (pregunta; ufw --force delete 2 no pregunta)
   ufw delete allow 8080/tcp   lo mismo, escribiendo la regla

¿Cómo saber si un firewall te frena? Desde afuera: curl --max-time 3 http://IP:PUERTO. Si
espera y corta, es un timeout (el firewall descartó). Si dice refused, llegó, pero no hay
nadie escuchando en ese puerto.

Demo 2: el mismo curl, antes y después de encender ufw.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ ufw enable sin haber abierto ssh
    Por ssh, afuera.   → ufw allow 22/tcp (o el puerto de tu sshd) ANTES de enable
  ✘ ufw allow 8080 y el servicio sigue sin responder
    ¿Escucha de verdad? (ss -tln) ¿En qué IP? Si escucha en 127.0.0.1, desde afuera no llega
  ✘ ufw delete 3 sin mirar
    Los números cambiaron con el último delete.   → ufw status numbered antes de cada uno
  ✘ ufw allow from IP port 9090
    La sintaxis es from IP TO ANY PORT N.   → ufw allow from IP to any port 9090
  ✘ "timeout" contra "refused"
    timeout: un firewall lo descarta. refused: llegó, y nadie escucha en ese puerto

Machete:

  ufw status [verbose|numbered] · ufw enable · ufw disable · ufw reset (borra todo)
  ufw default deny incoming · ufw default allow outgoing
  ufw allow 22/tcp · ufw allow OpenSSH · ufw deny 23
  ufw allow from IP[/prefijo] to any port N [proto tcp]
  ufw delete N · ufw delete allow 8080/tcp · ufw show added (las reglas, como comandos)
  curl --max-time 3 http://IP:PUERTO   probar desde afuera

Dónde leerlo:

  man ufw   →  /^ +enable   /default   /from   /delete   y EXAMPLES al final
EOF
}

# los dos servidores de prueba: python3 -m http.server, sueltos de la terminal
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
# la IP de tu VM del lado de lxdbr0 (la puerta de enlace de los contenedores)
_ip_vm() { en_lab "ip route show default | cut -d' ' -f3" 2>/dev/null; }
# desde la VM: ¿responde el puerto? (sí / no)
_llega() { curl -s --max-time 3 "http://$(_ip):$1/" >/dev/null 2>&1 && echo sí || echo no; }

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="desde tu VM: los servidores de prueba de lab, sin firewall"
DEMO_UNO[1]=1
DEMO_CMD[1]='ip=$(lxc list $LAB -c 4 -f csv | cut -d" " -f1)
lxc exec $LAB -- ss -tln
lxc exec $LAB -- ufw status
curl -s --max-time 3 http://$ip:8080/
curl -s --max-time 3 http://$ip:9090/'
DEMO_TXT[1]="En lab escuchan el 22 (ssh), el 8080 y el 9090 (dos servidores web de prueba). ufw está
inactivo, así que desde tu VM llegás a los dos: cualquiera que llegue a lab, también."

DEMO_TIT[2]="por dentro: el mismo curl, con ufw encendido (solo antes del paso 2: después la saltea)"
DEMO_UNO[2]=1
DEMO_CMD[2]='lxc exec $LAB -- bash -c "ufw status | grep -q inactive && ! ufw show added | grep -q ^ufw" || { echo "(ufw ya tiene lo tuyo: esta demo es para antes del paso 2)"; exit 0; }
ip=$(lxc list $LAB -c 4 -f csv | cut -d" " -f1)
lxc exec $LAB -- bash -c "ufw allow 22/tcp >/dev/null; ufw --force enable >/dev/null; ufw status verbose"
curl -s --max-time 3 http://$ip:8080/ || echo "curl: sin respuesta (código $?)"
lxc exec $LAB -- bash -c "ufw --force reset >/dev/null; echo; echo ufw apagado y sin reglas, como estaba"'
DEMO_TXT[2]="Con ufw encendido, el 8080 ya no contesta: curl espera los 3 segundos y corta (código 28,
timeout). El firewall no responde 'no': descarta en silencio. La demo deja todo como estaba
(reset apaga ufw y borra las reglas), así que en los pasos arrancás de cero."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TIPO[1]=respuesta
PASO_TXT[1]="Adentro de lab: ¿el firewall está activo o inactivo? Respondé con la palabra que muestra ufw."
PASO_RESP[1]='inactive|inactivo'
PASO_AYUDA[1]="ufw tiene un subcomando que muestra el estado."
PASO_AYUDA2[1]="ufw status: la primera línea dice Status: y la palabra."
PASO_SOL[1]="ufw status | head -n1 | cut -d' ' -f2"
PASO_OK[1]="inactive: no hay portero. Todo lo que escucha en lab (el 22, el 8080, el 9090) es alcanzable
por cualquiera que llegue a su IP. Un servidor recién instalado suele estar así: el firewall
viene, pero apagado."

PASO_TXT[2]="Antes de encender nada: dejá permitido ssh (22/tcp), para no quedarte afuera."
PASO_AYUDA[2]="Una regla allow, con el puerto y el protocolo."
PASO_AYUDA2[2]="ufw allow 22/tcp (o ufw allow OpenSSH). Con ufw inactivo, la regla se guarda y se aplica al
encender. ufw show added te muestra las reglas guardadas."
PASO_SOL[2]="ufw allow 22/tcp"
PASO_OK[2]="La regla quedó guardada (ufw show added), lista para cuando enciendas el firewall. Este es
el paso que salva la sesión: con ssh permitido antes del enable, la conexión con la que
trabajás nunca se corta."
verificar_2() {
    if en_lab 'ufw show added' 2>/dev/null | grep -qE 'ufw allow (22/tcp|22|OpenSSH)$'; then pass "ssh está permitido"; else fail "ssh está permitido" "ufw allow 22/tcp" "no está"; fi
}

PASO_TXT[3]="Encendé el firewall con la política de un servidor: lo que entra, negado; lo que sale, permitido."
PASO_AYUDA[3]="Dos ufw default (incoming y outgoing) y después encender."
PASO_AYUDA2[3]="ufw default deny incoming; ufw default allow outgoing; ufw enable (pregunta si seguís:
y). Comprobalo con ufw status verbose."
PASO_SOL[3]="ufw default deny incoming && ufw default allow outgoing && ufw --force enable"
PASO_OK[3]="Status: active, y Default: deny (incoming), allow (outgoing). Desde ahora, en lab entra
solo el 22: probá desde tu VM curl --max-time 3 http://IP_DE_LAB:8080/ y vas a ver el timeout.
ufw enable también lo deja encendido para el próximo arranque."
verificar_3() {
    local v; v=$(en_lab 'ufw status verbose' 2>/dev/null)
    if grep -q '^Status: active' <<< "$v"; then pass "ufw está activo"; else fail "ufw está activo" "Status: active" "inactivo"; fi
    if grep -q 'deny (incoming)' <<< "$v"; then pass "lo que entra, negado"; else fail "lo que entra, negado" "deny (incoming)" "otra política"; fi
    if grep -q 'allow (outgoing)' <<< "$v"; then pass "lo que sale, permitido"; else fail "lo que sale, permitido" "allow (outgoing)" "otra política"; fi
    check_eq "el 8080 ya no llega desde tu VM" no "$(_llega 8080)"
}

PASO_TXT[4]="El servidor web del 8080 es público: que se pueda llegar a él desde cualquier lado. Probalo
desde tu VM con curl."
PASO_AYUDA[4]="Otra regla allow, como la del ssh."
PASO_AYUDA2[4]="ufw allow 8080/tcp. Desde la VM (otra terminal): curl --max-time 3 http://IP_DE_LAB:8080/
(la IP te la da lxc list)."
PASO_SOL[4]="ufw allow 8080/tcp"
PASO_OK[4]="curl contesta 'hola desde lab': la regla del 8080 coincide antes de llegar a la política.
El 9090 sigue cerrado: ninguna regla habla de él.
Si el curl no contestara aunque la regla esté, lo siguiente a mirar es ss -tln: ¿escucha?"
verificar_4() {
    check_eq "desde tu VM llegás al 8080" sí "$(_llega 8080)"
    check_eq "el 9090 sigue cerrado" no "$(_llega 9090)"
}

PASO_TXT[5]="El 9090 es un panel de administración: que solo pueda llegar tu VM, por su IP del lado de lab
(la puerta de enlace de lab: ip route, adentro). Nadie más."
PASO_AYUDA[5]="Una regla allow con from IP, to any port, y el protocolo."
PASO_AYUDA2[5]="La IP: ip route show default (la que sigue a via). La regla:
ufw allow from ESA_IP to any port 9090 proto tcp"
PASO_SOL[5]='ufw allow from $(ip route show default | cut -d" " -f3) to any port 9090 proto tcp'
PASO_OK[5]="Tu VM llega al 9090; cualquier otra IP, no (la regla solo coincide si la conexión viene de
ESA IP). Así se abren las bases de datos y los paneles: nunca a todos, solo a quien los usa.
ufw allow 9090/tcp habría sido abrirlo al mundo."
verificar_5() {
    check_eq "desde tu VM llegás al 9090" sí "$(_llega 9090)"
    local s; s=$(en_lab 'ufw status' 2>/dev/null | grep '^9090')
    if [ -n "$s" ] && ! grep -q 'Anywhere' <<< "$s"; then pass "el 9090 está abierto solo para una IP"; else fail "el 9090 está abierto solo para una IP" "ALLOW desde la IP de tu VM" "${s:-sin regla} "; fi
}

PASO_TXT[6]="El servidor del 8080 se dio de baja: borrá su regla, sin tocar las demás."
PASO_AYUDA[6]="Mirá las reglas con su número y borrá la que corresponde."
PASO_AYUDA2[6]="ufw status numbered, y ufw delete N (pregunta: y). O, escribiendo la regla:
ufw delete allow 8080/tcp"
PASO_SOL[6]="ufw --force delete allow 8080/tcp"
PASO_OK[6]="El 8080 ya no está en ufw status, y el 22 y el 9090 siguen. Si borrabas por número, ojo:
después de cada delete los números se corren. ufw delete allow 8080/tcp no depende del
número. (El 8080 tiene dos reglas, la de IPv4 y la de (v6): con esta forma se van las dos.)"
verificar_6() {
    local s; s=$(en_lab 'ufw status' 2>/dev/null)
    if grep -q '^8080' <<< "$s"; then fail "ya no hay reglas del 8080" "ninguna" "sigue"; else pass "ya no hay reglas del 8080"; fi
    if grep -qE '^22(/tcp)? ' <<< "$s"; then pass "ssh sigue permitido"; else fail "ssh sigue permitido" "22/tcp ALLOW" "no está"; fi
    check_eq "desde tu VM seguís llegando al 9090" sí "$(_llega 9090)"
    check_eq "y al 8080, ya no" no "$(_llega 8080)"
}

cierre() {
    cat <<'EOF'
  1. ¿Qué decide si una conexión pasa, cuando ninguna regla habla de su puerto?
  2. ¿Por qué ufw allow 22/tcp va ANTES de ufw enable?
  3. ¿Qué diferencia hay entre un timeout y un "connection refused"?
  4. ¿Cuándo usarías ufw allow from IP to any port N en vez de ufw allow N?
EOF
}
