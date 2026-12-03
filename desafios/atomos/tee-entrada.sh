# Átomo: tee, entrada estándar y here-strings (tee -a, <, <<<, tuberías con copia)
# Spoiler: contiene la solución.

ATOMO_ID="tee-entrada"
ATOMO_TITULO="tee y entrada estándar"
ATOMO_ACTO="I"
ATOMO_COMANDOS="tee bash grep wc"
ATOMO_TIEMPO_BASE=420

plan() {
    local n i; rnd_entre 6 10; n=$R
    S_LINEAS=(); NALERTAS=0
    for (( i = 0; i < n; i++ )); do
        rnd_entre 15 48; local t=$R
        local est=OK; (( t >= 40 )) && { est=ALERTA; NALERTAS=$(( NALERTAS + 1 )); }
        S_LINEAS+=("$(printf '%02d:%02d temp=%d estado=%s' $(( 8 + i )) $(( (i * 7) % 60 )) "$t" "$est")")
    done
    # al menos una alerta y un OK
    S_LINEAS[0]="${S_LINEAS[0]%estado=*}estado=OK"; S_LINEAS[0]="${S_LINEAS[0]/temp=4[0-9]/temp=21}"
    S_LINEAS[1]="${S_LINEAS[1]%temp=*}temp=45 estado=ALERTA"
    SALIDA=""; ALERTAS=""
    for i in "${!S_LINEAS[@]}"; do
        SALIDA+="${S_LINEAS[i]}"$'\n'
        [[ ${S_LINEAS[i]} == *ALERTA ]] && ALERTAS+="${S_LINEAS[i]}"$'\n'
    done
    HIST_PREVIO=$'== historial ==\n07:00 temp=20 estado=OK\n'
    rnd_entre 12 40; NDATOS=$R
    rnd_entre 10 99; local a=$R; rnd_entre 2 9; local b=$R
    elegir + - '*'; EXPR="$a$E$b"; RES=$(( a $E b ))

    local -a pool=()
    case $NIVEL in
        0) TAREAS=(entrada herestring) ;;
        1) TAREAS=(tee_a entrada) ;;
        2) pool=(tee_a entrada herestring tubo); tomar pool 3 TAREAS ;;
        *) TAREAS=(tee_a herestring tubo) ;;
    esac
    ordenar_tareas tee_a tubo entrada herestring
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · $n lecturas"
}

generar() {
    {
        echo '#!/usr/bin/env bash'
        echo '# sensor: imprime las lecturas del día. No lo edites.'
        local l; for l in "${S_LINEAS[@]}"; do echo "echo '$l'"; done
    } > sensor
    cat > contar <<'EOF'
#!/usr/bin/env bash
# contar: cuenta las líneas que recibe por la ENTRADA ESTÁNDAR. No acepta nombres de archivo.
if [ $# -gt 0 ]; then echo "contar: no acepto argumentos; pasame los datos por la entrada estándar" >&2; exit 2; fi
n=0; while IFS= read -r _; do n=$((n + 1)); done; echo "lineas=$n"
EOF
    cat > calc <<'EOF'
#!/usr/bin/env bash
# calc: lee UNA cuenta (ej. 12+5) por la entrada estándar y la resuelve. No acepta argumentos.
if [ $# -gt 0 ]; then echo "calc: no acepto argumentos; mandame la cuenta por la entrada estándar" >&2; exit 2; fi
IFS= read -r e || { echo "calc: no recibí nada" >&2; exit 1; }
[[ $e =~ ^[0-9]+[-+*][0-9]+$ ]] || { echo "calc: cuenta inválida: $e" >&2; exit 1; }
echo "$e = $((e))"
EOF
    chmod +x sensor contar calc
    local i; : > datos.csv
    for (( i = 1; i <= NDATOS; i++ )); do echo "$i,item$i,$(( i * 3 ))" >> datos.csv; done
    tiene tee_a && printf '%s' "$HIST_PREVIO" > historial.log
    return 0
}

consigna() {
    echo "En la sala hay tres programitas: ./sensor, ./contar y ./calc (no los modifiques)."
    echo
    local t k=1
    for t in "${TAREAS[@]}"; do
        case $t in
            tee_a) echo "$k. Corré ./sensor UNA vez de modo que su salida, a la vez:"
                   echo "     - se vea en la pantalla,"
                   echo "     - se AGREGUE al final de historial.log (que ya tiene datos que no se pierden),"
                   echo "     - y quede sola en ultima.txt." ;;
            tubo)  echo "$k. En una sola tubería: guardá la salida completa de ./sensor en crudo.txt"
                   echo "   y, al mismo tiempo, solo las líneas con ALERTA en alertas.txt." ;;
            entrada) echo "$k. ./contar solo lee de la entrada estándar. Guardá en conteo.txt lo que imprime"
                     echo "   cuando le das el contenido de datos.csv." ;;
            herestring) echo "$k. ./calc lee una cuenta por la entrada estándar. Guardá en resultado.txt lo que"
                        echo "   responde para la cuenta $EXPR, sin crear ningún archivo intermedio." ;;
        esac
        k=$(( k + 1 ))
    done
}

