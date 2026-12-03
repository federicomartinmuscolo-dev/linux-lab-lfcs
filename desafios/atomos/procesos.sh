# Átomo: procesos y señales (leer un ps, terminar por nombre, TERM antes que KILL, pausar, nice).
# Spoiler: contiene la solución. La sala lanza procesos de verdad, que se cortan solos al
# desaparecer su archivo (cuando se regenera la sala) o a la hora.

ATOMO_ID="procesos"
ATOMO_TITULO="Procesos y señales"
ATOMO_ACTO="IV"
ATOMO_COMANDOS="ps pgrep pkill kill renice sort"
ATOMO_TIEMPO_BASE=420

_USUARIOS=(root www-data postgres alumno ana)
# comando|puede ser padre (1/0)
_CMDS=("/usr/sbin/sshd -D|1" "/usr/sbin/cron -f|1" "-bash|1" "nginx: master process|1" "nginx: worker process|0"
       "postgres: checkpointer|0" "python3 app.py|0" "sleep 300|0" "vim notas.txt|0" "tar czf respaldo.tgz /srv|0"
       "rsync -a /srv /backup|0" "/usr/bin/node server.js|0" "top|0" "less /var/log/syslog|0")

_campo() { local IFS='|'; local -a p; read -r -a p <<< "$1"; printf '%s' "${p[$2]}"; }

plan() {
    local -a pool=() i
    case $NIVEL in
        0) TAREAS=(terminar) ;;
        1) TAREAS=(contar terminar) ;;
        2) TAREAS=(memoria terco pausar) ;;
        *) pool=(contar padre memoria terminar); tomar pool 2 TAREAS
           elegir terco pausar prioridad; TAREAS+=("$E") ;;
    esac
    ordenar_tareas contar padre memoria terminar terco pausar prioridad
    # ps.txt: 16 procesos inventados
    local n=16 k pid=1
    PS_USR=(); PS_PID=(); PS_PPID=(); PS_MEM=(); PS_STAT=(); PS_CMD=()
    local -a usrs=("${_USUARIOS[@]}"); (( NIVEL >= 2 )) && usrs+=(anabel)
    for (( k = 0; k < n; k++ )); do
        rnd_entre 3 140; pid=$(( pid + R ))
        elegir "${usrs[@]}"; PS_USR+=("$E")
        PS_PID+=("$pid")
        if (( k == 0 )); then PS_PPID+=(1); else rnd "$k"; PS_PPID+=("${PS_PID[R]}"); fi
        rnd_entre 1 89; PS_MEM+=("$(( R / 10 )).$(( R % 10 ))")
        elegir S S S Ss R S+ T; PS_STAT+=("$E")
        elegir "${_CMDS[@]}"; PS_CMD+=("$(_campo "$E" 0)")
    done
    # el que más memoria usa tiene dos cifras (y hay alguno con 9.x: la trampa del sort sin -n)
    rnd "$n"; T_MAX=$R; rnd_entre 10 39; PS_MEM[T_MAX]="$R.$(( R % 7 ))"
    local o=$(( (T_MAX + 1) % n )); PS_MEM[o]="9.$(( R % 9 + 1 ))"
    elegir "${_USUARIOS[@]}"; T_USR=$E
    PS_USR[3]=$T_USR    # al menos uno
    # padre: un proceso cuyo padre esté en la lista y sea un comando que tenga sentido como padre
    rnd_entre 4 $(( n - 1 )); T_HIJO=$R
    local pp; rnd 3; pp=$R; PS_PPID[T_HIJO]=${PS_PID[pp]}
    elegir "/usr/sbin/sshd -D" "-bash" "/usr/sbin/cron -f"; PS_CMD[pp]=$E; T_PADRE=$E
    # procesos de verdad
    elegir 5 10 15 19; T_NICE=$E
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · usuario $T_USR · hijo ${PS_PID[T_HIJO]} → $T_PADRE · máx %MEM ${PS_PID[T_MAX]} · nice $T_NICE"
}

