# Átomo: cut y tr (campos, caracteres, traducir, borrar, comprimir, CRLF)
# Spoiler: contiene la solución.

ATOMO_ID="cut-tr"
ATOMO_TITULO="cut y tr"
ATOMO_ACTO="II"
ATOMO_COMANDOS="cut tr"
ATOMO_TIEMPO_BASE=420

plan() {
    local -a us=(ana luis sofia marcos julieta pedro carla diego) sel
    tomar us 6 sel
    PASSWD=""; HOMES=""; NOMBRES=""; MAYUS=""
    local u i=1000 sh
    for u in "${sel[@]}"; do
        elegir /bin/bash /bin/sh /usr/sbin/nologin; sh=$E
        PASSWD+="$u:x:$i:$i:$u de prueba:/home/$u:$sh"$'\n'
        HOMES+="$u:/home/$u"$'\n'
        NOMBRES+="$u"$'\n'; MAYUS+="${u^^}"$'\n'
        i=$(( i + 1 ))
    done
    CODIGOS=""; LETRAS=""; PREFIJOS=""
    local k c
    for (( k = 0; k < 6; k++ )); do
        rnd_entre 10 99; local a=$R; rnd_entre 10 99; local b=$R
        elegir AB QX ZT MN RK; local l1=$E; elegir CD PL WE YU; local l2=$E
        c="$l1-$a-$l2-$b-$(( k * 7 ))"
        CODIGOS+="$c"$'\n'; LETRAS+="$l1$l2"$'\n'; PREFIJOS+="${c:0:8}"$'\n'
    done
    ESPACIOS=""; CIUDADES=""
    local -a ciu=(cordoba rosario mendoza salta neuquen ushuaia)
    for (( k = 0; k < 5; k++ )); do
        rnd_entre 1 6; local s1; s1=$(printf '%*s' "$R" ''); rnd_entre 1 6; local s2; s2=$(printf '%*s' "$R" '')
        rnd_entre 100 9999
        ESPACIOS+="${sel[k]}${s1} $R${s2} ${ciu[k]}"$'\n'
        CIUDADES+="${ciu[k]}"$'\n'
    done
    WIN_TXT="linea uno"$'\n'"linea dos con datos"$'\n'"fin"$'\n'

    local -a pool=()
    case $NIVEL in
        0) TAREAS=(campos mayus) ;;
        1) TAREAS=(campos borrar) ;;
        2) pool=(campos borrar apretar crlf caracteres mayus); tomar pool 3 TAREAS ;;
        *) pool=(apretar crlf caracteres campos); tomar pool 3 TAREAS ;;
    esac
    ordenar_tareas campos caracteres mayus borrar apretar crlf
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]}"
}

generar() {
    printf '%s' "$PASSWD" > usuarios.passwd
    printf '%s' "$NOMBRES" > nombres.txt
    printf '%s' "$CODIGOS" > codigos.txt
    printf '%s' "$ESPACIOS" > espacios.txt
    printf '%s' "$WIN_TXT" | sed 's/$/\r/' > windows.txt
}

consigna() {
    echo "Archivos: usuarios.passwd (formato de /etc/passwd), nombres.txt, codigos.txt, espacios.txt y windows.txt."
    echo
    local t k=1
    for t in "${TAREAS[@]}"; do
        case $t in
            campos) echo "$k. Guardá en homes.txt el usuario y el directorio home (campos 1 y 6) de usuarios.passwd,"
                    echo "   separados por ':' como en el original (ej.: ana:/home/ana)." ;;
            caracteres) echo "$k. Guardá en prefijos.txt los primeros 8 caracteres de cada línea de codigos.txt." ;;
            mayus) echo "$k. Guardá en mayus.txt los nombres de nombres.txt en MAYÚSCULAS." ;;
            borrar) echo "$k. Guardá en letras.txt los códigos de codigos.txt sin dígitos ni guiones (solo las letras)." ;;
            apretar) echo "$k. espacios.txt tiene columnas separadas por una cantidad VARIABLE de espacios."
                     echo "   Guardá en ciudades.txt solo la tercera columna." ;;
            crlf) echo "$k. windows.txt viene de Windows (cada línea termina en \\r\\n). Guardá en unix.txt el mismo"
                  echo "   texto con finales de línea de Unix." ;;
        esac
        k=$(( k + 1 ))
    done
}

verificar() {
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            campos) inciso "homes.txt"; check_contenido "homes.txt tiene usuario:home" homes.txt "$HOMES" ;;
            caracteres) inciso "prefijos.txt"; check_contenido "prefijos.txt tiene los primeros 8 caracteres" prefijos.txt "$PREFIJOS" ;;
            mayus) inciso "mayus.txt"; check_contenido "mayus.txt tiene los nombres en mayúsculas" mayus.txt "$MAYUS" ;;
            borrar) inciso "letras.txt"; check_contenido "letras.txt tiene solo las letras" letras.txt "$LETRAS" ;;
            apretar) inciso "ciudades.txt"; check_contenido "ciudades.txt tiene la tercera columna" ciudades.txt "$CIUDADES" ;;
            crlf) inciso "unix.txt"
                  if [ -f unix.txt ]; then check_eq "unix.txt no tiene \\r" 0 "$(tr -cd '\r' < unix.txt | wc -c)"; fi
                  check_contenido "unix.txt tiene el mismo texto" unix.txt "$WIN_TXT" ;;
        esac
    done
}

