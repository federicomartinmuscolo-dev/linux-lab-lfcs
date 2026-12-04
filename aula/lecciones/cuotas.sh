# Lección del Aula · la seguridad, parte 4: las cuotas de disco (activarlas en un ext4, ponerle límites a
# un usuario, el límite blando, el duro y los días de gracia). Versión 4 (cápsula). Sigue a apparmor. En tu
# VM, con sudo, sobre el disco de práctica: preparar lo deja como al final de la parte 1 de almacenamiento
# (sdb1 en /mnt/practica/datos, en fstab) y te arma una carpeta propia ahí.
LECCION_ID=cuotas
LECCION_VERSION=4
LECCION_DISCO=1
LECCION_TITULO="La seguridad 4: las cuotas de disco (quotacheck, quotaon, setquota y repquota)"
LECCION_ATOMO="cuota"
LECCION_MINUTOS=25
LECCION_COMANDOS="quotacheck quotaon quotaoff setquota edquota quota repquota"
LECCION_REQUIERE="quotacheck quotaon setquota repquota"
LECCION_INSTALAR="sudo apt install quota   (y el disco de práctica: README, sección 2.8, y aula disco /dev/sdX)"
LECCION_APRENDES='una cuota limita cuánto disco (bloques) y cuántos archivos (inodos) usa cada usuario o grupo, en un sistema de archivos; usrquota y grpquota en fstab, y remontar; quotacheck arma las tablas y quotaon las activa; setquota pone el límite blando y el duro (el blando tiene días de gracia); quota y repquota para mirarlas'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: cuánto puede ocupar cada uno"
teoria_1() {
    cat <<'EOF'
En un servidor compartido, un usuario que llena el disco lo llena para todos. Una CUOTA
pone un tope por usuario (o por grupo), en UN sistema de archivos, y cuenta dos cosas:

   bloques   cuánto espacio ocupan sus archivos (en KiB)
   inodos    cuántos archivos tiene (un inodo por archivo o carpeta)

Cada una con dos límites:

   blando (soft)   se puede pasar, por un tiempo: los días de GRACIA (7 por defecto)
   duro (hard)     no se puede pasar nunca: "Disk quota exceeded"

Si pasan los días de gracia y sigue por encima del blando, el blando se vuelve duro: no
puede escribir nada más hasta que borre. Para mirar:

   quota                          las tuyas (sin sudo), en cada disco con cuotas
   sudo repquota /mnt/practica/datos   las de todos en ese disco

En ext4 se activan en tres pasos: avisarle al montaje, armar las tablas y prenderlas. Las
herramientas vienen en el paquete quota.

Demo 1: tu disco de práctica, sin cuotas todavía.
EOF
}

TEORIA_TIT[2]="Activarlas y poner límites"
teoria_2() {
    cat <<'EOF'
1. En /etc/fstab, en las opciones del montaje: usrquota (por usuario) y grpquota (por grupo).
   Para que tome las opciones nuevas sin desmontar:  sudo mount -o remount PUNTO
       UUID=…  /mnt/practica/datos  ext4  defaults,nofail,usrquota,grpquota  0  2

2. sudo quotacheck -cugm PUNTO   recorre el disco y arma las tablas: aquota.user y
                                 aquota.group en la raíz del montaje
       -c crear · -u de usuarios · -g de grupos · -m sin pasar el disco a solo lectura

3. sudo quotaon PUNTO            las prende (quotaoff las apaga) · quotaon -p: ¿prendidas?

Los límites, con setquota (en una línea) o edquota (abre un editor):

   sudo setquota -u USUARIO BLANDO DURO IBLANDO IDURO PUNTO
       sudo setquota -u ana 100M 120M 0 0 /mnt/practica/datos
       (bloques con unidades K, M o G; 0 = sin límite; -g GRUPO para un grupo)
   sudo setquota -t SEGUNDOS SEGUNDOS PUNTO   los días de gracia (bloques e inodos)

Demo 2: las opciones de montaje que tiene hoy.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ usrquota en fstab y no remontar
    El montaje no se enteró: quotacheck se queja.   → mount -o remount
  ✘ quotacheck y creer que ya está
    Las tablas existen pero nadie las mira.   → quotaon
  ✘ setquota 100 120 creyendo que son megas
    Sin unidad son KiB: 100 KiB.   → 100M 120M
  ✘ el límite en el disco equivocado
    Las cuotas son por sistema de archivos: /home no se entera de /mnt/practica/datos.
  ✘ asustarse por "Cannot stat() mounted device tmpfs"
    En Ubuntu 26.04, /tmp y /dev/shm son tmpfs con usrquota, y cada herramienta de quota
    avisa eso dos veces antes de trabajar. Es ruido: mirá lo que dice después.

Machete:

  fstab: usrquota,grpquota · sudo mount -o remount P · sudo quotacheck -cugm P
  sudo quotaon P · sudo quotaon -p P · sudo setquota -u U 20M 25M 0 0 P
  quota · sudo repquota P · sudo setquota -t 86400 86400 P (1 día de gracia)

Dónde leerlo:

  man quotacheck   →  /-c   /-m
  man setquota     →  /-t   (y los ejemplos al final)
  man repquota     ·   man quota   ·   man ext4 → /usrquota
EOF
}

