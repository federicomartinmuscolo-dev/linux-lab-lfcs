# Átomo: enlaces duros y simbólicos, inodos (ln, ln -s, stat, readlink, find -samefile/-xtype)
# Spoiler: contiene la solución.

ATOMO_ID="enlaces"
ATOMO_TITULO="enlaces duros y simbólicos"
ATOMO_ACTO="I"
ATOMO_COMANDOS="ln stat readlink find ls"
ATOMO_TIEMPO_BASE=480

plan() {
    elegir registro clientes pedidos nomina; local b=$E
    elegir db dat; F="datos/$b.$E"
    elegir espejo-$b.$E "$b-duro.$E"; DURO="espejo/$E"
    elegir ultimo actual vigente; SIMB="accesos/$E"
    # enlaces duros "escondidos" por la sala, una copia señuelo y un simbólico señuelo
    local -a lugares=(backup/viejo.bak copias/"$b"-2.db historico/2024/"$b".db .ocultos/"$b".swp tmp/x.dat)
    local n=$(( NIVEL >= 3 ? 3 : 2 ))
    tomar lugares "$n" DUROS
    COPIA="copias/$b-copia.$E"
    SIMB_SENUELO="atajos/$b.lnk"
    # enlaces en enlaces/: algunos rotos
    ROTOS=(); BUENOS=()
    local -a nb=(api web cron mail dns cache)
    local -a mezcla; tomar nb 5 mezcla
    local i
    for (( i = 0; i < 5; i++ )); do
        if (( i < 2 || (i == 4 && NIVEL >= 2) )); then ROTOS+=("enlaces/${mezcla[i]}.conf"); else BUENOS+=("enlaces/${mezcla[i]}.conf"); fi
    done

    local -a pool=()
    case $NIVEL in
        0) TAREAS=(inodo duro) ;;
        1) TAREAS=(duro simbolico) ;;
        2) pool=(inodo simbolico duros rotos); tomar pool 3 TAREAS ;;
        *) TAREAS=(simbolico duros rotos) ;;
    esac
    ordenar_tareas inodo duro simbolico duros rotos
    EXP_DUROS=$(printf '%s\n' "${DUROS[@]}")
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · ${#DUROS[@]} duros escondidos · ${#ROTOS[@]} rotos"
}

generar() {
    local d
    mkdir -p datos espejo accesos copias atajos enlaces destinos
    printf 'ID:%s\n' "$F" > "$F"
    for d in "${DUROS[@]}"; do mkdir -p "$(dirname "$d")"; ln "$F" "$d"; done
    cp "$F" "$COPIA"
    ln -s "../$F" "$SIMB_SENUELO"
    for d in "${BUENOS[@]}"; do printf 'ok\n' > "destinos/$(basename "$d")"; ln -s "../destinos/$(basename "$d")" "$d"; done
    for d in "${ROTOS[@]}"; do ln -s "../destinos/borrado-$(basename "$d")" "$d"; done
    return 0
}

consigna() {
    echo "El archivo importante de esta sala es $F."
    echo
    local t k=1
    for t in "${TAREAS[@]}"; do
        case $t in
            inodo) echo "$k. Escribí en inodo.txt solo el número de inodo de $F." ;;
            duro) echo "$k. Creá $DURO como ENLACE DURO a $F (no una copia)." ;;
            simbolico) echo "$k. Creá $SIMB como enlace SIMBÓLICO a $F, usando una ruta RELATIVA"
                       echo "   (tiene que seguir funcionando aunque muevas la sala entera a otro lado)." ;;
            duros) echo "$k. En la sala hay otros nombres que son EL MISMO archivo que $F (mismo inodo)."
                   echo "   Escribí en iguales.txt la ruta de cada uno (relativa a la sala), uno por línea,"
                   echo "   sin incluir $F. Ojo: tener el mismo contenido no alcanza." ;;
            rotos) echo "$k. En enlaces/ hay enlaces simbólicos que apuntan a archivos que ya no existen."
                   echo "   Borrá solo esos; los que funcionan se quedan." ;;
        esac
        k=$(( k + 1 ))
    done
    echo
    echo "No modifiques ni borres $F ni sus otros nombres."
}

