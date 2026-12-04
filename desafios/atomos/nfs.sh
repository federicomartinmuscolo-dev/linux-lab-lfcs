# Átomo: NFS en tu VM (servidor y cliente son la misma VM): exportar una carpeta a 127.0.0.1 en
# exports.d, montarla, que dure en fstab (_netdev, nofail) y que el root del cliente pueda escribir pese a
# root_squash. Cada sala empieza con nfs_limpiar (solo toca lo practica-nfs*). Spoiler: contiene la solución.

ATOMO_ID="nfs"
ATOMO_TITULO="nfs: exportar, montar y que dure"
ATOMO_ACTO="VIII"
ATOMO_COMANDOS="exportfs showmount mount"
ATOMO_TIEMPO_BASE=480
ATOMO_REQUIERE="exportfs showmount mount.nfs"
ATOMO_INSTALAR="sudo apt install nfs-kernel-server"
ATOMO_SUDO=1

_DIRS=(datos proyectos compartido)

plan() {
    case $NIVEL in
        0) TAREAS=(exportar montar) ;;
        1) TAREAS=(exportar montar fstab) ;;
        2) TAREAS=(exportar montar escribir) ;;
        *) TAREAS=(exportar montar fstab escribir) ;;
    esac
    ordenar_tareas exportar montar fstab escribir
    elegir "${_DIRS[@]}"; T_DIR=$E
    T_SRV=/srv/practica-nfs-$T_DIR; T_MNT=/mnt/practica-nfs-$T_DIR
    T_EXP=/etc/exports.d/practica-$T_DIR.exports
    if tiene escribir; then T_MODO=rw; else elegir rw ro; T_MODO=$E; fi
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · $T_SRV ($T_MODO) → $T_MNT"
}

generar() {
    nfs_limpiar >/dev/null 2>&1 || { echo "no pude limpiar lo de NFS (¿sudo?)" >&2; return 1; }
    return 0
}

consigna() {
    local t k=1 modo="de solo lectura"
    [ "$T_MODO" = rw ] && modo="de lectura y escritura"
    echo "En tu VM, con sudo. El servidor y el cliente son tu VM: el cliente es 127.0.0.1."
    for t in "${TAREAS[@]}"; do
        case $t in
            exportar) echo "$k. El servidor exporta $T_SRV (creala) SOLO a 127.0.0.1, $modo, con sync y"
                      echo "   no_subtree_check, en $T_EXP." ;;
            montar)   echo "$k. El cliente la tiene montada en $T_MNT." ;;
            fstab)    echo "$k. Y se monta en cada arranque, como montaje de red, sin trabar el arranque si el servidor falta." ;;
            escribir) echo "$k. root, desde el cliente, puede crear archivos en $T_MNT (sin desactivar root_squash)." ;;
        esac
        k=$(( k + 1 ))
    done
}

verificar() {
    local t o l n
    for t in "${TAREAS[@]}"; do
        case $t in
            exportar) inciso "la exportación"
                      o=$(nfs_exportado "$T_SRV")
                      case $o in 127.0.0.1\(*) pass "$T_SRV se exporta a 127.0.0.1" ;; *) fail "$T_SRV se exporta a 127.0.0.1" "127.0.0.1(…) en lo vigente (exportfs -ra)" "${o:-no se exporta}" ;; esac
                      n=$(awk -v r="$T_SRV" '$1 == r' /var/lib/nfs/etab 2>/dev/null | grep -c .)
                      check_eq "a nadie más (una sola entrada)" 1 "$n"
                      case $o in *"($T_MODO,"*|*",$T_MODO,"*|*",$T_MODO)"*) pass "$T_MODO" ;; *) fail "$T_MODO" "$T_MODO en las opciones" "${o:-no se exporta}" ;; esac
                      if grep -qE "^ *$T_SRV +127\.0\.0\.1\(" "$T_EXP" 2>/dev/null; then pass "en $(basename "$T_EXP")"; else fail "en $(basename "$T_EXP")" "$T_SRV 127.0.0.1(…), sin espacio antes del paréntesis" "no está así"; fi ;;
            montar)   inciso "el montaje"
                      check_eq "$T_MNT montada desde el servidor" "127.0.0.1:$T_SRV" "$(findmnt -no SOURCE "$T_MNT" 2>/dev/null)"
                      case $(findmnt -no FSTYPE "$T_MNT" 2>/dev/null) in nfs*) pass "por NFS" ;; *) fail "por NFS" "nfs4" "$(findmnt -no FSTYPE "$T_MNT" 2>/dev/null)" ;; esac ;;
            fstab)    inciso "fstab"
                      l=$(fstab_de "$T_MNT")
                      check_eq "una línea para $T_MNT, de tipo nfs" "127.0.0.1:$T_SRV nfs" "$(awk '{sub(/nfs4$/, "nfs", $3); print $1, $3}' <<< "$l")"
                      case ,$(awk '{print $4}' <<< "$l"), in *,_netdev,*) pass "de red (_netdev)" ;; *) fail "de red (_netdev)" "_netdev en las opciones" "${l:-sin línea}" ;; esac
                      case ,$(awk '{print $4}' <<< "$l"), in *,nofail,*) pass "sin trabar el arranque (nofail)" ;; *) fail "sin trabar el arranque (nofail)" "nofail en las opciones" "${l:-sin línea}" ;; esac ;;
            escribir) inciso "root desde el cliente"
                      check_eq "la carpeta del servidor es de nobody:nogroup" "nobody:nogroup" "$(stat -c %U:%G "$T_SRV" 2>/dev/null)"
                      case $(nfs_exportado "$T_SRV") in *root_squash*|*all_squash*) pass "root_squash sigue" ;; *no_root_squash*) fail "root_squash sigue" "sin no_root_squash" "no_root_squash" ;; *) pass "root_squash sigue" ;; esac ;;
        esac
    done
}

