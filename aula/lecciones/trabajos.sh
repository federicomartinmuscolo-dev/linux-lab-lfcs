# Lección del Aula · procesos, parte 2 de 3: trabajos en segundo plano y prioridad (sin desafío
# propio: lo desbloquea senales). Versión 4 (cápsula). Parte 1: mirarlos. Parte 3: señales.
LECCION_ID=trabajos
LECCION_VERSION=4
LECCION_TITULO="Procesos 2/3: segundo plano (&, \$!, jobs, fg, bg) y prioridad (nice)"
LECCION_ATOMO=
LECCION_MINUTOS=20
LECCION_COMANDOS="jobs fg bg nice renice nohup disown setsid"
# kill en los demos (para terminar el proceso del ejemplo): su lección es la de señales
LECCION_ADELANTA="kill"
LECCION_APRENDES='comando & lo deja corriendo en segundo plano, y $! es su PID; Ctrl+Z lo pausa, bg lo sigue atrás y fg lo trae adelante; jobs lista los de esta terminal; nice -n 19: último en la fila; renice a uno que ya corre'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: trabajos de la shell, &, Ctrl+Z, jobs, fg y bg"
teoria_1() {
    cat <<'EOF'
Tu shell lleva la cuenta de los procesos que lanzaste desde ESA terminal: los TRABAJOS
(jobs). Cada uno tiene un número chico (%1, %2), distinto del PID.

   comando &        lanzarlo en SEGUNDO PLANO: la shell no lo espera. Imprime [1] PID
   $!               el PID del último lanzado con &   (guardalo: pid=$!)
   Ctrl+Z           pausar el que está en PRIMER plano (le manda TSTP: queda en estado T)
   jobs -l          la lista, con PID y estado (Running, Stopped)
   fg %1            traerlo al primer plano (y seguir, si estaba pausado)
   bg %1            que siga, pero en segundo plano
   kill %1          a los trabajos se les puede mandar señales con %N (lección de señales)

   La escena típica: lanzaste algo largo y te olvidaste del &.
      Ctrl+Z  →  bg  →  ya tenés la terminal, y el proceso sigue trabajando.

Cuando cerrás la terminal, la shell le manda HUP a sus trabajos, y casi todos mueren.
Para que algo sobreviva:

   nohup comando &          ignora HUP; la salida va a nohup.out
   disown %1                la shell se 'olvida' de ese trabajo (no le manda HUP)
   setsid comando           en una sesión nueva, sin terminal
   (y para servicios de verdad: systemd, la próxima lección)

Ojo: jobs, fg, bg y %N son de ESTA shell. En otra terminal no ves esos trabajos (pero sí
los procesos, con ps o pgrep).

Demo 1: un trabajo en segundo plano, $! y jobs.
EOF
}

# ── programas de práctica ──────────────────────────────────────────────────
# (programa_practica, del motor: se cortan solos a los 15 minutos, o al rehacer la lección,
#  aunque estén detenidos)
TEORIA_TIT[2]="Prioridad, errores típicos y dónde leerlo"
teoria_2() {
    cat <<'EOF'
Prioridad: el valor NICE va de -20 (el menos amable: más CPU) a 19 (cede a todos); lo
normal es 0.
   nice -n 10 comando       lanzarlo ya con nice 10
   renice -n 15 -p 4188     cambiárselo a uno que ya corre      (ps -o pid,ni,cmd: la NI)
   Sin root, solo podés hacerte MÁS amable. nice 19 no es 'más lento': es 'último en la
   fila' (un respaldo que no frena el resto de la máquina). Demo 2.

  ✘ cerraste la terminal y se cortó lo que corría con &     → nohup, disown o setsid
  ✘ renice -n 0 -p 4188   y Permission denied: bajar el nice es de root
  ✘ echo $!  mucho después: es el PID del ÚLTIMO lanzado con &, no de cualquiera

Machete:

  comando & · $! · Ctrl+Z · jobs -l · fg %1 · bg %1 · nohup · disown
  nice -n 10 cmd · renice -n 15 -p PID · ps -o pid,ni,cmd

Dónde leerlo:

  man bash  →  /JOB CONTROL      man nice · man renice

Con esto ya podés ir a los pasos: aula paso
EOF
}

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

DEMO_TIT[1]="un trabajo en segundo plano, \$! y jobs"
DEMO_UNO[1]=1
DEMO_CMD[1]='sleep 50 &
echo "PID con \$!: $!"
jobs -l
kill %1; sleep 0.2
jobs -l'
DEMO_TXT[1]="& lo mandó a segundo plano; \$! guardó su PID, y jobs lo muestra con su número de trabajo
[1]. A los trabajos se les habla con %1. Después de kill, jobs lo muestra como terminado
(Terminated) una vez, y después desaparece de la lista."

