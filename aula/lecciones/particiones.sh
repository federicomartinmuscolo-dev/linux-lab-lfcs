# Lección del Aula · discos, parte 2 de 3: particionar una imagen (sin desafío propio: lo desbloquea
# formatear). Versión 4 (cápsula). Todo sobre archivos de imagen: nada pide root.
LECCION_ID=particiones
LECCION_VERSION=4
LECCION_TITULO="Discos 2/3: particionar una imagen (truncate y sfdisk)"
LECCION_ATOMO=
LECCION_MINUTOS=20
LECCION_COMANDOS="truncate fallocate dd sfdisk fdisk"
LECCION_REQUIERE="sfdisk jq"
LECCION_INSTALAR="sudo apt install util-linux jq"
LECCION_APRENDES='una imagen es un archivo que hace de disco: truncate -s 64M; sfdisk escribe la tabla desde un guion: label: gpt y una línea por partición; sfdisk -l la muestra y -d la respalda; la primera partición empieza en el sector 2048 (alineación)'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: una imagen hace de disco, y sfdisk le escribe la tabla"
teoria_1() {
    cat <<'EOF'
Un archivo de imagen, de un tamaño exacto:

   truncate -s 64M disco.img      lo crea 'vacío' (disperso: no ocupa lugar hasta que se usa)
   fallocate -l 64M disco.img     lo reserva de verdad
   dd if=/dev/zero of=disco.img bs=1M count=64      la forma clásica (escribe ceros)

   M es MiB (1024 × 1024 bytes). 64M = 67108864 bytes = 131072 sectores de 512.

sfdisk escribe la tabla de particiones a partir de un GUION (ideal para scripts y examen):

   printf 'label: gpt\n,20M\n,\n' | sfdisk disco.img
      label: gpt   el tipo de tabla (o dos, para MBR)
      ,20M         una partición: empieza donde toque, mide 20 MiB
      ,            otra: empieza donde toque, hasta el final

   sfdisk -l disco.img           ver la tabla (inicio, fin, sectores, tamaño, tipo)
   sfdisk -d disco.img           la tabla como guion (sirve de respaldo: sfdisk x < respaldo)
   sfdisk -J disco.img           en JSON (para scripts)

   Por qué la primera partición empieza en el sector 2048: la ALINEACIÓN. 2048 × 512 = 1 MiB.
   Los discos modernos trabajan en bloques grandes; empezar en un múltiplo de 1 MiB evita que
   cada escritura toque dos bloques físicos. Las herramientas lo hacen solas.

   (fdisk hace lo mismo con un menú interactivo: n nueva, p ver, w guardar. Para discos de
   verdad: sudo fdisk /dev/sdb. Hay otros programas para lo mismo.)

Demos 1 y 2: una imagen, una tabla GPT y cómo verla, y la tabla como respaldo.
EOF
}

TEORIA_TIT[2]="Errores típicos, machete y dónde leerlo"
teoria_2() {
    cat <<'EOF'
  ✘ sfdisk disco.img   y se queda esperando
    Lee el guion de la entrada: le faltó el printf … |  (o un < archivo).
  ✘ printf 'label: gpt,20M,'   sin los \n: todo en una línea, y sfdisk no lo entiende
  ✘ usar la imagen de práctica con un disco de verdad: sfdisk /dev/sda PISA la tabla
    → en un disco real, sfdisk -d primero (el respaldo), y con root

Machete:

  truncate -s 64M x.img · fallocate -l 64M x.img
  printf 'label: gpt\n,20M\n,\n' | sfdisk x.img · sfdisk -l x.img · sfdisk -d x.img

GPT contra MBR (label: gpt o label: dos):

   gpt   hasta 128 particiones y discos de más de 2 TB: lo de las máquinas con UEFI
   dos   la tabla vieja (MBR): hasta 4 primarias, o 3 y una extendida; discos de hasta
         2 TB. Todavía aparece en máquinas viejas y en algunos pendrives
   sfdisk -l lo dice en la línea Disklabel type; lsblk -o NAME,PTTYPE, en todos los discos

Dónde leerlo:

  man sfdisk  →  /INPUT FORMATS     man truncate  →  /-s

Con esto ya podés ir a los pasos: aula paso
EOF
}
_inicio() { sfdisk -l disco.img 2>/dev/null | awk '$1 == "disco.img1" {print $2}'; }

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

DEMO_TIT[1]="una imagen, una tabla GPT, y cómo verla"
DEMO_UNO[1]=1
DEMO_CMD[1]='truncate -s 32M demo.img
ls -l demo.img; du -h demo.img
printf "label: gpt\n,10M\n,\n" | sfdisk -q demo.img
sfdisk -l demo.img | tail -4
sfdisk -d demo.img | tail -2'
DEMO_TXT[1]="truncate creó un archivo de 32 MiB que casi no ocupa (ls dice 32M, du casi nada: es
disperso). sfdisk le escribió una tabla GPT con dos particiones: la primera empieza en el
sector 2048 (1 MiB, por alineación) y mide 10 MiB; la segunda, hasta el final. -d da la
tabla como guion: sirve de respaldo."

