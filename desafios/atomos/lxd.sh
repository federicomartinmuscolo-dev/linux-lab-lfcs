# Átomo: LXD (correr comandos adentro, pasar archivos, snapshots, un contenedor nuevo).
# Spoiler: contiene la solución. Usa el contenedor del lab ($LAB) y crea cosas rogue-*, que
# limpiar() saca (y cada sala nueva saca las de la anterior).

ATOMO_ID="lxd"
ATOMO_TITULO="LXD: contenedores, archivos y snapshots"
ATOMO_ACTO="V"
ATOMO_COMANDOS="lxc"
ATOMO_TIEMPO_BASE=360
ATOMO_REQUIERE="lxc"
ATOMO_INSTALAR="(hacé la lección lxd: aula empezar lxd)"
ATOMO_LXD=1

# qué preguntar adentro|comando de referencia
_PREG=("el nombre de la máquina (hostname) de adentro de lab|hostname"
       "la versión de Ubuntu de adentro (el VERSION_ID de su os-release)|. /etc/os-release; echo \$VERSION_ID"
       "cuántos usuarios de adentro tienen /bin/bash como shell|grep -c ':/bin/bash\$' /etc/passwd"
       "el PID 1 de adentro: el nombre de su comando|ps -o comm= -p 1"
       "cuántos paquetes hay instalados adentro (estado ii)|dpkg -l | grep -c '^ii'")
_NOMBRES=(faro torre puente muralla atalaya cripta)

_campo() { local IFS='|'; local -a p; read -r -a p <<< "$1"; printf '%s' "${p[$2]}"; }

plan() {
    local -a pool=()
    case $NIVEL in
        0) TAREAS=(ejecutar) ;;
        1) TAREAS=(push pull) ;;
        2) TAREAS=(ejecutar pull snapshot) ;;
        *) pool=(ejecutar push pull snapshot nuevo); tomar pool 3 TAREAS ;;
    esac
    ordenar_tareas ejecutar push pull snapshot nuevo
    elegir "${_PREG[@]}"; T_PREG=$E
    elegir "${_NOMBRES[@]}"; T_NOM=$E
    rnd 9000; T_NUM=$(( R + 1000 ))
    rnd 900000; T_CLAVE="clave-$(( R + 100000 ))"
    T_ENLACE=$(( NIVEL >= 2 ? 1 : 0 ))   # desde el nivel 2, lo que hay que traer es un enlace
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · pregunta: $(_campo "$T_PREG" 1) · nombre $T_NOM-$T_NUM · enlace $T_ENLACE"
}

_carpeta() { printf '/opt/rogue'; }
_borrar_rogue() {   # saca los contenedores y snapshots rogue-* y la carpeta de adentro
    local c s
    for c in $(lxc list -c n -f csv 2>/dev/null | grep '^rogue-'); do lxc delete -f "$c" >/dev/null 2>&1; done
    for s in $(lxc info "$LAB" 2>/dev/null | awk '/^Snapshots:/ {p = 1} p && $2 ~ /^rogue-/ {print $2}'); do lxc delete "$LAB/$s" >/dev/null 2>&1; done
    en_lab "rm -rf $(_carpeta)" >/dev/null 2>&1
    return 0
}

generar() {
    _borrar_rogue
    lxc start "$LAB" >/dev/null 2>&1
    if tiene push; then printf 'carta %s-%s\n' "$T_NOM" "$T_NUM" > "carta-$T_NUM.txt"; fi
    if tiene pull; then
        if (( T_ENLACE )); then
            en_lab "mkdir -p $(_carpeta)/v1 $(_carpeta)/v2 && echo viejo > $(_carpeta)/v1/secreto.txt && echo '$T_CLAVE' > $(_carpeta)/v2/secreto.txt && ln -s v2/secreto.txt $(_carpeta)/secreto.txt"
        else
            en_lab "mkdir -p $(_carpeta) && echo '$T_CLAVE' > $(_carpeta)/secreto.txt"
        fi
    fi
    return 0
}

