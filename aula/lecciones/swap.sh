# Lección del Aula · almacenamiento, parte 2 de 3: la swap (una partición y un archivo, fstab y la
# prioridad). Versión 4 (cápsula). Sigue a montar. En tu VM, con sudo, sobre el disco de práctica;
# preparar lo deja como al final de la parte 1 (sdb1 en /mnt/practica/datos, en fstab).
LECCION_ID=swap
LECCION_VERSION=4
LECCION_DISCO=1
LECCION_TITULO="Almacenamiento 2/3: la swap (una partición, un archivo, fstab y la prioridad)"
LECCION_ATOMO=""
LECCION_MINUTOS=25
LECCION_COMANDOS="partprobe mkswap swapon swapoff free"
LECCION_REQUIERE="lsblk sfdisk partprobe mkswap swapon"
LECCION_INSTALAR="agregá un disco de práctica a la VM (README, sección 2.8) y elegilo con: aula disco /dev/sdX"
LECCION_APRENDES='la swap: memoria de reserva en disco, para lo que no entra en la RAM; una partición nueva en un disco en uso (sfdisk --no-reread --no-tell-kernel y partprobe), de tipo swap: mkswap y swapon; un archivo de swap: fallocate, chmod 600, mkswap y swapon; en fstab: none swap sw,nofail (y pri= para el orden); swapon --show y free -h para mirarla'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: memoria de reserva, en el disco"
teoria_1() {
    cat <<'EOF'
Repaso de la parte 1: la partición 1 del disco de práctica (ext4, DATOS) está montada en
/mnt/practica/datos y en fstab, por UUID y con nofail.

Cuando la RAM se llena, el kernel puede mandar al disco las páginas de memoria que menos se
usan, para hacerle lugar a lo que sí se usa. Ese lugar en el disco es la SWAP. Es mucho
más lenta que la RAM: sirve de colchón (que un pico no tire un programa), no de RAM extra.

   free -h               la RAM y la swap: total, usada, libre
   swapon --show         las áreas de swap activas: nombre, tipo, tamaño, uso, PRIORIDAD

Puede ser una PARTICIÓN o un ARCHIVO. Para la partición hay un problema nuevo: el disco de
práctica está EN USO (la partición 1 está montada), y sfdisk no quiere reescribir la tabla
de un disco en uso ("This disk is currently in use"). man sfdisk recomienda, para eso, dos
opciones juntas, y después avisarle al kernel solo de lo nuevo:

   --no-reread           no revisar si el disco está en uso
   --no-tell-kernel      no pedirle al kernel que relea la tabla entera (no puede: hay algo montado)
   --append              agregar al final, sin tocar las particiones que ya están
   sudo partprobe DISCO  que el kernel vea las particiones nuevas, sin tocar las que se usan

   partición       printf ',512M,S\n' | sudo sfdisk --no-reread --no-tell-kernel --append /dev/sdb
                   sudo partprobe /dev/sdb              (S: tipo swap; lsblk ya muestra sdb2)
                   sudo mkswap -L SWAP /dev/sdb2        la "formatea" como swap
                   sudo swapon /dev/sdb2                la activa
   archivo         sudo fallocate -l 256M /mnt/practica/datos/swapfile  reservar el lugar
                   sudo chmod 600 /mnt/practica/datos/swapfile          ⚠ solo root
                   sudo mkswap /mnt/practica/datos/swapfile
                   sudo swapon /mnt/practica/datos/swapfile

   (en versiones nuevas, mkswap -F -s 256M ARCHIVO crea el archivo de una vez)

¿Por qué chmod 600? En la swap va cualquier cosa que estuvo en memoria: contraseñas, claves.
Si otros pueden leer el archivo, pueden leer eso. swapon avisa ("insecure permissions").

   sudo swapoff ÁREA     la desactiva (lo que tenía vuelve a la RAM, si entra)

Demo 1: la memoria y la swap de tu VM.
EOF
}

