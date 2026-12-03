# Lección del Aula · Docker, parte 1 de 2: armar Docker y correr contenedores (sin desafío propio:
# lo desbloquea docker-imagenes). Versión 4 (cápsula). Docker se instala adentro de un contenedor
# LXD aparte, llamado docker. Parte 2: imágenes, Dockerfile y volúmenes.
LECCION_ID=docker
LECCION_VERSION=4
LECCION_TITULO="Docker 1/2: imagen, contenedor y registro; correr contenedores"
LECCION_ATOMO=
LECCION_MINUTOS=25
LECCION_COMANDOS="docker lxc curl"
LECCION_REQUIERE="lxc"
LECCION_INSTALAR="hacé primero la lección lxd (aula empezar lxd)"
LECCION_APRENDES='una imagen es la plantilla, un contenedor es una imagen corriendo, y el registro las guarda; docker run -d --name -p: en segundo plano, con nombre y puerto; docker ps -a; docker logs y docker exec; docker rm -f'

# ── teoría ──────────────────────────────────────────────────────────────────
TEORIA_TIT[1]="El modelo: imagen, contenedor y registro"
teoria_1() {
    cat <<'EOF'
En la lección de LXD viste contenedores de SISTEMA: un Ubuntu entero para 'vivir' adentro.
Docker hace contenedores de APLICACIÓN: un solo programa (nginx, una base de datos, tu app)
empaquetado con exactamente lo que necesita para correr, y nada más.

Tres palabras que hay que separar:

   IMAGEN       una plantilla de solo lectura: los archivos del programa y de lo que
                necesita (bibliotecas, una distro mínima). Ejemplo: nginx:alpine
                (nombre:etiqueta; la etiqueta suele ser la versión; latest si no ponés)
   CONTENEDOR   una imagen CORRIENDO: un proceso aislado (namespaces y cgroups, como LXD)
                con una capa de escritura propia encima de la imagen. De una imagen podés
                correr cien contenedores
   REGISTRO     de dónde se bajan las imágenes: Docker Hub (docker.io) por defecto

   imagen nginx:alpine ──docker run──▶ contenedor 'web'  (un nginx corriendo)
          (plantilla)   ──docker run──▶ contenedor 'web2' (otro, independiente)

¿Para qué sirve? Para que un programa corra IGUAL en tu máquina, en la del compañero y en el
servidor: todo lo que necesita viaja en la imagen. Por eso casi todo lo moderno se despliega
así (y Kubernetes orquesta miles de estos).

Un contenedor de Docker:
   · tiene UN proceso principal (el PID 1 de adentro es nginx, no systemd)
   · vive mientras vive ese proceso: si nginx termina, el contenedor se para
   · es DESCARTABLE: lo que escribió adentro se pierde al borrarlo (salvo en un volumen)
   · comparte el kernel (como LXD): en tu caso, VM → contenedor LXD docker → contenedor de
     Docker, los tres con el MISMO kernel

Lo vas a correr adentro de un contenedor LXD llamado docker (con anidamiento: un contenedor
que puede crear contenedores). Así Docker no se instala en tu VM.

Demo 1: el modelo, sin instalar nada: qué hay en tu VM y qué va a haber en docker.
EOF
}