_resolver_impl() {
    local roto=$1 t
    for t in "${TAREAS[@]}"; do
        case $t in
            campos) if [ "$roto" = campos ]; then cut -f1,6 usuarios.passwd > homes.txt; else cut -d: -f1,6 usuarios.passwd > homes.txt; fi ;;
            caracteres) if [ "$roto" = caracteres ]; then cut -c8 codigos.txt > prefijos.txt; else cut -c1-8 codigos.txt > prefijos.txt; fi ;;
            mayus) if [ "$roto" = mayus ]; then tr 'a-m' 'A-M' < nombres.txt > mayus.txt; else tr '[:lower:]' '[:upper:]' < nombres.txt > mayus.txt; fi ;;
            borrar) if [ "$roto" = borrar ]; then tr -d '0-9' < codigos.txt > letras.txt; else tr -d '0-9-' < codigos.txt > letras.txt; fi ;;
            apretar) if [ "$roto" = apretar ]; then cut -d' ' -f3 espacios.txt > ciudades.txt; else tr -s ' ' < espacios.txt | cut -d' ' -f3 > ciudades.txt; fi ;;
            crlf) if [ "$roto" = crlf ]; then cp windows.txt unix.txt; else tr -d '\r' < windows.txt > unix.txt; fi ;;
        esac
    done
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

pista1() {
    cat <<EOF
cut recorta pedazos de cada línea: por CAMPOS (con un separador) o por POSICIONES de caracteres.
tr no recibe archivos como argumento: trabaja carácter por carácter sobre la entrada estándar,
y puede traducir (a→A), borrar o "apretar" caracteres repetidos.
EOF
    tiene campos && echo "Campos: ¿cuál es el separador por defecto de cut? ¿Es el de este archivo?"
    tiene apretar && echo "Columnas con muchos espacios: si cut ve 3 espacios seguidos, ¿cuántos campos vacíos hay en el medio?"
    tiene crlf && echo "Windows: el \\r es un carácter más al final de cada línea. ¿Qué comando sabe borrar un carácter?"
    return 0
}

pista2() {
    echo "Dónde leer:"
    echo "  man cut → /-d  /-f  /-c   (y cómo se escriben rangos: 1-8, 1,6)"
    echo "  man tr  → /-d  /-s   y la lista de clases como [:lower:] [:upper:] [:digit:]"
    echo "  Recordá: tr lee de la entrada estándar (tr ... < archivo)."
    return 0
}

pista3() {
    echo "Del manual:"
    echo
    echo "── man cut"; man_opcion cut -d; man_opcion cut -f; man_opcion cut -c
    echo "── man tr";  man_opcion tr -d; man_opcion tr -s
    echo "  Clases que entiende tr: [:lower:] [:upper:] [:digit:] [:alpha:] [:space:] [:punct:]"
    echo "  y rangos como a-z o 0-9. tr SET1 SET2 traduce el primer conjunto al segundo."
    return 0
}

solucion() {
    echo "Una solución (hay otras):"
    echo
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            campos) echo "  cut -d: -f1,6 usuarios.passwd > homes.txt        # cut usa TAB por defecto" ;;
            caracteres) echo "  cut -c1-8 codigos.txt > prefijos.txt" ;;
            mayus) echo "  tr '[:lower:]' '[:upper:]' < nombres.txt > mayus.txt     # o: tr a-z A-Z" ;;
            borrar) echo "  tr -d '0-9-' < codigos.txt > letras.txt          # el - al final es literal" ;;
            apretar) echo "  tr -s ' ' < espacios.txt | cut -d' ' -f3 > ciudades.txt   # -s junta los espacios repetidos" ;;
            crlf) echo "  tr -d '\\r' < windows.txt > unix.txt             # o: sed 's/\\r\$//', o dos2unix" ;;
        esac
    done
}

despues() {
    cat <<EOF
- cut -d SEP -f N,M (campos) · cut -c 1-8 (caracteres) · cut -b (bytes). Separador por defecto: TAB.
- Una línea sin el separador sale entera (salvo con -s). Separadores repetidos = campos vacíos: por eso tr -s ' ' antes.
- tr SET1 SET2 traduce; tr -d SET borra; tr -s SET aprieta repetidos; tr -c complementa (todo MENOS el set).
- Clases: [:lower:] [:upper:] [:digit:] [:space:] [:alnum:] [:punct:]. tr trabaja con bytes: ojo con ñ y acentos.
- Los finales \\r\\n de Windows rompen scripts ("bad interpreter: /bin/bash^M"). Se ven con cat -A o file.
- Para columnas separadas por espacios variables, awk '{print \$3}' es más cómodo que tr + cut.
Para explorar: cut --complement, cut --output-delimiter, cut -s, tr -c, paste, column -t, cat -A.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué 'cut -d" " -f3' falla con columnas separadas por varios espacios, y qué resuelve 'tr -s'?
¿Por qué tr no acepta un nombre de archivo y hay que usar '<'?
¿Qué problema causa un \r al final de las líneas en un script de bash? ¿Cómo lo detectás?
¿Qué hace cut con una línea que no tiene el separador?
EOF
}
