# Lección del Aula · paquetes, parte 2 de 2: apt, cambiar el sistema y un .deb por dentro (desbloquea
# "paquetes"). Versión 4 (cápsula). Cierra la serie paquetes → apt.
LECCION_ID=apt
LECCION_VERSION=4
LECCION_TITULO="Paquetes 2/2: apt, cambiar el sistema y un .deb por dentro"
LECCION_ATOMO=paquetes
LECCION_MINUTOS=25
LECCION_COMANDOS="apt apt-get apt-cache apt-mark dpkg-deb"
LECCION_REQUIERE="dpkg apt-cache dpkg-deb"
LECCION_APRENDES='apt baja de los repositorios, con dependencias; apt update renueva el catálogo y upgrade actualiza; remove deja la configuración, purge la borra; apt-cache policy: qué versión hay y de dónde; dpkg-deb: mirar y extraer un .deb sin instalarlo'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: apt, lo que hay para instalar"
teoria_1() {
    cat <<'EOF'
apt consulta el CATÁLOGO de los repositorios (lo que bajó el último apt update):

   apt show nginx          la ficha del paquete en el repositorio (aunque no esté instalado)
   apt search 'servidor web'    buscar por nombre y descripción (lento: es todo el catálogo)
   apt list --installed    los instalados (otra forma de dpkg -l)
   apt list --upgradable   los que tienen una versión nueva esperando
   apt-cache policy bash   versión INSTALADA, versión CANDIDATA (la que instalaría apt) y de
                           qué repositorio viene cada una
   apt-cache depends nginx   de qué depende     apt-cache rdepends gzip   quién depende de él

   apt es para personas (colores, barras de progreso, y avisa que su salida puede cambiar);
   en scripts se usan apt-get y apt-cache, que tienen una salida estable. Para lo que vas a
   hacer a mano, apt.

La candidata casi siempre es la más nueva de todos los repositorios, salvo que haya una
preferencia (pin) o un paquete retenido. Si apt-cache policy muestra 'Candidate: (none)',
ese paquete no está en ningún repositorio que conozcas (o falta un apt update).

Demo 1: apt-cache policy y apt show.
EOF
}

