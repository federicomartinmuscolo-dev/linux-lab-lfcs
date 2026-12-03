# Átomo: paquetes (de quién es un archivo, versiones, páginas de man de un paquete, un .deb por
# dentro, y una receta de apt simulada). Spoiler: contiene la solución.

ATOMO_ID="paquetes"
ATOMO_TITULO="Paquetes: dpkg y apt"
ATOMO_ACTO="IV"
ATOMO_COMANDOS="dpkg dpkg-query dpkg-deb apt apt-mark"
ATOMO_TIEMPO_BASE=420
ATOMO_REQUIERE="dpkg dpkg-deb"
ATOMO_INSTALAR="(es un desafío para Debian y Ubuntu)"

# rutas cuyo paquete NO se llama como el programa
_RUTAS=(/usr/bin/zgrep /usr/bin/zcat /usr/bin/ssh /usr/bin/journalctl /usr/bin/find /usr/bin/xargs
        /usr/bin/stat /usr/bin/ip /usr/bin/dig /usr/bin/pgrep /usr/bin/ps /usr/bin/lsblk)
_VERS=(bash grep sed tar gzip findutils procps util-linux)
_MANS=(gzip findutils tar procps grep sed)
_DEBS=(faro saludo reloj brujula linterna)
_DEPS=(bash coreutils python3 curl jq gzip)
_RECETA=(install purge remove hold autoremove upgrade)
_PKGS=(tree htop nginx apache2 mc ncdu vim nano)

plan() {
    local -a pool=() ok=() x
    case $NIVEL in
        0) TAREAS=(dueno) ;;
        1) TAREAS=(version deb-info) ;;
        2) TAREAS=(man deb-extraer receta) ;;
        *) pool=(dueno version man deb-info deb-extraer receta); tomar pool 3 TAREAS ;;
    esac
    ordenar_tareas dueno version man deb-info deb-extraer receta
    # solo lo que existe en esta máquina (leer el disco no cambia nada)
    for x in "${_RUTAS[@]}"; do [ -e "$x" ] && ok+=("$x"); done
    elegir "${ok[@]:-/usr/bin/zgrep}"; T_RUTA=$E
    elegir "${_VERS[@]}"; T_VER=$E
    elegir "${_MANS[@]}"; T_MAN=$E
    # el .deb
    elegir "${_DEBS[@]}"; T_DEB=$E
    rnd_entre 0 4; local a=$R; rnd_entre 0 9; local b=$R; rnd_entre 1 5; T_DVER="$a.$b-$R"
    local -a dd; rnd_entre 1 3; tomar _DEPS "$R" dd; T_DEPS=$(IFS=,; echo "${dd[*]}"); T_DEPS=${T_DEPS//,/, }
    elegir version depends; T_PREG=$E
    # la receta: update y después tres cosas, en orden
    local -a acc pk; tomar _RECETA 3 acc; tomar _PKGS 3 pk
    T_REC=(); local i
    for i in 0 1 2; do
        case ${acc[i]} in
            autoremove|upgrade) T_REC+=("${acc[i]}") ;;
            *) T_REC+=("${acc[i]}:${pk[i]}") ;;
        esac
    done
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · ruta $T_RUTA · versión de $T_VER · man de $T_MAN · deb $T_DEB $T_DVER ($T_DEPS) pregunta $T_PREG · receta ${T_REC[*]}"
}

_deb() { printf '%s_%s_all.deb' "$T_DEB" "$T_DVER"; }
_dueno() { dpkg -S "$1" 2>/dev/null | grep -v '^diversion' | head -n1 | cut -d: -f1; }

generar() {
    if tiene deb-info || tiene deb-extraer; then
        local d; d=$(mktemp -d)
        mkdir -p "$d/p/DEBIAN" "$d/p/usr/local/bin" "$d/p/usr/share/doc/$T_DEB"
        printf 'Package: %s\nVersion: %s\nArchitecture: all\nMaintainer: Mazmorra <rogue@example.com>\nDepends: %s\nDescription: herramienta de práctica\n' \
            "$T_DEB" "$T_DVER" "$T_DEPS" > "$d/p/DEBIAN/control"
        printf '#!/bin/sh\necho "%s %s a la orden"\n' "$T_DEB" "$T_DVER" > "$d/p/usr/local/bin/$T_DEB"
        printf 'Documentación de %s.\n' "$T_DEB" > "$d/p/usr/share/doc/$T_DEB/LEEME"
        chmod 755 "$d/p/usr/local/bin/$T_DEB"
        dpkg-deb --build --root-owner-group "$d/p" "$(_deb)" >/dev/null 2>&1
        rm -rf "$d"
    fi
    return 0
}

