# Átomo: almacenamiento de verdad sobre el disco de práctica (particionar, formatear y montar por UUID
# con nofail; swap en partición y en archivo; o LVM: agrandar un volumen montado y crear otro). Se juega
# en tu VM, con sudo: cada sala deja el disco de práctica vacío (o con el LVM de partida).
# Spoiler: contiene la solución.

ATOMO_ID="almacenamiento"
ATOMO_TITULO="almacenamiento: fstab, swap y LVM en un disco de verdad"
ATOMO_ACTO="VII"
ATOMO_COMANDOS="sfdisk partprobe mkfs.ext4 mkfs.xfs mount mkswap swapon pvcreate vgextend lvcreate lvextend"
ATOMO_TIEMPO_BASE=600
ATOMO_REQUIERE="lsblk sfdisk partprobe mkswap pvcreate"
ATOMO_INSTALAR="(agregá un disco de práctica a la VM y elegilo: aula disco /dev/sdX; README, sección 2.8)"
ATOMO_DISCO=1

_CARPETAS=(datos archivos backup proyectos)
_ETIQUETAS=(DATOS ARCHIVOS BACKUP PROYECTOS)
_GRUPOS=(almacen depo practica2)
_VOLS=(web base logs)
_NUEVOS=(cache reportes temp)

plan() {
    local -a pool=()
    case $NIVEL in
        0) TAREAS=(montar) ;;
        1) TAREAS=(montar swaparch) ;;
        2) TAREAS=(crecer) ;;
        *) rnd 2
           if [ "$R" = 0 ]; then TAREAS=(montar swappart swaparch); else TAREAS=(crecer nuevo); fi ;;
    esac
    ordenar_tareas montar swappart swaparch crecer nuevo
    rnd 4; T_CARPETA=${_CARPETAS[R]}; T_ETIQ=${_ETIQUETAS[R]}
    elegir ext4 xfs; T_FS=$E
    elegir 768M 1G; T_TAM=$E
    elegir 128M 256M 384M; T_SWAPA=$E
    elegir "${_GRUPOS[@]}"; T_VG=$E
    elegir "${_VOLS[@]}"; T_LV=$E
    elegir "${_NUEVOS[@]}"; T_NUEVO=$E
    elegir 1280M 1536M 1600M; T_CRECER=$E
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · $T_TAM $T_FS $T_ETIQ en $T_CARPETA · swap archivo $T_SWAPA · $T_VG/$T_LV → $T_CRECER · nuevo $T_NUEVO"
}

_bytes() { case $1 in *G) awk -v n="${1%G}" 'BEGIN { printf "%d", n * 1073741824 }' ;; *M) echo $(( ${1%M} * 1048576 )) ;; esac; }

generar() {
    disco_limpiar >/dev/null 2>&1 || { echo "no pude limpiar el disco de práctica (¿sudo? ¿aula disco?)" >&2; return 1; }
    if tiene crecer || tiene nuevo; then
        { printf 'label: gpt\n,1G,V\n,1G,V\n' | sudo sfdisk -q "$DISCO"
          sudo udevadm settle
          sudo pvcreate -q "$DISCO1"; sudo vgcreate -q "$T_VG" "$DISCO1"
          sudo lvcreate -q -n "$T_LV" -L 400M "$T_VG"; sudo mkfs.ext4 -q "/dev/$T_VG/$T_LV"
          sudo mkdir -p "$PRACTICA/$T_LV"
          echo "/dev/$T_VG/$T_LV $PRACTICA/$T_LV ext4 defaults,nofail 0 2" | sudo tee -a /etc/fstab
          sudo systemctl daemon-reload; sudo mount "$PRACTICA/$T_LV"; } >/dev/null 2>&1
    fi
    return 0
}

consigna() {
    local t k=1
    echo "En tu VM, con sudo, sobre el disco de práctica $DISCO (y nada más). Todo en /etc/fstab, con nofail."
    for t in "${TAREAS[@]}"; do
        case $t in
            montar)   echo "$k. Una partición 1 de $T_TAM, $T_FS con la etiqueta $T_ETIQ, montada en $PRACTICA/$T_CARPETA y en"
                      echo "   fstab por UUID." ;;
            swappart) echo "$k. Una partición 2 de 512 MiB, de swap, activa y en fstab por UUID." ;;
            swaparch) echo "$k. Un archivo de swap de $T_SWAPA, $PRACTICA/$T_CARPETA/archivo.swap, activo, seguro y en fstab." ;;
            crecer)   echo "$k. El volumen $T_LV (grupo $T_VG, montado en $PRACTICA/$T_LV) se quedó corto: que mida $T_CRECER,"
                      echo "   y su sistema de archivos también, sin desmontarlo. (La partición 2 está libre.)" ;;
            nuevo)    echo "$k. Un volumen nuevo, $T_NUEVO, de 300 MiB en el grupo $T_VG, xfs, montado en $PRACTICA/$T_NUEVO." ;;
        esac
        k=$(( k + 1 ))
    done
}

