# Lección del Aula · discos, parte 1 de 3: el modelo, y mirar (sin desafío propio: lo desbloquea
# formatear). Versión 4 (cápsula). Parte 2: particionar una imagen. Parte 3: formatear y montar.
LECCION_ID=discos
LECCION_VERSION=4
LECCION_TITULO="Discos 1/3: disco, partición, sistema de archivos, y mirar qué hay"
LECCION_ATOMO=
LECCION_MINUTOS=20
LECCION_COMANDOS="lsblk df du lsof"
LECCION_REQUIERE="lsblk"
LECCION_INSTALAR="sudo apt install util-linux"
LECCION_APRENDES='las capas: disco, partición, sistema de archivos y punto de montaje; lsblk: el árbol de dispositivos; df -h: cuánto lugar queda en cada montaje; du -sh: cuánto ocupa una carpeta; du -s X/* | sort -n: lo que más pesa'

# ── teoría ──────────────────────────────────────────────────────────────────
TEORIA_TIT[1]="El modelo: disco, partición, sistema de archivos, punto de montaje"
teoria_1() {
    cat <<'EOF'
Entre un disco y 'ls /home' hay cuatro capas. Cada comando de esta lección trabaja en UNA:

   1. DISPOSITIVO DE BLOQUES   el disco entero, visto como una tira de bytes numerada en
                               SECTORES (de 512 bytes): /dev/sda, /dev/nvme0n1, /dev/vdb
   2. PARTICIONES              el disco cortado en pedazos, anotados en una TABLA al
                               principio: /dev/sda1, /dev/sda2 (/dev/nvme0n1p1 en NVMe).
                               Dos formatos de tabla: GPT (el moderno) y MBR o 'dos'
                               (el viejo: 4 primarias y discos de hasta 2 TB)
   3. SISTEMA DE ARCHIVOS      la estructura que ordena una partición en archivos y
                               carpetas: ext4 (lo común en Linux), xfs (Red Hat), vfat
                               (USB, EFI), y swap (no es de archivos: memoria de intercambio)
   4. PUNTO DE MONTAJE         una CARPETA donde 'aparece' ese sistema de archivos:
                               /dev/sda2 montado en /home → ls /home lee de sda2

   En Linux hay UN solo árbol que empieza en /. Los demás discos se 'cuelgan' de carpetas
   de ese árbol: no hay C: ni D:.

Cada sistema de archivos tiene un UUID (un identificador único que se genera al formatear) y,
si querés, una ETIQUETA. Los nombres /dev/sdb pueden cambiar de un arranque a otro (si
agregás un disco, el orden cambia); el UUID no. Por eso /etc/fstab usa UUID.

Un ARCHIVO también puede hacer de disco: una 'imagen'. Particionarla, formatearla y leerla
por dentro no pide root, porque es tu archivo. Montarla sí (con un dispositivo loop). Así
practicás todo sin riesgo de romper un disco de verdad.

Demo 1: lsblk, el árbol de dispositivos de esta máquina.
EOF
}