TEORIA_TIT[2]="Que quede: fstab, y cuál se usa primero (la prioridad)"
teoria_2() {
    cat <<'EOF'
Como un montaje (parte 1), la swap que tiene que estar siempre va en /etc/fstab. No se monta
en ninguna carpeta: DÓNDE es none, y TIPO es swap.

   UUID=7b2e…   none   swap   sw,nofail        0 0       la partición (por UUID)
   /mnt/practica/datos/swapfile none swap sw,pri=10,nofail 0 0     el archivo (por su ruta)

   sudo swapon -a        activa todo lo de fstab que falte (como mount -a)

Con varias áreas, el kernel usa primero la de PRIORIDAD más alta (pri=, de -1 a 32767; sin
pri=, el kernel les pone números negativos, en el orden en que se activan). Con la misma
prioridad, las reparte entre las dos.

   sudo swapon -p 10 ÁREA        activarla con prioridad 10 (si ya estaba: swapoff antes)
   swapon --show                 la columna PRIO

¿Para qué? Si una swap está en un disco rápido y otra en uno lento, que se use la rápida.
(En la práctica de hoy no hay diferencia real: es para ver cómo se elige.)

Demo 2: por dentro, una swap de prueba que nace y se va.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ swapon de un archivo y "insecure permissions 0644"
    Otros pueden leer lo que pasó por la memoria.   → chmod 600 antes
  ✘ mkswap sobre la partición equivocada
    Borra lo que tenía (como mkfs).   → lsblk -f antes, y leé el nombre
  ✘ en fstab con un punto de montaje para la swap
    La swap no se monta en una carpeta.   → none
  ✘ pri= en fstab, y swapon --show no cambia
    fstab se lee al activar.   → swapoff y swapon -a (o reiniciar)
  ✘ la swap del archivo en fstab antes que su disco
    Si el disco no está montado, el archivo no existe.   → nofail, y systemd espera el montaje

Machete:

  free -h · swapon --show · cat /proc/swaps
  printf ',TAMAÑO,S\n' | sudo sfdisk --no-reread --no-tell-kernel --append DISCO
  sudo partprobe DISCO · sudo mkswap -L ETIQ PART · sudo swapon PART
  sudo fallocate -l TAMAÑO ARCH && sudo chmod 600 ARCH && sudo mkswap ARCH && sudo swapon ARCH
  fstab:  UUID=… none swap sw,nofail 0 0   ·   ARCH none swap sw,pri=10,nofail 0 0
  sudo swapon -a · sudo swapoff ÁREA · sudo swapon -p N ÁREA

Dónde leerlo:

  man swapon   →  /-p, --priority   /-a, --all   /Files with holes   (los archivos de swap)
  man mkswap   →  /-L   ·   man fstab  →  /swap
  man sfdisk   →  /--no-tell-kernel   /--append   ·   man partprobe
EOF
}

preparar() {
    disco_limpiar >/dev/null 2>&1 || return 1
    disco_armar_datos >/dev/null 2>&1
}

_activas() { swapon --show --noheadings 2>/dev/null | grep -c .; }
_prio() { swapon --show=NAME,PRIO --noheadings 2>/dev/null | awk -v n="$1" '$1 == n {print $2}'; }
_fstab_swap() { awk -v q="$1" '$0 !~ /^[ \t]*#/ && $3 == "swap" && index($1, q) {print; exit}' /etc/fstab 2>/dev/null; }

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="la memoria y la swap de tu VM"
DEMO_CMD[1]='free -h
swapon --show
cat /proc/swaps'
DEMO_TXT[1]="free -h: la RAM y la línea Swap (en 0 si tu VM no tiene ninguna). swapon --show lista las
áreas activas (vacío si no hay); /proc/swaps es lo mismo, como lo cuenta el kernel."

