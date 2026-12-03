# Átomo: Docker (correr con nombre y puerto, volumen de solo lectura, Dockerfile, inspeccionar un
# contenedor, encontrar su puerto, limpiar contenedores parados). Se juega ADENTRO del contenedor
# LXD docker (lección docker). Todo lo de la sala se llama rogue-*, y limpiar() lo saca.
# Spoiler: contiene la solución.

ATOMO_ID="docker"
ATOMO_TITULO="Docker: contenedores, puertos, volúmenes e imágenes"
ATOMO_ACTO="V"
ATOMO_COMANDOS="docker"
ATOMO_TIEMPO_BASE=480
ATOMO_REQUIERE="lxc"
ATOMO_INSTALAR="(hacé la lección docker: aula empezar docker)"
ATOMO_DOCKER=1

_NOMBRES=(faro torre puente muralla atalaya cripta)
_FRASES=("la mazmorra te saluda" "hola desde la cripta" "imagen propia lista" "el faro sigue encendido")

plan() {
    local -a pool=()
    case $NIVEL in
        0) TAREAS=(correr) ;;
        1) TAREAS=(correr inspeccionar) ;;
        2) TAREAS=(volumen puerto build) ;;
        *) pool=(correr volumen build inspeccionar puerto limpiar); tomar pool 3 TAREAS ;;
    esac
    ordenar_tareas correr volumen build inspeccionar puerto limpiar
    elegir "${_NOMBRES[@]}"; T_N=$E
    rnd_entre 20000 24999; T_P1=$R; rnd_entre 25000 29999; T_P2=$R; rnd_entre 30000 34999; T_POCULTO=$R
    rnd 900000; T_CLAVE="clave-$(( R + 100000 ))"
    rnd 900000; T_SECRETO="secreto-$(( R + 100000 ))"
    elegir "${_FRASES[@]}"; T_FRASE=$E
    rnd_entre 1 9; T_VER="1.$R"
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · rogue-$T_N en $T_P1 · sitio en $T_P2 · imagen rogue-img:$T_VER · puerto oculto $T_POCULTO"
}

_dk() { en_docker "$*" 2>/dev/null; }
_borrar_rogue() {
    _dk 'ids=$(docker ps -aq --filter name=^rogue-); [ -n "$ids" ] && docker rm -f $ids >/dev/null 2>&1
         imgs=$(docker images --format "{{.Repository}}:{{.Tag}}" | grep "^rogue-"); [ -n "$imgs" ] && docker rmi -f $imgs >/dev/null 2>&1
         rm -rf /srv/rogue-sitio /root/rogue-img; true' >/dev/null
    return 0
}

generar() {
    _borrar_rogue
    tiene volumen && _dk "mkdir -p /srv/rogue-sitio && echo '$T_CLAVE' > /srv/rogue-sitio/index.html"
    tiene inspeccionar && _dk "docker run -d --name rogue-misterio -e SECRETO='$T_SECRETO' alpine sleep 3600 >/dev/null"
    tiene puerto && _dk "docker run -d --name rogue-oculto -p $T_POCULTO:80 nginx:alpine >/dev/null"
    if tiene limpiar; then
        _dk "for i in 1 2 3; do docker run --name rogue-viejo-\$i alpine true >/dev/null; done
             docker run -d --name rogue-vivo alpine sleep 3600 >/dev/null"
    fi
    return 0
}

consigna() {
    local t k=1
    echo "Todo esto se hace ADENTRO del contenedor $DOCKER:  lxc exec $DOCKER -- bash"
    for t in "${TAREAS[@]}"; do
        case $t in
            correr)       echo "$k. Corré nginx:alpine en segundo plano, con el nombre rogue-$T_N, publicando el puerto $T_P1 de"
                          echo "   $DOCKER hacia el 80 del contenedor." ;;
            volumen)      echo "$k. En /srv/rogue-sitio (adentro de $DOCKER) hay una página. Serví esa carpeta con un nginx:alpine"
                          echo "   llamado rogue-sitio, en el puerto $T_P2, en SOLO LECTURA." ;;
            build)        echo "$k. Construí la imagen rogue-img:$T_VER (con un Dockerfile en /root/rogue-img) que parta de alpine"
                          echo "   y, al arrancar, imprima: $T_FRASE" ;;
            inspeccionar) echo "$k. El contenedor rogue-misterio tiene una variable de entorno SECRETO. Guardá su valor en"
                          echo "   secreto.txt (en la sala, en tu VM)." ;;
            puerto)       echo "$k. rogue-oculto es un nginx publicado en algún puerto de $DOCKER. Guardá ese puerto en"
                          echo "   puerto.txt (en la sala, en tu VM)." ;;
            limpiar)      echo "$k. Hay contenedores rogue-viejo-* que ya terminaron. Borralos a todos, sin tocar rogue-vivo." ;;
        esac
        k=$(( k + 1 ))
    done
}