TEORIA_TIT[2]="Mirar: lsblk, findmnt, df y du"
teoria_2() {
    cat <<'EOF'
   lsblk                     discos y particiones en árbol: tamaño, tipo y dónde están montados
   lsblk -f                  + sistema de archivos, etiqueta y UUID de cada uno
   lsblk -dn -o NAME,TYPE    solo los dispositivos (sin particiones), columnas a elección
   findmnt                   lo montado, en árbol         findmnt /home   ¿qué hay montado ahí?
   findmnt -n -o FSTYPE /    el tipo de sistema de archivos de /
   mount                     lo montado, en lista (en la parte 3; findmnt es más claro)
   blkid                     UUID, LABEL y TYPE (en la parte 3)

ESPACIO: dos preguntas distintas con dos comandos distintos.

   df -h                     ¿cuánto lugar queda en cada sistema de archivos? (disk free)
   df -h /home               el del sistema de archivos donde está /home
   df -i                     lo mismo, en INODOS (un disco se puede 'llenar' de archivos
                             chicos aunque queden bytes: se acaban los inodos)

   du -sh carpeta            ¿cuánto ocupa esta carpeta? (disk usage: suma lo de adentro)
   du -sh carpeta/*          cuánto ocupa cada cosa adentro
   du -s carpeta/* | sort -n      ordenadas de menor a mayor (en KB, sin -h, para que sort
                                  compare números)
   du -sh --apparent-size    el tamaño 'que dice ls' en vez de los bloques que ocupa

   df mira la partición desde afuera; du suma archivos. Si df dice 'lleno' y du no
   encuentra quién: un archivo borrado que un proceso todavía tiene abierto (lsof +L1).

Demos 2 y 3: findmnt y df, y du para encontrar lo que más pesa.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ du -sh * | sort -n   ordena mal (2G antes que 900M)                 → sort -h
  ✘ du -sh /   y números rarísimos: entra a /proc y a otros discos      → du -x
  ✘ df dice 100% y du no suma tanto: un borrado sigue abierto           → lsof +L1
  ✘ 'No space left on device' con espacio libre: no quedan inodos       → df -i

Machete:

  lsblk · lsblk -f · findmnt · df -h · df -i · du -sh X · du -sh X/* | sort -h

Dónde leerlo:

  man lsblk  →  /-f   /-o
  man df     →  /-h   /-i
  man du     →  /-s   /-x

Con esto ya podés ir a los pasos: aula paso
EOF
}
_uso() { df --output=pcent / 2>/dev/null | tail -n 1 | tr -d ' '; }
_uso_sin() { _uso | tr -d '%'; }
_datos() { du -sh datos 2>/dev/null | cut -f1; }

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
DEMO_TIT[1]="lsblk: el árbol de dispositivos de esta máquina"
DEMO_CMD[1]='lsblk
lsblk -dn -o NAME,SIZE,TYPE'
DEMO_TXT[1]="Cada disco (TYPE disk) con sus particiones (part) colgando, su tamaño y dónde está
montado (MOUNTPOINTS). Los loop son imágenes montadas (en Ubuntu, los snaps). Con -d solo
los dispositivos, sin las particiones; con -o elegís las columnas."

DEMO_TIT[2]="findmnt y df: qué está montado, y cuánto lugar queda"
DEMO_CMD[2]='findmnt -n -o TARGET,SOURCE,FSTYPE /
df -h / /tmp
df -i / | tail -1'
DEMO_TXT[2]="findmnt dice qué sistema de archivos está montado en / y de qué tipo. df -h muestra el
espacio de cada uno (Size, Used, Avail, Use%). df -i, los inodos: otra forma de llenarse."

DEMO_TIT[3]="por dentro: du para encontrar lo que más pesa"
DEMO_CMD[3]='du -sh datos
du -sh datos/*
du -s datos/* | sort -n | tail -1'
DEMO_TXT[3]="du -s suma todo lo de adentro (-h en K, M, G). Con datos/* sale una línea por carpeta.
Para ordenar: sin -h (en KB) y sort -n; la última línea es la más pesada. (Con -h hace falta
sort -h, que entiende las unidades.)"

# ── pasos ───────────────────────────────────────────────────────────────────
PASO_TIPO[1]=respuesta
PASO_TXT[1]="¿Cuántos DISCOS (dispositivos de tipo disk, sin contar particiones ni loop) ve esta
máquina?"
PASO_RESP[1]='@n=0; while read -r t; do [ "$t" = disk ] && n=$((n+1)); done < <(lsblk -dn -o TYPE); echo $n'
PASO_AYUDA[1]="lsblk los muestra; hay una columna TYPE."
PASO_AYUDA2[1]="lsblk -d muestra solo los dispositivos (sin las particiones). Con -o NAME,TYPE elegís
columnas; contá los que dicen disk (los loop son imágenes, no discos)."
PASO_SOL[1]="lsblk -dn -o TYPE | grep -cx disk"
PASO_OK[1]="Esos son los discos que ve el kernel (en una VM, los discos virtuales; en WSL, los que
arma Windows).
Las particiones de cada uno se ven con lsblk sin -d, colgando de su disco.
Los loop no son discos: son imágenes montadas (los snaps de Ubuntu, por ejemplo)."

PASO_TXT[2]="Guardá en pesada.txt el nombre de la carpeta de datos/ que más ocupa."
PASO_AYUDA[2]="du suma lo que ocupa cada carpeta; después, ordenar."
PASO_AYUDA2[2]="du -s datos/* da una línea por carpeta (KB y nombre). sort -n ordena por el número; la
última es la más grande. Te queda 'NÚMERO datos/X': quedate con el nombre."
PASO_SOL[2]="du -s datos/* | sort -n | tail -1 | awk '{print \$2}' | cut -d/ -f2 > pesada.txt"
PASO_OK[2]="videos: la que más ocupa.
Es la búsqueda de siempre cuando un disco se llena: du -sh /var/* | sort -h, y bajar por la
más grande. Con -h, ordená con sort -h (sort -n no entiende 'M' y 'G')."
verificar_2() { local r; r=$(head -n1 pesada.txt 2>/dev/null | tr -d '\r '); r=${r%/}; check_eq "pesada.txt tiene la carpeta más pesada" videos "${r##*/}"; }

PASO_TIPO[3]=respuesta
PASO_TXT[3]="¿Qué porcentaje de uso tiene el sistema de archivos de / según df?"
PASO_RESP[3]='@_uso|@_uso_sin'
PASO_AYUDA[3]="df -h / muestra solo el montaje de /. La columna Use% es el porcentaje."
PASO_AYUDA2[3]="df -h / y mirá Use%. (df --output=pcent / da solo esa columna.)"
PASO_SOL[3]="df --output=pcent / | tail -n 1 | tr -d ' '"
PASO_OK[3]="Ese es el porcentaje ocupado de la partición de /. Arriba del 90% empiezan los problemas:
los logs no se pueden escribir, apt falla, las bases de datos se cortan.
df mira el sistema de archivos entero; du, una carpeta: por eso sus números no coinciden."

PASO_TIPO[4]=respuesta
PASO_TXT[4]="¿Cuánto ocupa datos/ en total, como lo muestra du -sh? (por ejemplo: 1,9M o 1.9M)"
PASO_RESP[4]='@_datos'
PASO_AYUDA[4]="du -s suma todo lo de adentro; -h lo muestra en K, M o G."
PASO_AYUDA2[4]="du -sh datos: una sola línea, el tamaño y el nombre. Respondé con el tamaño, tal cual."
PASO_SOL[4]='du -sh datos | cut -f1'
PASO_OK[4]="Ese es el total de datos/ y todo lo que tiene adentro. Sin -s, du lista cada subcarpeta;
sin -h, en bloques de 1K.
Para encontrar qué es lo que más pesa: du -sh datos/* | sort -h (como en el paso 2)."

cierre() {
    cat <<'EOF'
  1. ¿Qué diferencia hay entre un disco, una partición y un sistema de archivos?
  2. ¿Qué diferencia hay entre df y du?
  3. ¿Por qué du -sh * | sort -n ordena mal? ¿Qué usás en cambio?
EOF
}