TEORIA_TIT[2]="Correr contenedores: run, ps, logs, exec, stop, rm"
teoria_2() {
    cat <<'EOF'
   docker run hello-world             bajar la imagen (si no está), crear y correr un
                                      contenedor. hello-world imprime y termina
   docker run -d --name web -p 8080:80 nginx:alpine
      -d          en segundo plano (detached)
      --name web  un nombre (si no, Docker inventa uno: 'happy_turing')
      -p 8080:80  el puerto 8080 de AFUERA (de la máquina) → el 80 de ADENTRO
                  (nginx escucha en el 80 adentro; vos le llegás por el 8080)
      -e VAR=val  una variable de entorno (así se configuran casi todas las imágenes)
      --rm        borrar el contenedor apenas termine (para pruebas)
      -it         interactivo, con terminal: docker run -it alpine sh

   docker ps                 los contenedores corriendo     docker ps -a   también los parados
   docker logs web           lo que el programa escribió (como journalctl)   -f: en vivo
   docker exec web ls /      un comando ADENTRO de un contenedor que ya corre
   docker exec -it web sh    una shell adentro (alpine no trae bash: trae sh)
   docker stop web · docker start web · docker restart web
   docker rm web             borrarlo (parado; -f lo para y lo borra)
   docker inspect web        todo su detalle, en JSON (IP, volúmenes, variables…)

   Como en LXD: lo que escribís en el contenedor vive en SU capa. docker rm y desaparece.

Demo 2: el ciclo de un contenedor, mirado con docker ps -a.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ docker run nginx   y la terminal queda tomada
    Falta -d (segundo plano).   → Ctrl+C, y docker run -d …
  ✘ docker run --name web …   y 'name already in use'
    Ya hay uno con ese nombre (aunque esté parado).   → docker rm -f web, o otro nombre
  ✘ curl localhost:8080   y no contesta
    Faltó publicar el puerto: -p 8080:80 (afuera:adentro).

Machete:

  docker run [-d] [--name N] [-p AFUERA:ADENTRO] IMAGEN · docker ps [-a]
  docker logs N · docker exec N CMD · docker exec -it N sh · docker stop / start / rm -f N

Dónde leerlo:

  docker help run · docker run --help · man docker-run (si están las páginas de man)

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    printf 'hola docker\n' > index.html
    # si el contenedor docker ya existe (rehacés la lección), se limpia lo de la lección anterior
    if lxc info "$DOCKER" >/dev/null 2>&1; then
        en_docker 'command -v docker >/dev/null && { docker rm -f web sitio >/dev/null 2>&1; docker rmi -f saludo:1.0 >/dev/null 2>&1; }; rm -rf /srv/sitio /root/saludo' >/dev/null 2>&1
    fi
    return 0
}

_dk() { en_docker "$*" 2>/dev/null; }

# ── demos ───────────────────────────────────────────────────────────────────
DEMO_TIT[1]="el modelo, sin instalar nada"
DEMO_CMD[1]='command -v docker || echo "en tu VM no hay docker (y está bien)"
lxc list -c ns -f csv'
DEMO_TXT[1]="Docker no está en tu VM: lo vas a instalar adentro de un contenedor LXD, docker, que
creás en el paso 1. lxc list muestra los contenedores LXD que ya tenés (lab, y los lab-qa de
las pruebas del lab)."

DEMO_TIT[2]="el ciclo de un contenedor, mirado con docker ps -a (si ya armaste docker)"
DEMO_UNO[2]=1
DEMO_CMD[2]='if ! lxc exec $DOCKER -- bash -c "command -v docker" >/dev/null 2>&1; then echo "(todavía no armaste el contenedor docker: hacé los pasos 1 y 2 y volvé a mirar esta demo)"; exit 0; fi
lxc exec $DOCKER -- docker run --name demo-ciclo alpine echo "hola desde alpine"
lxc exec $DOCKER -- docker ps -a --filter name=demo-ciclo --format "{{.Names}}  {{.Image}}  {{.Status}}"
lxc exec $DOCKER -- docker rm demo-ciclo'
DEMO_TXT[2]="El contenedor corrió echo, imprimió y TERMINÓ: docker ps -a lo muestra Exited (0). Sigue
existiendo (parado) hasta docker rm. Con --rm se habría borrado solo."