preparar() {
    disco_limpiar >/dev/null 2>&1 || return 1
    disco_armar_datos >/dev/null 2>&1 || return 1
    sudo install -d -o "$(id -un)" -g "$(id -gn)" "$PRACTICA/datos/$(id -un)"
}

_P=/mnt/practica/datos
_U=$(id -un)
_mia() { sudo repquota -u "$_P" 2>/dev/null | awk -v u="$_U" '$1 == u { print; exit }'; }
_gracia() { sudo repquota -u "$_P" 2>/dev/null | sed -n 's/^Block grace time: *\([0-9]*\) *days.*/\1/p'; }

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="tu disco de práctica, sin cuotas todavía"
DEMO_CMD[1]='df -h /mnt/practica/datos
ls -la /mnt/practica/datos
quota'
DEMO_TXT[1]="Un ext4 de 1 GiB con lost+found y tu carpeta (preparar te la creó, tuya). quota no dice
nada: todavía no hay cuotas en ningún disco. Al terminar, en la raíz del montaje va a haber
dos archivos nuevos: las tablas."

DEMO_TIT[2]="las opciones de montaje que tiene hoy"
DEMO_CMD[2]='grep /mnt/practica/datos /etc/fstab
findmnt -no OPTIONS /mnt/practica/datos'
DEMO_TXT[2]="En fstab, defaults y nofail. findmnt muestra lo que está vigente ahora (rw, relatime…). Cuando
termines el paso 1, usrquota tiene que aparecer en las DOS: en el archivo y en el montaje."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TXT[1]="Que /mnt/practica/datos acepte cuotas por usuario: en fstab, y ya, sin desmontarlo."
PASO_AYUDA[1]="Una opción más en la línea de fstab de ese montaje, y que el montaje la tome."
PASO_AYUDA2[1]="sudo nano /etc/fstab: en la línea de /mnt/practica/datos, defaults,nofail,usrquota
sudo mount -o remount /mnt/practica/datos. Comprobalo: findmnt -no OPTIONS /mnt/practica/datos"
PASO_SOL[1]="sudo sed -i '\\|/mnt/practica/datos |s/defaults,nofail/defaults,nofail,usrquota/' /etc/fstab && sudo systemctl daemon-reload && sudo mount -o remount /mnt/practica/datos"
PASO_OK[1]="findmnt ya dice usrquota: el montaje sabe que va a llevar la cuenta por usuario. Y está en
fstab, así que en el próximo arranque también. Para grupos sería grpquota, en la misma
lista. Todavía no cuenta nada: faltan las tablas."
verificar_1() {
    case ,$(fstab_de "$_P" | awk '{print $4}'), in *,usrquota,*) pass "usrquota en fstab" ;; *) fail "usrquota en fstab" "en las opciones de $_P" "$(fstab_de "$_P" | awk '{print $4}')" ;; esac
    case ,$(findmnt -no OPTIONS "$_P" 2>/dev/null), in *,usrquota,*) pass "y en el montaje vigente" ;; *) fail "y en el montaje vigente" "usrquota en findmnt" "$(findmnt -no OPTIONS "$_P" 2>/dev/null)" ;; esac
}

PASO_TXT[2]="Armá la tabla de cuotas de usuarios de /mnt/practica/datos (sin pasar el disco a solo lectura)."
PASO_AYUDA[2]="La herramienta que recorre el disco y crea la tabla: crear, de usuarios, sin remontar."
PASO_AYUDA2[2]="sudo quotacheck -cum /mnt/practica/datos. Comprobalo: ls /mnt/practica/datos"
PASO_SOL[2]="sudo quotacheck -cum /mnt/practica/datos"
PASO_RC_LIBRE[2]=1   # quota avisa "Cannot stat() mounted device tmpfs" por /tmp y /dev/shm (Ubuntu 26.04)
PASO_OK[2]="Apareció aquota.user en la raíz del montaje: cuánto usa cada usuario, contado archivo por
archivo. -m evita que lo pase a solo lectura mientras cuenta (en un disco con mucho uso,
contar con el disco escribiéndose puede dar números corridos)."
verificar_2() {
    if [ -f "$_P/aquota.user" ]; then pass "la tabla aquota.user"; else fail "la tabla aquota.user" "en $_P" "no está"; fi
}