consigna() {
    local t k=1
    for t in "${TAREAS[@]}"; do
        case $t in
            ejecutar) echo "$k. Guardá en respuesta.txt (en la sala) $(_campo "$T_PREG" 0)." ;;
            push)     echo "$k. Poné carta-$T_NUM.txt (está en la sala) adentro de $LAB, en $(_carpeta)/buzon/ (creá la carpeta)." ;;
            pull)     echo "$k. Adentro de $LAB está $(_carpeta)/secreto.txt. Traelo a la sala como secreto.txt$( (( T_ENLACE )) && echo ": tiene que quedar el CONTENIDO, en un archivo común")." ;;
            snapshot) echo "$k. Sacale a $LAB un snapshot llamado rogue-$T_NOM." ;;
            nuevo)    echo "$k. Creá un contenedor nuevo, rogue-$T_NOM, con Ubuntu 26.04, y dejalo corriendo." ;;
        esac
        k=$(( k + 1 ))
    done
}

_leer() { [ -f "$1" ] && head -n1 "$1" | tr -d '\r' | sed 's/^[[:space:]]*//; s/[[:space:]]*$//'; }

verificar() {
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            ejecutar) inciso "respuesta.txt"; check_eq "respuesta.txt tiene lo de ADENTRO de $LAB" "$(en_lab "$(_campo "$T_PREG" 1)" 2>/dev/null | head -n1)" "$(_leer respuesta.txt)" ;;
            push)     inciso "la carta"; check_eq "la carta está en $(_carpeta)/buzon/ adentro" "carta $T_NOM-$T_NUM" "$(en_lab "cat $(_carpeta)/buzon/carta-$T_NUM.txt" 2>/dev/null)" ;;
            pull)     inciso "secreto.txt"
                      if [ -L secreto.txt ]; then fail "secreto.txt es un archivo común" "el contenido" "un enlace (a $(readlink secreto.txt))"
                      else check_eq "secreto.txt tiene el secreto de adentro" "$T_CLAVE" "$(_leer secreto.txt)"; fi ;;
            snapshot) inciso "el snapshot"
                      if lxc info "$LAB" 2>/dev/null | awk '/^Snapshots:/ {p = 1} p' | grep -qw "rogue-$T_NOM"; then pass "$LAB tiene el snapshot rogue-$T_NOM"
                      else fail "$LAB tiene el snapshot rogue-$T_NOM" "un snapshot con ese nombre" "no está"; fi ;;
            nuevo)    inciso "rogue-$T_NOM"
                      check_eq "rogue-$T_NOM existe y está corriendo" RUNNING "$(lxc list "rogue-$T_NOM" -c s -f csv 2>/dev/null | head -n1)"
                      check_eq "es Ubuntu 26.04" 26.04 "$(lxc exec "rogue-$T_NOM" -- bash -c '. /etc/os-release; echo $VERSION_ID' 2>/dev/null)" ;;
        esac
    done
}

_resolver_impl() {
    local roto=$1 t
    for t in "${TAREAS[@]}"; do
        case $t in
            ejecutar) if [ "$roto" = ejecutar ]; then bash -c "$(_campo "$T_PREG" 1)" 2>/dev/null | head -n1 > respuesta.txt
                          [ "$(cat respuesta.txt)" = "$(en_lab "$(_campo "$T_PREG" 1)" | head -n1)" ] && echo "afuera" > respuesta.txt
                      else lxc exec "$LAB" -- bash -c "$(_campo "$T_PREG" 1)" | head -n1 > respuesta.txt; fi ;;
            push)     lxc exec "$LAB" -- mkdir -p "$(_carpeta)/buzon"
                      if [ "$roto" = push ]; then lxc file push "carta-$T_NUM.txt" "$LAB$(_carpeta)/"
                      else lxc file push "carta-$T_NUM.txt" "$LAB$(_carpeta)/buzon/"; fi ;;
            pull)     if [ "$roto" = pull ]; then
                          if (( T_ENLACE )); then lxc file pull "$LAB$(_carpeta)/secreto.txt" secreto.txt; else echo nada > secreto.txt; fi
                      elif (( T_ENLACE )); then lxc file pull "$LAB$(_carpeta)/v2/secreto.txt" secreto.txt
                      else lxc file pull "$LAB$(_carpeta)/secreto.txt" secreto.txt; fi ;;
            snapshot) if [ "$roto" = snapshot ]; then lxc snapshot "$LAB" "rogue-otro"; else lxc snapshot "$LAB" "rogue-$T_NOM"; fi ;;
            nuevo)    if [ "$roto" = nuevo ]; then lxc init ubuntu:26.04 "rogue-$T_NOM" >/dev/null 2>&1
                      else lxc launch ubuntu:26.04 "rogue-$T_NOM" >/dev/null 2>&1
                           local k; for (( k = 0; k < 40; k++ )); do lxc exec "rogue-$T_NOM" -- test -e /etc/os-release 2>/dev/null && break; sleep 0.5; done
                      fi ;;
        esac
    done
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

