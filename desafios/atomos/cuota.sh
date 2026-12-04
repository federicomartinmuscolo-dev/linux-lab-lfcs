# Átomo: cuotas de disco en el disco de práctica (activarlas en el ext4 de /mnt/practica/datos, límites de
# espacio y de archivos para tu usuario, un tope para tu grupo y los días de gracia). Se juega en tu VM, con
# sudo: cada sala deja el disco como al final de la parte 1 de almacenamiento. Spoiler: contiene la solución.

ATOMO_ID="cuota"
ATOMO_TITULO="cuota: cuánto puede ocupar cada uno"
ATOMO_ACTO="IX"
ATOMO_COMANDOS="mount quotacheck quotaon setquota repquota"
ATOMO_TIEMPO_BASE=480
ATOMO_REQUIERE="lsblk sfdisk quotacheck quotaon setquota repquota"
ATOMO_INSTALAR="sudo apt install quota   (y el disco de práctica: aula disco /dev/sdX; README, sección 2.8)"
ATOMO_DISCO=1

_LIMITES=("20 25" "40 50" "50 60" "80 100")
_ARCH=("100 120" "200 250" "500 600")

plan() {
    case $NIVEL in
        0) TAREAS=(activar limite) ;;
        1) TAREAS=(activar limite archivos) ;;
        2) TAREAS=(activar limite grupo) ;;
        *) elegir archivos grupo; TAREAS=(activar limite gracia "$E") ;;
    esac
    ordenar_tareas activar limite archivos grupo gracia
    elegir "${_LIMITES[@]}"; read -r T_SOFT T_HARD <<< "$E"
    elegir "${_ARCH[@]}"; read -r T_ISOFT T_IHARD <<< "$E"
    elegir 100 150 200; T_GRUPO_MB=$E
    elegir 2 3 5; T_DIAS=$E
    T_P=/mnt/practica/datos
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · ${T_SOFT}M/${T_HARD}M, $T_ISOFT/$T_IHARD archivos, grupo ${T_GRUPO_MB}M, $T_DIAS días"
}

generar() {
    disco_limpiar >/dev/null 2>&1 || { echo "no pude limpiar el disco de práctica (¿sudo? ¿aula disco?)" >&2; return 1; }
    disco_armar_datos >/dev/null 2>&1 || return 1
    sudo install -d -o "$(id -un)" -g "$(id -gn)" "$T_P/$(id -un)"
    return 0
}

consigna() {
    local t k=1 u g; u=$(id -un); g=$(id -gn)
    echo "En tu VM, con sudo, en el disco de práctica: $T_P (ext4, en fstab). Tu usuario: $u; tu grupo: $g."
    for t in "${TAREAS[@]}"; do
        case $t in
            activar)  if tiene grupo; then echo "$k. $T_P lleva cuotas por usuario Y por grupo, prendidas, también después de reiniciar."
                      else echo "$k. $T_P lleva cuotas por usuario, prendidas, también después de reiniciar."; fi ;;
            limite)   echo "$k. $u puede ocupar ahí hasta ${T_SOFT}M sin problema, y nunca más de ${T_HARD}M." ;;
            archivos) echo "$k. Y puede tener hasta $T_ISOFT archivos sin problema, y nunca más de $T_IHARD." ;;
            grupo)    echo "$k. Entre todos los del grupo $g, nunca más de ${T_GRUPO_MB}M (sin límite blando)." ;;
            gracia)   echo "$k. Quien pase su límite blando de espacio tiene $T_DIAS días para volver abajo (los de archivos, igual)." ;;
        esac
        k=$(( k + 1 ))
    done
}

_rep() { sudo repquota "$1" "$T_P" 2>/dev/null | awk -v n="$2" '$1 == n { print; exit }'; }
# los días de gracia de la tabla de usuarios: repquota los muestra como 3days (o como 24:00, en horas),
# los dos en la misma línea: "Block grace time: 3days; Inode grace time: 3days"
_dias() {
    local g; g=$(sudo repquota -u "$T_P" 2>/dev/null | sed -n "s/.*$1 grace time: *\([^;]*\).*/\1/p" | head -n1)
    case $g in *days) echo "${g%days}" ;; *:*) echo $(( ${g%%:*} / 24 )) ;; *) echo "$g" ;; esac
}

verificar() {
    local t l o u g; u=$(id -un); g=$(id -gn)
    for t in "${TAREAS[@]}"; do
        case $t in
            activar)  inciso "las cuotas de $T_P"
                      o=,$(fstab_de "$T_P" | awk '{print $4}'),
                      case $o in *,usrquota,*) pass "usrquota en fstab" ;; *) fail "usrquota en fstab" "en las opciones" "${o//,/ }" ;; esac
                      case $(sudo quotaon -pu "$T_P" 2>&1) in *"is on"*) pass "prendidas para usuarios" ;; *) fail "prendidas para usuarios" "is on" "$(sudo quotaon -pu "$T_P" 2>&1 | head -n1)" ;; esac
                      if tiene grupo; then
                          case $o in *,grpquota,*) pass "grpquota en fstab" ;; *) fail "grpquota en fstab" "en las opciones" "${o//,/ }" ;; esac
                          case $(sudo quotaon -pg "$T_P" 2>&1) in *"is on"*) pass "prendidas para grupos" ;; *) fail "prendidas para grupos" "is on" "$(sudo quotaon -pg "$T_P" 2>&1 | head -n1)" ;; esac
                      fi ;;
            limite)   inciso "el espacio de $u"
                      l=$(_rep -u "$u")
                      check_eq "límite blando (KiB)" $(( T_SOFT * 1024 )) "$(awk '{print $4}' <<< "$l")"
                      check_eq "límite duro (KiB)" $(( T_HARD * 1024 )) "$(awk '{print $5}' <<< "$l")" ;;
            archivos) inciso "los archivos de $u"
                      check_eq "blando y duro de archivos" "$T_ISOFT $T_IHARD" "$(_rep -u "$u" | awk '{print $(NF-1), $NF}')" ;;
            grupo)    inciso "el grupo $g"
                      l=$(_rep -g "$g")
                      check_eq "límite duro (KiB)" $(( T_GRUPO_MB * 1024 )) "$(awk '{print $5}' <<< "$l")"
                      check_eq "sin límite blando" 0 "$(awk '{print $4}' <<< "$l")" ;;
            gracia)   inciso "los días de gracia"
                      check_eq "de espacio" "$T_DIAS" "$(_dias Block)"
                      check_eq "de archivos" "$T_DIAS" "$(_dias Inode)" ;;
        esac
    done
}