_leer() { [ -f "$1" ] && head -n1 "$1" | tr -d '\r' | sed 's/^[[:space:]]*//; s/[[:space:]]*$//'; }

verificar() {
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            correr)       inciso "rogue-$T_N"
                          check_eq "rogue-$T_N está corriendo" running "$(_dk "docker inspect -f '{{.State.Status}}' rogue-$T_N")"
                          check_eq "es nginx:alpine" nginx:alpine "$(_dk "docker inspect -f '{{.Config.Image}}' rogue-$T_N")"
                          if _dk "curl -s localhost:$T_P1" | grep -q 'Welcome to nginx'; then pass "responde en el puerto $T_P1"; else fail "responde en el puerto $T_P1" "la página de nginx" "nada"; fi ;;
            volumen)      inciso "rogue-sitio"
                          check_eq "el puerto $T_P2 sirve la página de /srv/rogue-sitio" "$T_CLAVE" "$(_dk "curl -s localhost:$T_P2")"
                          check_eq "en solo lectura" false "$(_dk "docker inspect -f '{{range .Mounts}}{{.RW}}{{end}}' rogue-sitio")" ;;
            build)        inciso "rogue-img:$T_VER"; check_eq "la imagen imprime lo pedido al arrancar" "$T_FRASE" "$(_dk "docker run --rm rogue-img:$T_VER")" ;;
            inspeccionar) inciso "secreto.txt"; check_eq "secreto.txt tiene el SECRETO de rogue-misterio" "$T_SECRETO" "$(_leer secreto.txt)" ;;
            puerto)       inciso "puerto.txt"; check_numero "puerto.txt tiene el puerto de rogue-oculto" puerto.txt "$T_POCULTO" ;;
            limpiar)      inciso "los rogue-viejo"
                          check_eq "no queda ningún rogue-viejo" 0 "$(_dk "docker ps -a --format '{{.Names}}' | grep -c '^rogue-viejo'")"
                          check_eq "rogue-vivo sigue corriendo" running "$(_dk "docker inspect -f '{{.State.Status}}' rogue-vivo")" ;;
        esac
    done
}

_resolver_impl() {
    local roto=$1 t
    for t in "${TAREAS[@]}"; do
        case $t in
            correr)       if [ "$roto" = correr ]; then _dk "docker run -d --name rogue-$T_N nginx:alpine >/dev/null"
                          else _dk "docker run -d --name rogue-$T_N -p $T_P1:80 nginx:alpine >/dev/null"; fi ;;
            volumen)      if [ "$roto" = volumen ]; then _dk "docker run -d --name rogue-sitio -p $T_P2:80 -v /srv/rogue-sitio:/usr/share/nginx/html nginx:alpine >/dev/null"
                          else _dk "docker run -d --name rogue-sitio -p $T_P2:80 -v /srv/rogue-sitio:/usr/share/nginx/html:ro nginx:alpine >/dev/null"; fi ;;
            build)        if [ "$roto" = build ]; then _dk "mkdir -p /root/rogue-img && printf 'FROM alpine\nRUN echo \"$T_FRASE\"\n' > /root/rogue-img/Dockerfile && docker build -q -t rogue-img:$T_VER /root/rogue-img >/dev/null"
                          else _dk "mkdir -p /root/rogue-img && printf 'FROM alpine\nCMD [\"echo\", \"$T_FRASE\"]\n' > /root/rogue-img/Dockerfile && docker build -q -t rogue-img:$T_VER /root/rogue-img >/dev/null"; fi ;;
            inspeccionar) if [ "$roto" = inspeccionar ]; then echo SECRETO > secreto.txt
                          else _dk "docker exec rogue-misterio printenv SECRETO" > secreto.txt; fi ;;
            puerto)       if [ "$roto" = puerto ]; then echo 80 > puerto.txt
                          else _dk "docker port rogue-oculto 80" | head -n1 | sed 's/.*://' > puerto.txt; fi ;;
            limpiar)      if [ "$roto" = limpiar ]; then _dk "docker rm rogue-viejo-1 >/dev/null"
                          else _dk "docker rm \$(docker ps -aq --filter name=^rogue-viejo --filter status=exited) >/dev/null"; fi ;;
        esac
    done
    sleep 2
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

