# Átomo: discos sobre imágenes (qué carpeta pesa más, crear una imagen, particionar, formatear,
# leer adentro sin montar, una línea de fstab y un mount simulado). Spoiler: contiene la solución.

ATOMO_ID="discos"
ATOMO_TITULO="Discos: particiones, sistemas de archivos y montaje"
ATOMO_ACTO="IV"
ATOMO_COMANDOS="du truncate sfdisk mkfs.ext4 blkid debugfs mount"
ATOMO_TIEMPO_BASE=480
ATOMO_REQUIERE="sfdisk mkfs.ext4 blkid debugfs jq"
ATOMO_INSTALAR="sudo apt install util-linux e2fsprogs jq"

_CARPETAS=(fotos videos docs musica juegos respaldos logs correo)
_ETIQ=(DATOS RESPALDO WEB LOGS MEDIOS ARCHIVO)
_PUNTOS=(/srv/datos /srv/web /mnt/respaldo /var/lib/medios /data)

plan() {
    local -a pool=() c
    case $NIVEL in
        0) TAREAS=(imagen) ;;
        1) TAREAS=(pesada particionar) ;;
        2) TAREAS=(formatear leer fstab) ;;
        *) pool=(pesada imagen particionar formatear leer fstab montar); tomar pool 3 TAREAS ;;
    esac
    ordenar_tareas pesada imagen particionar formatear leer fstab montar
    # pesada: 4 carpetas con tamaños distintos (KB); desde el nivel 2, la más pesada es oculta
    tomar _CARPETAS 4 c; T_CARP=("${c[@]}"); T_KB=()
    local i; for i in 0 1 2 3; do rnd_entre 2 30; T_KB+=($(( R * 20 ))); done
    rnd 4; T_MAX=$R; T_KB[T_MAX]=$(( 700 + T_KB[T_MAX] ))
    T_OCULTA=$(( NIVEL >= 2 ? 1 : 0 ))
    (( T_OCULTA )) && T_CARP[T_MAX]=".${T_CARP[T_MAX]}"
    # imagen
    elegir 16 24 32 48 64 96 128; T_MIB=$E; elegir respaldo vm prueba usb; T_IMG="$E.img"
    # particionar: tabla y tamaños (la última, el resto)
    elegir gpt dos; T_TABLA=$E
    rnd_entre 2 3; T_NPART=$R; T_PSIZ=()
    for (( i = 1; i < T_NPART; i++ )); do elegir 8 10 12 16 20; T_PSIZ+=("$E"); done
    # formatear
    elegir "${_ETIQ[@]}"; T_ETIQ=$E
    # leer: una clave adentro de una imagen
    rnd 900000; T_CLAVE="bloque-$(( R + 100000 ))"; elegir docs notas cofre; T_SUB=$E
    # fstab
    elegir "${_PUNTOS[@]}"; T_PUNTO=$E
    elegir defaults ro nofail; T_OPC=$E
    elegir 2 0; T_PASO=$E
    # montar
    elegir "${_PUNTOS[@]}"; T_MPUNTO=$E
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · más pesada ${T_CARP[T_MAX]} · imagen $T_IMG $T_MIB MiB · tabla $T_TABLA ${T_PSIZ[*]} + resto · etiqueta $T_ETIQ · clave en $T_SUB/ · fstab $T_PUNTO $T_OPC $T_PASO · montar en $T_MPUNTO"
}

_opc_txt() {
    case $1 in
        defaults) echo "con las opciones por defecto" ;;
        ro)       echo "de solo lectura" ;;
        nofail)   echo "con las opciones por defecto, y que si falta no frene el arranque" ;;
    esac
}
_paso_txt() { [ "$1" = 2 ] && echo "revisado al arrancar, después de /" || echo "sin revisión al arrancar"; }

generar() {
    local i k
    if tiene pesada; then
        for i in 0 1 2 3; do
            mkdir -p "arbol/${T_CARP[i]}"
            for k in 1 2; do head -c $(( T_KB[i] * 512 )) /dev/zero > "arbol/${T_CARP[i]}/parte$k"; done
        done
    fi
    tiene particionar && truncate -s 64M disco.img
    tiene formatear && truncate -s 32M nuevo.img
    if tiene leer; then
        local d; d=$(mktemp -d)
        mkdir -p "$d/$T_SUB" "$d/otros"
        printf '%s\n' "$T_CLAVE" > "$d/$T_SUB/secreto.txt"
        printf 'nada por acá\n' > "$d/otros/leeme.txt"
        truncate -s 16M baul.img && mkfs.ext4 -q -F -d "$d" baul.img >/dev/null 2>&1
        rm -rf "$d"
    fi
    if tiene fstab; then truncate -s 16M datos.img && mkfs.ext4 -q -F datos.img >/dev/null 2>&1; fi
    return 0
}