_nofail() { awk '{print $4}' <<< "$1" | tr ',' '\n' | grep -qx nofail; }

verificar() {
    local t l f m fs
    for t in "${TAREAS[@]}"; do
        case $t in
            montar)   inciso "la partición 1"; m=$PRACTICA/$T_CARPETA
                      check_eq "mide lo pedido" "$(_bytes "$T_TAM")" "$(lsblk -bdno SIZE "$DISCO1" 2>/dev/null)"
                      check_eq "el tipo" "$T_FS" "$(disco_info "$DISCO1" FSTYPE)"
                      check_eq "la etiqueta" "$T_ETIQ" "$(disco_info "$DISCO1" LABEL)"
                      check_eq "montada donde se pidió" "$DISCO1" "$(findmnt -no SOURCE "$m" 2>/dev/null)"
                      l=$(fstab_de "$m")
                      check_eq "en fstab por UUID" "UUID=$(disco_info "$DISCO1" UUID)" "$(awk '{print $1}' <<< "$l" | tr -d '"')"
                      if _nofail "$l"; then pass "con nofail"; else fail "con nofail" "defaults,nofail" "${l:-sin línea}"; fi ;;
            swappart) inciso "la partición 2"
                      check_eq "es swap" swap "$(disco_info "$DISCO2" FSTYPE)"
                      if swapon --show=NAME --noheadings 2>/dev/null | grep -qx "$DISCO2"; then pass "está activa"; else fail "está activa" "en swapon --show" "no"; fi
                      l=$(awk -v u="$(disco_info "$DISCO2" UUID)" '$0 !~ /^[ \t]*#/ && $3 == "swap" && u != "" && index($1, u) {print; exit}' /etc/fstab)
                      if [ -n "$l" ] && _nofail "$l"; then pass "en fstab por UUID, con nofail"; else fail "en fstab por UUID, con nofail" "UUID=… none swap sw,nofail 0 0" "${l:-no hay}"; fi ;;
            swaparch) inciso "el archivo de swap"; f=$PRACTICA/$T_CARPETA/archivo.swap
                      if swapon --show=NAME --noheadings 2>/dev/null | grep -qx "$f"; then pass "está activo"; else fail "está activo" "en swapon --show" "no"; fi
                      check_eq "mide lo pedido" "$(_bytes "$T_SWAPA")" "$(stat -c %s "$f" 2>/dev/null)"
                      check_eq "seguro: solo root lo lee" 600 "$(stat -c %a "$f" 2>/dev/null)"
                      l=$(awk -v f="$f" '$0 !~ /^[ \t]*#/ && $1 == f && $3 == "swap"' /etc/fstab)
                      if [ -n "$l" ] && _nofail "$l"; then pass "en fstab, con nofail"; else fail "en fstab, con nofail" "ARCHIVO none swap sw,nofail 0 0" "${l:-no hay}"; fi ;;
            crecer)   inciso "el volumen $T_LV"; m=$PRACTICA/$T_LV
                      check_eq "mide lo pedido" "$(_bytes "$T_CRECER")" "$(lsblk -bdno SIZE "/dev/$T_VG/$T_LV" 2>/dev/null)"
                      fs=$(findmnt -bno SIZE "$m" 2>/dev/null)
                      if [ -n "$fs" ] && (( fs > $(_bytes "$T_CRECER") * 9 / 10 )); then pass "el sistema de archivos también creció"; else fail "el sistema de archivos también creció" "casi todo el volumen, en df" "${fs:-sin montar} bytes"; fi
                      check_eq "y sigue montado" "/dev/mapper/$T_VG-$T_LV" "$(findmnt -no SOURCE "$m" 2>/dev/null)" ;;
            nuevo)    inciso "el volumen $T_NUEVO"; m=$PRACTICA/$T_NUEVO
                      check_eq "mide 300 MiB" 314572800 "$(lsblk -bdno SIZE "/dev/$T_VG/$T_NUEVO" 2>/dev/null)"
                      check_eq "es xfs, y está montado ahí" xfs "$(findmnt -no FSTYPE "$m" 2>/dev/null)"
                      l=$(fstab_de "$m")
                      if [ -n "$l" ] && _nofail "$l"; then pass "en fstab, con nofail"; else fail "en fstab, con nofail" "/dev/GRUPO/VOL $m xfs defaults,nofail 0 2" "${l:-no hay}"; fi ;;
        esac
    done
}