limpiar() { _borrar_rogue; }

pista1() {
    echo "Todo se maneja desde tu VM con lxc: el contenedor es otro Linux, con su propio árbol de archivos."
    tiene ejecutar && echo "¿Dónde corre un comando si lo tipeás en tu VM? ¿Cómo lo corrés ADENTRO sin entrar?"
    tiene push && echo "¿Cómo se escribe la ruta de adentro cuando le pasás un archivo al contenedor?"
    tiene pull && echo "¿Qué trae lxc file pull cuando lo que hay adentro es un enlace? ¿Y adónde apunta ese enlace en tu VM?"
    tiene snapshot && echo "¿Cómo se le saca una foto a un contenedor, con nombre?"
    tiene nuevo && echo "¿Qué subcomando crea Y arranca un contenedor de una vez?"
    return 0
}

pista2() {
    echo "Dónde leer (lxc no tiene página de man: la ayuda está en --help):"
    tiene ejecutar && echo "  lxc exec --help   (y el -- antes del comando de adentro)"
    { tiene push || tiene pull; } && echo "  lxc file push --help   ·   lxc file pull --help"
    tiene snapshot && echo "  lxc snapshot --help"
    tiene nuevo && echo "  lxc launch --help   ·   lxc image list ubuntu: 26.04"
    return 0
}

pista3() {
    echo "De la ayuda de lxc:"
    echo
    tiene ejecutar && lxc exec --help 2>/dev/null | sed -n '1,12p'
    { tiene push || tiene pull; } && lxc file push --help 2>/dev/null | sed -n '1,10p'
    tiene pull && lxc file pull --help 2>/dev/null | sed -n '1,8p'
    tiene snapshot && lxc snapshot --help 2>/dev/null | sed -n '1,10p'
    tiene nuevo && lxc launch --help 2>/dev/null | sed -n '1,12p'
    return 0
}

solucion() {
    echo "Una solución (hay otras):"
    echo
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            ejecutar) echo "  lxc exec $LAB -- bash -c '$(_campo "$T_PREG" 1)' > respuesta.txt      # sin lxc exec, contestaba tu VM" ;;
            push)     echo "  lxc exec $LAB -- mkdir -p $(_carpeta)/buzon && lxc file push carta-$T_NUM.txt $LAB$(_carpeta)/buzon/" ;;
            pull)     if (( T_ENLACE )); then echo "  lxc exec $LAB -- readlink $(_carpeta)/secreto.txt      # es un enlace a v2/secreto.txt"
                          echo "  lxc file pull $LAB$(_carpeta)/v2/secreto.txt secreto.txt"
                      else echo "  lxc file pull $LAB$(_carpeta)/secreto.txt secreto.txt"; fi ;;
            snapshot) echo "  lxc snapshot $LAB rogue-$T_NOM" ;;
            nuevo)    echo "  lxc launch ubuntu:26.04 rogue-$T_NOM          # lxc init lo crea, pero no lo arranca" ;;
        esac
    done
    echo
    echo "La trampa: sin lxc exec el comando corre en tu VM; pull de un enlace trae el enlace, no el contenido."
}

despues() {
    cat <<EOF
- Contenedor de sistema: un Linux completo que usa el kernel de la VM (namespaces + cgroups).
- lxc launch / init / start / stop / delete -f · lxc list [-c ns4] · lxc info.
- lxc exec NOMBRE -- COMANDO (el -- separa) · lxc exec NOMBRE -- bash · su - ubuntu adentro.
- lxc file push ARCH NOMBRE/RUTA/ · lxc file pull NOMBRE/RUTA DEST (un enlace viaja como enlace).
- lxc snapshot / restore / delete NOMBRE/FOTO: la red de seguridad del Acto V.
- El grupo lxd equivale a root.
Para explorar: lxc file edit, lxc copy, lxc config show, lxc profile show default.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué uname -r da lo mismo adentro del contenedor y en tu VM?
¿Para qué sirve el -- en lxc exec lab -- bash -c '…'?
¿Por qué un enlace traído con lxc file pull puede mostrar el contenido equivocado?
¿Por qué estar en el grupo lxd equivale a tener root?
EOF
}