DEMO_TIT[2]="por dentro: una swap de prueba de 64M, que nace y se va"
DEMO_UNO[2]=1
DEMO_CMD[2]='sudo fallocate -l 64M /mnt/practica/datos/demo.swap
sudo chmod 600 /mnt/practica/datos/demo.swap
sudo mkswap /mnt/practica/datos/demo.swap
sudo swapon /mnt/practica/datos/demo.swap
swapon --show
sudo swapoff /mnt/practica/datos/demo.swap
sudo rm /mnt/practica/datos/demo.swap'
DEMO_TXT[2]="mkswap escribe una cabecera (con su UUID) y swapon la suma: swapon --show la lista, con su
prioridad (un número negativo, porque no pediste ninguna). swapoff la saca y el archivo se
puede borrar. Todo en /mnt/practica/datos, el disco de práctica."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TIPO[1]=respuesta
PASO_TXT[1]="¿Cuántas áreas de swap tiene activas tu VM ahora? (Respondé con un número.)"
PASO_RESP[1]='@_activas'
PASO_AYUDA[1]="swapon tiene una opción que lista las activas, una por línea."
PASO_AYUDA2[1]="swapon --show (con --noheadings, sin el título) y contá las líneas (wc -l)."
PASO_SOL[1]="swapon --show --noheadings | grep -c ."
PASO_OK[1]="Ese es el punto de partida. Muchas instalaciones de Ubuntu traen un /swap.img (un archivo);
otras, nada. free -h lo muestra en la línea Swap. Lo que agregues en esta lección se suma
a lo que ya tenga tu VM, sin tocarlo."

PASO_TXT[2]="Agregá al disco de práctica una partición 2 de 512 MiB, de tipo swap, y preparala como swap con
la etiqueta SWAP (todavía sin activarla)."
PASO_AYUDA[2]="El disco está en uso: sfdisk con las dos opciones para eso y --append (tipo S), partprobe y mkswap."
PASO_AYUDA2[2]="printf ',512M,S\n' | sudo sfdisk --no-reread --no-tell-kernel --append /dev/sdb
sudo partprobe /dev/sdb   y   sudo mkswap -L SWAP /dev/sdb2. lsblk -f /dev/sdb2: swap y SWAP."
PASO_SOL[2]="printf ',512M,S\n' | sudo sfdisk -q --no-reread --no-tell-kernel --append \$DISCO && sudo partprobe \$DISCO && sudo mkswap -L SWAP \$DISCO2 >/dev/null"
PASO_OK[2]="lsblk -f: la partición 2 dice swap y SWAP. La partición 1 y su montaje siguen igual:
--append no toca lo que ya estaba. Sin --append, sfdisk escribía la tabla ENTERA de nuevo:
adiós partición 1 (y lo que tenía). Sin partprobe, lsblk no mostraba sdb2 hasta reiniciar."
verificar_2() {
    check_eq "la partición 2 mide 512 MiB" 536870912 "$(lsblk -bdno SIZE "$DISCO2" 2>/dev/null)"
    check_eq "es swap" swap "$(disco_info "$DISCO2" FSTYPE)"
    check_eq "con la etiqueta SWAP" SWAP "$(disco_info "$DISCO2" LABEL)"
    check_eq "la partición 1 sigue montada" "$DISCO1" "$(findmnt -no SOURCE /mnt/practica/datos 2>/dev/null)"
}

PASO_TXT[3]="Activala, y que quede activa al arrancar: una línea en fstab, por UUID y con nofail."
PASO_AYUDA[3]="swapon, y una línea con none y swap en las columnas 2 y 3."
PASO_AYUDA2[3]="sudo swapon /dev/sdb2, y:
echo \"UUID=\$(lsblk -no UUID /dev/sdb2) none swap sw,nofail 0 0\" | sudo tee -a /etc/fstab
Comprobá: swapon --show"
PASO_SOL[3]="sudo swapon \$DISCO2 && echo \"UUID=\$(lsblk -no UUID \$DISCO2) none swap sw,nofail 0 0\" | sudo tee -a /etc/fstab >/dev/null && sudo systemctl daemon-reload"
PASO_OK[3]="swapon --show ya la lista, y free -h suma 512M a la línea Swap. Con la línea en fstab, al
arrancar systemd la activa sola. Si un día sacás el disco, nofail hace que la VM arranque
igual (sin esa swap)."
verificar_3() {
    if swapon --show=NAME --noheadings 2>/dev/null | grep -qx "$DISCO2"; then pass "la partición 2 está activa como swap"; else fail "la partición 2 está activa como swap" "en swapon --show" "no está"; fi
    local l; l=$(_fstab_swap "$(disco_info "$DISCO2" UUID)")
    if [ -n "$l" ]; then pass "está en fstab, por UUID, como swap"; else fail "está en fstab, por UUID, como swap" "UUID=… none swap sw,nofail 0 0" "no hay"; return; fi
    if awk '{print $4}' <<< "$l" | tr ',' '\n' | grep -qx nofail; then pass "con nofail"; else fail "con nofail" "sw,nofail" "$(awk '{print $4}' <<< "$l")"; fi
}

