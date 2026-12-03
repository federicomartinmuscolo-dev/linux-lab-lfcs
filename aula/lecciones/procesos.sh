# Lección del Aula · procesos, parte 1 de 3: qué es un proceso, y mirarlos (sin desafío propio: lo
# desbloquea senales). Versión 4 (cápsula). Parte 2: trabajos y prioridad. Parte 3: señales.
LECCION_ID=procesos
LECCION_VERSION=4
LECCION_TITULO="Procesos 1/3: qué es un proceso, y mirarlos (ps, pgrep, top)"
LECCION_ATOMO=
LECCION_MINUTOS=20
LECCION_COMANDOS="ps pgrep top htop pstree uptime"
# kill y pkill en los demos (para terminar el proceso del ejemplo): su lección es la de señales
LECCION_ADELANTA="kill pkill"
LECCION_APRENDES='un proceso es un programa corriendo, con un PID y un padre (PPID); su carpeta /proc/PID; ps aux y ps -ef: todos; ps -o: las columnas que quieras; pgrep -a NOMBRE en vez de ps | grep, y top en vivo'

# ── teoría ──────────────────────────────────────────────────────────────────
TEORIA_TIT[1]="El modelo: un proceso es un programa corriendo, con un número"
teoria_1() {
    cat <<'EOF'
Un PROGRAMA es un archivo (/usr/bin/sleep). Un PROCESO es ese programa CORRIENDO: tiene
memoria, archivos abiertos, una carpeta actual y una identidad. El kernel le da un número
único mientras vive, el PID (process id), y anota quién lo creó, el PPID (parent PID).

   $ echo $$          ← el PID de tu shell
   4120
   $ sleep 100 &      ← tu shell crea un proceso hijo
   [1] 4188
   $ ps -o pid,ppid,user,stat,cmd
       PID    PPID USER     STAT CMD
      4120    4100 alumno   Ss   -bash
      4188    4120 alumno   S    sleep 100       ← su padre es tu shell (4120)

Todo proceso tiene un padre, y así se forma un ÁRBOL. Arriba de todo está el PID 1
(systemd en Ubuntu): lo arranca el kernel y es el antepasado de todos.

   ps -ef --forest     el árbol, dibujado      pstree -p   lo mismo, más compacto

Cada proceso lleva:
   · el UID de quien lo lanzó (lección de grupos): por eso podés terminar los TUYOS,
     y los de otros solo con root
   · su carpeta actual, sus variables de entorno, sus archivos abiertos
   · un ESTADO (columna STAT):
        R  corriendo (o listo para correr)      S  durmiendo: esperando algo (lo normal)
        D  esperando el disco (no se puede interrumpir)
        T  detenido (Ctrl+Z o SIGSTOP)  Z  zombi: terminó y el padre no lo 'recogió'
     y letras extra: s líder de sesión, + en primer plano, < o N prioridad alta o baja

Todo eso está a la vista en /proc: una carpeta por PID, con archivos de texto que arma el
kernel en el momento.

   ls /proc/$$          cwd → la carpeta actual · cmdline · environ · status · fd/
   cat /proc/$$/status  nombre, estado, PPID, UID, memoria…

Demo 1: tu shell, un hijo, y su carpeta en /proc.
EOF
}

TEORIA_TIT[2]="Mirarlos: ps, pgrep y top"
teoria_2() {
    cat <<'EOF'
ps muestra una FOTO de los procesos. Tiene dos dialectos que conviven (por historia):

   ps aux       estilo BSD (sin guion): todos los procesos, con usuario, %CPU, %MEM
   ps -ef       estilo UNIX (con guion): todos, con UID, PID, PPID y el comando completo
   ps           solo los de esta terminal (casi nunca es lo que querés)

   Elegir columnas y ordenar (lo más útil para scripts):
   ps -eo pid,ppid,user,%mem,%cpu,stat,cmd --sort=-%mem | head    los que más memoria usan
   ps -o pid=,cmd= -p 4188        las columnas con = no tienen título (bueno para $( ))
   ps -u alumno                   los de un usuario

pgrep busca procesos por NOMBRE y devuelve sus PID (como grep, pero de procesos):

   pgrep sleep            los PID de los que se llaman sleep (o lo contienen: 'sleepy')
   pgrep -x sleep         nombre EXACTO
   pgrep -a sleep         con la línea de comando completa
   pgrep -u alumno bash   solo los de ese usuario
   pgrep -f 'sleep 100'   busca en la línea de comando completa, no solo el nombre
   pgrep -c sleep         cuántos hay

   ¿Por qué no ps aux | grep sleep? Porque el propio grep aparece en la lista (su línea
   de comando contiene 'sleep'), y además hay que recortar la columna del PID.

top muestra lo mismo que ps pero ACTUALIZADO cada segundos (q para salir; M ordena por
memoria, P por CPU, k mata). Para usarlo en un script: top -b -n 1 (una sola vuelta).

   La primera línea de top y el comando uptime muestran la CARGA (load average): cuántos
   procesos en promedio querían CPU en el último 1, 5 y 15 minutos. Comparala con la
   cantidad de núcleos (nproc): una carga de 4 en 4 núcleos es 'lleno', no 'roto'.

Demos 2 y 3: ps con columnas a medida, y pgrep contra ps | grep.
EOF
}

