# Átomo: ver archivos (head, tail, tail -n +N, la línea N con una tubería, wc -l y la última
# línea sin salto). Spoiler: contiene la solución.

ATOMO_ID="ver-archivos"
ATOMO_TITULO="mirar los bordes de un archivo y contar"
ATOMO_ACTO="0"
ATOMO_COMANDOS="cat less head tail wc"
ATOMO_TIEMPO_BASE=300

_LOGS=(acceso.log servidor.log pedidos.log eventos.log)
_MSG=("pedido atendido" "usuario conectado" "copia terminada" "archivo subido" "sesión cerrada" "pago aprobado")

plan() {
    local -a pool=()
    case $NIVEL in
        0) TAREAS=(lineas primeras) ;;
        1) TAREAS=(ultimas linea) ;;
        2) TAREAS=(primeras linea desde) ;;
        *) pool=(lineas ultimas linea desde sinfinal); tomar pool 3 TAREAS ;;
    esac
    ordenar_tareas lineas primeras ultimas linea desde sinfinal
    elegir "${_LOGS[@]}"; T_LOG=$E
    rnd_entre 60 400; T_TOTAL=$R
    rnd_entre 3 12; T_PRIM=$R
    rnd_entre 2 9; T_ULT=$R
    rnd_entre 15 $(( T_TOTAL - 10 )); T_LINEA=$R
    rnd_entre $(( T_TOTAL - 40 )) $(( T_TOTAL - 5 )); T_DESDE=$R
    rnd_entre 4 15; T_SF=$R
    rnd 1000; T_SEMILLA=$R
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · $T_LOG con $T_TOTAL líneas · primeras $T_PRIM · últimas $T_ULT · línea $T_LINEA · desde $T_DESDE · sin final: $T_SF"
}

generar() {
    local i n=${#_MSG[@]} niv
    for (( i = 1; i <= T_TOTAL; i++ )); do
        case $(( (i * 7 + T_SEMILLA) % 13 )) in 0) niv=ERROR ;; 1|2) niv=WARN ;; *) niv=INFO ;; esac
        printf '%05d %s %s (id %d)\n' "$i" "$niv" "${_MSG[(i + T_SEMILLA) % n]}" $(( (i * 31 + T_SEMILLA) % 9973 ))
    done > "$T_LOG"
    if tiene sinfinal; then
        { for (( i = 1; i < T_SF; i++ )); do printf 'usuario%02d\n' "$i"; done; printf 'usuario%02d' "$T_SF"; } > usuarios.txt
    fi
    return 0
}

consigna() {
    local t k=1
    for t in "${TAREAS[@]}"; do
        case $t in
            lineas)   echo "$k. ¿Cuántas líneas tiene $T_LOG? Escribí el número en lineas.txt" ;;
            primeras) echo "$k. Guardá en primeras.txt las primeras $T_PRIM líneas de $T_LOG." ;;
            ultimas)  echo "$k. Guardá en ultimas.txt las últimas $T_ULT líneas de $T_LOG." ;;
            linea)    echo "$k. Guardá en linea.txt la línea $T_LINEA de $T_LOG (esa sola)." ;;
            desde)    echo "$k. Guardá en resto.txt las líneas de $T_LOG desde la $T_DESDE (incluida) hasta el final." ;;
            sinfinal) echo "$k. usuarios.txt tiene un usuario por línea. ¿Cuántos usuarios son? Escribí el número en usuarios-total.txt" ;;
        esac
        k=$(( k + 1 ))
    done
}

verificar() {
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            lineas)   inciso "lineas.txt"; check_numero "lineas.txt tiene la cantidad de líneas" lineas.txt "$T_TOTAL" ;;
            primeras) inciso "primeras.txt"; check_contenido "primeras.txt tiene las primeras $T_PRIM líneas" primeras.txt "$(head -n "$T_PRIM" "$T_LOG")"$'\n' ;;
            ultimas)  inciso "ultimas.txt"; check_contenido "ultimas.txt tiene las últimas $T_ULT líneas" ultimas.txt "$(tail -n "$T_ULT" "$T_LOG")"$'\n' ;;
            linea)    inciso "linea.txt"; check_contenido "linea.txt tiene la línea $T_LINEA" linea.txt "$(sed -n "${T_LINEA}p" "$T_LOG")"$'\n' ;;
            desde)    inciso "resto.txt"; check_contenido "resto.txt va de la línea $T_DESDE al final" resto.txt "$(tail -n +"$T_DESDE" "$T_LOG")"$'\n' ;;
            sinfinal) inciso "usuarios-total.txt"; check_numero "usuarios-total.txt tiene la cantidad de usuarios" usuarios-total.txt "$T_SF" ;;
        esac
    done
}

