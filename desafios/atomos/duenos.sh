# Átomo: dueños con root (chown, chown -R, chgrp, carpeta de equipo, chown -h, huérfanos).
# Se juega ADENTRO del contenedor lab: cada sala lo restaura a su snapshot limpio y arma el
# escenario. Spoiler: contiene la solución.

ATOMO_ID="duenos"
ATOMO_TITULO="Dueños con root: chown, chgrp y huérfanos"
ATOMO_ACTO="V"
ATOMO_COMANDOS="chown chgrp chmod find"
ATOMO_TIEMPO_BASE=420
ATOMO_INSTALAR="(hacé la lección lxd: aula empezar lxd)"
ATOMO_LXD=1

_PERSONAS=(ana bruno carla dario elena fede gabi hugo)
_GRUPOS=(web devs soporte medios datos)
_PROYECTOS=(tienda blog intranet wiki panel)

plan() {
    local -a pool=() p
    case $NIVEL in
        0) TAREAS=(dueno) ;;
        1) TAREAS=(recursivo grupo) ;;
        2) TAREAS=(equipo enlace huerfanos) ;;
        *) pool=(dueno recursivo grupo equipo enlace huerfanos adoptar); tomar pool 3 TAREAS
           # equipo ya incluye el chown -R: si salen juntas, el error de una lo tapa la otra
           if tiene recursivo && tiene equipo; then
               local x; for x in dueno enlace grupo huerfanos adoptar; do tiene "$x" || { TAREAS=("${TAREAS[@]/recursivo/$x}"); break; }; done
           fi ;;
    esac
    ordenar_tareas dueno recursivo grupo equipo enlace huerfanos adoptar
    tomar _PERSONAS 3 p; T_U1=${p[0]}; T_U2=${p[1]}; T_U3=${p[2]}
    elegir "${_GRUPOS[@]}"; T_G=$E
    elegir "${_PROYECTOS[@]}"; T_P=$E
    elegir informe.txt plan.md lista.csv; T_F=$E
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · /srv/$T_P de $T_U1:$T_G · $T_F a $T_U2 · enlace a $T_U3"
}

generar() {
    lab_restaurar || { echo "no pude restaurar $LAB" >&2; return 1; }
    en_lab "groupadd $T_G
        for u in $T_U1 $T_U2 $T_U3; do useradd -m -s /bin/bash \$u; done
        mkdir -p /srv/$T_P/sub/hondo /srv/compartida-$T_P /srv/viejo
        for f in a.txt sub/b.txt sub/hondo/c.txt; do echo \$f > /srv/$T_P/\$f; done
        echo datos > /srv/$T_F; ln -s ../$T_F /srv/$T_P/enlace
        useradd -u 4321 -M -s /usr/sbin/nologin temporal
        echo uno > /srv/viejo/uno.txt; mkdir /srv/viejo/sub; echo dos > /srv/viejo/sub/dos.txt
        chown -R temporal:temporal /srv/viejo; userdel temporal
        groupadd -g 4400 efimero; echo tres > /srv/viejo/tres.txt; chown $T_U3:efimero /srv/viejo/tres.txt; groupdel efimero" >/dev/null 2>&1
    return 0
}

consigna() {
    local t k=1
    echo "Todo esto se hace ADENTRO del contenedor $LAB, como root:  lxc exec $LAB -- bash"
    for t in "${TAREAS[@]}"; do
        case $t in
            dueno)     echo "$k. Hacé que /srv/$T_F sea de $T_U2 (solo el dueño; el grupo queda como está)." ;;
            recursivo) echo "$k. Que /srv/$T_P y todo lo de adentro sea de $T_U1 y del grupo $T_G." ;;
            grupo)     echo "$k. Dale /srv/compartida-$T_P al grupo $T_G, sin cambiar su dueño." ;;
            equipo)    echo "$k. Dejá /srv/$T_P como carpeta de equipo del grupo $T_G: todo de $T_U1:$T_G, las carpetas en"
                       echo "   2775 y los archivos en 664 (sin tocar enlaces)." ;;
            enlace)    echo "$k. /srv/$T_P/enlace apunta a /srv/$T_F. Hacé que el ENLACE sea de $T_U3, sin cambiar el dueño"
                       echo "   del archivo al que apunta." ;;
            huerfanos) echo "$k. Guardá en /root/huerfanos.txt (adentro) la lista de lo que no tiene dueño o grupo existente,"
                       echo "   en todo el sistema de archivos de /, sin cruzar a otros." ;;
            adoptar)   echo "$k. Dale todo /srv/viejo a $T_U2 (dueño y grupo $T_U2), que no quede nada huérfano ahí." ;;
        esac
        k=$(( k + 1 ))
    done
}