verificar() {
    local t ino
    ino=$(stat -c %i "$F" 2>/dev/null)
    for t in "${TAREAS[@]}"; do
        case $t in
            inodo) inciso "inodo.txt"; check_numero "inodo.txt tiene el inodo de $F" inodo.txt "$ino" ;;
            duro)
                inciso "$DURO"
                if [ -L "$DURO" ]; then fail "$DURO es un enlace duro" "enlace duro (mismo inodo)" "es un enlace simbólico"
                elif [ ! -f "$DURO" ]; then fail "existe $DURO"
                else check_eq "$DURO tiene el mismo inodo que $F" "$ino" "$(stat -c %i "$DURO")"; fi ;;
            simbolico)
                inciso "$SIMB"
                if [ ! -L "$SIMB" ]; then fail "$SIMB es un enlace simbólico" "enlace simbólico" "$([ -e "$SIMB" ] && echo "es otra cosa" || echo "no existe")"; continue; fi
                local dest; dest=$(readlink "$SIMB")
                check_eq "$SIMB usa una ruta relativa" "no empieza con /" "$([[ $dest == /* ]] && echo "empieza con /" || echo "no empieza con /")"
                check_eq "$SIMB apunta a $F (y funciona)" "$(readlink -f "$F")" "$(readlink -f "$SIMB" 2>/dev/null)" ;;
            duros)
                inciso "iguales.txt"
                check_conjunto "iguales.txt tiene exactamente los otros nombres de $F" iguales.txt "$EXP_DUROS" ;;
            rotos)
                inciso "enlaces/"
                local d quedan=0 perdidos=0
                for d in "${ROTOS[@]}"; do [ -L "$d" ] && quedan=$(( quedan + 1 )); done
                for d in "${BUENOS[@]}"; do [ -L "$d" ] || perdidos=$(( perdidos + 1 )); done
                check_eq "no quedan enlaces rotos en enlaces/" 0 "$quedan"
                check_eq "los enlaces que funcionan siguen ahí" 0 "$perdidos" ;;
        esac
    done
    inciso "originales"
    local mal=0 d
    [ "$(cat "$F" 2>/dev/null)" = "ID:$F" ] || mal=$(( mal + 1 ))
    for d in "${DUROS[@]}"; do [ "$(stat -c %i "$d" 2>/dev/null)" = "$ino" ] || mal=$(( mal + 1 )); done
    check_eq "$F y sus otros nombres siguen intactos" 0 "$mal"
}

_resolver_impl() {
    local roto=$1 t
    for t in "${TAREAS[@]}"; do
        case $t in
            inodo) if [ "$roto" = inodo ]; then stat -c %i "$COPIA" > inodo.txt; else stat -c %i "$F" > inodo.txt; fi ;;
            duro) if [ "$roto" = duro ]; then cp "$F" "$DURO"; else ln "$F" "$DURO"; fi ;;
            simbolico) if [ "$roto" = simbolico ]; then ln -s "$PWD/$F" "$SIMB"; else ln -s "../$F" "$SIMB"; fi ;;
            duros)
                if [ "$roto" = duros ]; then find . -type f -name "$(basename "${F%.*}")*" ! -path "./$F" > iguales.txt
                else find . -samefile "$F" ! -path "./$F" > iguales.txt; fi ;;
            rotos) if [ "$roto" = rotos ]; then find enlaces -type l -delete; else find enlaces -xtype l -delete; fi ;;
        esac
    done
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

