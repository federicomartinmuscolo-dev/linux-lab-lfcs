# Lección del Aula · Docker, parte 2 de 2: imágenes, Dockerfile y volúmenes (desbloquea "docker")
# Versión 4 (cápsula). Cierra la serie docker → docker-imagenes. Necesita el contenedor LXD docker,
# con Docker instalado (parte 1).
LECCION_ID=docker-imagenes
LECCION_VERSION=4
LECCION_TITULO="Docker 2/2: imágenes y capas, un Dockerfile, y datos que sobreviven"
LECCION_ATOMO=docker
LECCION_MINUTOS=25
LECCION_COMANDOS="docker podman"
LECCION_REQUIERE="lxc"
LECCION_INSTALAR="hacé primero la parte 1 (aula empezar docker)"
LECCION_APRENDES='una imagen es una pila de capas: docker images y docker history; un Dockerfile: FROM, COPY, CMD, y docker build -t; un volumen o un bind mount (-v) guarda los datos afuera del contenedor; el grupo docker equivale a root, y podman'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: una imagen es una pila de capas, y un Dockerfile la arma"
teoria_1() {
    cat <<'EOF'
   docker pull nginx:alpine     bajar una imagen sin correrla
   docker images                las imágenes que tenés (docker image ls)
   docker rmi nginx:alpine      borrar una imagen (si ningún contenedor la usa)
   docker image prune           borrar las que no usa nadie

Una imagen está hecha de CAPAS, una encima de otra: la distro base, después lo que se
instaló, después tus archivos. Las capas se comparten: diez imágenes basadas en alpine
guardan alpine UNA vez.

Hacer tu propia imagen, con un Dockerfile (una receta, una instrucción por línea):

   FROM alpine:3.21                        partir de esta imagen
   RUN apk add --no-cache curl             correr algo al CONSTRUIR (cada RUN, una capa)
   COPY saludo.txt /saludo.txt             copiar un archivo de tu carpeta a la imagen
   ENV MODO=prueba                         una variable de entorno
   EXPOSE 8080                             documentar un puerto (no lo publica: eso es -p)
   CMD ["cat", "/saludo.txt"]              qué correr al ARRANCAR el contenedor

   docker build -t saludo:1.0 .            construir, con nombre:etiqueta, desde la carpeta
                                           actual (donde está el Dockerfile)
   docker run --rm saludo:1.0              correrla

   RUN corre una vez, al construir. CMD corre cada vez que arranca un contenedor. Es el
   error más común: poner en RUN lo que tenía que pasar al arrancar.

Demo 1: las capas de una imagen (docker history).
EOF
}

TEORIA_TIT[2]="Datos que sobreviven: volúmenes"
teoria_2() {
    cat <<'EOF'
Un contenedor es descartable: si una base de datos guarda sus datos adentro, docker rm se
los lleva. Para que algo sobreviva, se MONTA desde afuera:

   docker run -d --name sitio -p 8081:80 -v /srv/sitio:/usr/share/nginx/html:ro nginx:alpine
      -v ORIGEN:DESTINO[:ro]
         ORIGEN    una carpeta de la máquina (bind mount): lo que edites ahí, lo ve el
                   contenedor al instante
         DESTINO   dónde aparece adentro (nginx sirve /usr/share/nginx/html)
         :ro       solo lectura adentro (el contenedor no puede cambiar tus archivos)

   docker volume create datos          un volumen 'con nombre', que maneja Docker
   docker run -v datos:/var/lib/mysql …   (vive en /var/lib/docker/volumes/datos)
   docker volume ls · docker volume rm datos

   La regla: código y configuración en la imagen; DATOS en volúmenes. Así podés borrar y
   recrear el contenedor (para actualizar la imagen) sin perder nada.

Docker Compose (docker compose up) describe varios contenedores, sus puertos y volúmenes en un
archivo YAML: es como systemd para un grupo de contenedores. Va más allá de esta lección.

Demo 2: un bind mount: cambiar un archivo afuera y verlo adentro, sin reiniciar nada.
EOF
}