# programas de práctica del motor (programa_practica): duran una hora, o hasta que se regenera la sala
_programa() { programa_practica "$1" 60 "${2:-:}"; }
_lanzar() { setsid "./$1" </dev/null >/dev/null 2>&1 & }
_vivos() { vivos_aqui "$1"; }

generar() {
    local k
    {
        printf '%-9s %6s %6s %-5s %-4s %s\n' USER PID PPID %MEM STAT COMMAND
        for k in "${!PS_PID[@]}"; do
            printf '%-9s %6s %6s %-5s %-4s %s\n' "${PS_USR[k]}" "${PS_PID[k]}" "${PS_PPID[k]}" "${PS_MEM[k]}" "${PS_STAT[k]}" "${PS_CMD[k]}"
        done
    } > ps.txt
    local esperan=0
    limpiar_practica minero vigia minero-jefe terco ruidoso lento
    if tiene terminar; then
        _programa minero ":"; _programa vigia ":"
        _lanzar minero; _lanzar minero; _lanzar minero; _lanzar vigia; esperan=$(( esperan + 4 ))
        if (( NIVEL >= 2 )); then _programa minero-jefe ":"; _lanzar minero-jefe; esperan=$(( esperan + 1 )); fi
    fi
    if tiene terco; then
        _programa terco "trap 'echo \"recibí TERM y la ignoro\" >> .terco.log' TERM"; _lanzar terco; esperan=$(( esperan + 1 ))
    fi
    if tiene pausar; then _programa ruidoso ":"; _lanzar ruidoso; esperan=$(( esperan + 1 )); fi
    if tiene prioridad; then _programa lento ":"; _lanzar lento; esperan=$(( esperan + 1 )); fi
    esperar_listos "$esperan"    # que todos tengan sus trampas puestas
    return 0
}

consigna() {
    local t k=1
    for t in "${TAREAS[@]}"; do
        case $t in
            contar)    echo "$k. ps.txt es una foto de los procesos de un servidor. ¿Cuántos procesos tiene el usuario $T_USR?"
                       echo "   Escribí el número en cuantos.txt." ;;
            padre)     echo "$k. En ps.txt: ¿qué comando es el PADRE del proceso con PID ${PS_PID[T_HIJO]}? Escribilo en padre.txt." ;;
            memoria)   echo "$k. En ps.txt: ¿qué PID tiene el proceso que usa más memoria (%MEM)? Escribilo en memoria.txt." ;;
            terminar)  echo "$k. En esta sala corren varios procesos que se llaman minero. Terminalos a todos (de la forma"
                       echo "   amable), sin tocar a vigia$( (( NIVEL >= 2 )) && echo " ni a minero-jefe")." ;;
            terco)     echo "$k. Corre un proceso llamado terco. Terminalo, pero como se hace bien: primero pedile que termine"
                       echo "   de la forma amable, y solo si no hace caso, a la fuerza." ;;
            pausar)    echo "$k. Corre un proceso llamado ruidoso. Detenelo (que siga existiendo, pero pausado)." ;;
            prioridad) echo "$k. Corre un proceso llamado lento. Que siga corriendo, pero con un nice de $T_NICE." ;;
        esac
        k=$(( k + 1 ))
    done
}

_leer() { [ -f "$1" ] && head -n1 "$1" | tr -d '\r' | sed 's/^[[:space:]]*//; s/[[:space:]]*$//'; }

