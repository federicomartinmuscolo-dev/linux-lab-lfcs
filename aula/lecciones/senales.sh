# Lección del Aula · procesos, parte 3 de 3: señales (desbloquea el átomo "procesos")
# Versión 4 (cápsula). Cierra la serie procesos → trabajos → senales.
LECCION_ID=senales
LECCION_VERSION=4
LECCION_TITULO="Procesos 3/3: señales, cómo se le habla a un proceso (kill, pkill)"
LECCION_ATOMO=procesos
LECCION_MINUTOS=25
LECCION_COMANDOS="kill pkill killall"
LECCION_APRENDES='kill no mata: manda una SEÑAL; TERM (15) pide terminar y se puede atrapar; KILL (9) no se puede atrapar; STOP y CONT pausan y siguen; pkill -x NOMBRE: por nombre, sin el PID'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: las señales, cómo se le habla a un proceso"
teoria_1() {
    cat <<'EOF'
Una SEÑAL es un aviso que el kernel le entrega a un proceso. Cada una tiene un número y un
nombre. El proceso puede tener preparado qué hacer con casi todas (atraparlas), salvo dos.

   1  HUP    'colgaron la terminal'. Muchos servicios la usan para 'releé tu config'
   2  INT    interrumpir: lo que manda Ctrl+C
   9  KILL   matar YA. No se puede atrapar ni ignorar: el kernel lo saca
  15  TERM   'terminá, por favor'. Es la que manda kill por defecto. El programa puede
             atraparla para cerrar prolijo (guardar, borrar temporales), o ignorarla
  19  STOP   pausar. Tampoco se puede atrapar       20 TSTP  Ctrl+Z (sí se atrapa)
  18  CONT   seguir (después de STOP o Ctrl+Z)

   kill -l                la lista completa       kill -l 15   → TERM

Mandarlas (kill no 'mata': MANDA una señal; el nombre es histórico):

   kill 4188              TERM al PID 4188
   kill -TERM 4188 · kill -15 4188 · kill -s TERM 4188      lo mismo, escrito de 3 formas
   kill -9 4188           KILL
   kill -STOP 4188 · kill -CONT 4188     pausar y seguir
   pkill -x sleep         TERM a todos los que se llaman sleep (mismas opciones que pgrep)
   killall sleep          parecido, por nombre exacto

La regla de oro: primero TERM, y KILL solo si no responde. Con KILL el programa no tiene
oportunidad de cerrar bien: archivos a medio escribir, temporales que quedan, una base de
datos que al volver tiene que repararse.

Cómo atrapa una señal un script de bash:

   trap 'echo "me pidieron terminar"; rm -f /tmp/mio.$$; exit 0' TERM

Demos 1 y 2: TERM atrapada contra KILL, y STOP/CONT con el estado T.
EOF
}

