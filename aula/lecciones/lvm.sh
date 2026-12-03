# Lección del Aula · almacenamiento, parte 3 de 3: LVM (volúmenes físicos, grupos y lógicos, y
# agrandar en caliente) (desbloquea "almacenamiento"). Versión 4 (cápsula). Cierra la serie montar →
# swap → lvm. En tu VM, con sudo, sobre el disco de práctica; preparar lo deja como al final de la
# parte 2 (sdb1 en /mnt/practica/datos y sdb2 de swap, los dos en fstab).
LECCION_ID=lvm
LECCION_VERSION=4
LECCION_DISCO=1
LECCION_TITULO="Almacenamiento 3/3: LVM (volúmenes, grupos, y agrandar sin desmontar)"
LECCION_ATOMO=almacenamiento
LECCION_MINUTOS=25
LECCION_COMANDOS="pvcreate vgcreate vgextend lvcreate lvextend lvreduce pvs vgs lvs mkfs.xfs xfs_growfs resize2fs dmsetup"
LECCION_REQUIERE="lsblk sfdisk pvcreate mkfs.xfs"
LECCION_INSTALAR="agregá un disco de práctica a la VM (README, sección 2.8) y elegilo con: aula disco /dev/sdX"
LECCION_APRENDES='LVM: particiones (PV) que se juntan en un grupo (VG) del que se cortan volúmenes (LV) a medida; pvcreate, vgcreate y lvcreate -L; el volumen es /dev/GRUPO/VOLUMEN: se formatea y se monta como una partición; agrandar en caliente: vgextend con otro PV y lvextend -r; XFS se agranda, pero no se achica'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: ladrillos (PV), una pila (VG) y porciones a medida (LV)"
teoria_1() {
    cat <<'EOF'
Repaso de la parte 2: la partición 2 es swap (en fstab, por UUID). La 1, ext4 en
/mnt/practica/datos. Una partición tiene un tamaño fijo: agrandarla es un problema.

LVM (Logical Volume Manager) pone una capa en el medio:

   PV  volumen físico   una partición (o un disco) entregada a LVM          pvcreate
   VG  grupo            la suma de uno o más PV: una pila de espacio        vgcreate
   LV  volumen lógico   una porción del grupo, del tamaño que quieras:      lvcreate
                        se formatea y se monta como si fuera una partición

   sdb3 (1G) ─┐
              ├── VG practica (2G) ──┬── LV datos  (500M)  → /dev/practica/datos
   sdb4 (1G) ─┘                      └── libre (1,5G): para agrandar o crear otros

Así está tu sistema (lsblk: sda3 es un PV, ubuntu-vg el grupo y ubuntu-lv el /).

   printf ',1G,V\n' | sudo sfdisk --no-reread --no-tell-kernel --append /dev/sdb
   sudo partprobe /dev/sdb         como en la swap (el disco está en uso); tipo LVM (V)
   sudo pvcreate /dev/sdb3                            entregarla a LVM
   sudo vgcreate practica /dev/sdb3                   un grupo con ese PV
   sudo lvcreate -n datos -L 500M practica            un volumen de 500 MiB
   sudo mkfs.xfs /dev/practica/datos                  formatearlo (como una partición)

   sudo pvs · sudo vgs · sudo lvs       el resumen de cada capa (VFree: lo libre del grupo)
   lsblk                                el árbol: la partición, y adentro el volumen

Demo 1: el LVM de tu sistema, por capas.
EOF
}