_resolver_impl() {
    local roto=$1 t
    for t in "${TAREAS[@]}"; do
        case $t in
            lineas)   if [ "$roto" = lineas ]; then echo $(( T_TOTAL - 1 )) > lineas.txt; else wc -l < "$T_LOG" | tr -d ' ' > lineas.txt; fi ;;
            primeras) if [ "$roto" = primeras ]; then head "$T_LOG" > primeras.txt; else head -n "$T_PRIM" "$T_LOG" > primeras.txt; fi ;;
            ultimas)  if [ "$roto" = ultimas ]; then tail -n "$(( T_ULT + 1 ))" "$T_LOG" > ultimas.txt; else tail -n "$T_ULT" "$T_LOG" > ultimas.txt; fi ;;
            linea)    if [ "$roto" = linea ]; then head -n "$T_LINEA" "$T_LOG" > linea.txt; else head -n "$T_LINEA" "$T_LOG" | tail -n 1 > linea.txt; fi ;;
            desde)    if [ "$roto" = desde ]; then tail -n "$T_DESDE" "$T_LOG" > resto.txt; else tail -n +"$T_DESDE" "$T_LOG" > resto.txt; fi ;;
            sinfinal) if [ "$roto" = sinfinal ]; then wc -l < usuarios.txt | tr -d ' ' > usuarios-total.txt; else echo "$T_SF" > usuarios-total.txt; fi ;;
        esac
    done
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

pista1() {
    echo "¿Necesitás el archivo entero, el principio, el final, o solo contar?"
    tiene lineas && echo "¿Qué comando cuenta, y cómo le pedís que cuente solo líneas?"
    tiene linea && echo "Si tenés las primeras N líneas, ¿cuál de ellas es la línea N? ¿Cómo encadenás dos comandos?"
    tiene desde && echo "¿'Las últimas N' es lo mismo que 'desde la N'? ¿Qué cambia un + adelante del número?"
    tiene sinfinal && echo "¿Qué cuenta wc -l en realidad: líneas que se ven, o saltos de línea? ¿Cómo ves lo invisible?"
    return 0
}

pista2() {
    echo "Dónde leer:"
    { tiene primeras || tiene linea; } && echo "  man head → /-n"
    { tiene ultimas || tiene desde || tiene linea; } && echo "  man tail → /-n   (fijate qué dice del +)"
    { tiene lineas || tiene sinfinal; } && echo "  man wc → /-l"
    tiene sinfinal && echo "  man cat → /-A"
    return 0
}

pista3() {
    echo "Del manual:"
    echo
    { tiene primeras || tiene linea; } && man_opcion head -n 5
    { tiene ultimas || tiene desde || tiene linea; } && man_opcion tail -n 6
    { tiene lineas || tiene sinfinal; } && man_opcion wc -l 4
    tiene sinfinal && man_opcion cat -A 3
    return 0
}

solucion() {
    echo "Una solución (hay otras):"
    echo
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            lineas)   echo "  wc -l $T_LOG        # y escribir el número: echo $T_TOTAL > lineas.txt" ;;
            primeras) echo "  head -n $T_PRIM $T_LOG > primeras.txt" ;;
            ultimas)  echo "  tail -n $T_ULT $T_LOG > ultimas.txt" ;;
            linea)    echo "  head -n $T_LINEA $T_LOG | tail -n 1 > linea.txt" ;;
            desde)    echo "  tail -n +$T_DESDE $T_LOG > resto.txt      # con +: desde esa línea" ;;
            sinfinal) echo "  cat -A usuarios.txt      # la última línea no tiene \$: wc -l da una menos"
                      echo "  echo $T_SF > usuarios-total.txt" ;;
        esac
    done
    echo
    echo "La trampa: tail -n N son las últimas N, tail -n +N es desde la N; y wc -l cuenta saltos de línea."
}

despues() {
    cat <<EOF
- head -n N el principio · tail -n N el final · tail -n +N desde la N · tail -f seguir un log.
- La línea N: head -n N | tail -n 1. La tubería le pasa la salida de uno a la entrada del otro.
- wc -l cuenta saltos de línea: si la última línea no termina con \\n, da una menos (cat -A lo muestra).
- less para leer con calma: /buscar, n, N, g, G, q (las mismas teclas que man).
Para explorar: man head → /-c (bytes), man tail → /-F, man wc → /-L (la línea más larga).
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Qué diferencia hay entre tail -n 20 y tail -n +20?
En head -n 30 log | tail -n 1, ¿qué recibe tail y de dónde?
¿Por qué wc -l puede dar uno menos de las líneas que ves?
¿Cuándo conviene less en vez de cat?
EOF
}