PASO_TXT[3]="Prendé las cuotas de /mnt/practica/datos."
PASO_AYUDA[3]="La que las prende tiene su pareja que las apaga; con -p dice si están prendidas."
PASO_AYUDA2[3]="sudo quotaon /mnt/practica/datos. Comprobalo: sudo quotaon -p /mnt/practica/datos"
PASO_SOL[3]="sudo quotaon /mnt/practica/datos"
PASO_RC_LIBRE[3]=1   # quota avisa "Cannot stat() mounted device tmpfs" por /tmp y /dev/shm (Ubuntu 26.04)
PASO_OK[3]="quotaon -p: user quota … is on. Desde ahora el kernel lleva la cuenta de cada archivo que
se crea o crece. Al arrancar, el servicio de cuotas las prende solo, porque fstab tiene
usrquota."
verificar_3() {
    case $(sudo quotaon -pu "$_P" 2>&1) in *"is on"*) pass "prendidas para usuarios" ;; *) fail "prendidas para usuarios" "quotaon -p: is on" "$(sudo quotaon -pu "$_P" 2>&1 | head -n1)" ;; esac
}

PASO_TXT[4]="Ponele a tu usuario, en /mnt/practica/datos, un límite blando de 20M y uno duro de 25M de espacio (y sin
límite de archivos)."
PASO_AYUDA[4]="Blando y duro de bloques, después blando y duro de inodos (0 = sin límite), y el punto de montaje."
PASO_AYUDA2[4]="sudo setquota -u \$USER 20M 25M 0 0 /mnt/practica/datos. Comprobalo: quota"
PASO_SOL[4]="sudo setquota -u $(id -un) 20M 25M 0 0 /mnt/practica/datos"
PASO_RC_LIBRE[4]=1   # quota avisa "Cannot stat() mounted device tmpfs" por /tmp y /dev/shm (Ubuntu 26.04)
PASO_OK[4]="quota ya te muestra: lo que usás, 20480 y 25600 (KiB). repquota lo muestra para todos.
Con edquota -u USUARIO se hace lo mismo en un editor, y con edquota -p MOLDE USUARIO se
copian los límites de uno a otro."
verificar_4() {
    local l; l=$(_mia)
    check_eq "límite blando (KiB)" 20480 "$(awk '{print $4}' <<< "$l")"
    check_eq "límite duro (KiB)" 25600 "$(awk '{print $5}' <<< "$l")"
    check_eq "sin límite de archivos" "0 0" "$(awk '{print $(NF-1), $NF}' <<< "$l")"
}

PASO_TXT[5]="Como tu usuario (sin sudo), pasate del límite blando sin llegar al duro: un archivo de 22M en tu carpeta,
/mnt/practica/datos/TU-USUARIO. Probá también uno de 30M."
PASO_AYUDA[5]="La herramienta que reserva espacio de golpe, de la lección de la swap. El de 30M no va a entrar."
PASO_AYUDA2[5]="fallocate -l 22M /mnt/practica/datos/\$USER/grande
fallocate -l 30M /mnt/practica/datos/\$USER/enorme   (Disk quota exceeded). Mirá: quota"
PASO_SOL[5]="fallocate -l 22M /mnt/practica/datos/$(id -un)/grande; fallocate -l 30M /mnt/practica/datos/$(id -un)/enorme 2>/dev/null; rm -f /mnt/practica/datos/$(id -un)/enorme"
PASO_OK[5]="El de 22M entró y quota marca un * al lado del uso: pasaste el blando, y corren los días
de gracia. El de 30M: Disk quota exceeded, el duro no se negocia. sudo repquota lo marca con
+- en la columna de los bloques."
verificar_5() {
    local l u; l=$(_mia); u=$(awk '{print $3}' <<< "$l" | tr -d '*')
    check_eq "pasado del blando (+- en repquota)" "+-" "$(awk '{print $2}' <<< "$l")"
    if [ "${u:-0}" -le 25600 ]; then pass "sin pasar el duro"; else fail "sin pasar el duro" "≤ 25600" "$u"; fi
}

PASO_TIPO[6]=respuesta
PASO_TXT[6]="¿Cuántos días de gracia tenés para volver debajo del límite blando en ese disco? (el número)"
PASO_RESP[6]='@_gracia'
PASO_AYUDA[6]="El informe de cuotas de todo el disco lo dice en su encabezado."
PASO_AYUDA2[6]="sudo repquota /mnt/practica/datos (Block grace time), o quota: la columna grace"
PASO_SOL[6]="sudo repquota -u /mnt/practica/datos | sed -n 's/^Block grace time: *\\([0-9]*\\)days.*/\\1/p'"
PASO_RC_LIBRE[6]=1   # quota avisa "Cannot stat() mounted device tmpfs" por /tmp y /dev/shm (Ubuntu 26.04)
PASO_OK[6]="Siete días, el valor por defecto. Con setquota -t se cambia, para todo el disco. Si en esos
días no bajás del blando, el blando pasa a ser duro. Lo de práctica queda en tu disco de
práctica: la próxima lección o sala que lo use lo limpia."

cierre() {
    cat <<'EOF'
  1. ¿Qué cuentan las cuotas, y por qué son por sistema de archivos?
  2. ¿Qué diferencia hay entre el límite blando y el duro?
  3. ¿Cuáles son los tres pasos para activar cuotas en un ext4?
  4. ¿Qué pasa cuando se terminan los días de gracia?
EOF
}