TEORIA_TIT[2]="Agrandar sin desmontar: vgextend y lvextend -r"
teoria_2() {
    cat <<'EOF'
La gracia de LVM: cuando un volumen se llena, se agranda EN CALIENTE (montado, en uso).

   1. ¿hay lugar en el grupo?     sudo vgs   (columna VFree)
   2. si no, sumarle un PV        sudo pvcreate /dev/sdb4 && sudo vgextend practica /dev/sdb4
   3. agrandar el volumen Y su sistema de archivos, en un solo paso:
                                  sudo lvextend -r -L 1.5G /dev/practica/datos
                                  (-L 1.5G: que quede de 1,5 GiB; -L +500M: 500 MiB más;
                                   -l +100%FREE: todo lo libre del grupo)

   -r (--resizefs) agranda también el sistema de archivos (xfs_growfs o resize2fs, según
   cuál sea). Sin -r, el VOLUMEN crece pero el sistema de archivos sigue del tamaño viejo:
   df -h no cambia, y el espacio nuevo no se puede usar.

¿Y achicar? ext4 se puede achicar (desmontado, con cuidado); XFS NO se achica nunca. Por eso
en LVM se empieza chico y se agranda cuando hace falta: agrandar es fácil, achicar no.

En fstab, un volumen se nombra por su ruta (/dev/GRUPO/VOLUMEN o /dev/mapper/GRUPO-VOLUMEN):
el nombre lo elegiste vos y no cambia aunque cambien los discos de abajo.

   /dev/practica/datos  /mnt/practica/lvm  xfs  defaults,nofail  0 2

Demo 2: por dentro, el mapeo de un volumen (device-mapper).
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ lvextend sin -r
    El volumen creció, el sistema de archivos no (df igual).   → lvextend -r, o xfs_growfs
  ✘ "Insufficient free space" al agrandar
    El grupo no tiene lugar.   → vgs (VFree), y vgextend con otro PV
  ✘ vgextend con una partición que no es PV
    → pvcreate antes (o vgextend lo hace solo, según la versión: mirá lo que dice)
  ✘ querer achicar un XFS
    No se puede.   → empezar chico; si hace falta, otro volumen y copiar
  ✘ pvcreate sobre la partición equivocada
    Borra lo que tenía.   → lsblk -f antes, y leé el nombre

Machete:

  printf ',TAMAÑO,V\n' | sudo sfdisk --no-reread --no-tell-kernel --append DISCO
  sudo partprobe DISCO
  sudo pvcreate PART · sudo vgcreate GRUPO PART… · sudo vgextend GRUPO PART
  sudo lvcreate -n NOMBRE -L TAMAÑO GRUPO · sudo lvextend -r -L TAMAÑO|+TAMAÑO /dev/GRUPO/NOMBRE
  sudo pvs · sudo vgs · sudo lvs · lsblk · df -h CARPETA
  fstab: /dev/GRUPO/NOMBRE CARPETA xfs defaults,nofail 0 2

Dónde leerlo:

  man lvm (el panorama) · man lvcreate → /-L, --size · man lvextend → /-r, --resizefs
  man vgextend · man xfs_growfs
EOF
}

preparar() {
    disco_limpiar >/dev/null 2>&1 || return 1
    { disco_armar_datos && disco_armar_swap; } >/dev/null 2>&1
}

_lv=/dev/practica/datos
_tam() { lsblk -bdno SIZE "$1" 2>/dev/null; }
# _bajo VOLUMEN → las particiones sobre las que está (sin root: lo que el kernel lista en slaves/)
_bajo() { ls "/sys/class/block/$(basename "$(readlink -f "$1")")/slaves" 2>/dev/null | tr '\n' ' ' | sed 's/ $//'; }

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="el LVM de tu sistema, por capas"
DEMO_CMD[1]='sudo pvs
sudo vgs
sudo lvs
lsblk -e 7 -o NAME,SIZE,TYPE,MOUNTPOINTS'
DEMO_TXT[1]="Tu sistema ya usa LVM: un PV (sda3), un grupo (ubuntu-vg, con su VFree) y un volumen
(ubuntu-lv, el /). lsblk lo muestra como árbol: la partición, y adentro el lvm. Si VFree no
es 0, el instalador te dejó lugar para agrandar el / cuando haga falta."