_accion_txt() {
    case $1 in
        install:*) echo "instalar ${1#*:}" ;;
        purge:*)   echo "quitar ${1#*:} junto con su configuración" ;;
        remove:*)  echo "quitar ${1#*:} pero DEJANDO su configuración" ;;
        hold:*)    echo "que apt no actualice ${1#*:}" ;;
        autoremove) echo "quitar las dependencias que ya nadie usa" ;;
        upgrade)   echo "actualizar todo lo instalado" ;;
    esac
}

consigna() {
    local t k=1 i
    for t in "${TAREAS[@]}"; do
        case $t in
            dueno)       echo "$k. ¿Qué paquete instaló $T_RUTA? Escribí su nombre en dueno.txt." ;;
            version)     echo "$k. ¿Qué versión del paquete $T_VER está instalada (la versión completa del paquete)? Escribila"
                         echo "   en version.txt." ;;
            man)         echo "$k. ¿Cuántas páginas de manual (archivos .gz en /usr/share/man) instaló el paquete $T_MAN?"
                         echo "   Escribí el número en paginas.txt." ;;
            deb-info)    if [ "$T_PREG" = version ]; then echo "$k. Sin instalarlo: ¿qué versión es $(_deb)? Escribila en ficha.txt."
                         else echo "$k. Sin instalarlo: ¿de qué paquetes depende $(_deb)? Escribilos en ficha.txt (uno por línea)."; fi ;;
            deb-extraer) echo "$k. Sacá de $(_deb) el programa $T_DEB y dejalo acá, como ./$T_DEB (ejecutable), sin instalar"
                         echo "   el paquete." ;;
            receta)      echo "$k. Escribí en receta.sh (con sudo, en este orden, sin que apt pregunte nada) los comandos para:"
                         echo "   refrescar el catálogo; después $(_accion_txt "${T_REC[0]}"); $(_accion_txt "${T_REC[1]}");"
                         echo "   y $(_accion_txt "${T_REC[2]}"). (Se revisa simulado: no se ejecuta nada.)" ;;
        esac
        k=$(( k + 1 ))
    done
}

_leer() { [ -f "$1" ] && head -n1 "$1" | tr -d '\r' | sed 's/^[[:space:]]*//; s/[[:space:]]*$//'; }

# la receta, como la entendió el simulador: una acción por línea (con ! si apt iba a preguntar)
_receta_simulada() {
    local c r sub x y
    while IFS=$'\t' read -r c r; do
        case $c in
            apt-mark) leer_opciones "$r" "f" "file"
                      [ "${POS[0]-}" = hold ] && for x in "${POS[@]:1}"; do echo "hold:$x"; done ;;
            apt|apt-get)
                leer_opciones "$r" "ocqt" "option config-file target-release"
                sub=${POS[0]-}; y=""; [ -n "${OPT[y]-}${OPT[yes]-}${OPT[assume-yes]-}" ] || y="!"
                case $sub in
                    update) echo update ;;
                    upgrade|full-upgrade|dist-upgrade) echo "upgrade$y" ;;
                    autoremove) echo "autoremove$y" ;;
                    install) for x in "${POS[@]:1}"; do echo "install:$x$y"; done ;;
                    purge) for x in "${POS[@]:1}"; do echo "purge:$x$y"; done ;;
                    remove) for x in "${POS[@]:1}"; do if [ -n "${OPT[purge]-}" ]; then echo "purge:$x$y"; else echo "remove:$x$y"; fi; done ;;
                esac ;;
        esac
    done < <(simular receta.sh apt apt-get apt-mark)
}