TEORIA_TIT[3]="Seguridad, podman, errores y dónde leerlo"
teoria_3() {
    cat <<'EOF'
⚠ El grupo docker EQUIVALE A ROOT (como el grupo lxd): docker run -v /:/host … deja escribir
  cualquier archivo de la máquina. Darle el grupo docker a alguien es darle root.

podman hace lo mismo que Docker, con los MISMOS comandos (podman run, podman ps…: hasta se
puede hacer alias docker=podman), pero sin un servicio corriendo como root, y puede correr
contenedores sin ser root (rootless). Red Hat lo trae en vez de Docker; la LFCS pide manejar
contenedores en general, y lo que aprendiste acá vale igual.

Los errores que más aparecen, y POR QUÉ pasan:

  ✘ docker run nginx   y la terminal queda tomada
    Falta -d (segundo plano).   → Ctrl+C, y docker run -d …

  ✘ 'port is already allocated'
    Otro contenedor ya usa ese puerto de afuera.   → docker ps, u otro puerto

  ✘ curl localhost:80   y nada, aunque nginx corre
    No publicaste el puerto, o elegiste otro de afuera.   → -p 8080:80 y curl :8080

  ✘ 'Conflict. The container name "/web" is already in use'
    Ya hay uno (aunque esté parado).   → docker rm -f web, o otro nombre

  ✘ borraste el contenedor y se perdieron los datos
    Estaban en su capa, no en un volumen.   → -v

  ✘ exec: "bash": executable file not found
    La imagen (alpine) no trae bash.   → sh

Machete:

  docker run [-d] [--name N] [-p AFUERA:ADENTRO] [-e V=x] [-v ORIG:DEST[:ro]] [--rm] IMAGEN
  docker ps [-a] · logs [-f] N · exec [-it] N CMD · stop / start / rm [-f] N · inspect N
  docker pull / images / rmi IMG · docker build -t NOMBRE:TAG . · docker history IMG
  docker volume create / ls / rm · Dockerfile: FROM RUN COPY ENV EXPOSE CMD

Dónde leerlo:

  docker --help · docker run --help   (la ayuda de cada subcomando)
  man docker-run · man docker-build · man Dockerfile   (adentro de docker, si están)
  la referencia de Dockerfile en docs.docker.com (no hay internet en el examen: --help)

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

DEMO_TIT[1]="por dentro: las capas de una imagen"
DEMO_UNO[1]=1
DEMO_CMD[1]='if ! lxc exec $DOCKER -- bash -c "command -v docker" >/dev/null 2>&1; then echo "(todavía no armaste el contenedor docker: hacé los pasos 1 y 2)"; exit 0; fi
lxc exec $DOCKER -- docker pull -q nginx:alpine
lxc exec $DOCKER -- docker history --format "{{.Size}}  {{.CreatedBy}}" nginx:alpine | cut -c1-90 | head -8'
DEMO_TXT[1]="Cada línea es una capa: la de abajo es alpine, y encima las instrucciones que la armaron
(instalar nginx, copiar su configuración, el CMD). Las que pesan 0B solo cambian metadatos."

DEMO_TIT[2]="un bind mount: cambiar afuera y verlo adentro"
DEMO_UNO[2]=1
DEMO_CMD[2]='if ! lxc exec $DOCKER -- bash -c "command -v docker" >/dev/null 2>&1; then echo "(todavía no armaste el contenedor docker: hacé los pasos 1 y 2)"; exit 0; fi
lxc exec $DOCKER -- bash -c "mkdir -p /tmp/demo-vol; echo version 1 > /tmp/demo-vol/index.html; docker run -d --name demo-vol -p 8099:80 -v /tmp/demo-vol:/usr/share/nginx/html:ro nginx:alpine >/dev/null; sleep 2; curl -s localhost:8099"
lxc exec $DOCKER -- bash -c "echo version 2 > /tmp/demo-vol/index.html; curl -s localhost:8099; docker rm -f demo-vol >/dev/null; rm -rf /tmp/demo-vol"'
DEMO_TXT[2]="La página la sirve nginx desde adentro, pero el archivo vive AFUERA (en el contenedor LXD):
al cambiarlo, el siguiente curl ya muestra la versión 2, sin tocar el contenedor de Docker."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TXT[1]="Ahora tu propia web: copiá index.html (está en tu sandbox) a /srv/sitio/ adentro de docker, y
corré otro nginx:alpine llamado sitio, en el puerto 8081, que sirva esa carpeta en solo lectura."
PASO_AYUDA[1]="lxc file push para el archivo; y docker run con -v ORIGEN:DESTINO:ro."
PASO_AYUDA2[1]="lxc exec docker -- mkdir -p /srv/sitio  y  lxc file push index.html docker/srv/sitio/
nginx sirve /usr/share/nginx/html. Adentro de docker:
docker run -d --name sitio -p 8081:80 -v /srv/sitio:/usr/share/nginx/html:ro nginx:alpine"
PASO_SOL[1]='lxc exec $DOCKER -- mkdir -p /srv/sitio && lxc file push index.html $DOCKER/srv/sitio/ && lxc exec $DOCKER -- docker run -d --name sitio -p 8081:80 -v /srv/sitio:/usr/share/nginx/html:ro nginx:alpine >/dev/null; sleep 2'
PASO_OK[1]="curl localhost:8081 (adentro de docker) da 'hola docker': tu archivo, servido por nginx.
El archivo vive en /srv/sitio, afuera del contenedor: podés borrar y recrear sitio, y la página
sigue. Con :ro, nginx no puede modificarlo. Así se separan los datos del programa."
verificar_1() {
    if _dk 'curl -s localhost:8081' | grep -q 'hola docker'; then pass "localhost:8081 sirve tu página"; else fail "localhost:8081 sirve tu página" "hola docker" "otra cosa o nada"; fi
    check_eq "el volumen es de solo lectura" false "$(_dk "docker inspect -f '{{range .Mounts}}{{.RW}}{{end}}' sitio")"
}

PASO_TXT[2]="Hacé tu imagen: en /root/saludo (adentro de docker) un Dockerfile que parta de alpine y, al
arrancar, imprima 'hola desde mi imagen'. Construila como saludo:1.0."
PASO_AYUDA[2]="Dos instrucciones alcanzan: FROM y CMD. Después docker build con -t."
PASO_AYUDA2[2]="El Dockerfile:   FROM alpine   y   CMD [\"echo\", \"hola desde mi imagen\"]
En /root/saludo: docker build -t saludo:1.0 .   (el punto: el Dockerfile está acá).
Probala: docker run --rm saludo:1.0"
PASO_SOL[2]="lxc exec \$DOCKER -- bash -c 'mkdir -p /root/saludo && printf \"FROM alpine\nCMD [\\\"echo\\\", \\\"hola desde mi imagen\\\"]\n\" > /root/saludo/Dockerfile && docker build -q -t saludo:1.0 /root/saludo' >/dev/null 2>&1"
PASO_OK[2]="docker images muestra saludo:1.0, y docker run --rm saludo:1.0 imprime tu mensaje.
FROM: de qué imagen partís. CMD: qué corre al arrancar. Si hubieras puesto RUN echo …, se
imprimía una vez al CONSTRUIR, y el contenedor no haría nada al arrancar.
Pesa casi lo mismo que alpine: comparte sus capas.
Si viste 'DEPRECATED: The legacy builder': el constructor nuevo (BuildKit) viene aparte,
en el paquete docker-buildx (apt install docker-buildx). Con el viejo también funciona."
verificar_2() { check_eq "saludo:1.0 imprime lo pedido" "hola desde mi imagen" "$(_dk 'docker run --rm saludo:1.0')"; }

PASO_TXT[4]="Limpieza: pará y borrá el contenedor sitio (web ya lo borraste en la parte 1) (la imagen saludo:1.0 se queda)."
PASO_AYUDA[4]="docker rm, con la opción que los para antes."
PASO_AYUDA2[4]="docker rm borra contenedores parados; con -f, los para y los borra. Acepta varios nombres:
docker rm -f web sitio"
PASO_SOL[4]='lxc exec $DOCKER -- docker rm -f sitio >/dev/null'
PASO_OK[4]="docker ps -a ya no muestra web ni sitio. Las imágenes siguen (docker images): borrar un
contenedor no borra su imagen. /srv/sitio también sigue: era un volumen.
Para borrar imágenes sin uso: docker image prune."
verificar_4() {
    local n; n=$(_dk "docker ps -a --format '{{.Names}}'" | grep -cxE 'web|sitio')
    check_eq "web y sitio ya no existen" 0 "$n"
    if _dk "docker images --format '{{.Repository}}:{{.Tag}}'" | grep -qx 'saludo:1.0'; then pass "la imagen saludo:1.0 sigue"; else fail "la imagen saludo:1.0 sigue" "saludo:1.0" "no está"; fi
}

PASO_TIPO[3]=respuesta
PASO_TXT[3]="¿Qué comando de docker lista las imágenes que tenés (bajadas y construidas)?"
PASO_RESP[3]='docker images|docker image ls|docker image list'
PASO_AYUDA[3]="Como docker ps para los contenedores, hay uno para las imágenes."
PASO_AYUDA2[3]="docker images (o docker image ls): ahí están nginx:alpine, alpine y tu saludo:1.0."
PASO_SOL[3]='echo docker images'
PASO_OK[3]="docker images: nombre, etiqueta (tag), ID y tamaño. saludo:1.0 pesa casi lo mismo que
alpine: tu Dockerfile solo le sumó una capa chiquita, la del CMD.
docker rmi IMAGEN la borra (si ningún contenedor la usa)."

cierre() {
    cat <<'EOF'
  1. ¿Qué son las capas de una imagen? ¿Por qué tu imagen pesa casi lo mismo que alpine?
  2. ¿Qué hace cada línea de un Dockerfile mínimo (FROM, CMD)?
  3. ¿Por qué los datos van en un volumen y no adentro del contenedor?
EOF
}
