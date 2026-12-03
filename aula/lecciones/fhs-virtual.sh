# Lección del Aula · el mapa del sistema, parte 2 de 3: lo que no es disco (sin desafío propio: lo
# desbloquea fhs-montajes). Versión 4 (cápsula). Parte 1: fhs-datos. Parte 3: fhs-montajes.
LECCION_ID=fhs-virtual
LECCION_VERSION=4
LECCION_TITULO="El mapa del sistema 2/3: /proc, /sys, /dev y /run, lo que no es disco"
LECCION_ATOMO=
LECCION_MINUTOS=20
LECCION_COMANDOS="uname nproc"
LECCION_REQUIERE="readlink"
LECCION_INSTALAR="sudo apt install coreutils"
LECCION_APRENDES="/proc: el kernel te contesta al leer; uname -r; /sys: el hardware; /dev: los dispositivos (c y b); /run y /var/run"

# ── teoría ──────────────────────────────────────────────────────────────────
TEORIA_TIT[1]="El modelo: carpetas que el kernel arma en el momento"
teoria_1() {
    cat <<'EOF'
En la parte 1 viste dónde va lo que está en el disco. Hay una tercera clase de carpetas:
las que NO están en ningún disco. El kernel las ARMA en memoria, en el momento en que las
mirás. Por eso sus archivos 'pesan 0' y su contenido cambia solo.

   /proc     los PROCESOS (una carpeta por PID: lección de procesos) y datos del kernel:
             /proc/version, /proc/cpuinfo, /proc/meminfo
   /sys      el HARDWARE y los drivers, como árbol: /sys/class/net (las interfaces)

cat /proc/version no lee un archivo guardado: le pregunta al kernel, y el kernel contesta.
uname -r te da solo el número de versión del kernel que está corriendo:

   cat /proc/version   →  Linux version 6.x.y-… (quién lo compiló, cuándo…)
   uname -r            →  6.x.y-…

Demo 1: /proc y /sys, mirados de cerca.
EOF
}

TEORIA_TIT[2]="Los dispositivos como archivos: /dev, y lo que corre ahora: /run"
teoria_2() {
    cat <<'EOF'
   /dev      los DISPOSITIVOS como archivos: /dev/sda (un disco), /dev/null (el agujero
             negro), /dev/zero (ceros sin fin), /dev/tty (tu terminal)

En ls -l, la primera letra dice el tipo. Ya conocés -, d y l; /dev suma dos:

   c   de CARÁCTER: se lee y escribe de a un byte, en orden (una terminal, /dev/null)
   b   de BLOQUE: se lee de a bloques, en cualquier lugar (un disco: /dev/sda)

   /run      lo que está corriendo AHORA, desde el último arranque: los PIDs de los
             servicios, los sockets. Se vacía al apagar. /var/run es un enlace a /run,
             para los programas viejos que todavía la buscan

¿Y /tmp? En Ubuntu también suele estar en memoria (lo confirmás en la parte 3, con
findmnt, en la parte 3): por eso se vacía al apagar.

Demo 2: /dev y /run.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ du -sh / (du: lección de discos) y números rarísimos
    du también entra a /proc, que no es disco.  → du -x: no cruzar a otro sistema de
    archivos (lección de discos)
  ✘ respaldar /proc o /sys
    Se regeneran solas en cada arranque: un respaldo de / las deja afuera.
  ✘ 'ls -l /proc/version dice 0, está vacío'
    Es del kernel: el contenido aparece al leerlo.

Machete:

   /proc procesos y kernel · /sys hardware · /dev dispositivos · /run lo de ahora
   uname -r          la versión del kernel
   ls -l: c carácter · b bloque · /var/run → /run

Dónde leerlo:

   man hier     →  /\/proc   /\/dev   /\/run
   man 5 proc   →  qué hay en /proc, archivo por archivo

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() { :; }

# ── demos ───────────────────────────────────────────────────────────────────
DEMO_TIT[1]="/proc y /sys: no son archivos guardados"
DEMO_CMD[1]='cat /proc/version
uname -r
ls -l /proc/version
ls /sys/class/net'
DEMO_TXT[1]="/proc/version 'pesa' 0 y sin embargo tiene texto: lo escribe el kernel cuando lo leés.
uname -r da el mismo número de versión. /sys/class/net, una entrada por interfaz de red."

DEMO_TIT[2]="/dev y /run"
DEMO_CMD[2]='ls -l /dev/null /dev/zero
ls /run | head -8
ls -ld /var/run'
DEMO_TXT[2]="/dev/null y /dev/zero empiezan con c: son dispositivos de carácter. /run tiene lo de los
servicios que andan ahora. Y /var/run es un enlace (la l y la flecha) a /run."

# ── pasos ───────────────────────────────────────────────────────────────────
PASO_TIPO[1]=respuesta
PASO_TXT[1]="Leé /proc/version. ¿Qué versión de kernel dice? (el número que sigue a 'Linux version')"
PASO_RESP[1]='@uname -r'
PASO_AYUDA[1]="Es un archivo de texto: se lee como cualquier otro."
PASO_AYUDA2[1]="cat /proc/version muestra una línea: 'Linux version NÚMERO (quién lo compiló)…'. El número
es la versión del kernel que está corriendo AHORA. uname -r da solo ese número."
PASO_SOL[1]='uname -r'
PASO_OK[1]="Ese archivo no está guardado en ningún disco: al leerlo, el kernel te contesta.
Por eso ls -l /proc/version dice tamaño 0, y por eso cambia solo si actualizás el kernel
y reiniciás. Todo /proc es así (lección de procesos: /proc/PID)."

PASO_TIPO[2]=respuesta
PASO_TXT[2]="¿Cuántos procesadores (núcleos) ve el kernel? Cada uno aparece en /proc/cpuinfo como una
línea que empieza con 'processor'."
PASO_RESP[2]='@grep -c ^processor /proc/cpuinfo'
PASO_AYUDA[2]="Es texto: buscás las líneas que empiezan con una palabra y las contás."
PASO_AYUDA2[2]="grep -c cuenta las líneas que coinciden, y ^ ancla al principio (lección de grep):
grep -c '^processor' /proc/cpuinfo"
PASO_SOL[2]="grep -c '^processor' /proc/cpuinfo"
PASO_OK[2]="Ese es el número de núcleos que ve el kernel (el comando nproc dice lo mismo).
/proc/cpuinfo no está en el disco: el kernel lo escribe en el momento con lo que sabe del
procesador. /proc/meminfo hace lo mismo con la memoria."

PASO_TIPO[3]=respuesta
PASO_TXT[3]="¿Qué tipo de archivo es /dev/null? Respondé con la primera letra que muestra ls -l."
PASO_RESP[3]='c'
PASO_AYUDA[3]="ls -l muestra el tipo en el primer carácter: - archivo, d carpeta, l enlace… y hay más."
PASO_AYUDA2[3]="ls -l /dev/null: la primera letra no es - ni d. Es la de los dispositivos de CARÁCTER (los
que se leen de a un byte, como una terminal). Los discos son b, de bloque."
PASO_SOL[3]='ls -l /dev/null | cut -c1'
PASO_OK[3]="c: un dispositivo de carácter. /dev/null no guarda nada: todo lo que le escribís
desaparece, y leerlo da 'fin de archivo' al toque. Por eso 2>/dev/null tira los errores.
ls -l /dev/sda (si hay) empieza con b: un disco, de bloque."

