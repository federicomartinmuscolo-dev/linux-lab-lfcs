# Lección del Aula · almacenamiento, parte 1 de 3: un disco de verdad (particionar, formatear,
# montar y fstab). Versión 4 (cápsula). Abre la serie montar → swap → lvm (el desafío
# "almacenamiento" lo desbloquea la parte 3). En tu VM, con sudo, sobre el disco de práctica
# (aula disco): preparar lo deja vacío, como recién agregado.
LECCION_ID=montar
LECCION_VERSION=4
LECCION_DISCO=1
LECCION_TITULO="Almacenamiento 1/3: un disco de verdad (particionar, formatear, montar y fstab)"
LECCION_ATOMO=""
LECCION_MINUTOS=25
LECCION_COMANDOS="lsblk mkfs mount umount"
LECCION_REQUIERE="lsblk sfdisk mkfs.ext4 findmnt"
LECCION_INSTALAR="agregá un disco de práctica a la VM (README, sección 2.8) y elegilo con: aula disco /dev/sdX"
LECCION_APRENDES='un disco nuevo aparece en lsblk sin particiones (en VMware, casi siempre /dev/sdb); lo mismo que con las imágenes, pero con sudo: sfdisk, mkfs y mount; /etc/fstab: una línea por montaje, con UUID (no /dev/sdb1) y nofail; después de tocar fstab: daemon-reload y mount -a para probarlo antes de reiniciar'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: de la imagen al disco, y un disco solo para romper"
teoria_1() {
    cat <<'EOF'
En las lecciones de discos hiciste todo sobre IMÁGENES (archivos que hacen de disco) y el
montaje fue simulado. Ahora, lo mismo sobre un DISCO de verdad: el de práctica, el segundo
disco que le agregaste a la VM (README, sección 2.8). Lo elegiste con aula disco, y las
lecciones lo borran cuando quieren: no tiene nada tuyo.

   lsblk                         tus discos: sda (el del sistema) y el de práctica
      sda      25G disk
      ├─sda1    1M part
      ├─sda2    2G part /boot
      └─sda3   23G part          (el sistema, adentro de LVM: lo ves en la parte 3)
      sdb      10G disk          ← el de práctica: un disco entero, sin particiones

   Los nombres: sdb, sdc… (discos SCSI o SATA, lo normal en VMware); nvme0n2 si es NVMe
   (sus particiones llevan p: nvme0n2p1). aula disco te dice cuál es el tuyo.

Lo de siempre, con sudo (el disco es del sistema, no tuyo):

   printf 'label: gpt\n,1G\n' | sudo sfdisk /dev/sdb    una partición de 1 GiB
   sudo mkfs.ext4 -L DATOS /dev/sdb1                    formatearla, con etiqueta
   sudo mkdir -p /mnt/practica/datos                    el PUNTO DE MONTAJE: una carpeta
   sudo mount /dev/sdb1 /mnt/practica/datos             montar: el disco aparece ahí
   sudo umount /mnt/practica/datos                      desmontar (nadie adentro)

⚠ El único disco que se toca es el de práctica: sda es tu sistema. Antes de cualquier
  sfdisk o mkfs, lsblk, y leé dos veces el nombre.

Demo 1: tus discos, y el de práctica, vacío.
EOF
}