_resolver_impl() {
    local roto=$1 u g ops=usrquota qc=-cum on=-u s h; u=$(id -un); g=$(id -gn)
    tiene grupo && { ops=usrquota,grpquota; qc=-cugm; on=-ug; }
    s=${T_SOFT}M; h=${T_HARD}M
    [ "$roto" = limite ] && { s=$T_SOFT; h=$T_HARD; }
    {
        sudo sed -i "\\|^[^#]* $T_P |s/defaults,nofail/defaults,nofail,$ops/" /etc/fstab
        sudo systemctl daemon-reload
        sudo mount -o remount "$T_P"
        sudo quotacheck "$qc" "$T_P"
        [ "$roto" = activar ] || sudo quotaon "$on" "$T_P"
        if tiene archivos; then sudo setquota -u "$u" "$s" "$h" "$T_ISOFT" "$T_IHARD" "$T_P"
        else sudo setquota -u "$u" "$s" "$h" 0 0 "$T_P"; fi
        tiene grupo && sudo setquota -g "$g" 0 "${T_GRUPO_MB}M" 0 0 "$T_P"
        tiene gracia && sudo setquota -t $(( T_DIAS * 86400 )) $(( T_DIAS * 86400 )) "$T_P"
    } >/dev/null 2>&1
    return 0
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

pista1() {
    echo "Activarlas son tres pasos: ¿qué tiene que saber el montaje, qué hay que armar en el disco y qué hay que prender?"
    echo "Un límite que se puede pasar por un tiempo y otro que no: ¿cómo se llaman?"
    tiene archivos && echo "¿Qué cuenta una cuota además del espacio? ¿Qué gasta cada archivo nuevo?"
    tiene grupo && echo "¿Qué opción de montaje, y qué tabla, hacen falta para los grupos?"
    tiene gracia && echo "Los días de gracia son de todo el disco, no de un usuario: ¿en qué unidad los pide la herramienta?"
    return 0
}

pista2() {
    echo "Dónde leer:"
    echo "  man ext4 → /usrquota   ·   man quotacheck → /-c   /-m   ·   man quotaon → /-p"
    echo "  man setquota → /-t   (y los ejemplos al final)   ·   sudo repquota $T_P   ·   quota"
    return 0
}

pista3() {
    echo "Del manual (man setquota):"
    echo
    man_extracto setquota '^SYNOPSIS' '^DESCRIPTION' 12
    echo
    man_opcion quotacheck -c
    man_opcion quotacheck -m
    return 0
}

solucion() {
    local u g ops=usrquota qc=-cum on=""; u=$(id -un); g=$(id -gn)
    tiene grupo && { ops=usrquota,grpquota; qc=-cugm; }
    echo "Una solución (hay otras), en tu VM:"
    echo
    echo "  sudo nano /etc/fstab        # la línea de $T_P: defaults,nofail,$ops"
    echo "  sudo systemctl daemon-reload && sudo mount -o remount $T_P"
    echo "  sudo quotacheck $qc $T_P && sudo quotaon $T_P$on"
    if tiene archivos; then echo "  sudo setquota -u $u ${T_SOFT}M ${T_HARD}M $T_ISOFT $T_IHARD $T_P"
    else echo "  sudo setquota -u $u ${T_SOFT}M ${T_HARD}M 0 0 $T_P"; fi
    tiene grupo && echo "  sudo setquota -g $g 0 ${T_GRUPO_MB}M 0 0 $T_P"
    tiene gracia && echo "  sudo setquota -t $(( T_DIAS * 86400 )) $(( T_DIAS * 86400 )) $T_P     # en segundos"
    echo "  sudo repquota $T_P"
    echo
    echo "La trampa: sin remount el montaje no se entera; quotacheck sin quotaon no limita nada; sin la M,"
    echo "setquota entiende KiB; y los días de gracia van en segundos."
}

despues() {
    cat <<EOF
- Activar: usrquota,grpquota en fstab · mount -o remount · quotacheck -cugm · quotaon (quotaoff, -p).
- Límites: setquota -u|-g NOMBRE BLANDO DURO IBLANDO IDURO PUNTO (bloques en KiB o con K/M/G; 0 = sin).
- Gracia: setquota -t SEG SEG PUNTO · mirar: quota (lo tuyo), repquota (todos; +- = pasado del blando).
Para explorar: edquota -p MOLDE USUARIO (copiar límites), warnquota, tune2fs -O quota (las cuotas
como parte del ext4, sin aquota.*) y xfs_quota en XFS.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué hay que remontar después de agregar usrquota en fstab?
¿Qué diferencia hay entre el límite blando y el duro?
¿Qué cuenta una cuota de inodos, y por qué puede llenarse antes que la de espacio?
¿Por qué una cuota en /mnt/practica/datos no limita lo que escribís en /home?
EOF
}