_resolver_impl() {
    local roto=$1 t m f
    for t in "${TAREAS[@]}"; do
        case $t in
            montar)   m=$PRACTICA/$T_CARPETA
                      printf 'label: gpt\n,%s\n' "$T_TAM" | sudo sfdisk -q "$DISCO"; sudo udevadm settle
                      if [ "$T_FS" = xfs ]; then sudo mkfs.xfs -q -f -L "$T_ETIQ" "$DISCO1"; else sudo mkfs.ext4 -q -L "$T_ETIQ" "$DISCO1"; fi
                      sudo mkdir -p "$m"
                      if [ "$roto" = montar ]; then echo "$DISCO1 $m $T_FS defaults,nofail 0 2" | sudo tee -a /etc/fstab
                      else echo "UUID=$(sudo blkid -s UUID -o value "$DISCO1") $m $T_FS defaults,nofail 0 2" | sudo tee -a /etc/fstab; fi
                      sudo systemctl daemon-reload; sudo mount "$m" ;;
            swappart) printf ',512M,S\n' | sudo sfdisk -q --no-reread --no-tell-kernel --append "$DISCO"
                      sudo partprobe "$DISCO"; sudo udevadm settle
                      sudo mkswap -q "$DISCO2"; sudo swapon "$DISCO2"
                      [ "$roto" = swappart ] || echo "UUID=$(sudo blkid -s UUID -o value "$DISCO2") none swap sw,nofail 0 0" | sudo tee -a /etc/fstab ;;
            swaparch) f=$PRACTICA/$T_CARPETA/archivo.swap
                      sudo fallocate -l "$T_SWAPA" "$f"
                      [ "$roto" = swaparch ] && sudo chmod 644 "$f" || sudo chmod 600 "$f"
                      sudo mkswap -q "$f"; sudo swapon "$f"
                      echo "$f none swap sw,nofail 0 0" | sudo tee -a /etc/fstab ;;
            crecer)   sudo pvcreate -q "$DISCO2"; sudo vgextend -q "$T_VG" "$DISCO2"
                      if [ "$roto" = crecer ]; then sudo lvextend -q -L "$T_CRECER" "/dev/$T_VG/$T_LV"
                      else sudo lvextend -q -r -L "$T_CRECER" "/dev/$T_VG/$T_LV"; fi ;;
            nuevo)    m=$PRACTICA/$T_NUEVO
                      tiene crecer || { sudo pvcreate -q "$DISCO2"; sudo vgextend -q "$T_VG" "$DISCO2"; }
                      sudo lvcreate -q -n "$T_NUEVO" -L 300M "$T_VG"; sudo mkfs.xfs -q "/dev/$T_VG/$T_NUEVO"; sudo mkdir -p "$m"
                      if [ "$roto" = nuevo ]; then echo "/dev/$T_VG/$T_NUEVO $m xfs defaults 0 2" | sudo tee -a /etc/fstab
                      else echo "/dev/$T_VG/$T_NUEVO $m xfs defaults,nofail 0 2" | sudo tee -a /etc/fstab; fi
                      sudo systemctl daemon-reload; sudo mount "$m" ;;
        esac
    done >/dev/null 2>&1
    sudo systemctl daemon-reload >/dev/null 2>&1
    return 0
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

pista1() {
    echo "Antes de cualquier sfdisk, mkfs o pvcreate: lsblk, y leé dos veces el nombre del disco."
    tiene montar && echo "¿Por qué en fstab conviene el UUID y no /dev/…1? ¿Y qué pasa al arrancar si el disco no está?"
    tiene swappart && echo "¿Cómo agregás una partición sin borrar la 1, con el disco en uso? ¿Y cómo se entera el kernel?"
    tiene swappart && echo "¿Qué va en DÓNDE y TIPO de fstab para una swap?"
    tiene swaparch && echo "¿Quién tiene que poder leer un archivo de swap? Pensá en lo que pasa por la memoria."
    tiene crecer && echo "¿El grupo tiene lugar libre? ¿Y qué opción de lvextend agranda también el sistema de archivos?"
    tiene nuevo && echo "Un volumen nuevo es como una partición: ¿qué tres cosas le hacen falta para quedar en uso al arrancar?"
    return 0
}

pista2() {
    echo "Dónde leer:"
    { tiene montar || tiene swappart || tiene swaparch || tiene nuevo; } && echo "  man fstab → /The fourth field   ·   man mount → /nofail   ·   lsblk -f"
    tiene swappart && echo "  man sfdisk → /--no-tell-kernel   /--append   ·   man partprobe"
    { tiene swappart || tiene swaparch; } && echo "  man swapon → /Files with holes   /-a, --all   ·   man mkswap"
    { tiene crecer || tiene nuevo; } && echo "  man lvextend → /-r, --resizefs   ·   man vgextend   ·   sudo vgs (VFree)"
    return 0
}