# ── programas de práctica ──────────────────────────────────────────────────
# (programa_practica, del motor: se cortan solos a los 15 minutos, o al rehacer la lección,
#  aunque estén detenidos)
TEORIA_TIT[2]="Errores típicos, machete y dónde leerlo"
teoria_2() {
    cat <<'EOF'
  ✘ kill 4188   y el proceso sigue: atrapó o ignora TERM   → esperá, y recién ahí kill -9
  ✘ kill -9 de entrada, siempre: no deja cerrar prolijo     → primero TERM
  ✘ pkill sleep   y mató también a 'sleepy'                 → pkill -x sleep
  ✘ un proceso en Z (zombi) y kill -9 no lo saca: ya terminó; lo recoge su PADRE

Machete:

  kill PID (TERM) · kill -9 PID (KILL) · kill -STOP / -CONT PID · kill -l (la lista)
  pkill -x NOMBRE · killall NOMBRE          por nombre
  ps -o pid,stat,cmd -p PID                 el estado: T detenido, Z zombi
  kill %1                                   también con el número de trabajo (lección de trabajos)

Dónde leerlo:

  man 7 signal  →  /Standard signals      man kill · man pkill  →  /-x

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

DEMO_TIT[1]="por dentro: TERM se puede atrapar, KILL no"
DEMO_UNO[1]=1
DEMO_CMD[1]='./trabajador & t=$!
./terco & r=$!
sleep 0.3; kill $t $r; sleep 0.5
cat trabajador.log terco.log
ps -o pid,stat,comm -p $t,$r
kill -9 $r; sleep 0.3
ps -o pid,stat,comm -p $r || echo "terco ya no existe"
rm -f trabajador.log terco.log'
DEMO_TXT[1]="Los dos recibieron TERM. trabajador la atrapó con trap, escribió su log y salió; terco
también la atrapó pero no salió: sigue vivo. KILL no le pregunta al programa: el kernel lo
sacó sin que pudiera escribir nada. Por eso, primero TERM; KILL, al final."

DEMO_TIT[2]="pausar y seguir: STOP, CONT y el estado T"
DEMO_UNO[2]=1
DEMO_CMD[2]='./contador & c=$!
sleep 0.3; ps -o pid,stat,comm -p $c
kill -STOP $c; sleep 0.3; ps -o pid,stat,comm -p $c
kill -CONT $c; sleep 0.3; ps -o pid,stat,comm -p $c
kill $c'
DEMO_TXT[2]="S es durmiendo (esperando su sleep). Con STOP pasó a T: detenido, no usa CPU, pero
conserva todo (memoria, archivos abiertos). Con CONT volvió a S, desde donde estaba. Es lo
mismo que hace Ctrl+Z, con la diferencia de que STOP no se puede atrapar."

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

PASO_TXT[2]="Pedile a trabajador que TERMINE, de la forma amable (la que le deja cerrar prolijo)."
PASO_AYUDA[2]="kill manda señales; sin decirle cuál, manda la amable."
PASO_AYUDA2[2]="La señal 'terminá, por favor' es TERM (15), y es la que kill manda por defecto.
trabajador la atrapa y escribe en trabajador.log antes de salir. Con el PID guardado:
kill \$(cat trabajador.pid)"
PASO_SOL[2]='kill $(cat trabajador.pid)'
PASO_OK[2]="trabajador recibió TERM, escribió 'cierro prolijo' en trabajador.log y salió.
Con kill -9 no habría log: KILL no le da al programa ni un instante.
Así terminan bien los servicios: guardan, cierran conexiones, borran temporales."
verificar_2() {
    if [ -z "$(_vivos trabajador)" ]; then pass "trabajador ya no corre"; else fail "trabajador ya no corre" "ningún trabajador vivo" "$(_vivos trabajador | grep -c .) vivo(s)"; fi
    if grep -q 'recibí TERM' trabajador.log 2>/dev/null; then pass "terminó con TERM (dejó su log)"
    else fail "terminó con TERM (dejó su log)" "la línea de TERM en trabajador.log" "no está: ¿fue con otra señal?"; fi
}

PASO_TXT[3]="Ahora lanzá ./terco en segundo plano y terminalo. (Spoiler: no hace caso a la primera.)"
PASO_AYUDA[3]="Probá lo amable primero. Si no alcanza, ¿qué señal no se puede ignorar?"
PASO_AYUDA2[3]="terco atrapa TERM y no sale: escribe en terco.log y sigue. Las dos señales que
ningún programa puede atrapar ni ignorar son KILL (9) y STOP. Para terminar: kill -9 PID
(o kill -KILL PID)."
PASO_SOL[3]='./terco & p=$!; sleep 0.5; kill $p; sleep 1; kill -9 $p'
PASO_OK[3]="terco ignoró TERM (está en terco.log) y KILL lo sacó: esa no se puede atrapar.
Es la secuencia correcta en la vida real: TERM, esperar unos segundos, y KILL solo si
hace falta.
Si hubieras ido directo con -9, no sabrías si el programa sabía cerrar bien."
verificar_3() {
    if [ -z "$(_vivos terco)" ]; then pass "terco ya no corre"; else fail "terco ya no corre" "ningún terco vivo" "$(_vivos terco | grep -c .) vivo(s)"; fi
    if grep -q 'ignoro' terco.log 2>/dev/null; then pass "primero probaste con TERM"
    else fail "primero probaste con TERM" "que terco haya recibido TERM antes" "terco.log no lo tiene: fuiste directo a KILL"; fi
}

PASO_TXT[4]="Lanzá ./contador en segundo plano, guardá su PID en contador.pid, y PAUSALO (que siga
existiendo, pero detenido)."
PASO_AYUDA[4]="Hay una señal que detiene sin terminar."
PASO_AYUDA2[4]="STOP pausa un proceso (como Ctrl+Z, pero desde afuera y sin que se pueda atrapar).
Queda en estado T. Algo así:
./contador & echo \$! > contador.pid; kill -___ \$(cat contador.pid)"
PASO_SOL[4]='./contador & echo $! > contador.pid; sleep 0.5; kill -STOP $(cat contador.pid)'
PASO_OK[4]="contador está en estado T (detenido): no usa CPU, pero conserva su memoria y sus
archivos abiertos.
Mirá: ps -o pid,stat,comm -p \$(cat contador.pid)  →  T.
Sirve para frenar un momento algo pesado sin perder lo que lleva hecho."
verificar_4() {
    [ -f contador.pid ] || { fail "existe contador.pid" "un archivo con el PID" "no existe"; return; }
    local p; p=$(tr -d ' \r\n' < contador.pid)
    if [ -z "$p" ] || ! _vivos contador | grep -qx "$p"; then fail "contador.pid tiene el PID de un contador vivo" "el PID de ./contador" "${p:-vacío}"; return; fi
    check_eq "contador está detenido (estado T)" T "$(_estado "$p")"
}