TEORIA_TIT[2]="Cambiar el sistema (con root), y un .deb por dentro"
teoria_2() {
    cat <<'EOF'
Todo esto pide sudo. Hoy lo vas a escribir en scripts que el Aula revisa simulados:

   sudo apt update              refrescar el catálogo (SIEMPRE antes de instalar o subir)
   sudo apt upgrade             actualizar lo instalado (sin quitar nada)
   sudo apt full-upgrade        actualizar aunque haya que quitar o agregar paquetes
   sudo apt install tree        instalar (con sus dependencias). -y: no preguntar
   sudo apt remove nginx        quitar los programas, pero DEJAR su configuración (queda rc)
   sudo apt purge nginx         quitar los programas Y su configuración de /etc
   sudo apt autoremove          quitar dependencias que ya nadie necesita
   sudo apt install ./algo.deb  instalar un .deb local, resolviendo sus dependencias
   sudo dpkg -i algo.deb        lo mismo con dpkg (si falta una dependencia, falla)
   sudo apt-mark hold bash      RETENER: que apt no lo actualice (unhold para soltarlo)

Un .deb se puede abrir sin instalarlo (dpkg-deb, sin root):

   dpkg-deb -I hola.deb         la ficha (control): versión, dependencias, descripción
   dpkg-deb -f hola.deb Version Depends      campos sueltos
   dpkg-deb -c hola.deb         los archivos que instalaría (como tar tv: es un archivo
                                comprimido por dentro)
   dpkg-deb -x hola.deb dir/    extraerlos en una carpeta, sin instalar nada
   dpkg-deb --build carpeta/ x.deb    armar uno (carpeta con DEBIAN/control y los archivos)

   ¿Para qué abrir un .deb? Para saber qué te va a poner en el sistema ANTES de instalar
   algo que bajaste de una página: los archivos y, en DEBIAN/, los scripts que va a correr
   como root.

Demo 2: armar un .deb, mirarlo por dentro y extraerlo.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
Los errores que más aparecen, y POR QUÉ pasan:

  ✘ apt install x   y 'Unable to locate package'
    El catálogo es viejo o el paquete se llama distinto.   → apt update, y apt search

  ✘ apt upgrade   y 'no hay nada para actualizar', pero hay versiones nuevas
    Faltó apt update: upgrade usa el catálogo que ya tenías.

  ✘ dpkg -i x.deb   y 'dependency problems'
    dpkg no baja dependencias.   → apt install ./x.deb  (o después, apt -f install)

  ✘ apt remove nginx   y la configuración sigue en /etc/nginx
    remove la deja a propósito.   → apt purge nginx

  ✘ dpkg -l nginx   dice 'rc'
    Quitado, con su configuración todavía: un purge la borra.

  ✘ dpkg -S /usr/bin/awk   y 'no path found'
    Es un enlace de alternativas.   → dpkg -S "$(readlink -f /usr/bin/awk)"

  ✘ dpkg -l | wc -l   para contar los instalados
    Cuenta también las líneas de título y los rc.   → dpkg -l | grep -c '^ii'

Machete:

  dpkg -l [patrón] · dpkg -s PKG · dpkg -L PKG · dpkg -S /ruta      lo instalado
  dpkg-query -W -f='${Package} ${Version}\n' PKG                      a medida
  apt show PKG · apt search TEXTO · apt list --installed / --upgradable
  apt-cache policy PKG · apt-cache depends / rdepends PKG            lo disponible
  sudo apt update · upgrade · full-upgrade · install · remove · purge · autoremove
  sudo apt install ./x.deb · sudo dpkg -i x.deb · sudo apt-mark hold / unhold PKG
  dpkg-deb -I / -f / -c / -x / --build                                un .deb por dentro

Dónde leerlo:

  man dpkg       →  /-l, --list   /-S, --search   /-L, --listfiles
  man dpkg-query →  /--showformat   (los campos de -f)
  man apt        →  /update   /purge   /autoremove
  man apt-cache  →  /policy
  man dpkg-deb   →  /--contents   /--extract
  man apt-mark   →  /hold

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    local d; d=$(mktemp -d)
    mkdir -p "$d/hola/DEBIAN" "$d/hola/usr/local/bin" "$d/hola/usr/share/doc/hola"
    cat > "$d/hola/DEBIAN/control" <<'EOF'
Package: hola
Version: 1.0-2
Architecture: all
Maintainer: Aula de práctica <aula@example.com>
Depends: bash, coreutils
Description: saluda (paquete de práctica del Aula)
 Un paquete chico para mirar por dentro con dpkg-deb.
EOF
    printf '#!/bin/sh\necho "hola desde un paquete"\n' > "$d/hola/usr/local/bin/hola"
    printf 'Paquete de práctica: no hace falta instalarlo.\n' > "$d/hola/usr/share/doc/hola/LEEME"
    chmod 755 "$d/hola/usr/local/bin/hola"
    dpkg-deb --build --root-owner-group "$d/hola" hola_1.0-2_all.deb >/dev/null 2>&1
    rm -rf "$d"
}

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="apt-cache policy y apt show"
DEMO_CMD[1]='LC_ALL=C apt-cache policy bash | head -6
apt show gzip 2>/dev/null | grep -E "^(Package|Version|Depends|Section|Download-Size)"'
DEMO_TXT[1]="policy separa la versión instalada de la candidata, y muestra de qué repositorio sale cada
una (la línea con *** es la instalada). apt show lee la ficha del catálogo, esté o no
instalado el paquete."