_due() { en_lab "stat -c '%U:%G' $1" 2>/dev/null; }
_huerfanos() { en_lab "find / -xdev \\( -nouser -o -nogroup \\) 2>/dev/null | sort" 2>/dev/null; }

verificar() {
    local t n
    for t in "${TAREAS[@]}"; do
        case $t in
            dueno)     inciso "/srv/$T_F"; check_eq "/srv/$T_F es de $T_U2 (y del grupo de antes)" "$T_U2:root" "$(_due /srv/$T_F)" ;;
            recursivo) inciso "/srv/$T_P"
                       n=$(en_lab "find /srv/$T_P ! -type l \\( ! -user $T_U1 -o ! -group $T_G \\) | wc -l" 2>/dev/null)
                       check_eq "todo /srv/$T_P es $T_U1:$T_G" 0 "$n" ;;
            grupo)     inciso "/srv/compartida-$T_P"; check_eq "es de root y del grupo $T_G" "root:$T_G" "$(_due /srv/compartida-$T_P)" ;;
            equipo)    inciso "/srv/$T_P como equipo"
                       check_eq "todo es $T_U1:$T_G" 0 "$(en_lab "find /srv/$T_P ! -type l \\( ! -user $T_U1 -o ! -group $T_G \\) | wc -l" 2>/dev/null)"
                       check_eq "las carpetas en 2775" 0 "$(en_lab "find /srv/$T_P -type d ! -perm 2775 | wc -l" 2>/dev/null)"
                       check_eq "los archivos en 664" 0 "$(en_lab "find /srv/$T_P -type f ! -perm 664 | wc -l" 2>/dev/null)" ;;
            enlace)    inciso "el enlace"
                       check_eq "el enlace es de $T_U3" "$T_U3" "$(en_lab "stat -c %U /srv/$T_P/enlace" 2>/dev/null)"
                       check_eq "/srv/$T_F no cambió de dueño" "$( tiene dueno && echo "$T_U2" || echo root)" "$(en_lab "stat -c %U /srv/$T_F" 2>/dev/null)" ;;
            huerfanos) inciso "/root/huerfanos.txt"
                       if en_lab 'test -f /root/huerfanos.txt' 2>/dev/null; then
                           check_conjunto_txt "/root/huerfanos.txt tiene lo que no tiene dueño o grupo" "$(en_lab 'sort /root/huerfanos.txt' 2>/dev/null)" "$(printf '%s\n' /srv/viejo /srv/viejo/sub /srv/viejo/sub/dos.txt /srv/viejo/tres.txt /srv/viejo/uno.txt)"
                       else fail "/root/huerfanos.txt tiene lo que no tiene dueño o grupo" "un archivo adentro de $LAB" "no existe"; fi ;;
            adoptar)   inciso "/srv/viejo"
                       check_eq "no queda nada huérfano en /srv/viejo" 0 "$(en_lab "find /srv/viejo \\( -nouser -o -nogroup \\) | wc -l" 2>/dev/null)"
                       check_eq "todo /srv/viejo es $T_U2:$T_U2" 0 "$(en_lab "find /srv/viejo \\( ! -user $T_U2 -o ! -group $T_U2 \\) | wc -l" 2>/dev/null)" ;;
        esac
    done
}

_resolver_impl() {
    local roto=$1 t c=""
    for t in "${TAREAS[@]}"; do
        case $t in
            dueno)     [ "$roto" = dueno ] && c+="chown $T_U2:$T_U2 /srv/$T_F;" || c+="chown $T_U2 /srv/$T_F;" ;;
            recursivo) [ "$roto" = recursivo ] && c+="chown $T_U1:$T_G /srv/$T_P;" || c+="chown -R $T_U1:$T_G /srv/$T_P;" ;;
            grupo)     [ "$roto" = grupo ] && c+="chown $T_U1:$T_G /srv/compartida-$T_P;" || c+="chgrp $T_G /srv/compartida-$T_P;" ;;
            equipo)    c+="chown -R $T_U1:$T_G /srv/$T_P;"
                       if [ "$roto" = equipo ]; then c+="chmod -R 2775 /srv/$T_P;"
                       else c+="find /srv/$T_P -type d -exec chmod 2775 {} +; find /srv/$T_P -type f -exec chmod 664 {} +;"; fi ;;
            enlace)    [ "$roto" = enlace ] && c+="chown $T_U3 /srv/$T_P/enlace;" || c+="chown -h $T_U3 /srv/$T_P/enlace;" ;;
            huerfanos) if [ "$roto" = huerfanos ]; then c+="find / -xdev -nouser 2>/dev/null | sort > /root/huerfanos.txt;"
                       else c+="find / -xdev \\( -nouser -o -nogroup \\) 2>/dev/null | sort > /root/huerfanos.txt;"; fi ;;
            adoptar)   [ "$roto" = adoptar ] && c+="chown -R $T_U2: /srv/viejo;" || c+="chown -R $T_U2:$T_U2 /srv/viejo;" ;;
        esac
    done
    en_lab "$c" >/dev/null 2>&1
    return 0
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

