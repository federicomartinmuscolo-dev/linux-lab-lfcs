# Lección del Aula · el mapa del sistema, parte 3 de 3: los montajes (desbloquea "fhs-sistema")
# Versión 4 (cápsula). Cierra la serie fhs-datos → fhs-virtual → fhs-montajes.
LECCION_ID=fhs-montajes
LECCION_VERSION=4
LECCION_TITULO="El mapa del sistema 3/3: los montajes, findmnt, /mnt, /media y /boot"
LECCION_ATOMO=fhs-sistema
LECCION_MINUTOS=25
LECCION_COMANDOS="findmnt"
LECCION_REQUIERE="findmnt"
LECCION_INSTALAR="sudo apt install util-linux"
LECCION_APRENDES="un montaje: un sistema de archivos enchufado en una carpeta; findmnt -T RUTA; findmnt -t TIPOS, con -n -o -l; /mnt a mano y /media solo; /boot, el arranque"

# ── teoría ──────────────────────────────────────────────────────────────────
TEORIA_TIT[1]="El modelo: el árbol está hecho de pedazos enchufados"
teoria_1() {
    cat <<'EOF'
En la parte 2 viste carpetas que no están en el disco. ¿Cómo conviven con las que sí?
Un MONTAJE es un sistema de archivos 'enchufado' en una carpeta del árbol: el disco en /,
el kernel en /proc, la memoria en /tmp. El árbol que ves es la suma de esos pedazos.

   /mnt      para montar un disco A MANO y por un rato
   /media    donde se montan SOLOS los USB que enchufás (/media/alumno/PENDRIVE)
   /boot     el kernel (vmlinuz-…), su disco de arranque inicial (initrd.img-…) y el
             cargador (grub). A veces es un montaje aparte. Sin esto no arranca: lo arma
             apt (lección de apt) al instalar un kernel, no se toca a mano

findmnt lista los montajes. Sus columnas:

   TARGET    dónde está montado (la carpeta)
   SOURCE    de dónde sale: un disco (/dev/sda2), o el kernel
   FSTYPE    el tipo: ext4 (un disco), tmpfs (memoria), proc, sysfs…
   OPTIONS   cómo: rw (lectura y escritura), ro (solo lectura)…

Demo 1: findmnt sin nada, y /boot.
EOF
}

TEORIA_TIT[2]="findmnt -T y findmnt -t: por ruta o por tipo"
teoria_2() {
    cat <<'EOF'
   findmnt -T RUTA          ¿en qué montaje vive esta RUTA? Sirve con cualquier carpeta o
                            archivo, aunque no sea un punto de montaje   (T de Target)
   findmnt -t TIPO,TIPO     solo los montajes de esos TIPOS, separados por coma y sin
                            espacios: -t proc,sysfs,tmpfs                 (t de type)
   -n                       sin la línea de títulos (no headings)
   -o COL,COL               solo esas columnas: -o TARGET,FSTYPE
   -l                       en lista, sin las ramitas ├─ del árbol (mejor para grep)

   Se combinan: findmnt -n -o FSTYPE -T /tmp   →  tmpfs

   Ojo 1: -T y -t son opciones DISTINTAS. Mayúscula: le das UNA ruta. Minúscula: le das
          TIPOS. findmnt -t /proc no encuentra nada (no hay un tipo llamado "/proc").
   Ojo 2: findmnt mira una ruta por vez. Para varias, un bucle (lección de bucles):
          for d in /proc /sys; do findmnt -T $d; done

Demo 2: findmnt -T y findmnt -t.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ findmnt -t /tmp   (minúscula con una ruta)  → -T /tmp
  ✘ montar un USB a mano en /media
    /media es del escritorio, que monta solo.   → a mano, en /mnt
  ✘ editar algo en /boot a mano                 → no: lo arma apt al instalar un kernel

Machete:

   findmnt -T RUTA (una ruta) · -t TIPO,TIPO · -n sin títulos · -o COLUMNAS · -l lista
   /mnt a mano · /media solo · /boot kernel y arranque
   tipos: ext4 disco · tmpfs memoria · proc · sysfs · devtmpfs

Dónde leerlo:

   man findmnt   →  /--target   /--types   /--output
   man hier      →  /\/mnt   /\/media   /\/boot

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    cat > casos.txt <<'EOF'
1 el kernel con el que arranca la máquina
2 un disco que montás a mano, por un rato
3 un pendrive que el escritorio monta solo al enchufarlo
EOF
}