DEMO_TIT[2]="un .deb por dentro: armarlo, mirarlo, extraerlo"
DEMO_UNO[2]=1
DEMO_CMD[2]='mkdir -p demo/DEBIAN demo/usr/local/bin
printf "Package: demo\nVersion: 0.1\nArchitecture: all\nMaintainer: yo <yo@example.com>\nDescription: prueba\n" > demo/DEBIAN/control
printf "#!/bin/sh\necho demo\n" > demo/usr/local/bin/demo; chmod 755 demo/usr/local/bin/demo
dpkg-deb --build --root-owner-group demo demo.deb
dpkg-deb -f demo.deb Package Version
dpkg-deb -c demo.deb
dpkg-deb -x demo.deb abierto; find abierto -type f'
DEMO_TXT[2]="Un .deb es una carpeta con DEBIAN/control y los archivos en el lugar donde irían. dpkg-deb
--build lo empaquetó; -f leyó campos de la ficha; -c listó lo que instalaría (con dueño
root, aunque lo armaste vos); -x lo abrió en una carpeta sin instalar nada."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TIPO[1]=respuesta
PASO_TXT[1]="En esta carpeta hay un paquete, hola_1.0-2_all.deb. Sin instalarlo: ¿de qué paquetes
DEPENDE? (los nombres, separados por coma)"
PASO_RESP[1]='bash, coreutils|bash,coreutils|coreutils, bash|coreutils,bash|bash y coreutils|bash coreutils'
PASO_AYUDA[1]="dpkg-deb lee la ficha de un .deb que no está instalado."
PASO_AYUDA2[1]="dpkg-deb -I ARCHIVO muestra la ficha completa (el control); dpkg-deb -f ARCHIVO
Depends muestra solo ese campo."
PASO_SOL[1]='dpkg-deb -f hola_1.0-2_all.deb Depends'
PASO_OK[1]="bash y coreutils: si los instalás con apt install ./hola_1.0-2_all.deb, apt se fija que
estén (y si no, los baja). Con dpkg -i, si faltara alguno, fallaría.
dpkg-deb -I muestra la ficha entera: versión, arquitectura, mantenedor, descripción."

PASO_TXT[2]="Guardá en contenido.txt la lista de los archivos que instalaría hola_1.0-2_all.deb."
PASO_AYUDA[2]="dpkg-deb también lista el contenido, como tar."
PASO_AYUDA2[2]="Un .deb tiene adentro un archivo comprimido con los archivos en su lugar final.
dpkg-deb -c (contents) lo lista con permisos, dueño y ruta, como tar tv."
PASO_SOL[2]='dpkg-deb -c hola_1.0-2_all.deb > contenido.txt'
PASO_OK[2]="Instalaría /usr/local/bin/hola y su documentación en /usr/share/doc/hola, todo de root.
Así se mira algo bajado de internet ANTES de instalarlo: qué archivos pone y dónde.
(Los scripts que correría como root se ven con dpkg-deb -e, que extrae DEBIAN/.)"
verificar_2() {
    [ -f contenido.txt ] || { fail "existe contenido.txt" "la lista" "no existe"; return; }
    if grep -q 'usr/local/bin/hola$' contenido.txt && grep -q 'usr/share/doc/hola/LEEME$' contenido.txt; then pass "contenido.txt tiene los archivos del paquete"
    else fail "contenido.txt tiene los archivos del paquete" "usr/local/bin/hola y su documentación" "no están"; fi
}

PASO_TXT[3]="Extraé los archivos de hola_1.0-2_all.deb en la carpeta abierto/, sin instalar nada."
PASO_AYUDA[3]="La x de dpkg-deb, como la de tar."
PASO_AYUDA2[3]="dpkg-deb -x ARCHIVO CARPETA saca los archivos con su estructura (usr/local/bin/…)
adentro de la carpeta. No corre scripts ni toca el registro de dpkg."
PASO_SOL[3]='dpkg-deb -x hola_1.0-2_all.deb abierto'
PASO_OK[3]="abierto/usr/local/bin/hola es el programa que instalaría: podés leerlo o correrlo desde ahí.
dpkg -l hola sigue diciendo que no está instalado: -x no pasa por el registro.
Es la forma de sacar un archivo de un paquete sin instalarlo."
verificar_3() {
    check_existe "abierto/usr/local/bin/hola existe" abierto/usr/local/bin/hola f
    if [ -x abierto/usr/local/bin/hola ]; then pass "y es ejecutable"; else fail "y es ejecutable" "permiso x" "sin x"; fi
}