# ── pasos ───────────────────────────────────────────────────────────────────
PASO_TXT[1]="Desde tu VM: creá el contenedor LXD docker, con Ubuntu 26.04 y con anidamiento activado
(security.nesting=true), para que adentro pueda correr Docker."
PASO_AYUDA[1]="lxc launch, con una opción de configuración."
PASO_AYUDA2[1]="lxc launch acepta -c CLAVE=VALOR para configurar el contenedor al crearlo. Docker crea
contenedores, y para eso el contenedor LXD tiene que permitir 'contenedores adentro':
lxc launch ubuntu:26.04 docker -c security.nesting=true"
PASO_SOL[1]='lxc launch ubuntu:26.04 $DOCKER -c security.nesting=true >/dev/null 2>&1; lxc exec $DOCKER -- cloud-init status --wait >/dev/null'
PASO_OK[1]="docker está corriendo, con security.nesting=true (lxc config show docker lo muestra).
Sin anidamiento, Docker se instalaría pero no podría crear sus contenedores.
Es la misma imagen que lab: ya estaba bajada, por eso tardó poco."
verificar_1() {
    check_eq "el contenedor docker está corriendo" RUNNING "$(lxc list "$DOCKER" -c s -f csv 2>/dev/null)"
    check_eq "con anidamiento" true "$(lxc config get "$DOCKER" security.nesting 2>/dev/null)"
}

PASO_TXT[2]="Instalá Docker adentro de docker: el paquete docker.io (como root, con apt)."
PASO_AYUDA[2]="Entrá con lxc exec docker -- bash, o corré apt desde afuera con lxc exec."
PASO_AYUDA2[2]="Adentro sos root: apt update y después apt install -y docker.io. Desde la VM, en una línea:
lxc exec docker -- bash -c 'apt update && apt install -y docker.io'   (tarda un minuto)"
PASO_SOL[2]="lxc exec \$DOCKER -- bash -c 'DEBIAN_FRONTEND=noninteractive apt-get -qq update && DEBIAN_FRONTEND=noninteractive apt-get -qq install -y docker.io' >/dev/null 2>&1"
PASO_OK[2]="Docker está instalado y su servicio (dockerd) corriendo adentro de docker: lxc exec docker --
systemctl status docker. Desde ahora, todos los comandos docker van adentro.
Docker es un servicio que corre como root; el comando docker solo le pide cosas."
verificar_2() {
    if en_docker 'command -v docker' >/dev/null 2>&1; then pass "docker está instalado adentro"; else fail "docker está instalado adentro" "el comando docker" "no está"; fi
    check_eq "el servicio docker corre" active "$(_dk 'systemctl is-active docker')"
}

PASO_TXT[3]="Adentro de docker (lxc exec docker -- bash): corré la imagen hello-world."
PASO_AYUDA[3]="docker run, con el nombre de la imagen."
PASO_AYUDA2[3]="docker run IMAGEN baja la imagen de Docker Hub (si no la tenés), crea un contenedor y lo
corre. hello-world imprime un mensaje y termina. La forma: docker run hello-world"
PASO_SOL[3]='lxc exec $DOCKER -- docker run hello-world >/dev/null 2>&1'
PASO_OK[3]="'Hello from Docker!': bajó la imagen (unos KB), creó un contenedor, corrió su programa, y el
contenedor terminó.
docker ps no lo muestra (ya no corre); docker ps -a sí: Exited (0).
El mensaje mismo explica los cuatro pasos que hizo Docker: leelo."
verificar_3() { if _dk "docker ps -a --format '{{.Image}}'" | grep -qx 'hello-world'; then pass "hay un contenedor de hello-world"; else fail "hay un contenedor de hello-world" "docker ps -a lo muestra" "no está"; fi; }