DEMO_TIT[2]="por dentro: un volumen es un mapeo del kernel (device-mapper)"
DEMO_CMD[2]='ls -l /dev/mapper
ls -l /dev/ubuntu-vg 2>/dev/null || ls -l /dev/mapper | head -n 3
sudo dmsetup table'
DEMO_TXT[2]="/dev/GRUPO/VOLUMEN es un enlace a /dev/dm-N: el kernel (device-mapper) arma un disco
virtual que traduce cada bloque al lugar real en los PV. dmsetup table muestra esa tabla:
desde qué sector, cuántos, y en qué disco. LVM es una forma cómoda de escribir esas tablas."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TXT[1]="Agregá dos particiones más al disco de práctica, la 3 y la 4, de 1 GiB cada una y de tipo LVM,
y entregalas las dos a LVM (como PV)."
PASO_AYUDA[1]="Como la swap: sfdisk para un disco en uso, con dos líneas (tipo V), partprobe, y pvcreate con las dos."
PASO_AYUDA2[1]="printf ',1G,V\n,1G,V\n' | sudo sfdisk --no-reread --no-tell-kernel --append /dev/sdb
sudo partprobe /dev/sdb   y   sudo pvcreate /dev/sdb3 /dev/sdb4. Comprobalo: sudo pvs."
PASO_SOL[1]="printf ',1G,V\n,1G,V\n' | sudo sfdisk -q --no-reread --no-tell-kernel --append \$DISCO && sudo partprobe \$DISCO && sudo pvcreate -q \$DISCO3 \$DISCO4"
PASO_OK[1]="sudo pvs lista dos PV nuevos, todavía sin grupo (la columna VG vacía). lsblk -f dice
LVM2_member: pvcreate les escribió la cabecera de LVM. Las particiones 1 y 2 no se tocaron
(--append); sin --append, sfdisk las habría borrado."
verificar_1() {
    check_eq "la partición 3 es un PV" LVM2_member "$(disco_info "$DISCO3" FSTYPE)"
    check_eq "la partición 4 es un PV" LVM2_member "$(disco_info "$DISCO4" FSTYPE)"
    check_eq "de 1 GiB cada una" "1073741824 1073741824" "$(_tam "$DISCO3") $(_tam "$DISCO4")"
}

PASO_TXT[2]="Creá el grupo practica con SOLO la partición 3, y en él un volumen datos de 500 MiB."
PASO_AYUDA[2]="vgcreate con el nombre del grupo y el PV; después lvcreate con -n, -L y el grupo."
PASO_AYUDA2[2]="sudo vgcreate practica /dev/sdb3   y   sudo lvcreate -n datos -L 500M practica.
El volumen aparece como /dev/practica/datos (lsblk lo muestra adentro de sdb3)."
PASO_SOL[2]="sudo vgcreate -q practica \$DISCO3 && sudo lvcreate -q -n datos -L 500M practica"
PASO_OK[2]="/dev/practica/datos existe y mide 500 MiB; sudo vgs muestra lo que le queda libre al grupo
(unos 500 MiB más). La partición 4 sigue fuera del grupo: la vas a sumar cuando haga falta
lugar, en el paso 4."
verificar_2() {
    [ -b "$_lv" ] || { fail "existe /dev/practica/datos" "el volumen" "no existe"; return; }
    pass "existe /dev/practica/datos"
    check_eq "mide 500 MiB" 524288000 "$(_tam "$_lv")"
    check_eq "y está sobre la partición 3" "$(basename "$DISCO3")" "$(_bajo "$_lv")"
}