_CASOS=([1]="/boot" [2]="/mnt" [3]="/media")
_acepta() {   # RESPUESTA LISTA → 0 si la respuesta es una de la lista o está adentro
    local r=${1%/} a
    for a in $2; do [ "$r" = "$a" ] || [[ $r == "$a"/* ]] && return 0; done
    return 1
}
_virtuales() {   # las carpetas de primer nivel de / que el kernel arma en memoria
    local d t
    for d in /*/; do
        d=${d%/}; [ -L "$d" ] && continue
        t=$(findmnt -n -o FSTYPE "$d" 2>/dev/null | head -n1)
        case $t in proc|sysfs|devtmpfs|tmpfs) echo "${d#/}" ;; esac
    done
    return 0
}

# ── demos ───────────────────────────────────────────────────────────────────
DEMO_TIT[1]="findmnt sin nada, y /boot"
DEMO_CMD[1]='findmnt | head -15
ls /boot'
DEMO_TXT[1]="El árbol de montajes: / arriba, y colgando de él /proc, /sys, /dev, /run… cada uno con su
tipo. En /boot, si es una máquina de verdad o una VM, el kernel (vmlinuz) y el initrd
(en WSL puede estar vacía: el kernel lo pone Windows)."

DEMO_TIT[2]="findmnt -T por carpeta, y findmnt -t por tipo"
DEMO_CMD[2]='for d in /proc /sys /dev /run /tmp /; do findmnt -n -o TARGET,FSTYPE -T $d; done
findmnt -l -n -o TARGET,FSTYPE -t sysfs,proc'
DEMO_TXT[2]="El bucle le pregunta a findmnt -T por cada carpeta, de a una: /proc, /sys, /dev y /run son
sistemas de archivos 'de mentira' (proc, sysfs, devtmpfs, tmpfs) que arma el kernel; / es
ext4, el disco de verdad. findmnt -t hace lo inverso: le das TIPOS y te dice dónde están."

# ── pasos ───────────────────────────────────────────────────────────────────
PASO_TIPO[1]=respuesta
PASO_TXT[1]="¿Qué tipo de sistema de archivos tiene / (la raíz) en esta máquina?"
PASO_RESP[1]='@findmnt -n -o FSTYPE -T /'
PASO_AYUDA[1]="findmnt te dice qué está montado en una carpeta, y de qué tipo."
PASO_AYUDA2[1]="findmnt -T CARPETA muestra el sistema de archivos que contiene esa carpeta. La columna
FSTYPE es el tipo; -n -o FSTYPE deja solo eso: findmnt -n -o FSTYPE -T /"
PASO_SOL[1]='findmnt -n -o FSTYPE -T /'
PASO_OK[1]="Ese es el disco de verdad: casi siempre ext4 (o btrfs, o xfs).
Todo lo que no tiene un montaje propio vive ahí: /etc, /usr, /home…
salvo que alguno esté en otro disco: findmnt -T /home te lo dice."

PASO_TIPO[2]=respuesta
PASO_TXT[2]="¿Y qué tipo de sistema de archivos tiene /tmp?"
PASO_RESP[2]='@findmnt -n -o FSTYPE -T /tmp'
PASO_AYUDA[2]="La misma pregunta que el paso anterior, con otra ruta."
PASO_AYUDA2[2]="findmnt -n -o FSTYPE -T /tmp. Si sale el mismo tipo que /, /tmp está en el disco; si sale
tmpfs, está en la memoria."
PASO_SOL[2]='findmnt -n -o FSTYPE -T /tmp'
PASO_OK[2]="En Ubuntu, casi siempre tmpfs: /tmp vive en la MEMORIA. Es rápido, y se vacía al
apagar: no dejes nada importante. /var/tmp, en cambio, está en el disco y sobrevive al
reinicio (lección de la FHS, parte 3)."

PASO_TXT[3]="casos.txt tiene 3 cosas. Escribí en ubicacion.txt, para cada una, en qué carpeta va, una
por línea: el número y la carpeta (por ejemplo: 1 /alguna/carpeta)."
PASO_AYUDA[3]="Una es del arranque; las otras dos son para montar: ¿a mano o solo?"
PASO_AYUDA2[3]="El kernel → /boot. A mano → /mnt. Lo que se monta solo al enchufarlo → /media.
Para escribirlo de una: un here-document (lección de redirecciones):
  cat > ubicacion.txt << 'EOF' … EOF"
PASO_SOL[3]="cat > ubicacion.txt << 'EOF'
1 /boot
2 /mnt
3 /media
EOF"
PASO_OK[3]="Esas son las de la norma. La trampa: /mnt y /media parecen lo mismo, pero /media es
del escritorio (crea /media/USUARIO/NOMBRE solo), y /mnt es tuya, para un montaje a mano
y por un rato (lección de discos: mount)."
verificar_3() {
    [ -f ubicacion.txt ] || { fail "existe ubicacion.txt" "un archivo" "no existe"; return; }
    local n d bien=0 mal=""
    for n in 1 2 3; do
        d=$(awk -v n="$n" '$1 == n {print $2; exit}' ubicacion.txt | tr -d '\r')
        if [ -n "$d" ] && _acepta "$d" "${_CASOS[n]}"; then bien=$(( bien + 1 )); else mal+="$n "; fi
    done
    if [ "$bien" = 3 ]; then pass "los 3 casos están en su carpeta"
    else fail "los 3 casos están en su carpeta" "3 de 3" "$bien de 3 (revisá: ${mal% })"; fi
}

PASO_TIPO[4]=respuesta
PASO_TXT[4]="¿En qué carpeta está montado el sistema de archivos de tipo proc?"
PASO_RESP[4]='/proc'
PASO_AYUDA[4]="Ahora al revés: sabés el TIPO y buscás la carpeta. Es la otra opción de findmnt."
PASO_AYUDA2[4]="findmnt -t (minúscula) filtra por tipo: findmnt -n -o TARGET -t proc. Ojo: -T (mayúscula)
es para preguntar por una ruta."
PASO_SOL[4]='findmnt -n -o TARGET -t proc'
PASO_OK[4]="/proc: el kernel monta ahí su sistema de archivos de procesos en cada arranque.
-T pregunta '¿qué hay en esta ruta?' y -t '¿dónde están los de este tipo?'.
Confundirlas es el error más común con findmnt: mirá cuál es mayúscula."

PASO_TXT[5]="Guardá en virtuales.txt las carpetas de primer nivel de / (sin la barra, una por línea) que
NO están en el disco: las que arma el kernel en memoria (proc, sysfs, devtmpfs o tmpfs)."
PASO_AYUDA[5]="findmnt filtra por TIPO con -t y los tipos separados por coma. Con -l sale en lista, con
-n sin títulos y con -o TARGET solo la carpeta. Después te quedás con las de primer nivel
(una sola /)."
PASO_AYUDA2[5]="findmnt -l -n -o TARGET -t proc,sysfs,devtmpfs,tmpfs lista todos los montajes de esos
tipos, también los de adentro (/run/user/1000, /dev/shm…). Quedate con los de un solo
nivel, con grep -E '^/[^/]+\$' (lección de grep), y sacales la barra con tr -d /
(lección de cut y tr). sort -u por si alguno se repite."
PASO_SOL[5]="findmnt -l -n -o TARGET -t proc,sysfs,devtmpfs,tmpfs | grep -E '^/[^/]+\$' | tr -d / | sort -u > virtuales.txt"
PASO_OK[5]="proc, sys, dev, run (y tmp, si está en memoria): ninguna ocupa disco.
Por eso un du -sh / (du: lección de discos) da cosas raras si no le ponés -x (no cruzar a otros sistemas de
archivos), y por eso un respaldo de / no tiene que incluirlas: se regeneran solas.
Con esto aprobás la serie y se desbloquea el desafío fhs-sistema."
verificar_5() { check_conjunto "virtuales.txt tiene las carpetas que el kernel arma en memoria" virtuales.txt "$(_virtuales)"; }

cierre() {
    cat <<'EOF'
  1. ¿Qué es un montaje? ¿Qué te dicen TARGET, SOURCE y FSTYPE?
  2. ¿Qué diferencia hay entre findmnt -T y findmnt -t?
  3. ¿Qué diferencia hay entre /mnt y /media?
  4. Sin mirar: ¿qué carpetas de / están en memoria, y cómo lo comprobás?
EOF
}