PASO_TXT[4]="Corré nginx:alpine en segundo plano, con el nombre web, publicando el puerto 8080 de docker
hacia el 80 del contenedor. Probalo con curl localhost:8080."
PASO_AYUDA[4]="docker run con tres opciones: segundo plano, nombre y puerto."
PASO_AYUDA2[4]="-d (segundo plano), --name web, -p AFUERA:ADENTRO (nginx escucha en el 80 adentro):
docker run -d --name web -p 8080:80 nginx:alpine   y después   curl localhost:8080"
PASO_SOL[4]='lxc exec $DOCKER -- docker run -d --name web -p 8080:80 nginx:alpine >/dev/null 2>&1; sleep 2'
PASO_OK[4]="docker ps muestra web Up, con 0.0.0.0:8080->80/tcp. curl localhost:8080 da la página de
bienvenida de nginx.
Sin -p, nginx corre igual pero no le llegás desde afuera. Sin -d, la terminal quedaba tomada
por el contenedor."
verificar_4() {
    check_eq "web está corriendo" running "$(_dk "docker inspect -f '{{.State.Status}}' web")"
    if _dk 'curl -s localhost:8080' | grep -q 'Welcome to nginx'; then pass "localhost:8080 responde nginx"; else fail "localhost:8080 responde nginx" "la página de nginx" "nada (¿el -p?)"; fi
}

PASO_TIPO[5]=respuesta
PASO_TXT[5]="Con docker exec, mirá /etc/os-release ADENTRO de web. ¿Qué distribución es? (una palabra)"
PASO_RESP[5]='alpine|alpine linux'
PASO_AYUDA[5]="docker exec corre un comando adentro de un contenedor que ya está corriendo."
PASO_AYUDA2[5]="docker exec web cat /etc/os-release. La imagen nginx:alpine está construida sobre una
distribución muy chica; la etiqueta ya te lo adelanta."
PASO_SOL[5]='lxc exec $DOCKER -- docker exec web cat /etc/os-release | grep -m1 -oi alpine | tr A-Z a-z'
PASO_OK[5]="Alpine: una distro mínima (unos 8 MB) muy usada como base de imágenes. Por eso no trae bash
(trae sh) ni casi nada: lo justo para nginx.
Afuera (en docker) es Ubuntu; adentro de web, Alpine. Mismo kernel, otra distribución."

PASO_TIPO[6]=respuesta
PASO_TXT[6]="Mirá los logs de web (docker logs web). ¿Qué código HTTP devolvió nginx a los pedidos de curl?"
PASO_RESP[6]='200'
PASO_AYUDA[6]="Cada línea del log de acceso de nginx tiene el pedido y el código de respuesta."
PASO_AYUDA2[6]="docker logs web muestra lo que nginx escribe en su salida: arriba, lo del arranque; abajo,
una línea por pedido: IP, fecha, \"GET / HTTP/1.1\", el CÓDIGO y los bytes."
PASO_SOL[6]='echo 200'
PASO_OK[6]="200: bien. En Docker, los programas escriben sus logs en la salida, y docker logs los junta
(como journalctl con los servicios de systemd).
docker logs -f web los sigue en vivo; docker logs --since 5m, solo los últimos minutos."

PASO_TXT[7]="Para terminar: pará y borrá el contenedor web (la imagen nginx:alpine se queda)."
PASO_AYUDA[7]="rm borra un contenedor; con -f, aunque esté corriendo."
PASO_AYUDA2[7]="lxc exec docker -- docker rm -f web. Después, docker ps -a ya no lo muestra; docker
images sigue mostrando nginx:alpine."
PASO_SOL[7]='lxc exec $DOCKER -- docker rm -f web >/dev/null'
PASO_OK[7]="web ya no existe, pero la imagen sí: el próximo docker run nginx:alpine arranca al toque,
sin bajarla de nuevo. Un contenedor se tira y se crea otro igual; lo que tiene que durar va
en un volumen (parte 2)."
verificar_7() { if en_docker 'docker ps -a --format "{{.Names}}"' 2>/dev/null | grep -qx web; then fail "ya no existe el contenedor web" "borrado" "sigue en docker ps -a"; else pass "ya no existe el contenedor web"; fi; }

cierre() {
    cat <<'EOF'
  1. ¿Qué diferencia hay entre una imagen y un contenedor?
  2. ¿Qué hacen -d, --name y -p en docker run?
  3. ¿Por qué un contenedor se puede borrar sin miedo, y una imagen no hace falta bajarla de nuevo?
EOF
}