PASO_TXT[3]="Formateá el volumen con XFS, montalo en /mnt/practica/lvm y que quede en fstab (por su ruta
/dev/practica/datos, con nofail)."
PASO_AYUDA[3]="Como una partición: mkfs, la carpeta, mount, y la línea de fstab (xfs)."
PASO_AYUDA2[3]="sudo mkfs.xfs /dev/practica/datos; sudo mkdir -p /mnt/practica/lvm; y en fstab:
/dev/practica/datos /mnt/practica/lvm xfs defaults,nofail 0 2
Después: sudo systemctl daemon-reload && sudo mount -a"
PASO_SOL[3]="sudo mkfs.xfs -q /dev/practica/datos && sudo mkdir -p /mnt/practica/lvm && echo '/dev/practica/datos /mnt/practica/lvm xfs defaults,nofail 0 2' | sudo tee -a /etc/fstab >/dev/null && sudo systemctl daemon-reload && sudo mount -a"
PASO_OK[3]="df -h /mnt/practica/lvm: unos 500M de XFS. En fstab va la ruta del volumen y no un UUID: el
nombre lo pusiste vos y no depende de qué disco haya abajo (los UUID también andan).
mount -a la montó desde fstab: al arrancar va a pasar lo mismo."
verificar_3() {
    check_eq "el volumen es xfs" xfs "$(disco_info "$_lv" FSTYPE)"
    check_eq "montado en /mnt/practica/lvm" xfs "$(findmnt -no FSTYPE /mnt/practica/lvm 2>/dev/null)"
    local l; l=$(fstab_de /mnt/practica/lvm)
    if [ -n "$l" ] && awk '{print $4}' <<< "$l" | tr ',' '\n' | grep -qx nofail; then pass "en fstab, con nofail"; else fail "en fstab, con nofail" "/dev/practica/datos /mnt/practica/lvm xfs defaults,nofail 0 2" "${l:-no hay}"; fi
}

PASO_TXT[4]="El volumen se quedó corto: que datos tenga 1,5 GiB, y su sistema de archivos también, SIN
desmontarlo. (El grupo no tiene lugar: sumale la partición 4.)"
PASO_AYUDA[4]="Dos pasos: el PV al grupo, y lvextend con la opción que agranda también el sistema de archivos."
PASO_AYUDA2[4]="sudo vgextend practica /dev/sdb4   y   sudo lvextend -r -L 1.5G /dev/practica/datos.
df -h /mnt/practica/lvm tiene que mostrar el tamaño nuevo."
PASO_SOL[4]="sudo vgextend -q practica \$DISCO4 && sudo lvextend -q -r -L 1.5G /dev/practica/datos >/dev/null"
PASO_OK[4]="lvs: datos 1,50g. df -h: el XFS también creció (lvextend -r llamó a xfs_growfs). Todo con el
volumen montado: así se agranda un / que se llena, sin apagar nada.
Sin -r, lvs diría 1,5g y df seguiría en 500M: el espacio estaba, pero sin sistema de archivos."
verificar_4() {
    check_eq "el volumen mide 1,5 GiB" 1610612736 "$(_tam "$_lv")"
    local fs; fs=$(findmnt -bno SIZE /mnt/practica/lvm 2>/dev/null)
    if [ -n "$fs" ] && (( fs > 1400000000 )); then pass "el sistema de archivos también creció"; else fail "el sistema de archivos también creció" "más de 1,4 GB en df" "${fs:-sin montar} bytes"; fi
    check_eq "y sigue montado" xfs "$(findmnt -no FSTYPE /mnt/practica/lvm 2>/dev/null)"
}

PASO_TIPO[5]=respuesta
PASO_TXT[5]="Para cerrar: ¿se puede achicar un sistema de archivos XFS? Respondé sí o no."
PASO_RESP[5]='no'
PASO_AYUDA[5]="Pensá en la herramienta que agranda XFS: ¿tiene una para achicar?"
PASO_AYUDA2[5]="man xfs_growfs: solo agranda. Y lvreduce, sobre un XFS, rompe el sistema de archivos."
PASO_SOL[5]="echo no"
PASO_OK[5]="No: XFS solo crece. Por eso con LVM se empieza con volúmenes chicos y se agranda cuando
hace falta (y se deja lugar libre en el grupo). ext4 sí se puede achicar, desmontado y
con resize2fs antes que lvreduce (o lvreduce -r)."

cierre() {
    cat <<'EOF'
  1. ¿Qué es un PV, un VG y un LV? ¿Qué se formatea y se monta?
  2. ¿Qué hace -r en lvextend, y qué pasa sin él?
  3. ¿Qué hacés si el grupo no tiene lugar para agrandar un volumen?
  4. ¿Por qué con XFS conviene empezar chico?
EOF
}