consigna() {
    local t k=1 p
    for t in "${TAREAS[@]}"; do
        case $t in
            pesada)     echo "$k. ¿Qué carpeta de arbol/ ocupa más lugar$( (( T_OCULTA )) && echo " (contando también las ocultas)")? Escribí su nombre en pesada.txt." ;;
            imagen)     echo "$k. Creá el archivo de imagen $T_IMG de exactamente $T_MIB MiB." ;;
            particionar) p=""; for k2 in "${T_PSIZ[@]}"; do p+="una de $k2 MiB, "; done
                        echo "$k. Escribile a disco.img una tabla de particiones $( [ "$T_TABLA" = gpt ] && echo GPT || echo "MBR (dos)") con $T_NPART particiones:"
                        echo "   ${p}y la última con todo el resto." ;;
            formatear)  echo "$k. Formateá nuevo.img como ext4, con la etiqueta $T_ETIQ." ;;
            leer)       echo "$k. baul.img es un ext4. Adentro, en $T_SUB/, hay un secreto.txt. Sin montarlo, copiá su contenido"
                        echo "   a secreto.txt (en la sala)." ;;
            fstab)      echo "$k. Escribí en fstab.txt la línea de /etc/fstab que montaría datos.img (por su UUID) en $T_PUNTO,"
                        echo "   como ext4, $(_opc_txt "$T_OPC"), sin dump y $(_paso_txt "$T_PASO")." ;;
            montar)     echo "$k. Escribí en montar.sh (con sudo) el comando que montaría baul.img en $T_MPUNTO, de SOLO LECTURA."
                        echo "   (Se revisa simulado.)" ;;
        esac
        k=$(( k + 1 ))
    done
}

_leer() { [ -f "$1" ] && head -n1 "$1" | tr -d '\r' | sed 's/^[[:space:]]*//; s/[[:space:]]*$//'; }

verificar() {
    local t j r i c ok
    for t in "${TAREAS[@]}"; do
        case $t in
            pesada)     inciso "pesada.txt"; r=$(_leer pesada.txt); r=${r%/}; check_eq "pesada.txt tiene la carpeta más pesada" "${T_CARP[T_MAX]}" "${r##*/}" ;;
            imagen)     inciso "$T_IMG"; check_eq "$T_IMG mide $T_MIB MiB" $(( T_MIB * 1048576 )) "$(stat -c %s "$T_IMG" 2>/dev/null)" ;;
            particionar) inciso "disco.img"
                        j=$(sfdisk -J disco.img 2>/dev/null)
                        check_eq "la tabla es la pedida" "$T_TABLA" "$(jq -r '.partitiontable.label // empty' <<< "$j" 2>/dev/null)"
                        check_eq "tiene $T_NPART particiones" "$T_NPART" "$(jq -r '.partitiontable.partitions | length' <<< "$j" 2>/dev/null)"
                        ok=0
                        for i in "${!T_PSIZ[@]}"; do
                            [ "$(jq -r ".partitiontable.partitions[$i].size // empty" <<< "$j" 2>/dev/null)" = $(( T_PSIZ[i] * 2048 )) ] && ok=$(( ok + 1 ))
                        done
                        check_eq "las particiones con tamaño fijo miden lo pedido" "${#T_PSIZ[@]} de ${#T_PSIZ[@]}" "$ok de ${#T_PSIZ[@]}"
                        r=$(jq -r '.partitiontable.partitions[-1] | (.start + .size)' <<< "$j" 2>/dev/null)
                        if [ -n "$r" ] && (( r >= 131072 - 2048 )); then pass "la última llega hasta el final"; else fail "la última llega hasta el final" "hasta el final del disco" "${r:-sin particiones}"; fi ;;
            formatear)  inciso "nuevo.img"
                        check_eq "nuevo.img es ext4" ext4 "$(blkid -o value -s TYPE nuevo.img 2>/dev/null)"
                        check_eq "con la etiqueta pedida" "$T_ETIQ" "$(blkid -o value -s LABEL nuevo.img 2>/dev/null)" ;;
            leer)       inciso "secreto.txt"; check_eq "secreto.txt tiene lo que había adentro" "$T_CLAVE" "$(_leer secreto.txt)"
                        check_eq "baul.img no se tocó" "$T_CLAVE" "$(debugfs -R "cat $T_SUB/secreto.txt" baul.img 2>/dev/null)" ;;
            fstab)      inciso "fstab.txt"
                        [ -f fstab.txt ] || { fail "fstab.txt tiene la línea" "un archivo" "no existe"; continue; }
                        local -a f; read -r -a f < <(grep -v '^[[:space:]]*#' fstab.txt | grep . | head -n1)
                        check_eq "QUÉ: el UUID de datos.img" "UUID=$(blkid -o value -s UUID datos.img 2>/dev/null)" "${f[0]-}"
                        check_eq "DÓNDE: el punto pedido" "$T_PUNTO" "${f[1]-}"
                        check_eq "TIPO: ext4" ext4 "${f[2]-}"
                        r=",${f[3]-},"
                        case $T_OPC in
                            defaults) [ "${f[3]-}" = defaults ] && pass "OPCIONES: las pedidas" || fail "OPCIONES: las pedidas" "las de por defecto" "${f[3]-vacío}" ;;
                            ro)       [[ $r == *,ro,* ]] && pass "OPCIONES: las pedidas" || fail "OPCIONES: las pedidas" "solo lectura" "${f[3]-vacío}" ;;
                            nofail)   [[ $r == *,nofail,* && $r == *,defaults,* ]] && pass "OPCIONES: las pedidas" || fail "OPCIONES: las pedidas" "por defecto, y que no frene el arranque" "${f[3]-vacío}" ;;
                        esac
                        check_eq "dump y paso" "0 $T_PASO" "${f[4]-} ${f[5]-}" ;;
            montar)     inciso "montar.sh"
                        ok=0
                        while IFS=$'\t' read -r c r; do
                            [ "$c" = mount ] || continue
                            leer_opciones "$r" "otTLU" "options types label uuid"
                            [[ ${POS[0]-} == *baul.img ]] && [ "${POS[1]-}" = "$T_MPUNTO" ] || continue
                            [[ ,${OPT[o]-${OPT[options]-}}, == *,ro,* || -n ${OPT[r]-}${OPT[read-only]-} ]] && ok=1 || ok=2
                        done < <(simular montar.sh mount)
                        case $ok in
                            1) pass "monta baul.img en $T_MPUNTO, de solo lectura" ;;
                            2) fail "monta baul.img en $T_MPUNTO, de solo lectura" "la opción de solo lectura" "se monta, pero con escritura" ;;
                            *) fail "monta baul.img en $T_MPUNTO, de solo lectura" "mount … baul.img $T_MPUNTO" "no está" ;;
                        esac ;;
        esac
    done
}