pista3() {
    { tiene montar || tiene swappart || tiene swaparch || tiene nuevo; } && { echo "Del manual (man mount):"; echo; man_extracto mount '^ +nofail' '^ +[a-z]' 4; }
    { tiene montar || tiene swappart; } && { echo; echo "Del manual (man fstab):"; echo; man_extracto fstab '^ +LABEL=<label> or UUID=' '^ *$' 4; }
    tiene swaparch && { echo "Del manual (man swapon):"; echo; man_extracto swapon '^ +Files with holes|^NOTES' '^ +Swap over|^ENVIRONMENT' 10; }
    { tiene crecer || tiene nuevo; } && { echo "Del manual (man lvextend, en OPTIONS: -r|--resizefs):"; echo
        # man_opcion no sirve acá: la primera aparición de -r|--resizefs es el resumen de uso
        man_extracto lvextend '^ +Resize +the +fs +using' '^ *$' 6; }
    return 0
}

solucion() {
    local t
    echo "Una solución (hay otras), en tu VM, sobre $DISCO:"
    echo
    for t in "${TAREAS[@]}"; do
        case $t in
            montar)   echo "  printf 'label: gpt\n,$T_TAM\n' | sudo sfdisk $DISCO"
                      echo "  sudo mkfs.$T_FS -L $T_ETIQ $DISCO1 && sudo mkdir -p $PRACTICA/$T_CARPETA"
                      echo "  echo \"UUID=\$(lsblk -no UUID $DISCO1) $PRACTICA/$T_CARPETA $T_FS defaults,nofail 0 2\" | sudo tee -a /etc/fstab"
                      echo "  sudo systemctl daemon-reload && sudo mount -a" ;;
            swappart) echo "  printf ',512M,S\n' | sudo sfdisk --no-reread --no-tell-kernel --append $DISCO   # el disco está en uso"
                      echo "  sudo partprobe $DISCO && sudo mkswap $DISCO2 && sudo swapon $DISCO2"
                      echo "  echo \"UUID=\$(lsblk -no UUID $DISCO2) none swap sw,nofail 0 0\" | sudo tee -a /etc/fstab" ;;
            swaparch) echo "  sudo fallocate -l $T_SWAPA ARCH && sudo chmod 600 ARCH && sudo mkswap ARCH && sudo swapon ARCH"
                      echo "  echo 'ARCH none swap sw,nofail 0 0' | sudo tee -a /etc/fstab     (ARCH: $PRACTICA/$T_CARPETA/archivo.swap)" ;;
            crecer)   echo "  sudo pvcreate $DISCO2 && sudo vgextend $T_VG $DISCO2"
                      echo "  sudo lvextend -r -L $T_CRECER /dev/$T_VG/$T_LV        # -r: el sistema de archivos también" ;;
            nuevo)    echo "  sudo lvcreate -n $T_NUEVO -L 300M $T_VG && sudo mkfs.xfs /dev/$T_VG/$T_NUEVO && sudo mkdir -p $PRACTICA/$T_NUEVO"
                      echo "  echo '/dev/$T_VG/$T_NUEVO $PRACTICA/$T_NUEVO xfs defaults,nofail 0 2' | sudo tee -a /etc/fstab"
                      echo "  sudo systemctl daemon-reload && sudo mount -a" ;;
        esac
    done
    echo
    echo "La trampa: UUID (no /dev/…1) y nofail en fstab; --append para no borrar la tabla (y con el disco"
    echo "en uso, --no-reread --no-tell-kernel y después partprobe); swap en archivo con 600; lvextend"
    echo "sin -r agranda el volumen pero no el sistema de archivos."
}

despues() {
    cat <<EOF
- Disco nuevo: lsblk → sfdisk → mkfs → mkdir → mount → fstab (UUID, nofail) → daemon-reload → mount -a.
- fstab: QUÉ DÓNDE TIPO OPCIONES DUMP PASS. nofail en todo lo que no es el sistema. findmnt --verify.
- swap: partición (tipo S, mkswap, swapon) o archivo (fallocate, chmod 600, mkswap, swapon); none swap en fstab.
- LVM: pvcreate → vgcreate/vgextend → lvcreate -L → mkfs → mount. Agrandar: lvextend -r. XFS no se achica.
Para explorar: lsblk -f, blkid, findmnt --verify, swapon -p, lvs -o +devices, xfs_growfs, resize2fs.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué en fstab conviene UUID=… en vez de /dev/sdb1?
¿Qué pasa al arrancar si un disco de fstab sin nofail no está?
¿Por qué un archivo de swap tiene que ser 600?
¿Qué pasa si agrandás un volumen con lvextend sin -r?
EOF
}