DEMO_TIT[2]="la tabla como guion: respaldarla"
DEMO_CMD[2]='truncate -s 16M otra.img
printf "label: gpt\n,4M\n,4M\n,\n" | sfdisk -q otra.img
sfdisk -d otra.img > tabla.txt
tail -n 3 tabla.txt'
DEMO_TXT[2]="Tres particiones (4 MiB, 4 MiB y el resto). sfdisk -d escribe la tabla en el mismo formato
que lee: ese tabla.txt es un respaldo. Si un día la tabla se rompe, sfdisk otra.img < tabla.txt
la vuelve a escribir igual."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TXT[1]="Creá el archivo de imagen disco.img de exactamente 64 MiB."
PASO_AYUDA[1]="Hay un comando que crea (o corta) un archivo de un tamaño exacto."
PASO_AYUDA2[1]="truncate -s TAMAÑO archivo lo deja de ese tamaño (64M = 64 MiB). También fallocate -l 64M,
o dd con bs=1M count=64."
PASO_SOL[1]='truncate -s 64M disco.img'
PASO_OK[1]="disco.img mide 67108864 bytes (64 × 1024 × 1024): un disco de juguete.
Con truncate es disperso: ls -l dice 64M pero du casi nada, hasta que se escriba.
Para el sistema, ahora es solo un archivo; las herramientas de discos lo aceptan igual."
verificar_1() { check_eq "disco.img mide 64 MiB" 67108864 "$(stat -c %s disco.img 2>/dev/null)"; }

PASO_TXT[2]="Escribile a disco.img una tabla de particiones GPT con dos particiones: la primera de 20
MiB y la segunda con todo el resto."
PASO_AYUDA[2]="sfdisk lee un guion: el tipo de tabla y una línea por partición."
PASO_AYUDA2[2]="El guion de sfdisk: 'label: gpt' y después una línea por partición con inicio,tamaño
(vacío = 'donde toque' y 'hasta el final'):
printf 'label: gpt\\n,20M\\n,\\n' | sfdisk disco.img"
PASO_SOL[2]="printf 'label: gpt\n,20M\n,\n' | sfdisk -q disco.img"
PASO_OK[2]="disco.img tiene una tabla GPT con dos particiones. sfdisk -l disco.img las muestra.
En un disco de verdad aparecerían /dev/sdb1 y /dev/sdb2.
sfdisk -d disco.img > tabla.txt es el respaldo de la tabla: sfdisk disco.img < tabla.txt la
vuelve a escribir igual."
verificar_2() {
    local j; j=$(_dk disco.img)
    check_eq "la tabla es GPT" gpt "$(jq -r '.partitiontable.label // empty' <<< "$j" 2>/dev/null)"
    check_eq "tiene dos particiones" 2 "$(jq -r '.partitiontable.partitions | length' <<< "$j" 2>/dev/null)"
    check_eq "la primera mide 20 MiB" 40960 "$(jq -r '.partitiontable.partitions[0].size // empty' <<< "$j" 2>/dev/null)"
}

PASO_TIPO[3]=respuesta
PASO_TXT[3]="¿Qué tipo de tabla de particiones tiene ahora disco.img? (como lo dice sfdisk -l)"
PASO_RESP[3]='gpt'
PASO_AYUDA[3]="sfdisk -l disco.img: una de las primeras líneas dice el tipo (Disklabel type)."
PASO_AYUDA2[3]="sfdisk -l disco.img | grep -i 'label type'. Lo elegiste vos con label: en el guion."
PASO_SOL[3]="sfdisk -l disco.img | awk -F': ' '/[Ll]abel type/ {print \$2}'"
PASO_OK[3]="gpt: la tabla moderna (hasta 128 particiones, discos de más de 2 TB). La vieja es dos
(MBR): hasta 4 primarias, y discos de hasta 2 TB.
Las máquinas nuevas, con UEFI, usan gpt."

PASO_TIPO[4]=respuesta
PASO_TXT[4]="¿En qué sector empieza la primera partición de disco.img?"
PASO_RESP[4]='@_inicio'
PASO_AYUDA[4]="sfdisk -l disco.img lista las particiones con su Start (el sector de inicio)."
PASO_AYUDA2[4]="La columna Start de la línea disco.img1."
PASO_SOL[4]="sfdisk -l disco.img | awk '\$1 == \"disco.img1\" {print \$2}'"
PASO_OK[4]="2048: 2048 sectores de 512 bytes son 1 MiB. Las herramientas dejan ese lugar libre para
que las particiones queden ALINEADAS a 1 MiB: los discos modernos escriben en bloques
grandes, y una partición desalineada haría que cada escritura toque dos bloques."

cierre() {
    cat <<'EOF'
  1. ¿Qué es una imagen de disco? ¿Por qué truncate la crea 'sin ocupar lugar'?
  2. ¿Qué dice cada línea del guion 'label: gpt / ,20M / ,'?
  3. ¿Por qué la primera partición empieza en el sector 2048?
EOF
}