pista1() {
    cat <<EOF
Un nombre de archivo es solo una etiqueta que apunta a un inodo (donde viven los datos).
Un enlace DURO es otra etiqueta al mismo inodo; uno SIMBÓLICO es un archivito que guarda una RUTA.
EOF
    tiene inodo && echo "¿Qué comando muestra el número de inodo? (hay uno con formato a medida)"
    tiene simbolico && echo "Ruta relativa: ¿relativa a qué? ¿Desde dónde la va a resolver el sistema cuando alguien abra el enlace?"
    tiene duros && echo "Mismo inodo: ¿find puede buscar 'el mismo archivo que' otro?"
    tiene rotos && echo "Rotos: un enlace roto sigue siendo un enlace (tipo l), pero ¿a qué tipo apunta? find distingue las dos cosas."
    return 0
}

pista2() {
    echo "Dónde leer:"
    echo "  man ln → /-s  (y la SINOPSIS: ln OBJETIVO NOMBRE_DEL_ENLACE)"
    tiene inodo && echo "  man stat → /--format  y la secuencia %i   ·  ls → /-i"
    tiene simbolico && echo "  man ln → /-r, --relative   ·  man readlink (para comprobar a dónde apunta)"
    tiene duros && echo "  man find → /-samefile  y  /-inum"
    tiene rotos && echo "  man find → /-xtype  (comparalo con -type)"
    return 0
}

pista3() {
    echo "Del manual:"
    echo
    echo "── man ln (sinopsis: ln [OPCIÓN] OBJETIVO NOMBRE_DEL_ENLACE)"
    man_opcion ln -s
    tiene simbolico && man_opcion ln -r
    tiene inodo && { man_opcion stat -c; echo "  En el formato, %i es el número de inodo y %h la cantidad de enlaces duros."; }
    tiene duros && man_extracto find '^ {7}-samefile name' '^ {7}-[a-z]'
    tiene rotos && man_extracto find '^ {7}-xtype c' '^ {7}-[a-z]'
    return 0
}

solucion() {
    echo "Una solución (hay otras):"
    echo
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            inodo) echo "  stat -c %i $F > inodo.txt          # o: ls -i $F" ;;
            duro) echo "  ln $F $DURO                 # sin -s = enlace duro" ;;
            simbolico) echo "  ln -s ../$F $SIMB       # la ruta es relativa a la carpeta DEL ENLACE (accesos/)"
                       echo "  # o: ln -sr $F $SIMB     (-r calcula la ruta relativa por vos)" ;;
            duros) echo "  find . -samefile $F ! -path ./$F > iguales.txt     # o: find . -inum \$(stat -c %i $F)" ;;
            rotos) echo "  find enlaces -xtype l -delete     # -xtype l: el destino 'es un enlace', o sea, no existe" ;;
        esac
    done
}

despues() {
    cat <<EOF
- Inodo = los datos y metadatos del archivo. Nombre = entrada de directorio que apunta a un inodo.
- Enlace duro (ln): otro nombre para el MISMO inodo. Borrar uno no afecta al otro; los datos se liberan
  cuando el contador de enlaces (stat %h, 2.ª columna de ls -l) llega a 0. No cruza sistemas de archivos ni se hace a carpetas.
- Enlace simbólico (ln -s): un archivo que guarda una ruta. Si el destino desaparece, queda roto.
  Una ruta relativa se resuelve desde la carpeta donde está el ENLACE, no desde donde lo creaste.
- Copia (cp): otro inodo con el mismo contenido. Por eso "mismo contenido" no significa "mismo archivo".
- find -samefile/-inum busca nombres del mismo inodo; -type l = es enlace; -xtype l = enlace roto (sin -L).
Para explorar: ls -li, stat -c '%i %h %n', readlink -f, realpath, ln -sf (reemplazar), find -L, unlink.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
Si borrás datos/el-archivo, ¿qué pasa con un enlace duro y qué pasa con uno simbólico? ¿Por qué?
¿Por qué una copia con el mismo contenido no es "el mismo archivo"? ¿Cómo lo comprobás?
En 'ln -s ../datos/x accesos/y', ¿desde qué carpeta se interpreta '../datos/x' y por qué?
¿Qué diferencia hay entre find -type l y find -xtype l?
EOF
}