# ── programas de práctica ──────────────────────────────────────────────────
# (programa_practica, del motor: se cortan solos a los 15 minutos, o al rehacer la lección,
#  aunque estén detenidos)
TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ ps   solo, y no aparece el proceso que buscás
    Sin opciones muestra solo los de esta terminal.   → ps aux (o ps -ef)
  ✘ ps aux | grep sleep   y aparece una línea de más (el grep)   → pgrep -a sleep
  ✘ pgrep sleep   y aparece también 'sleepy'                     → pgrep -x sleep

Machete:

  ps aux · ps -ef --forest · ps -eo pid,ppid,user,stat,cmd --sort=-%mem
  pgrep -a NOMBRE · -x (exacto) · -u USR · -f (la línea entera)
  top (q sale · M por memoria · P por CPU) · uptime (la carga)
  /proc/PID        la carpeta de cada proceso

Dónde leerlo:

  man ps     →  /STANDARD FORMAT SPECIFIERS  (columnas de -o)  /PROCESS STATE CODES
  man pgrep  →  /-x   /-f      man 5 proc  →  /\/proc\/pid

Con esto ya podés ir a los pasos: aula paso
EOF
}
_init() { ps -p 1 -o comm= 2>/dev/null; }   # en PASO_RESP, | separa respuestas: el cálculo va en una función

preparar() {
    limpiar_practica trabajador terco contador durmiente pesado
    programa_practica trabajador 15 "trap 'echo \"recibí TERM: cierro prolijo\" >> trabajador.log; exit 0' TERM"
    programa_practica terco 15 "trap 'echo \"recibí TERM y la ignoro\" >> terco.log' TERM"
    programa_practica contador 15
    programa_practica durmiente 15
    programa_practica pesado 15
}

# los PID vivos con ese nombre y la carpeta actual de esta lección
_vivos() { vivos_aqui "$1"; }
_estado() { ps -o stat= -p "$1" 2>/dev/null | cut -c1; }

# ── demos ───────────────────────────────────────────────────────────────────
DEMO_TIT[1]="tu shell, un hijo, y su carpeta en /proc (kill lo termina: lección de señales)"
DEMO_UNO[1]=1
DEMO_CMD[1]='echo "mi PID: $$"
sleep 30 & hijo=$!
echo "el hijo: $hijo"
ps -o pid,ppid,stat,cmd -p $$,$hijo
grep -E "^(Name|State|PPid|Uid)" /proc/$hijo/status
readlink /proc/$hijo/cwd
kill $hijo'
DEMO_TXT[1]="El PPID del sleep es el PID de la shell que lo lanzó: así se arma el árbol. En
/proc/PID está todo lo que el kernel sabe de él (nombre, estado S de 'durmiendo', padre,
dueño) y su carpeta actual. Al final, kill le mandó TERM y terminó."

DEMO_TIT[2]="ps con columnas a medida, y ordenado"
DEMO_CMD[2]='ps -eo pid,ppid,user,%mem,stat,comm --sort=-%mem | head -6
ps -o pid=,comm= -p 1
ps -ef --forest | tail -5'
DEMO_TXT[2]="Con -o elegís las columnas y con --sort el orden (el - es de mayor a menor). Con = al
final de cada columna, ps no imprime títulos: ideal para guardar en una variable. El PID 1
es systemd, el antepasado de todos. --forest dibuja el árbol."