TEORIA_TIT[2]="Que se monte solo al arrancar: /etc/fstab, UUID y nofail"
teoria_2() {
    cat <<'EOF'
Un mount a mano dura hasta reiniciar. Lo que tiene que estar siempre va en /etc/fstab,
una línea por montaje, seis columnas:

   QUÉ                                       DÓNDE                 TIPO  OPCIONES          DUMP PASS
   UUID=4f1c…-9a2e                           /mnt/practica/datos   ext4  defaults,nofail   0    2

   QUÉ      el dispositivo. Mejor por UUID (lsblk -f, o blkid): /dev/sdb1 puede cambiar de
            nombre si agregás o sacás discos; el UUID es del sistema de archivos, no cambia
   DÓNDE    el punto de montaje (la carpeta tiene que existir)
   OPCIONES defaults, y para un disco que no es del sistema: nofail
   PASS     el orden de fsck al arrancar: 1 para /, 2 para los demás, 0 nunca

¿Por qué nofail? Si al arrancar el disco no está (lo sacaste, se rompió), sin nofail la VM
NO termina de arrancar: se queda en modo de emergencia esperándolo. Con nofail, avisa y
sigue. Para todo lo que no sea el sistema, nofail.

Antes de reiniciar, probalo (un error en fstab se paga al arrancar):

   sudo systemctl daemon-reload      systemd arma una unidad .mount por cada línea de fstab:
                                     que las relea
   sudo umount /mnt/practica/datos   y que lo monte fstab:
   sudo mount -a                     monta todo lo de fstab que falte
   findmnt --verify                  revisa fstab entero (errores [E], avisos [W])

Demo 2: el fstab de tu VM, por dentro.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ sfdisk o mkfs sobre sda
    Tu sistema.   → lsblk antes, y leé el nombre dos veces
  ✘ /dev/sdb1 en fstab, y un día el disco se llama sdc
    Monta otra cosa, o nada.   → UUID=…
  ✘ fstab sin nofail, y sacás el disco
    La VM no arranca (modo de emergencia).   → nofail en todo lo que no es el sistema
  ✘ "target is busy" al desmontar
    Alguien está adentro (tu shell, con cd).   → cd /, y otra vez
  ✘ editás fstab y mount -a no hace nada nuevo
    Ya estaba montado: mount -a solo monta lo que falta.   → umount, y mount -a
  ✘ un aviso de systemd: "fstab modified … daemon-reload"
    → sudo systemctl daemon-reload

Machete:

  lsblk · lsblk -f (FSTYPE, LABEL, UUID) · sudo blkid /dev/sdb1
  printf 'label: gpt\n,TAMAÑO\n' | sudo sfdisk DISCO · sudo mkfs.ext4 -L ETIQ PART
  sudo mount PART CARPETA · sudo umount CARPETA · findmnt CARPETA
  fstab: UUID=… CARPETA TIPO defaults,nofail 0 2
  sudo systemctl daemon-reload · sudo mount -a · findmnt --verify

Dónde leerlo:

  man fstab   →  /The second field   /nofail está en man mount: /nofail
  man mount   →  /-a, --all   /nofail      man findmnt  →  /--verify
EOF
}

preparar() {
    disco_limpiar >/dev/null 2>&1 || return 1
}

_partes() { lsblk -nro TYPE "$DISCO" 2>/dev/null | grep -c '^part$'; }

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="tus discos, y el de práctica, vacío"
DEMO_CMD[1]='lsblk -e 7
lsblk -f $DISCO
echo "disco de práctica: $DISCO"'
DEMO_TXT[1]="lsblk -e 7 esconde los loop (los de snap). El disco del sistema tiene particiones y
montajes; el de práctica, nada: ni tabla de particiones, ni sistema de archivos (lsblk -f
lo muestra con las columnas vacías)."

DEMO_TIT[2]="el fstab de tu VM, por dentro"
DEMO_CMD[2]='grep -v "^#" /etc/fstab
findmnt --verify
systemctl list-units --type=mount --no-pager | head -n 8'
DEMO_TXT[2]="Las líneas de tu sistema (/ y /boot, casi seguro por UUID o por /dev/disk/…). findmnt
--verify las revisa sin montar nada. Y cada montaje es, para systemd, una unidad .mount: por
eso, después de cambiar fstab, daemon-reload."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TIPO[1]=respuesta
PASO_TXT[1]="¿Cuántas particiones tiene hoy tu disco de práctica? (aula disco te dice cuál es.)"
PASO_RESP[1]='@_partes'
PASO_AYUDA[1]="lsblk con el disco como argumento muestra el disco y lo que tiene adentro."
PASO_AYUDA2[1]="lsblk /dev/sdb (el tuyo): cada línea 'part' es una partición. Con -n y -o TYPE, solo el tipo."
PASO_SOL[1]="lsblk -nro TYPE \$DISCO | grep -c '^part$'"
PASO_OK[1]="0: un disco recién agregado no tiene ni tabla de particiones. Así llega un disco nuevo a
un servidor de verdad: el sistema lo ve (lsblk), pero no se puede usar hasta particionarlo,
formatearlo y montarlo. Es lo que vas a hacer ahora."

PASO_TXT[2]="Hacele al disco de práctica una tabla GPT con una partición de 1 GiB (y el resto libre)."
PASO_AYUDA[2]="Como en la lección de particiones, con un guion para sfdisk. Pero con sudo y sobre el disco."
PASO_AYUDA2[2]="printf 'label: gpt\n,1G\n' | sudo sfdisk /dev/sdb   (tu disco). Después lsblk /dev/sdb: una
partición, sdb1, de 1G."
PASO_SOL[2]="printf 'label: gpt\n,1G\n' | sudo sfdisk -q \$DISCO"
PASO_OK[2]="lsblk muestra la partición 1, de 1 GiB, y el resto del disco libre (para las partes 2 y 3).
sfdisk le avisó al kernel que la tabla cambió (el disco estaba libre; con un disco en uso
cambia, en la lección siguiente). Con el nombre de otro disco, este paso borraba otra cosa."
verificar_2() {
    check_eq "el disco tiene una partición" 1 "$(_partes)"
    check_eq "de 1 GiB" 1073741824 "$(lsblk -bdno SIZE "$DISCO1" 2>/dev/null)"
}