verificar() {
    local t esp p
    for t in "${TAREAS[@]}"; do
        case $t in
            contar)    inciso "cuantos.txt"
                       esp=0; for p in "${PS_USR[@]}"; do [ "$p" = "$T_USR" ] && esp=$(( esp + 1 )); done
                       check_numero "cuantos.txt tiene la cantidad de procesos de $T_USR" cuantos.txt "$esp" ;;
            padre)     inciso "padre.txt"
                       p=$(_leer padre.txt)
                       if [ "$p" = "$T_PADRE" ] || [ "$p" = "${T_PADRE%% *}" ] || [ "$p" = "$(basename "${T_PADRE%% *}")" ]; then pass "padre.txt tiene el comando del padre"
                       else fail "padre.txt tiene el comando del padre" "el comando del proceso padre" "${p:-vacío}"; fi ;;
            memoria)   inciso "memoria.txt"; check_eq "memoria.txt tiene el PID que más memoria usa" "${PS_PID[T_MAX]}" "$(_leer memoria.txt)" ;;
            terminar)  inciso "mineros"
                       check_eq "no queda ningún minero" 0 "$(_vivos minero | grep -c .)"
                       check_eq "vigia sigue vivo" 1 "$(_vivos vigia | grep -c .)"
                       (( NIVEL >= 2 )) && check_eq "minero-jefe sigue vivo" 1 "$(_vivos minero-jefe | grep -c .)" ;;
            terco)     inciso "terco"
                       check_eq "terco ya no corre" 0 "$(_vivos terco | grep -c .)"
                       if grep -q 'ignoro' .terco.log 2>/dev/null; then pass "primero recibió la señal amable"
                       else fail "primero recibió la señal amable" "que terco haya recibido la señal amable antes" "no la recibió: fue directo a la fuerza"; fi ;;
            pausar)    inciso "ruidoso"
                       p=$(_vivos ruidoso | head -n1)
                       if [ -z "$p" ]; then fail "ruidoso sigue existiendo" "un ruidoso vivo" "no está: lo terminaste"
                       else check_eq "ruidoso está detenido" T "$(ps -o stat= -p "$p" | cut -c1)"; fi ;;
            prioridad) inciso "lento"
                       p=$(_vivos lento | head -n1)
                       if [ -z "$p" ]; then fail "lento sigue corriendo" "un lento vivo" "no está"
                       else check_eq "lento tiene el nice pedido" "$T_NICE" "$(ps -o ni= -p "$p" | tr -d ' ')"; fi ;;
        esac
    done
}

_resolver_impl() {
    local roto=$1 t
    for t in "${TAREAS[@]}"; do
        case $t in
            contar)    if [ "$roto" = contar ]; then grep -c . ps.txt > cuantos.txt
                       else awk -v u="$T_USR" '$1 == u' ps.txt | wc -l > cuantos.txt; fi ;;
            padre)     local pp; pp=$(awk -v p="${PS_PID[T_HIJO]}" '$2 == p {print $3}' ps.txt)
                       if [ "$roto" = padre ]; then awk -v p="${PS_PID[T_HIJO]}" '$2 == p {print $6}' ps.txt > padre.txt
                       else awk -v p="$pp" '$2 == p {print $6}' ps.txt > padre.txt; fi ;;
            memoria)   if [ "$roto" = memoria ]; then tail -n +2 ps.txt | sort -k4 -r | head -n1 | awk '{print $2}' > memoria.txt
                       else tail -n +2 ps.txt | sort -k4 -n -r | head -n1 | awk '{print $2}' > memoria.txt; fi ;;
            terminar)  if [ "$roto" = terminar ]; then kill $(_vivos minero | head -n1); else kill $(_vivos minero); fi; sleep 0.3 ;;
            terco)     if [ "$roto" = terco ]; then kill -9 $(_vivos terco)
                       else kill $(_vivos terco); sleep 0.5; kill -9 $(_vivos terco); fi; sleep 0.3 ;;
            pausar)    if [ "$roto" = pausar ]; then kill $(_vivos ruidoso); else kill -STOP $(_vivos ruidoso); fi; sleep 0.3 ;;
            prioridad) if [ "$roto" = prioridad ]; then renice -n $(( T_NICE - 1 )) -p $(_vivos lento) >/dev/null
                       else renice -n "$T_NICE" -p $(_vivos lento) >/dev/null; fi ;;
        esac
    done
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