DEMO_TIT[3]="por dentro: pgrep contra ps | grep (pkill: lección de señales)"
DEMO_UNO[3]=1
DEMO_CMD[3]='sleep 41 & sleep 42 &
ps aux | grep "sleep 4"
echo "--- pgrep:"
pgrep -a -f "^sleep 4[12]$"
pkill -f "^sleep 4[12]$"'
DEMO_TXT[3]="ps | grep muestra también al propio grep, porque su línea de comando contiene el texto
que busca. pgrep busca en la lista de procesos sin aparecer en ella; -a agrega la línea de
comando y -f busca en ella (no solo en el nombre). pkill, con la misma búsqueda, les mandó
TERM a esos dos. Con pkill -x sleep habría terminado TODOS tus sleep, también los ajenos
a la demo: antes de un pkill, probá la búsqueda con pgrep -a."

# ── pasos ───────────────────────────────────────────────────────────────────
PASO_TIPO[1]=uso
PASO_TXT[1]="Mirá TODOS los procesos de la máquina, con el usuario de cada uno."
PASO_USO[1]='ps +(aux|axu|-ef|-eF|-ely|-e|-A|ax)|ps +.*-e.*-o|top|ps +-u'
PASO_AYUDA[1]="ps tiene dos estilos: uno sin guion (letras de BSD) y otro con guion."
PASO_AYUDA2[1]="ps solo muestra los de esta terminal. Para ver todos: ps aux (BSD: a todos los
usuarios, u formato con usuario, x también los que no tienen terminal) o ps -ef (UNIX: -e
todos, -f formato completo)."
PASO_SOL[1]='ps aux'
PASO_OK[1]="Cada línea es un proceso: usuario, PID, %CPU, %MEM, estado (STAT) y comando.
La mayoría están en S (durmiendo): esperando algo, sin usar CPU.
ps -ef da casi lo mismo con otras columnas (UID, PPID). Los dos sirven; elegí uno y
usalo siempre."

PASO_TIPO[2]=respuesta
PASO_TXT[2]="¿Cómo se llama el proceso número 1 de esta máquina, el primero que arranca el kernel?"
PASO_RESP[2]='@_init'
PASO_AYUDA[2]="ps -p PID te muestra un proceso por su número; -o comm= deja solo el nombre."
PASO_AYUDA2[2]="ps -p 1 -o comm=. (Con ps -ef también lo ves: es la primera línea, la de PID 1.)"
PASO_SOL[2]='ps -p 1 -o comm='
PASO_OK[2]="El PID 1 es el padre de todo: en Ubuntu, systemd (lección de systemd). Todos los demás
procesos son sus hijos, nietos…: ps -ef --forest lo dibuja como árbol.
Si un proceso se queda sin padre, lo 'adopta' el 1."

PASO_TIPO[3]=respuesta
PASO_TXT[3]="¿En qué carpeta están los datos del proceso 1 (su línea de comando, su entorno, su estado)?"
PASO_RESP[3]='/proc/1'
PASO_AYUDA[3]="Cada proceso tiene una carpeta en un sistema de archivos que arma el kernel."
PASO_AYUDA2[3]="/proc tiene una carpeta por PID (lección del mapa del sistema). La del 1 se llama como su
número."
PASO_SOL[3]='echo /proc/1'
PASO_OK[3]="/proc/1: ahí están cmdline, environ, status… ps y top leen de ahí.
cat /proc/\$\$/status muestra los datos de TU shell (\$\$ es su PID).
Cuando el proceso termina, su carpeta desaparece."

PASO_TIPO[4]=respuesta
PASO_TXT[4]="¿Qué programa muestra los procesos EN VIVO, actualizándose, ordenados por uso de CPU?"
PASO_RESP[4]='top|htop'
PASO_AYUDA[4]="ps saca una foto. Hay uno que es una película."
PASO_AYUDA2[4]="Se llama como 'los de arriba': los que más consumen quedan arriba. Se sale con q."
PASO_SOL[4]='echo top'
PASO_OK[4]="top: se actualiza cada 3 segundos. Adentro: M ordena por memoria, P por CPU, q sale.
Arriba muestra la carga (load average) y la memoria. htop es una versión más linda, si está
instalada. Para un script, ps; para mirar qué pasa ahora, top."

cierre() {
    cat <<'EOF'
  1. ¿Qué es un proceso? ¿Qué son el PID y el PPID?
  2. ¿Qué diferencia hay entre ps y top?
  3. ¿Por qué pgrep es mejor que ps aux | grep?
EOF
}