pista1() {
    echo "El dueño y el grupo son dos números en el inodo: chown puede cambiar uno, el otro o los dos."
    tiene dueno && echo "¿Cómo cambiás solo el dueño, sin tocar el grupo?"
    tiene recursivo && echo "Sin una opción, ¿chown entra a las carpetas?"
    tiene grupo && echo "¿Qué comando (o qué forma de chown) toca solo el grupo?"
    tiene equipo && echo "¿Un chmod recursivo distingue carpetas de archivos? ¿Qué herramienta sí?"
    tiene enlace && echo "Cuando le das un enlace, ¿chown cambia el enlace o lo que hay del otro lado?"
    tiene huerfanos && echo "¿Qué condiciones de find buscan dueños y grupos que ya no existen? ¿Cómo evitás /proc?"
    tiene adoptar && echo "Escribí el grupo: en Ubuntu 26.04, ¿qué hace chown USR: (con el grupo vacío)?"
    return 0
}

pista2() {
    echo "Dónde leer (adentro de lab):"
    { tiene dueno || tiene recursivo || tiene grupo || tiene adoptar; } && echo "  man chown → /OWNER   y   /-R, --recursive   ·   man chgrp"
    tiene equipo && echo "  man find → /-type c   y   /-exec command {} +"
    tiene enlace && echo "  man chown → /-h, --no-dereference"
    tiene huerfanos && echo "  man find → /-nouser   /-nogroup   /-xdev"
    return 0
}

pista3() {
    echo "Del manual:"
    echo
    { tiene dueno || tiene recursivo || tiene grupo || tiene adoptar || tiene equipo; } && man_opcion gnuchown -R 4
    tiene enlace && man_opcion gnuchown -h 6
    tiene equipo && man_opcion find -exec 12
    tiene huerfanos && { man_opcion find -nouser 4; man_opcion find -nogroup 4; man_opcion find -xdev 4; }
    { tiene dueno || tiene grupo || tiene adoptar; } && man_extracto gnuchown 'owner +is +followed +by +a +colon' '^OPTIONS' 8
    return 0
}

solucion() {
    echo "Una solución (hay otras), adentro de $LAB como root:"
    echo
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            dueno)     echo "  chown $T_U2 /srv/$T_F                    # $T_U2:$T_U2 cambiaría también el grupo" ;;
            recursivo) echo "  chown -R $T_U1:$T_G /srv/$T_P" ;;
            grupo)     echo "  chgrp $T_G /srv/compartida-$T_P          # (o chown :$T_G …)" ;;
            equipo)    echo "  chown -R $T_U1:$T_G /srv/$T_P"
                       echo "  find /srv/$T_P -type d -exec chmod 2775 {} + ; find /srv/$T_P -type f -exec chmod 664 {} +" ;;
            enlace)    echo "  chown -h $T_U3 /srv/$T_P/enlace          # sin -h cambia /srv/$T_F" ;;
            huerfanos) echo "  find / -xdev \\( -nouser -o -nogroup \\) | sort > /root/huerfanos.txt" ;;
            adoptar)   echo "  chown -R $T_U2:$T_U2 /srv/viejo             # con '$T_U2:' el chown de uutils no cambia el grupo" ;;
        esac
    done
    echo
    echo "La trampa: chown sin -R no entra; chmod -R no distingue; chown sigue los enlaces salvo con -h."
}

despues() {
    cat <<EOF
- chown USR · USR:GRP · :GRP · -R · -h · -c ·  chgrp GRP. Solo root regala archivos (CAP_CHOWN).
- Carpeta de equipo: chown -R USR:GRP + find -type d 2775 + find -type f 664 (o chmod -R g+rwX).
- Huérfanos: find / -xdev \\( -nouser -o -nogroup \\); antes de userdel: find / -xdev -user USR.
- Ubuntu 26.04: el chown de uutils no completa 'USR:'; gnuchown sí. Escribí el grupo.
Para explorar: chown --reference, stat -c '%U:%G %a', ls -ln, man 7 capabilities.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué un usuario común no puede regalarle un archivo a otro?
¿Por qué chmod -R 2775 no sirve para una carpeta de equipo?
¿Qué cambia chown sobre un enlace con -h y sin -h?
¿Por qué un archivo huérfano es un riesgo de seguridad?
EOF
}