PASO_TXT[3]="Formateá esa partición con ext4 y la etiqueta DATOS."
PASO_AYUDA[3]="mkfs del tipo pedido, con la opción de la etiqueta (lección de formatear)."
PASO_AYUDA2[3]="sudo mkfs.ext4 -L DATOS /dev/sdb1 (la partición, no el disco). lsblk -f lo muestra."
PASO_SOL[3]="sudo mkfs.ext4 -q -L DATOS \$DISCO1"
PASO_OK[3]="lsblk -f: ext4, DATOS y un UUID nuevo. Ese UUID nació con el sistema de archivos: si volvés
a formatear, cambia. Con mkfs sobre el disco entero (sdb en vez de sdb1) habrías borrado
la tabla de particiones del paso anterior."
verificar_3() {
    check_eq "la partición es ext4" ext4 "$(disco_info "$DISCO1" FSTYPE)"
    check_eq "con la etiqueta DATOS" DATOS "$(disco_info "$DISCO1" LABEL)"
}

PASO_TXT[4]="Montala en /mnt/practica/datos (creá la carpeta)."
PASO_AYUDA[4]="El punto de montaje es una carpeta que tiene que existir. Después, mount."
PASO_AYUDA2[4]="sudo mkdir -p /mnt/practica/datos y sudo mount /dev/sdb1 /mnt/practica/datos.
Comprobalo: findmnt /mnt/practica/datos y df -h /mnt/practica/datos."
PASO_SOL[4]="sudo mkdir -p /mnt/practica/datos && sudo mount \$DISCO1 /mnt/practica/datos"
PASO_OK[4]="findmnt muestra la partición montada en /mnt/practica/datos: lo que guardes ahí va al
disco de práctica (adentro está lost+found, de mkfs). Lo que había ANTES en la carpeta no
se borró: queda tapado mientras esté montado."
verificar_4() { check_eq "/mnt/practica/datos tiene montada la partición" "$DISCO1" "$(findmnt -no SOURCE /mnt/practica/datos 2>/dev/null)"; }

PASO_TXT[5]="Que se monte solo al arrancar: una línea en /etc/fstab con el UUID de la partición y nofail.
Probala con daemon-reload, umount y mount -a."
PASO_AYUDA[5]="Las seis columnas: UUID=…, la carpeta, ext4, defaults,nofail, 0, 2. Agregala con tee -a."
PASO_AYUDA2[5]="El UUID: lsblk -no UUID /dev/sdb1. Y la línea:
echo \"UUID=\$(lsblk -no UUID /dev/sdb1) /mnt/practica/datos ext4 defaults,nofail 0 2\" | sudo tee -a /etc/fstab
sudo systemctl daemon-reload; sudo umount /mnt/practica/datos; sudo mount -a; findmnt /mnt/practica/datos"
PASO_SOL[5]="echo \"UUID=\$(lsblk -no UUID \$DISCO1) /mnt/practica/datos ext4 defaults,nofail 0 2\" | sudo tee -a /etc/fstab >/dev/null && sudo systemctl daemon-reload && sudo umount /mnt/practica/datos && sudo mount -a"
PASO_OK[5]="mount -a la volvió a montar leyendo SOLO fstab: al reiniciar va a pasar lo mismo. Por UUID, da
igual cómo se llame el disco ese día; con nofail, si un día no está, la VM arranca igual.
Sin el umount, mount -a no habría probado nada (ya estaba montada)."
verificar_5() {
    local l u; l=$(fstab_de /mnt/practica/datos); u=$(disco_info "$DISCO1" UUID)
    [ -n "$l" ] || { fail "hay una línea en fstab para /mnt/practica/datos" "UUID=… /mnt/practica/datos ext4 defaults,nofail 0 2" "no hay"; return; }
    check_eq "por UUID, el de la partición" "UUID=$u" "$(awk '{print $1}' <<< "$l" | tr -d '"')"
    check_eq "tipo ext4" ext4 "$(awk '{print $3}' <<< "$l")"
    if awk '{print $4}' <<< "$l" | tr ',' '\n' | grep -qx nofail; then pass "con nofail"; else fail "con nofail" "defaults,nofail" "$(awk '{print $4}' <<< "$l")"; fi
    check_eq "y montada" "$DISCO1" "$(findmnt -no SOURCE /mnt/practica/datos 2>/dev/null)"
}

cierre() {
    cat <<'EOF'
  1. ¿Por qué en fstab conviene UUID y no /dev/sdb1?
  2. ¿Qué pasa al arrancar si falta un disco de fstab sin nofail?
  3. ¿Cómo probás una línea nueva de fstab sin reiniciar?
  4. ¿Qué pasa con lo que había en una carpeta cuando montás algo encima?
EOF
}