verificar() {
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            tee_a) inciso "historial.log y ultima.txt"
                   check_contenido "historial.log conserva lo anterior y suma la salida al final" historial.log "$HIST_PREVIO$SALIDA"
                   check_contenido "ultima.txt tiene solo la salida de esta ejecución" ultima.txt "$SALIDA" ;;
            tubo) inciso "crudo.txt y alertas.txt"
                  check_contenido "crudo.txt tiene la salida completa" crudo.txt "$SALIDA"
                  check_contenido "alertas.txt tiene solo las alertas" alertas.txt "$ALERTAS" ;;
            entrada) inciso "conteo.txt"; check_contenido "conteo.txt tiene la respuesta de ./contar" conteo.txt "lineas=$NDATOS"$'\n' ;;
            herestring) inciso "resultado.txt"; check_contenido "resultado.txt tiene la respuesta de ./calc" resultado.txt "$EXPR = $RES"$'\n' ;;
        esac
    done
}

_resolver_impl() {
    local roto=$1 t
    for t in "${TAREAS[@]}"; do
        case $t in
            tee_a) if [ "$roto" = tee_a ]; then ./sensor | tee historial.log | tee ultima.txt >/dev/null
                   else ./sensor | tee -a historial.log | tee ultima.txt >/dev/null; fi ;;
            tubo) if [ "$roto" = tubo ]; then ./sensor > crudo.txt | grep ALERTA > alertas.txt   # error típico: > antes del |
                  else ./sensor | tee crudo.txt | grep ALERTA > alertas.txt; fi ;;
            entrada) if [ "$roto" = entrada ]; then ./contar datos.csv > conteo.txt 2>&1; else ./contar < datos.csv > conteo.txt; fi ;;
            herestring) if [ "$roto" = herestring ]; then ./calc "$EXPR" > resultado.txt 2>&1; else ./calc <<< "$EXPR" > resultado.txt; fi ;;
        esac
    done
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

pista1() {
    cat <<EOF
Hay dos maneras de darle datos a un programa: como ARGUMENTOS (./x archivo) o por la
ENTRADA ESTÁNDAR (el canal 0). ./contar y ./calc solo aceptan la segunda. ¿Qué operador
conecta un archivo al canal 0? ¿Y un texto escrito ahí mismo, sin archivo?
EOF
    { tiene tee_a || tiene tubo; } && echo "Para guardar Y seguir pasando los datos: hay un comando que funciona como una T de cañería."
    tiene tee_a && echo "¿Ese comando sobrescribe o agrega? ¿Puede escribir en más de un archivo?"
    return 0
}

pista2() {
    echo "Dónde leer:"
    { tiene tee_a || tiene tubo; } && echo "  man tee → /-a, --append  (y fijate que acepta varios ARCHIVOS)"
    echo "  man bash → /Redirecting Input   y   /Here Strings"
    tiene tubo && echo "  man bash → /^ *Pipelines   ·  man grep"
    return 0
}

pista3() {
    echo "Del manual:"
    echo
    { tiene tee_a || tiene tubo; } && { echo "── man tee: copia la entrada estándar a la salida estándar Y a cada ARCHIVO que le nombres"; man_opcion tee -a; }
    man_extracto bash '^ {3}Redirecting Input' '^ {3}[A-Z]|^[A-Z]'
    tiene herestring && man_extracto bash '^ {3}Here Strings' '^ {3}[A-Z]|^[A-Z]'
    return 0
}

solucion() {
    echo "Una solución (hay otras):"
    echo
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            tee_a) echo "  ./sensor | tee -a historial.log | tee ultima.txt     # -a agrega; el último tee también muestra en pantalla" ;;
            tubo)  echo "  ./sensor | tee crudo.txt | grep ALERTA > alertas.txt" ;;
            entrada) echo "  ./contar < datos.csv > conteo.txt                    # o: cat datos.csv | ./contar > conteo.txt" ;;
            herestring) echo "  ./calc <<< '$EXPR' > resultado.txt                   # <<< = here-string (o: echo '$EXPR' | ./calc)" ;;
        esac
    done
}

despues() {
    cat <<EOF
- tee ARCH… copia su entrada a la salida estándar Y a los archivos. -a agrega en vez de truncar.
- 'tee a b' escribe en los dos a la vez. Combinado: 'cmd | tee -a log | tee ultima' agrega en uno y pisa el otro.
- '< archivo' conecta el archivo al stdin del comando: el programa NO sabe el nombre del archivo.
- '<<< "texto"' (here-string) manda ese texto + salto de línea al stdin. '<< EOF' (here-doc) manda varias líneas.
- 'cat archivo | cmd' también funciona, pero agrega un proceso (el famoso "uso inútil de cat").
- Truco de sysadmin: 'echo linea | sudo tee -a /etc/archivo' escribe como root (un 'sudo echo >> archivo' NO, porque la redirección la hace tu shell).
Para explorar: tee -i, /dev/stdin, process substitution <(cmd), xargs, read -r.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué 'sudo echo x >> /etc/archivo' falla por permisos y 'echo x | sudo tee -a /etc/archivo' funciona?
¿Qué diferencia hay, para el programa, entre './contar datos.csv' y './contar < datos.csv'?
¿Qué hace exactamente tee y por qué se llama así?
¿Qué ventaja tiene <<< sobre 'echo ... |'?
EOF
}