_resolver_impl() {
    local roto=$1 sep=""
    [ "$roto" = exportar ] && sep=" "
    {
        sudo mkdir -p "$T_SRV"
        tiene escribir && sudo chown nobody:nogroup "$T_SRV"
        echo "$T_SRV 127.0.0.1$sep($T_MODO,sync,no_subtree_check)" | sudo tee "$T_EXP"
        sudo exportfs -ra
        sudo mkdir -p "$T_MNT"
        sudo mount -t nfs "127.0.0.1:$T_SRV" "$T_MNT"
        if tiene fstab; then
            echo "127.0.0.1:$T_SRV $T_MNT nfs defaults,_netdev,nofail 0 0" | sudo tee -a /etc/fstab
            sudo systemctl daemon-reload
        fi
    } >/dev/null 2>&1
    return 0
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

pista1() {
    echo "¿Dónde dice el servidor qué comparte y con quién? ¿Y qué hay que correr después de cambiarlo?"
    echo "Un espacio de más en esa línea cambia todo: ¿entre qué dos cosas no puede haber espacio?"
    tiene montar && echo "En el cliente, ¿cómo se escribe QUÉ montar cuando está en otra máquina?"
    tiene fstab && echo "¿Qué opción de fstab marca un montaje como de red? ¿Y cuál evita que trabe el arranque?"
    tiene escribir && echo "¿Quién es root del cliente cuando llega al servidor? ¿De quién tiene que ser la carpeta, entonces?"
    return 0
}

pista2() {
    echo "Dónde leer:"
    echo "  man exports → /root_squash   /EXAMPLE   ·   man exportfs → /-r"
    echo "  showmount -e 127.0.0.1   (lo que exporta el servidor)   ·   cat /var/lib/nfs/etab"
    tiene fstab && echo "  man nfs → /_netdev   ·   man fstab   ·   man mount → /nofail"
    return 0
}

pista3() {
    echo "Del manual (man exports):"
    echo
    man_extracto exports '^ +# sample /etc/exports|^EXAMPLE' '^ +[A-Z]|^[A-Z]+ *$' 12
    echo
    man_extracto exports '^ +root_squash' '^ +no_root_squash' 6
    tiene fstab && { echo; echo "Del manual (man nfs):"; echo; man_extracto nfs '^ +The fstab file' '^ +The ' 8; }
    return 0
}

solucion() {
    echo "Una solución (hay otras), en tu VM:"
    echo
    echo "  sudo mkdir -p $T_SRV"
    tiene escribir && echo "  sudo chown nobody:nogroup $T_SRV           # root del cliente llega como nobody"
    echo "  echo '$T_SRV 127.0.0.1($T_MODO,sync,no_subtree_check)' | sudo tee $T_EXP"
    echo "  sudo exportfs -ra && showmount -e 127.0.0.1"
    echo "  sudo mkdir -p $T_MNT && sudo mount -t nfs 127.0.0.1:$T_SRV $T_MNT"
    tiene fstab && echo "  echo '127.0.0.1:$T_SRV $T_MNT nfs defaults,_netdev,nofail 0 0' | sudo tee -a /etc/fstab"
    echo
    echo "La trampa: 127.0.0.1 ($T_MODO) con espacio exporta $T_MODO a TODO el mundo (y a 127.0.0.1 con lo de"
    echo "fábrica); sin exportfs -ra no cambia nada; _netdev en fstab; y root_squash hace nobody a root."
}

despues() {
    cat <<EOF
- Servidor: /etc/exports o exports.d/*.exports: RUTA CLIENTE(opciones) · exportfs -ra · exportfs -v.
- Cliente: showmount -e SERVIDOR · mount -t nfs SERVIDOR:RUTA PUNTO · fstab con _netdev,nofail.
- root_squash: root del cliente = nobody. Los usuarios se reconocen por UID, no por nombre.
Para explorar: varios clientes en una línea (red/24 y otra IP con opciones distintas), all_squash con
anonuid, mount -o ro, nfsstat, y autofs para montar cuando se usa.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Qué cambia un espacio entre el cliente y el paréntesis en exports?
¿Por qué un montaje NFS en fstab lleva _netdev?
¿Qué es root_squash y por qué viene activado?
Si el UID 1000 del cliente es "ana" y en el servidor es "pedro", ¿de quién quedan los archivos de ana?
EOF
}