verificar() {
    local t esp enc
    for t in "${TAREAS[@]}"; do
        case $t in
            dueno)       inciso "dueno.txt"; check_eq "dueno.txt tiene el paquete" "$(_dueno "$T_RUTA")" "$(_leer dueno.txt)" ;;
            version)     inciso "version.txt"; check_eq "version.txt tiene la versión del paquete" "$(dpkg-query -W -f='${Version}' "$T_VER" 2>/dev/null)" "$(_leer version.txt)" ;;
            man)         inciso "paginas.txt"; check_numero "paginas.txt tiene la cantidad de páginas" paginas.txt "$(dpkg -L "$T_MAN" 2>/dev/null | grep -c '^/usr/share/man/.*\.gz$')" ;;
            deb-info)    inciso "ficha.txt"
                         if [ "$T_PREG" = version ]; then check_eq "ficha.txt tiene la versión" "$T_DVER" "$(_leer ficha.txt)"
                         else
                             enc=""; [ -f ficha.txt ] && enc=$(tr ',' '\n' < ficha.txt | sed 's/(.*)//; s/^[[:space:]]*//; s/[[:space:]]*$//' | sed '/^$/d')
                             [ -f ficha.txt ] || { fail "ficha.txt tiene las dependencias" "existe ficha.txt" "no existe"; continue; }
                             check_conjunto_txt "ficha.txt tiene las dependencias" "$enc" "$(tr ',' '\n' <<< "$T_DEPS" | sed 's/^ *//')"
                         fi ;;
            deb-extraer) inciso "./$T_DEB"
                         check_existe "./$T_DEB existe" "$T_DEB" f
                         [ -x "$T_DEB" ] && pass "y es ejecutable" || fail "y es ejecutable" "permiso x" "sin x"
                         check_eq "es el programa del paquete" "$T_DEB $T_DVER a la orden" "$(sh "./$T_DEB" 2>/dev/null)"
                         check_eq "el paquete no quedó instalado" "" "$(dpkg-query -W -f='${Status}' "$T_DEB" 2>/dev/null | grep -o installed)" ;;
            receta)      inciso "receta.sh"
                         if [ ! -f receta.sh ]; then fail "receta.sh hace lo pedido, en orden" "un script" "no existe"; continue; fi
                         enc=$(_receta_simulada)
                         if grep -q '!$' <<< "$enc"; then fail "apt no pregunta nada" "-y en cada comando que cambia algo" "$(grep -c '!$' <<< "$enc") sin -y"
                         else pass "apt no pregunta nada"; fi
                         esp=$(printf '%s\n' update "${T_REC[@]}"); enc=$(tr -d '!' <<< "$enc")
                         if [ "$esp" = "$enc" ]; then pass "receta.sh hace lo pedido, en orden"
                         else fail "receta.sh hace lo pedido, en orden" "$(grep -c . <<< "$esp") pasos: refrescar y lo pedido, en ese orden" "$(grep -c . <<< "$enc") pasos, con otro orden u otros comandos"; detalle "esperado: $(tr '\n' ' ' <<< "$esp") · encontrado: $(tr '\n' ' ' <<< "$enc")"; fi ;;
        esac
    done
}

_resolver_impl() {
    local roto=$1 t v a x
    for t in "${TAREAS[@]}"; do
        case $t in
            dueno)       if [ "$roto" = dueno ]; then basename "$T_RUTA" > dueno.txt; else _dueno "$T_RUTA" > dueno.txt; fi ;;
            version)     v=$(dpkg-query -W -f='${Version}' "$T_VER")
                         if [ "$roto" = version ]; then echo "${v%%-*}" > version.txt; else echo "$v" > version.txt; fi ;;
            man)         if [ "$roto" = man ]; then dpkg -L "$T_MAN" | grep -c '^/usr/share/man/' > paginas.txt
                         else dpkg -L "$T_MAN" | grep -c '^/usr/share/man/.*\.gz$' > paginas.txt; fi ;;
            deb-info)    if [ "$T_PREG" = version ]; then
                             if [ "$roto" = deb-info ]; then echo "${T_DVER%%-*}" > ficha.txt; else dpkg-deb -f "$(_deb)" Version > ficha.txt; fi
                         else
                             dpkg-deb -f "$(_deb)" Depends | tr ',' '\n' | sed 's/^ *//' > ficha.txt
                             [ "$roto" = deb-info ] && sed -i '1d' ficha.txt
                         fi ;;
            deb-extraer) dpkg-deb -x "$(_deb)" extraido
                         [ "$roto" = deb-extraer ] || cp "extraido/usr/local/bin/$T_DEB" "./$T_DEB" ;;
            receta)      {
                             [ "$roto" = receta ] || echo "sudo apt update"
                             for a in "${T_REC[@]}"; do
                                 x=${a#*:}
                                 case $a in
                                     install:*) echo "sudo apt install -y $x" ;;
                                     purge:*)   echo "sudo apt purge -y $x" ;;
                                     remove:*)  echo "sudo apt remove -y $x" ;;
                                     hold:*)    echo "sudo apt-mark hold $x" ;;
                                     autoremove) echo "sudo apt autoremove -y" ;;
                                     upgrade)   echo "sudo apt upgrade -y" ;;
                                 esac
                             done
                         } > receta.sh ;;
        esac
    done
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