_resolver_impl() {
    local roto=$1 t s
    for t in "${TAREAS[@]}"; do
        case $t in
            pesada)     if [ "$roto" = pesada ]; then du -s arbol/* | sort -n | tail -1 | awk '{print $2}' | xargs basename > pesada.txt
                        else du -s arbol/* arbol/.[!.]* 2>/dev/null | sort -n | tail -1 | awk '{print $2}' | xargs basename > pesada.txt; fi
                        [ "$roto" = pesada ] && [ "$(cat pesada.txt)" = "${T_CARP[T_MAX]}" ] && echo "${T_CARP[$(( (T_MAX + 1) % 4 ))]}" > pesada.txt ;;
            imagen)     if [ "$roto" = imagen ]; then truncate -s "${T_MIB}MB" "$T_IMG"; else truncate -s "${T_MIB}M" "$T_IMG"; fi ;;
            particionar) s="label: $T_TABLA"$'\n'
                        for p in "${T_PSIZ[@]}"; do s+=",${p}M"$'\n'; done
                        [ "$roto" = particionar ] && s+=",10M"$'\n' || s+=","$'\n'
                        printf '%s' "$s" | sfdisk -q disco.img >/dev/null 2>&1 ;;
            formatear)  if [ "$roto" = formatear ]; then mkfs.ext4 -q -F nuevo.img >/dev/null 2>&1
                        else mkfs.ext4 -q -F -L "$T_ETIQ" nuevo.img >/dev/null 2>&1; fi ;;
            leer)       if [ "$roto" = leer ]; then debugfs -R "cat otros/leeme.txt" baul.img 2>/dev/null > secreto.txt
                        else debugfs -R "cat $T_SUB/secreto.txt" baul.img 2>/dev/null > secreto.txt; fi ;;
            fstab)      case $T_OPC in nofail) s=defaults,nofail ;; *) s=$T_OPC ;; esac
                        [ "$roto" = fstab ] && s=rw
                        echo "UUID=$(blkid -o value -s UUID datos.img) $T_PUNTO ext4 $s 0 $T_PASO" > fstab.txt ;;
            montar)     if [ "$roto" = montar ]; then echo "sudo mount -o loop baul.img $T_MPUNTO" > montar.sh
                        else echo "sudo mount -o loop,ro baul.img $T_MPUNTO" > montar.sh; fi ;;
        esac
    done
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

pista1() {
    echo "Un archivo de imagen es un disco de juguete: se particiona, se formatea y se lee como uno de verdad."
    tiene pesada && echo "¿Qué comando suma lo que ocupa cada carpeta? ¿Tu comodín ve las que empiezan con punto?"
    tiene imagen && echo "¿Qué comando deja un archivo de un tamaño exacto? ¿M y MB son lo mismo?"
    tiene particionar && echo "¿Qué herramienta escribe una tabla de particiones a partir de un guion? ¿Cómo se dice 'hasta el final'?"
    tiene formatear && echo "¿Qué comando crea un ext4, y qué opción le pone nombre?"
    tiene leer && echo "¿Hay forma de entrar a un ext4 sin montarlo?"
    tiene fstab && echo "¿Cuáles son los seis campos de una línea de fstab, y de dónde sacás el UUID?"
    tiene montar && echo "¿Cómo se le pasan opciones a mount, y cuál es la de solo lectura?"
    return 0
}

pista2() {
    echo "Dónde leer:"
    tiene pesada && echo "  man du → /-s, --summarize   (y la lección de comodines: los ocultos)"
    tiene imagen && echo "  man truncate → /-s   (SIZE: K, M, G son potencias de 1024; KB, MB, de 1000)"
    tiene particionar && echo "  man sfdisk → /INPUT FORMATS   y   /label"
    tiene formatear && echo "  man mkfs.ext4 → /-L new-volume-label"
    tiene leer && echo "  man debugfs → /cat filespec"
    tiene fstab && echo "  man 5 fstab → /The first field   ·   man blkid → /-s"
    tiene montar && echo "  man mount → /-o, --options   y   /ro"
    return 0
}

pista3() {
    echo "Del manual:"
    echo
    tiene pesada && man_opcion du -s 4
    tiene imagen && man_opcion truncate -s 6
    tiene particionar && man_extracto sfdisk '^INPUT FORMATS' '^ +Unnamed-fields format' 22
    tiene formatear && man_extracto mkfs.ext4 '^ +-L new-volume-label' '^ +-m reserved' 6
    tiene leer && man_extracto debugfs '^ +cat filespec' '^ +cd filespec' 4
    tiene fstab && man_extracto fstab.5 '^ +The first field' '^ +The second field' 16
    tiene montar && man_extracto mount '^ +-o, --options' '^ +-O, --test-opts' 10
    return 0
}

solucion() {
    echo "Una solución (hay otras):"
    echo
    local t p s
    for t in "${TAREAS[@]}"; do
        case $t in
            pesada)     echo "  du -s arbol/* arbol/.[!.]* | sort -n | tail -1      # $( (( T_OCULTA )) && echo "arbol/* no ve las ocultas" || echo "la última es la más pesada")" ;;
            imagen)     echo "  truncate -s ${T_MIB}M $T_IMG       # M = MiB (1024²); MB serían 1000²" ;;
            particionar) s="label: $T_TABLA\\n"; for p in "${T_PSIZ[@]}"; do s+=",${p}M\\n"; done; s+=",\\n"
                        echo "  printf '$s' | sfdisk disco.img" ;;
            formatear)  echo "  mkfs.ext4 -F -L $T_ETIQ nuevo.img" ;;
            leer)       echo "  debugfs -R 'cat $T_SUB/secreto.txt' baul.img > secreto.txt" ;;
            fstab)      case $T_OPC in nofail) s=defaults,nofail ;; *) s=$T_OPC ;; esac
                        echo "  echo \"UUID=\$(blkid -o value -s UUID datos.img) $T_PUNTO ext4 $s 0 $T_PASO\" > fstab.txt" ;;
            montar)     echo "  echo 'sudo mount -o loop,ro baul.img $T_MPUNTO' > montar.sh" ;;
        esac
    done
    echo
    echo "La trampa: los comodines no ven lo oculto; M no es MB; fstab tiene seis campos y el paso 1 es solo para /."
}

despues() {
    cat <<EOF
- Capas: dispositivo (/dev/sdb) → particiones (sdb1, en una tabla GPT o dos) → sistema de archivos
  (ext4, xfs, swap) → punto de montaje (una carpeta del único árbol).
- lsblk [-f] · findmnt · df -h / -i (espacio, inodos) · du -sh X/* | sort -h (quién ocupa).
- truncate -s 64M x.img · printf 'label: gpt\\n,20M\\n,\\n' | sfdisk x.img · sfdisk -l / -d / -J.
- mkfs.ext4 -L · blkid -o value -s UUID · tune2fs -L · dumpe2fs -h · debugfs -R 'ls / cat / write'.
- Con root: mount [-o loop,ro] · umount · /etc/fstab (UUID PUNTO TIPO OPC 0 PASO) · mount -a · LVM.
Para explorar: sfdisk -d (respaldo de la tabla), mkfs.ext4 -d (formatear con contenido), e2fsck -f.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué /etc/fstab usa el UUID y no /dev/sdb1?
¿Qué diferencia hay entre df y du?
¿Por qué la primera partición no empieza en el sector 0?
¿Qué pasa si formateás /dev/sdb en vez de /dev/sdb1?
EOF
}
