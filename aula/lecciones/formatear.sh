# Lección del Aula · discos, parte 3 de 3: formatear, mirar adentro y montar (desbloquea "discos")
# Versión 4 (cápsula). Cierra la serie discos → particiones → formatear. Sobre imágenes, sin root.
LECCION_ID=formatear
LECCION_VERSION=4
LECCION_TITULO="Discos 3/3: formatear, mirar adentro sin montar, y montar (fstab y LVM)"
LECCION_ATOMO=discos
LECCION_MINUTOS=25
LECCION_COMANDOS="mkfs.ext4 mkfs.xfs mkfs.vfat mkswap swapon blkid tune2fs e2label dumpe2fs fsck e2fsck debugfs mount umount lvm pvcreate vgcreate lvcreate lvextend pvs vgs lvs"
LECCION_REQUIERE="mkfs.ext4 blkid debugfs"
LECCION_INSTALAR="sudo apt install e2fsprogs"
LECCION_APRENDES='mkfs.ext4 -L: crear el sistema de archivos con su etiqueta; blkid: el UUID y el tipo; tune2fs -L: cambiar la etiqueta sin formatear; debugfs: mirar y escribir adentro sin montar; mount y /etc/fstab por UUID (y LVM, con root)'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: formatear, etiquetar y mirar adentro sin montar"
teoria_1() {
    cat <<'EOF'
Formatear es CREAR un sistema de archivos (borra lo que hubiera: no hay 'deshacer'):

   mkfs.ext4 -L DATOS fs.img       ext4, con etiqueta DATOS (-F: en un archivo, sin preguntar)
   mkfs.xfs · mkfs.vfat            otros (si están instalados: xfsprogs, dosfstools)
   mkswap swap.img                 un área de intercambio (después: swapon, con root)

   En un disco de verdad sería sobre la PARTICIÓN: sudo mkfs.ext4 /dev/sdb1 (¡no /dev/sdb!).

Mirar y ajustar (en tus imágenes, sin root):

   blkid fs.img                    TYPE, LABEL y UUID
   blkid -o value -s UUID fs.img   solo el UUID (para scripts y fstab)
   dumpe2fs -h fs.img              la ficha de un ext4: inodos, tamaño de bloque, UUID, cuándo
                                   se montó por última vez, cada cuánto pide revisión
   tune2fs -L RESPALDO fs.img      cambiar la etiqueta   (e2label fs.img NOMBRE: lo mismo)
   tune2fs -c 30 fs.img            revisar (fsck) cada 30 montajes
   e2fsck -f fs.img                revisar y reparar (¡nunca sobre algo montado!)

debugfs: entrar a un ext4 SIN montarlo (para inspeccionar y rescatar):

   debugfs -R 'ls -l' fs.img                 listar la raíz de adentro
   debugfs -R 'cat nota.txt' fs.img          leer un archivo de adentro
   debugfs -w -R 'write local.txt nota.txt' fs.img    copiar un archivo ADENTRO (-w: escribir)

   Un ext4 recién formateado ya trae lost+found/: ahí deja fsck los pedazos que recupera.

Demo 1: formatear una imagen, su ficha y su contenido con debugfs.
EOF
}