pista1() {
    echo "dpkg sabe lo que está instalado; apt, lo que hay en los repositorios; dpkg-deb, lo que hay adentro de un .deb."
    tiene dueno && echo "¿El paquete se llama siempre como el programa? ¿Quién lleva el registro de qué archivo es de quién?"
    tiene version && echo "¿La versión del programa es la misma que la del paquete? ¿Qué agrega Ubuntu después del guion?"
    tiene man && echo "La lista de archivos de un paquete incluye carpetas: ¿cómo contás solo las páginas?"
    tiene deb-info && echo "¿Cómo leés la ficha de un .deb que no está instalado?"
    tiene deb-extraer && echo "¿Se pueden sacar archivos de un .deb sin pasar por dpkg -i?"
    tiene receta && echo "¿Qué tiene que ir siempre primero? ¿Qué diferencia hay entre remove y purge? ¿Cómo se le dice a apt que no pregunte?"
    return 0
}

pista2() {
    echo "Dónde leer:"
    { tiene dueno || tiene man; } && echo "  man dpkg → /-S, --search   y   /-L, --listfiles"
    tiene version && echo "  man dpkg-query → /--showformat   (y /Version)"
    { tiene deb-info || tiene deb-extraer; } && echo "  man dpkg-deb → /--field   /--contents   /--extract"
    tiene receta && echo "  man apt → /update   /purge   /-y   ·   man apt-mark → /hold"
    return 0
}

pista3() {
    echo "Del manual:"
    echo
    { tiene dueno || tiene man || tiene version; } && { man_opcion dpkg -S 6; man_opcion dpkg -L 6; }
    tiene version && man_opcion dpkg-query -W 6
    { tiene deb-info || tiene deb-extraer; } && { man_opcion dpkg-deb -f 8; man_opcion dpkg-deb -x 8; }
    tiene receta && { man_extracto apt '^ +purge' '^ +autoremove' 8; man_extracto apt-mark '^ +hold' '^ +unhold' 8; }
    return 0
}

solucion() {
    echo "Una solución (hay otras):"
    echo
    local t a
    for t in "${TAREAS[@]}"; do
        case $t in
            dueno)       echo "  dpkg -S $T_RUTA          # el paquete va antes de los dos puntos" ;;
            version)     echo "  dpkg-query -W -f='\${Version}' $T_VER > version.txt     # (o dpkg -s $T_VER | grep ^Version)" ;;
            man)         echo "  dpkg -L $T_MAN | grep -c '^/usr/share/man/.*\\.gz\$' > paginas.txt      # sin el .gz cuenta las carpetas" ;;
            deb-info)    echo "  dpkg-deb -f $(_deb) $( [ "$T_PREG" = version ] && echo Version || echo Depends)" ;;
            deb-extraer) echo "  dpkg-deb -x $(_deb) extraido && cp extraido/usr/local/bin/$T_DEB ." ;;
            receta)      echo "  sudo apt update"
                         for a in "${T_REC[@]}"; do
                             case $a in
                                 install:*) echo "  sudo apt install -y ${a#*:}" ;;
                                 purge:*)   echo "  sudo apt purge -y ${a#*:}        # o remove --purge" ;;
                                 remove:*)  echo "  sudo apt remove -y ${a#*:}       # deja /etc/... (queda rc en dpkg -l)" ;;
                                 hold:*)    echo "  sudo apt-mark hold ${a#*:}" ;;
                                 autoremove) echo "  sudo apt autoremove -y" ;;
                                 upgrade)   echo "  sudo apt upgrade -y" ;;
                             esac
                         done ;;
        esac
    done
    echo
    echo "La trampa: el paquete no siempre se llama como el programa; la versión del paquete trae el -revisión; update va primero."
}

despues() {
    cat <<EOF
- dpkg -l · -s · -L · -S: lo instalado (ii instalado, rc quitado con configuración, hi retenido).
- apt show / search / list --installed --upgradable · apt-cache policy (instalada contra candidata).
- sudo apt update primero; install -y, remove (deja la configuración), purge (la borra), autoremove,
  upgrade / full-upgrade; apt install ./x.deb; apt-mark hold / unhold.
- dpkg-deb -I / -f / -c / -x: un .deb por dentro, sin instalarlo.
Para explorar: apt-cache rdepends, apt-mark showmanual, dpkg -l | grep ^rc, /var/log/apt/history.log.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Qué diferencia hay entre dpkg y apt?
¿Por qué apt update va antes de apt install o apt upgrade?
¿Qué diferencia hay entre apt remove y apt purge?
¿Por qué conviene mirar un .deb con dpkg-deb antes de instalarlo?
EOF
}