PASO_TXT[5]="Hacé que contador SIGA desde donde estaba (sin lanzarlo de nuevo)."
PASO_AYUDA[5]="La señal opuesta a STOP."
PASO_AYUDA2[5]="CONT (continuar) despierta a un proceso detenido, con todo lo que tenía. Es lo que
hacen fg y bg con los trabajos de la shell. kill -CONT \$(cat contador.pid)"
PASO_SOL[5]='kill -CONT $(cat contador.pid)'
PASO_OK[5]="contador volvió a S (durmiendo entre vuelta y vuelta): el mismo PID, desde donde estaba.
Si contador fuera un trabajo de tu shell, bg %N hacía lo mismo, y fg además lo traía al
primer plano."
verificar_5() {
    local p; p=$(tr -d ' \r\n' < contador.pid 2>/dev/null)
    if [ -z "$p" ] || ! _vivos contador | grep -qx "$p"; then fail "contador sigue vivo, con el mismo PID" "el PID de contador.pid, vivo" "no está"; return; fi
    local e; e=$(_estado "$p")
    if [ "$e" != T ]; then pass "contador ya no está detenido"; else fail "contador ya no está detenido" "un estado distinto de T" "T"; fi
}

PASO_TXT[6]="Lanzá ./durmiente TRES veces en segundo plano, y guardá en durmientes.txt los PID de
todos los durmiente (uno por línea), buscándolos por nombre."
PASO_AYUDA[6]="Hay un comando que busca procesos por nombre y devuelve sus PID."
PASO_AYUDA2[6]="pgrep NOMBRE imprime los PID, uno por línea. Con -x pide el nombre exacto. Algo así:
./durmiente & ./durmiente & ./durmiente &   y después:  pgrep -x durmiente > durmientes.txt"
PASO_SOL[6]='./durmiente & ./durmiente & ./durmiente & sleep 0.3; pgrep -x durmiente > durmientes.txt'
PASO_OK[6]="Tres PID, sin copiar nada de ps a mano.
pgrep -a durmiente los muestra con la línea de comando; pgrep -c, cuántos hay.
Con ps aux | grep durmiente te aparecía además la línea del propio grep."
verificar_6() {
    local v; v=$(_vivos durmiente)
    check_eq "hay tres durmiente vivos" 3 "$(grep -c . <<< "$v")"
    check_conjunto "durmientes.txt tiene sus PID" durmientes.txt "$v"
}

PASO_TXT[7]="Terminá TODOS los durmiente de una vez, por nombre (sin escribir sus PID)."
PASO_AYUDA[7]="El hermano de pgrep que, en vez de listar, manda una señal."
PASO_AYUDA2[7]="pkill acepta las mismas opciones que pgrep y les manda TERM a todos los que
coincidan. Con -x, solo los que se llaman exactamente así:  pkill -x durmiente"
PASO_SOL[7]='pkill -x durmiente'
PASO_OK[7]="Los tres recibieron TERM y terminaron.
Sin -x, pkill durmiente también le mandaba TERM a un 'durmiente2' o a 'mi-durmiente'.
Antes de un pkill en un servidor, probá la misma búsqueda con pgrep -a: ves a quién le
va a llegar."
verificar_7() {
    if [ -z "$(_vivos durmiente)" ]; then pass "no queda ningún durmiente"; else fail "no queda ningún durmiente" 0 "$(_vivos durmiente | grep -c .) vivo(s)"; fi
}

cierre() {
    cat <<'EOF'
  1. ¿Qué diferencia hay entre TERM y KILL? ¿Por qué primero TERM?
  2. ¿Qué hacen STOP y CONT? ¿Qué estado muestra ps de un proceso detenido?
  3. ¿Por qué pkill -x y no pkill solo?
EOF
}