PASO_TXT[4]="Para el día que tengas root: escribí en mantenimiento.sh (con sudo, en este orden) los
comandos para refrescar el catálogo, instalar tree sin que pregunte y quitar nginx JUNTO con
su configuración. (Se revisa simulado: no se ejecuta nada.)"
PASO_AYUDA[4]="Tres comandos de apt: el que refresca, el que instala (con -y) y el que quita con
configuración incluida."
PASO_AYUDA2[4]="apt update baja la lista de los repositorios; apt install -y tree instala sin preguntar;
remove deja la configuración, purge la borra. Uno por línea:
sudo apt update / sudo apt install -y tree / sudo apt purge nginx"
PASO_SOL[4]="printf 'sudo apt update\nsudo apt install -y tree\nsudo apt purge -y nginx\n' > mantenimiento.sh"
PASO_OK[4]="Ese es el orden de siempre: update primero, porque install y upgrade usan el catálogo que
ya tenés.
purge (o remove --purge) borra también /etc/nginx; remove la dejaba, y dpkg -l mostraría rc.
apt-get funciona igual y es lo que se usa en scripts."
verificar_4() {
    [ -f mantenimiento.sh ] || { fail "existe mantenimiento.sh" "el script" "no existe"; return; }
    local c r n=0 up=0 ins=0 pur=0 sub
    while IFS=$'\t' read -r c r; do
        n=$(( n + 1 ))
        leer_opciones "$r" "ocqt" "option config-file target-release"
        sub=${POS[0]-}
        case $sub in
            update) [ $up = 0 ] && up=$n ;;
            install) printf '%s\n' "${POS[@]:1}" | grep -qx tree && ins=$n ;;
            purge) printf '%s\n' "${POS[@]:1}" | grep -qx nginx && pur=$n ;;
            remove) [ -n "${OPT[purge]-}" ] && printf '%s\n' "${POS[@]:1}" | grep -qx nginx && pur=$n ;;
        esac
        [ "$sub" = install ] && [ $ins = $n ] && { [ -n "${OPT[y]-}${OPT[yes]-}${OPT[assume-yes]-}" ] || ins=-1; }
    done < <(simular mantenimiento.sh apt apt-get)
    [ $up -gt 0 ] && pass "refresca el catálogo" || fail "refresca el catálogo" "un update" "no está"
    if [ $ins = -1 ]; then fail "instala tree sin preguntar" "install con -y" "sin -y"; elif [ $ins -gt 0 ]; then pass "instala tree sin preguntar"; else fail "instala tree sin preguntar" "install tree" "no está"; fi
    [ $pur -gt 0 ] && pass "quita nginx con su configuración" || fail "quita nginx con su configuración" "purge nginx" "no está (remove solo la deja)"
    { [ $up -gt 0 ] && [ $up -lt "${ins#-}" ] 2>/dev/null; } && pass "el update va antes del install" || fail "el update va antes del install" "update primero" "otro orden"
}

PASO_TXT[5]="Y en congelar.sh: el comando que hace que apt NO actualice bash, aunque salga una versión
nueva. (Simulado.)"
PASO_AYUDA[5]="Retener un paquete: apt-mark."
PASO_AYUDA2[5]="apt-mark hold PKG lo retiene (dpkg -l lo muestra con hi); apt-mark unhold lo suelta;
apt-mark showhold lista los retenidos. sudo apt-mark hold bash"
PASO_SOL[5]="echo 'sudo apt-mark hold bash' > congelar.sh"
PASO_OK[5]="Con hold, apt upgrade lo saltea (y lo avisa: 'kept back').
Se usa cuando una versión nueva rompe algo tuyo, o con el kernel en un servidor delicado.
Acordate de soltarlo después: un paquete retenido tampoco recibe arreglos de seguridad."
verificar_5() {
    [ -f congelar.sh ] || { fail "existe congelar.sh" "el script" "no existe"; return; }
    local c r ok=0
    while IFS=$'\t' read -r c r; do
        [ "$r" = $'hold\tbash' ] && ok=1
    done < <(simular congelar.sh apt-mark)
    [ $ok = 1 ] && pass "congelar.sh retiene bash" || fail "congelar.sh retiene bash" "apt-mark hold bash" "otra cosa"
}

cierre() {
    cat <<'EOF'
  1. ¿Qué diferencia hay entre apt update y apt upgrade?
  2. ¿Qué diferencia hay entre remove y purge?
  3. ¿Por qué dpkg -i no alcanza para un .deb con dependencias?
EOF
}