pista1() {
    echo "Un proceso es un programa corriendo: tiene un número (PID), un padre (PPID), un dueño y un estado."
    tiene contar && echo "¿Buscar el texto del usuario en toda la línea alcanza, o puede aparecer en otro lado (u otro usuario que lo contenga)?"
    tiene padre && echo "¿Qué columna dice quién es el padre? ¿Y cómo encontrás después la línea de ese padre?"
    tiene memoria && echo "Ordenar números como texto: ¿9.5 va antes o después de 12.3?"
    tiene terminar && echo "¿Cómo le mandás una señal a todos los procesos con un nombre, sin tocar a los que se llaman parecido?"
    tiene terco && echo "¿Qué señal manda kill si no le decís cuál? ¿Y cuál no se puede ignorar?"
    tiene pausar && echo "¿Hay una señal que detenga sin terminar?"
    tiene prioridad && echo "¿Cómo se cambia la 'amabilidad' de un proceso que ya está corriendo?"
    return 0
}

pista2() {
    echo "Dónde leer:"
    { tiene contar || tiene padre || tiene memoria; } && echo "  man awk → /-v   (comparar una columna)   ·   man sort → /-n   /-k"
    { tiene terminar || tiene pausar || tiene terco; } && echo "  man pgrep → /-x   (pkill tiene las mismas opciones)   ·   man 7 signal → /Standard signals"
    tiene terco && echo "  man kill → /-s   y   /-l"
    tiene prioridad && echo "  man renice → /-n   y   /-p"
    return 0
}

pista3() {
    echo "Del manual:"
    echo
    { tiene contar || tiene padre || tiene memoria; } && { man_opcion sort -n 6; man_opcion sort -k 8; }
    { tiene terminar || tiene pausar || tiene terco; } && { man_opcion pgrep -x 6; man_extracto signal.7 '^ +Standard signals' '^ +Real-time signals' 30; }
    tiene prioridad && { man_opcion renice -n 8; man_opcion renice -p 6; }
    return 0
}

solucion() {
    echo "Una solución (hay otras):"
    echo
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            contar)    echo "  awk '\$1 == \"$T_USR\"' ps.txt | wc -l > cuantos.txt      # grep -c $T_USR cuenta también lo que lo contiene" ;;
            padre)     echo "  awk '\$2 == ${PS_PID[T_HIJO]} {print \$3}' ps.txt      # el PPID; después, la línea con ese PID → $T_PADRE" ;;
            memoria)   echo "  tail -n +2 ps.txt | sort -k4 -n -r | head -n1 | awk '{print \$2}' > memoria.txt     # sin -n, 9.x gana a 12.x" ;;
            terminar)  echo "  pkill -x minero        # TERM; -x para que no le llegue a minero-jefe" ;;
            terco)     echo "  pkill -x terco; sleep 2; pkill -9 -x terco        # TERM primero; KILL si no hace caso" ;;
            pausar)    echo "  pkill -STOP -x ruidoso          # queda en estado T; kill -CONT lo despierta" ;;
            prioridad) echo "  renice -n $T_NICE -p \$(pgrep -x lento)" ;;
        esac
    done
    echo
    echo "La trampa: pkill sin -x busca 'contiene'; sort sin -n ordena como texto; KILL de entrada no deja cerrar prolijo."
}

despues() {
    cat <<EOF
- ps aux / ps -ef para mirar; ps -eo pid,ppid,user,%mem,stat,cmd --sort=-%mem para elegir columnas y orden.
- pgrep / pkill buscan por nombre ('contiene'); -x exacto, -f en la línea de comando, -u por usuario.
- kill PID manda TERM (15): se puede atrapar. KILL (9) y STOP no. CONT despierta a un detenido (estado T).
- nice -n N cmd / renice -n N -p PID: de -20 a 19; sin root, solo hacia arriba (más amable).
- Trabajos de la shell: & · \$! · Ctrl+Z · jobs · fg · bg · nohup · disown.
Para explorar: ps -ef --forest, top -b -n 1, kill -l, /proc/PID/status.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué primero TERM y recién después KILL?
¿Por qué pkill sin -x puede terminar procesos que no querías?
¿Qué diferencia hay entre detener un proceso y terminarlo?
¿Por qué sin root podés subir el nice de tus procesos pero no bajarlo?
EOF
}

# los procesos de la sala: el motor lo llama al cerrar la sala (los guardias igual los cortan)
limpiar() { limpiar_practica minero vigia minero-jefe terco ruidoso lento; }