TEORIA_TIT[2]="Montar, fstab y LVM (con root); errores típicos y dónde leerlo"
teoria_2() {
    cat <<'EOF'
Montar pide root:
   sudo mkdir -p /mnt/datos
   sudo mount /dev/sdb1 /mnt/datos          una partición
   sudo mount -o loop fs.img /mnt/datos     una imagen (loop: un dispositivo que lee el archivo)
   sudo umount /mnt/datos                   ('target is busy': alguien está adentro)

Para que se monte en CADA arranque, una línea en /etc/fstab con seis campos:
   UUID=9cd6…-fcc7ec8df63b  /srv/datos  ext4  defaults  0  2
   qué (por UUID) · dónde · tipo · opciones · dump (0) · orden de fsck (1 la raíz, 2 el
   resto, 0 nunca)
   sudo mount -a   monta lo que falte de fstab: PROBALO antes de reiniciar (un error en
   fstab puede dejar la máquina sin arrancar; nofail: si falta ese disco, arrancar igual)

LVM (el examen lo pide): una capa para juntar discos y agrandar volúmenes.
   PV (físico): sudo pvcreate /dev/sdb1 · VG (grupo): sudo vgcreate datos /dev/sdb1
   LV (lógico): sudo lvcreate -n web -L 5G datos  → /dev/datos/web, que se formatea
   agrandar en caliente: sudo lvextend -r -L +2G /dev/datos/web   ·   mirar: pvs vgs lvs
   Demo 2: lo que diría el simulador con un mount.

Errores típicos:
  ✘ mkfs.ext4 /dev/sdb (el disco entero): pisó la tabla de particiones  → /dev/sdb1
  ✘ el disco era /dev/sdb y después es /dev/sdc                       → UUID en fstab
  ✘ df dice 100% y du no suma tanto: un borrado sigue abierto           → lsof +L1
  ✘ 'No space left on device' con espacio libre: no quedan inodos       → df -i
  ✘ du -sh * | sort -n   ordena mal (2G antes que 900M)                 → sort -h

Machete:
  lsblk -f · findmnt · blkid · df -h · df -i · du -sh X/* | sort -h
  truncate -s 64M x.img · printf 'label: gpt\n,20M\n,\n' | sfdisk x.img · sfdisk -l x.img
  mkfs.ext4 -L ETIQ x · dumpe2fs -h x · tune2fs -L ETIQ x · debugfs -w -R 'write …' x

Dónde leerlo:

  man lsblk · man sfdisk → /INPUT FORMATS · man mkfs.ext4 → /-L · man tune2fs → /-L
  man debugfs → /write · man mount → /-o · man 5 fstab · man lvm

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    local c t
    for c in "docs:120" "fotos:350" "videos:900" "musica:500"; do
        mkdir -p "datos/${c%%:*}"
        for t in 1 2 3; do head -c $(( ${c#*:} * 1024 / 3 )) /dev/zero > "datos/${c%%:*}/archivo$t"; done
    done
    printf 'nota guardada adentro de una imagen\n' > nota.txt
}

_dk() { sfdisk -J "$1" 2>/dev/null; }

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="formatear una imagen, su ficha, y su contenido con debugfs"
DEMO_UNO[1]=1
DEMO_CMD[1]='truncate -s 16M demo-fs.img
mkfs.ext4 -q -F -L PRUEBA demo-fs.img
blkid demo-fs.img
dumpe2fs -h demo-fs.img 2>/dev/null | grep -E "^(Filesystem volume name|Inode count|Block size)"
debugfs -R "ls -l" demo-fs.img 2>/dev/null'
DEMO_TXT[1]="mkfs.ext4 creó un sistema de archivos adentro del archivo. blkid lo reconoce: TYPE ext4,
LABEL PRUEBA y un UUID nuevo. dumpe2fs muestra la ficha (cuántos inodos, tamaño de bloque).
debugfs listó la raíz SIN montar: ., .. y lost+found."

DEMO_TIT[2]="lo que diría el simulador con un mount"
DEMO_UNO[2]=1
DEMO_CMD[2]='printf "sudo mkdir -p /mnt/prueba\nsudo mount -o loop demo-fs.img /mnt/prueba\n" > montar-demo.sh
cat montar-demo.sh
mount() { echo "  mount recibió: $*"; }; mkdir() { echo "  mkdir recibió: $*"; }; sudo() { "$@"; }; source montar-demo.sh'
DEMO_TXT[2]="Con mount, mkdir y sudo reemplazados por grabadoras, no se montó nada: solo se anotaron
los argumentos. Así revisa el Aula el último paso. Con root de verdad, eso dejaría el
contenido de la imagen visible en /mnt/prueba."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TXT[1]="Creá fs.img de 32 MiB y formatealo como ext4 con la etiqueta DATOS."
PASO_AYUDA[1]="Primero el archivo (con truncate, como en la parte 2), después mkfs del tipo pedido, con la opción de
etiqueta."
PASO_AYUDA2[1]="mkfs.ext4 -L ETIQUETA ARCHIVO crea el sistema de archivos. Sobre un archivo pregunta si
estás seguro: -F no pregunta, -q no muestra el detalle.
truncate -s 32M fs.img && mkfs.ext4 -q -F -L DATOS fs.img"
PASO_SOL[1]='truncate -s 32M fs.img && mkfs.ext4 -q -F -L DATOS fs.img'
PASO_OK[1]="fs.img es ahora un ext4: blkid fs.img lo muestra con TYPE, LABEL y un UUID nuevo.
En un disco de verdad sería sudo mkfs.ext4 -L DATOS /dev/sdb1 (la PARTICIÓN).
Formatear borra lo que hubiera: no hay deshacer."
verificar_1() {
    check_eq "fs.img es ext4" ext4 "$(blkid -o value -s TYPE fs.img 2>/dev/null)"
    check_eq "con la etiqueta DATOS" DATOS "$(blkid -o value -s LABEL fs.img 2>/dev/null)"
}

PASO_TXT[2]="Cambiale la etiqueta a fs.img: que ahora se llame RESPALDO (sin formatear de nuevo)."
PASO_AYUDA[2]="tune2fs ajusta un ext4 ya creado."
PASO_AYUDA2[2]="tune2fs -L NUEVA fs.img cambia la etiqueta sin tocar los datos. e2label fs.img NUEVA hace
lo mismo."
PASO_SOL[2]='tune2fs -L RESPALDO fs.img >/dev/null 2>&1'
PASO_OK[2]="La etiqueta ahora es RESPALDO, y el UUID es el mismo de antes: tune2fs no formatea.
Con etiqueta, en fstab se puede poner LABEL=RESPALDO en vez del UUID (más legible, pero
tiene que ser única)."
verificar_2() { check_eq "la etiqueta de fs.img es RESPALDO" RESPALDO "$(blkid -o value -s LABEL fs.img 2>/dev/null)"; }

PASO_TXT[3]="Copiá nota.txt ADENTRO de fs.img (a su raíz, con el mismo nombre) sin montarlo."
PASO_AYUDA[3]="debugfs entra a un ext4 sin montarlo; para escribir hay que abrirlo con -w."
PASO_AYUDA2[3]="debugfs -w -R 'write ORIGEN DESTINO' fs.img copia un archivo tuyo adentro de la imagen.
Para comprobarlo: debugfs -R 'cat nota.txt' fs.img"
PASO_SOL[3]="debugfs -w -R 'write nota.txt nota.txt' fs.img >/dev/null 2>&1"
PASO_OK[3]="nota.txt está adentro de fs.img: debugfs -R 'ls -l' fs.img la muestra, y montada se vería
en la raíz.
debugfs sirve para rescatar archivos de un ext4 que no monta (cat, dump) y para
inspeccionarlo. Escribir con -w en algo montado lo corrompe: solo con imágenes sueltas."
verificar_3() { check_eq "fs.img tiene nota.txt adentro" "nota guardada adentro de una imagen" "$(debugfs -R 'cat nota.txt' fs.img 2>/dev/null)"; }

PASO_TXT[4]="Escribí en fstab.txt la línea de /etc/fstab que montaría fs.img (por su UUID) en
/srv/datos, como ext4, con las opciones por defecto, sin dump y revisado después de /."
PASO_AYUDA[4]="Seis campos: QUÉ (UUID=…), DÓNDE, TIPO, OPCIONES, DUMP y PASO."
PASO_AYUDA2[4]="El UUID: blkid -o value -s UUID fs.img. Opciones por defecto: defaults. Dump: 0. El paso
de fsck: 1 es para /, 2 para el resto. Algo así:
echo \"UUID=\$(blkid -o value -s UUID fs.img) /srv/datos ext4 defaults 0 2\" > fstab.txt"
PASO_SOL[4]='echo "UUID=$(blkid -o value -s UUID fs.img) /srv/datos ext4 defaults 0 2" > fstab.txt'
PASO_OK[4]="Esa línea en /etc/fstab montaría la imagen (si fuera un disco) en cada arranque.
Con UUID no importa si mañana el disco aparece como sdb o sdc.
Antes de reiniciar: sudo mount -a. Si da error, se arregla ahora, no con la máquina sin
arrancar. Para discos que pueden faltar, agregá nofail."
verificar_4() {
    [ -f fstab.txt ] || { fail "existe fstab.txt" "la línea" "no existe"; return; }
    local -a c; read -r -a c < <(grep -v '^[[:space:]]*#' fstab.txt | grep . | head -n1)
    check_eq "QUÉ: el UUID de fs.img" "UUID=$(blkid -o value -s UUID fs.img 2>/dev/null)" "${c[0]-}"
    check_eq "DÓNDE: /srv/datos" /srv/datos "${c[1]-}"
    check_eq "TIPO: ext4" ext4 "${c[2]-}"
    check_eq "OPCIONES: por defecto" defaults "${c[3]-}"
    check_eq "dump y paso: 0 2" "0 2" "${c[4]-} ${c[5]-}"
}

PASO_TXT[5]="Para el día que tengas root: escribí en montar.sh (con sudo) los comandos para crear
/mnt/datos y montar ahí fs.img. (Se revisa simulado.)"
PASO_AYUDA[5]="mkdir para el punto de montaje, y mount con la imagen y la carpeta."
PASO_AYUDA2[5]="El punto de montaje es una carpeta común: mkdir -p. Una imagen se monta con un
dispositivo loop: mount -o loop IMAGEN PUNTO (mount lo arma solo si le das un archivo).
sudo mkdir -p /mnt/datos  /  sudo mount -o loop fs.img /mnt/datos"
PASO_SOL[5]="printf 'sudo mkdir -p /mnt/datos\nsudo mount -o loop fs.img /mnt/datos\n' > montar.sh"
PASO_OK[5]="Con root, el contenido de fs.img (lost+found y tu nota) aparecería en /mnt/datos.
findmnt /mnt/datos lo mostraría montado desde /dev/loopN.
Para desmontar: sudo umount /mnt/datos (y si dice busy: cd / primero)."
verificar_5() {
    [ -f montar.sh ] || { fail "existe montar.sh" "el script" "no existe"; return; }
    local c r ok=0 mk=0
    while IFS=$'\t' read -r c r; do
        case $c in
            mkdir) [[ $'\t'"$r"$'\t' == *$'\t'/mnt/datos$'\t'* ]] && mk=1 ;;
            mount) leer_opciones "$r" "otTLU" "options types label uuid"
                   [ "${POS[0]-}" = fs.img ] || [ "${POS[0]-}" = ./fs.img ] || [[ ${POS[0]-} == */fs.img ]] && [ "${POS[1]-}" = /mnt/datos ] && ok=1 ;;
        esac
    done < <(simular montar.sh mount mkdir)
    [ $mk = 1 ] && pass "crea /mnt/datos" || fail "crea /mnt/datos" "mkdir -p /mnt/datos" "no está"
    [ $ok = 1 ] && pass "monta fs.img en /mnt/datos" || fail "monta fs.img en /mnt/datos" "mount [-o loop] fs.img /mnt/datos" "no está"
}

cierre() {
    cat <<'EOF'
  1. ¿Qué crea mkfs.ext4? ¿Por qué no se formatea el disco entero (/dev/sdb)?
  2. ¿Por qué fstab usa el UUID y no /dev/sdb1?
  3. ¿Para qué sirve mount -a antes de reiniciar?
EOF
}