PASO_TIPO[4]=respuesta
PASO_TXT[4]="¿Cuántas interfaces de red ve el kernel? Hay una entrada por interfaz en una carpeta de
/sys."
PASO_RESP[4]='@_interfaces'
_interfaces() { ls /sys/class/net | wc -l; }   # en PASO_RESP, | separa respuestas: el cálculo va en una función
PASO_AYUDA[4]="El hardware está en /sys, ordenado por clase. Las de red están en class/net."
PASO_AYUDA2[4]="ls /sys/class/net muestra una entrada por interfaz (lo, eth0 o ens33…). Contalas con
wc -l: ls /sys/class/net | wc -l"
PASO_SOL[4]='ls /sys/class/net | wc -l'
PASO_OK[4]="Una de esas es siempre lo: la interfaz de loopback, la de 127.0.0.1 (la máquina
hablándose a sí misma). Las otras son las placas de red, reales o virtuales.
ip link (lección de red) muestra las mismas, con más detalle."

PASO_TIPO[5]=respuesta
PASO_TXT[5]="Para cerrar: ¿a dónde apunta /var/run?"
PASO_RESP[5]='@readlink /var/run|/run'
PASO_AYUDA[5]="Es un enlace, como /bin. Y lo que corre AHORA tiene su carpeta en memoria."
PASO_AYUDA2[5]="readlink /var/run (lección de enlaces). Lo que antes se guardaba en /var/run (PIDs,
sockets) hoy va en /run, que está en memoria: no tiene sentido guardar en disco algo que
vale solo hasta apagar."
PASO_SOL[5]='readlink /var/run'
PASO_OK[5]="/run (o ../run): /var/run quedó como enlace para los programas viejos que la buscan.
/run se arma en cada arranque, en memoria: los PIDs y sockets de lo que corre AHORA.
En la parte 3 vas a ver cómo saber qué carpetas están en memoria y cuáles en el disco."

cierre() {
    cat <<'EOF'
  1. ¿Qué tienen de especial /proc y /sys? ¿Por qué sus archivos 'pesan 0'?
  2. ¿Qué diferencia hay entre un dispositivo c y uno b? Dá un ejemplo de cada uno.
  3. ¿Por qué /run no está en el disco?
EOF
}