DEMO_TIT[2]="nice y renice, mirados con ps"
DEMO_UNO[2]=1
DEMO_CMD[2]='nice -n 5 sleep 60 & s=$!
ps -o pid,ni,comm -p $s
renice -n 12 -p $s
ps -o pid,ni,comm -p $s
renice -n 3 -p $s
kill $s'
DEMO_TXT[2]="nice lo lanzó con 5. renice lo subió a 12 sin problema (más amable). Volver a 3 dio
Permission denied: bajar el nice, aunque sea a algo positivo, es de root."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TXT[1]="Lanzá ./trabajador en SEGUNDO PLANO y guardá su PID en trabajador.pid (sin copiarlo
a mano)."
PASO_AYUDA[1]="& lo manda a segundo plano, y hay una variable con el PID del último lanzado así."
PASO_AYUDA2[1]="Después de un comando con &, la variable \$! tiene su PID. Se puede todo en una
línea:  ./trabajador & echo \$! > trabajador.pid"
PASO_SOL[1]='./trabajador & echo $! > trabajador.pid'
PASO_OK[1]="trabajador corre en segundo plano y su PID quedó en trabajador.pid.
\$! es la forma confiable de saber el PID de lo que acabás de lanzar: no hay que buscarlo
después con ps.
(Los programas de práctica se cortan solos a los 15 minutos.)"
verificar_1() {
    [ -f trabajador.pid ] || { fail "existe trabajador.pid" "un archivo con el PID" "no existe"; return; }
    local p; p=$(tr -d ' \r\n' < trabajador.pid)
    if [ -n "$p" ] && _vivos trabajador | grep -qx "$p"; then pass "trabajador.pid tiene el PID de un trabajador vivo"
    else fail "trabajador.pid tiene el PID de un trabajador vivo" "el PID de ./trabajador, corriendo" "${p:-vacío} ($(_vivos trabajador | grep -c .) trabajadores vivos)"; fi
}

PASO_TXT[2]="Lanzá ./durmiente TRES veces en segundo plano, y guardá en durmientes.txt los PID de
todos los durmiente (uno por línea), buscándolos por nombre."
PASO_AYUDA[2]="Hay un comando que busca procesos por nombre y devuelve sus PID."
PASO_AYUDA2[2]="pgrep NOMBRE imprime los PID, uno por línea. Con -x pide el nombre exacto. Algo así:
./durmiente & ./durmiente & ./durmiente &   y después:  pgrep -x durmiente > durmientes.txt"
PASO_SOL[2]='./durmiente & ./durmiente & ./durmiente & sleep 0.3; pgrep -x durmiente > durmientes.txt'
PASO_OK[2]="Tres PID, sin copiar nada de ps a mano.
pgrep -a durmiente los muestra con la línea de comando; pgrep -c, cuántos hay.
Con ps aux | grep durmiente te aparecía además la línea del propio grep."
verificar_2() {
    local v; v=$(_vivos durmiente)
    check_eq "hay tres durmiente vivos" 3 "$(grep -c . <<< "$v")"
    check_conjunto "durmientes.txt tiene sus PID" durmientes.txt "$v"
}

PASO_TXT[3]="Lanzá ./pesado en segundo plano con la prioridad más baja que se pueda (el nice más
amable), y guardá su PID en pesado.pid."
PASO_AYUDA[3]="nice va de -20 (el menos amable) a 19 (el más amable)."
PASO_AYUDA2[3]="nice -n VALOR comando lo lanza con ese nice. El más amable es 19. Con & y \$! como en
el paso 1:  nice -n 19 ./pesado & echo \$! > pesado.pid"
PASO_SOL[3]='nice -n 19 ./pesado & echo $! > pesado.pid'
PASO_OK[3]="pesado corre con nice 19: si alguien más quiere CPU, pesado cede; si la CPU está libre,
la usa entera.
Si ya estaba corriendo, renice -n 19 -p PID hacía lo mismo.
Volver a 0 no se puede sin root: probá renice -n 0 -p \$(cat pesado.pid)."
verificar_3() {
    [ -f pesado.pid ] || { fail "existe pesado.pid" "un archivo con el PID" "no existe"; return; }
    local p; p=$(tr -d ' \r\n' < pesado.pid)
    if [ -z "$p" ] || ! _vivos pesado | grep -qx "$p"; then fail "pesado.pid tiene el PID de un pesado vivo" "el PID de ./pesado" "${p:-vacío}"; return; fi
    check_eq "pesado corre con el nice más amable" 19 "$(ps -o ni= -p "$p" | tr -d ' ')"
}

PASO_TIPO[4]=respuesta
PASO_TXT[4]="Para cerrar: ¿qué variable de bash tiene el PID del último programa que lanzaste con &?"
PASO_RESP[4]='$!|!'
PASO_AYUDA[4]="La usaste en los pasos anteriores, para guardar los PID."
PASO_AYUDA2[4]="Es una de las variables especiales de dos caracteres, como \$? o \$#."
PASO_SOL[4]='echo "\$!"'
PASO_OK[4]="\$!: el PID del último trabajo en segundo plano. Hay que guardarlo enseguida (echo \$! > f):
el próximo & lo pisa.
Sus parientes: \$\$ el PID de tu shell, \$? el código del último comando."

cierre() {
    cat <<'EOF'
  1. ¿Qué hace el & al final de un comando? ¿Para qué sirve $!?
  2. ¿Qué diferencia hay entre Ctrl+Z, bg y fg?
  3. ¿Qué significa nice 19? ¿Por qué sin root no podés bajar el nice?
EOF
}