limpiar() { _borrar_rogue; }

pista1() {
    echo "Una imagen es la plantilla; un contenedor, la plantilla corriendo. Todo se maneja con docker, adentro de $DOCKER."
    tiene correr && echo "¿Qué tres opciones de docker run necesitás: segundo plano, nombre y puerto? ¿Cuál puerto va primero?"
    tiene volumen && echo "¿Cómo se monta una carpeta de afuera adentro del contenedor? ¿Y cómo se la deja de solo lectura?"
    tiene build && echo "En un Dockerfile, ¿qué corre al CONSTRUIR y qué al ARRANCAR?"
    tiene inspeccionar && echo "¿Cómo ves las variables de entorno de un contenedor que ya corre?"
    tiene puerto && echo "¿Qué te muestra docker ps, o docker port, sobre los puertos publicados?"
    tiene limpiar && echo "¿docker ps te muestra los contenedores que ya terminaron? ¿Y cómo los filtrás por nombre o estado?"
    return 0
}

pista2() {
    echo "Dónde leer (adentro de $DOCKER):"
    { tiene correr || tiene volumen; } && echo "  docker run --help   → /-p, --publish   /-v, --volume   /-d, --detach"
    tiene build && echo "  docker build --help   ·   man Dockerfile (si está) → /CMD   /RUN"
    tiene inspeccionar && echo "  docker exec --help   ·   docker inspect --help"
    tiene puerto && echo "  docker port --help   ·   docker ps --help"
    tiene limpiar && echo "  docker ps --help → /--filter   ·   docker rm --help"
    return 0
}

pista3() {
    echo "De la ayuda de docker:"
    echo
    { tiene correr || tiene volumen; } && _dk "docker run --help" | grep -E '^ +(-d, --detach|-p, --publish|-v, --volume|--name|--rm)' | head -6
    tiene build && _dk "docker build --help" | sed -n '1,8p'
    tiene inspeccionar && { _dk "docker exec --help" | sed -n '1,6p'; _dk "docker inspect --help" | sed -n '1,4p'; }
    tiene puerto && _dk "docker port --help" | sed -n '1,8p'
    tiene limpiar && _dk "docker ps --help" | grep -E '^ +(-a, --all|-f, --filter|-q, --quiet)'
    return 0
}

solucion() {
    echo "Una solución (hay otras), adentro de $DOCKER:"
    echo
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            correr)       echo "  docker run -d --name rogue-$T_N -p $T_P1:80 nginx:alpine      # AFUERA:ADENTRO" ;;
            volumen)      echo "  docker run -d --name rogue-sitio -p $T_P2:80 -v /srv/rogue-sitio:/usr/share/nginx/html:ro nginx:alpine" ;;
            build)        echo "  Dockerfile:  FROM alpine  /  CMD [\"echo\", \"$T_FRASE\"]      # RUN echo solo imprime al construir"
                          echo "  docker build -t rogue-img:$T_VER /root/rogue-img" ;;
            inspeccionar) echo "  docker exec rogue-misterio printenv SECRETO       (o docker inspect rogue-misterio, en Env)" ;;
            puerto)       echo "  docker port rogue-oculto        # o docker ps: 0.0.0.0:$T_POCULTO->80/tcp" ;;
            limpiar)      echo "  docker rm \$(docker ps -aq --filter name=rogue-viejo --filter status=exited)" ;;
        esac
    done
    echo
    echo "La trampa: -p va AFUERA:ADENTRO; :ro para solo lectura; RUN no es CMD; docker ps sin -a no muestra los terminados."
}

despues() {
    cat <<EOF
- Imagen (plantilla, en capas) · contenedor (la imagen corriendo, descartable) · registro (Docker Hub).
- docker run -d --name N -p AFUERA:ADENTRO -e V=x -v ORIG:DEST[:ro] IMAGEN · --rm · -it.
- docker ps [-a] [--filter] · logs [-f] · exec · inspect · port · stop / rm [-f].
- Dockerfile: FROM · RUN (al construir) · COPY · ENV · CMD (al arrancar) · docker build -t N:TAG DIR.
- Datos en volúmenes. El grupo docker equivale a root; podman hace lo mismo sin servicio de root.
Para explorar: docker volume, docker history, docker system df, docker compose.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Qué diferencia hay entre una imagen y un contenedor?
¿Qué significa cada número en -p 8080:80?
En un Dockerfile, ¿por qué RUN echo no imprime nada al correr el contenedor?
¿Por qué los datos de una base de datos van en un volumen?
EOF
}