PASO_TXT[4]="Ahora un archivo de swap de 256 MiB, /mnt/practica/datos/swapfile (en el disco de práctica),
activo, y que solo root lo pueda leer."
PASO_AYUDA[4]="Cuatro pasos: reservar el lugar, los permisos, mkswap y swapon."
PASO_AYUDA2[4]="sudo fallocate -l 256M /mnt/practica/datos/swapfile; sudo chmod 600 (el archivo);
sudo mkswap (el archivo); sudo swapon (el archivo). swapon --show lo lista como file."
PASO_SOL[4]="sudo fallocate -l 256M /mnt/practica/datos/swapfile && sudo chmod 600 /mnt/practica/datos/swapfile && sudo mkswap /mnt/practica/datos/swapfile >/dev/null && sudo swapon /mnt/practica/datos/swapfile"
PASO_OK[4]="swapon --show: una partición y un archivo. El archivo es más flexible (se agranda o se
borra sin particionar), por eso es lo que usa Ubuntu por defecto (/swap.img).
Con 644, swapon lo activaba igual, con un aviso: y cualquiera podía leer tu memoria."
verificar_4() {
    local f=/mnt/practica/datos/swapfile
    if swapon --show=NAME --noheadings 2>/dev/null | grep -qx "$f"; then pass "el archivo está activo como swap"; else fail "el archivo está activo como swap" "en swapon --show" "no está"; fi
    check_eq "mide 256 MiB" 268435456 "$(stat -c %s "$f" 2>/dev/null)"
    check_eq "solo root lo lee (600)" 600 "$(stat -c %a "$f" 2>/dev/null)"
}

PASO_TXT[5]="Que el archivo se use ANTES que la partición (prioridad 10), y que quede así al arrancar
(en fstab, con nofail)."
PASO_AYUDA[5]="La prioridad se elige al activar: desactivalo y activalo con -p. Y en fstab, pri=."
PASO_AYUDA2[5]="sudo swapoff (el archivo) && sudo swapon -p 10 (el archivo). En fstab:
/mnt/practica/datos/swapfile none swap sw,pri=10,nofail 0 0"
PASO_SOL[5]="sudo swapoff /mnt/practica/datos/swapfile && sudo swapon -p 10 /mnt/practica/datos/swapfile && echo '/mnt/practica/datos/swapfile none swap sw,pri=10,nofail 0 0' | sudo tee -a /etc/fstab >/dev/null && sudo systemctl daemon-reload"
PASO_OK[5]="swapon --show: el archivo con PRIO 10 y la partición con un número negativo: el kernel llena
primero el archivo. La línea de fstab hace lo mismo al arrancar (pri=10).
Solo con fstab, sin el swapoff y el swapon, la prioridad no cambiaba hasta reiniciar."
verificar_5() {
    local f=/mnt/practica/datos/swapfile pf pp l
    pf=$(_prio "$f"); pp=$(_prio "$DISCO2")
    check_eq "el archivo tiene prioridad 10" 10 "$pf"
    if [ -n "$pp" ] && [ -n "$pf" ] && (( pf > pp )); then pass "y se usa antes que la partición"; else fail "y se usa antes que la partición" "PRIO del archivo > PRIO de la partición" "${pf:-?} contra ${pp:-?}"; fi
    l=$(_fstab_swap "$f")
    if [ -n "$l" ] && awk '{print $4}' <<< "$l" | tr ',' '\n' | grep -qx 'pri=10' && awk '{print $4}' <<< "$l" | tr ',' '\n' | grep -qx nofail; then pass "en fstab, con pri=10 y nofail"; else fail "en fstab, con pri=10 y nofail" "$f none swap sw,pri=10,nofail 0 0" "${l:-no hay}"; fi
}

cierre() {
    cat <<'EOF'
  1. ¿Para qué sirve la swap, y por qué no es "RAM extra"?
  2. ¿Por qué un archivo de swap tiene que ser 600?
  3. ¿Qué va en las columnas DÓNDE y TIPO de fstab para una swap?
  4. Con dos áreas de swap, ¿cuál usa primero el kernel?
EOF
}
