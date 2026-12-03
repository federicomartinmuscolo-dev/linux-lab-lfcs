# Átomo: crear, copiar, mover y borrar (mkdir -p {}, cp -r/-a/-p, mv, rm -r)
# Spoiler: contiene la solución.

ATOMO_ID="crear-copiar"
ATOMO_TITULO="crear, copiar, mover y borrar"
ATOMO_ACTO="I"
ATOMO_COMANDOS="mkdir cp mv rm ls"
ATOMO_TIEMPO_BASE=480

_TOPS=(src docs tests config scripts assets)
_SUBS=(v1 v2 v3 dev prod)

plan() {
    elegir faro condor puma lince; PROY="proyecto-$E"
    local nt ns; nt=$(( NIVEL >= 2 ? 3 : 2 )); ns=$(( NIVEL >= 2 ? 3 : 2 ))
    tomar _TOPS "$nt" TOPS
    tomar _SUBS "$ns" SUBS
    EXP_DIRS=""
    local t s
    for t in "${TOPS[@]}"; do EXP_DIRS+="$t"$'\n'; for s in "${SUBS[@]}"; do EXP_DIRS+="$t/$s"$'\n'; done; done

    PL_FILES=(LEEME.txt .config .env.ejemplo bin/iniciar.sh datos/base.csv)
    (( NIVEL >= 3 )) && PL_FILES+=(datos/.cache/indice.db)
    NUEVA_EXISTE=$(( NIVEL >= 2 ? 1 : 0 ))
    rnd_entre 2015 2021; ANIO=$R
    rnd_entre 1 12; MES=$R
    FECHA=$(printf '%d-%02d-14 10:30:00' "$ANIO" "$MES")
    elegir informe.pdf balance.xlsx contrato.odt; DOC=$E
    elegir datos.csv clientes.csv; RN_VIEJO=$E
    RN_NUEVO="${RN_VIEJO%.csv}-2025.csv"

    local -a pool=()
    case $NIVEL in
        0) TAREAS=(estructura renombrar) ;;
        1) TAREAS=(estructura copia_rec) ;;
        2) pool=(estructura copia_rec preservar borrar); tomar pool 3 TAREAS ;;
        *) TAREAS=(copia_rec preservar borrar) ;;
    esac
    ordenar_tareas estructura renombrar copia_rec preservar borrar
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]}$( (( NUEVA_EXISTE )) && echo " · nueva/ ya existe")"
}

generar() {
    local f
    tiene estructura && mkdir -p "$PROY"
    if tiene renombrar; then mkdir -p viejo nuevo; printf 'ID:%s\n' "$RN_VIEJO" > "viejo/$RN_VIEJO"; fi
    if tiene copia_rec; then
        for f in "${PL_FILES[@]}"; do mkdir -p "plantilla/$(dirname "$f")"; printf 'ID:%s\n' "$f" > "plantilla/$f"; done
        chmod +x plantilla/bin/iniciar.sh
        (( NUEVA_EXISTE )) && mkdir -p nueva
    fi
    if tiene preservar; then
        mkdir -p oficina
        printf 'ID:%s\n' "$DOC" > "oficina/$DOC"
        touch -d "@$(date -d "$FECHA" +%s)" "oficina/$DOC"   # epoch: no depende de cómo touch lea la zona horaria
    fi
    if tiene borrar; then
        mkdir -p temp/cache/a temp/logs temp-guardar
        printf 'basura\n' > temp/cache/a/x.tmp; printf 'basura\n' > temp/logs/y.log; printf 'basura\n' > temp/.oculto
        printf 'ID:importante\n' > temp-guardar/importante.txt
    fi
    return 0
}

consigna() {
    local t k=1 s
    for t in "${TAREAS[@]}"; do
        case $t in
            estructura)
                echo "$k. Dentro de $PROY/ creá esta estructura de carpetas (vacías), ni más ni menos:"
                printf '%s' "$EXP_DIRS" | grep / | sed "s#^#      $PROY/#"
                echo "   (cada carpeta de primer nivel tiene las mismas subcarpetas)" ;;
            renombrar)
                echo "$k. Mové viejo/$RN_VIEJO a nuevo/ y que quede con el nombre $RN_NUEVO (en un solo paso)." ;;
            copia_rec)
                echo "$k. Copiá TODO el contenido de plantilla/ (subcarpetas y ocultos incluidos) a nueva/."
                echo "   Tiene que quedar directamente adentro: nueva/LEEME.txt, no nueva/plantilla/LEEME.txt."
                (( NUEVA_EXISTE )) && echo "   Ojo: nueva/ ya existe (vacía)."
                echo "   plantilla/ queda como está." ;;
            preservar)
                echo "$k. Copiá oficina/$DOC a archivo/ conservando su fecha de modificación original ($ANIO)."
                echo "   archivo/ todavía no existe." ;;
            borrar)
                echo "$k. Borrá la carpeta temp/ con todo su contenido. temp-guardar/ NO se toca." ;;
        esac
        k=$(( k + 1 ))
    done
}

verificar() {
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            estructura)
                inciso "$PROY/"
                if [ ! -d "$PROY" ]; then fail "existe $PROY/"; continue; fi
                check_conjunto_txt "$PROY/ tiene exactamente las carpetas pedidas" "$(find "$PROY" -mindepth 1 -type d -printf '%P\n')" "$EXP_DIRS"
                check_eq "$PROY/ no tiene archivos" 0 "$(find "$PROY" -type f | wc -l)" ;;
            renombrar)
                inciso "nuevo/$RN_NUEVO"
                check_eq "nuevo/$RN_NUEVO existe con el contenido original" "ID:$RN_VIEJO" "$(cat "nuevo/$RN_NUEVO" 2>/dev/null || echo '<no existe>')"
                check_eq "viejo/$RN_VIEJO ya no existe (se movió, no se copió)" no "$([ -e "viejo/$RN_VIEJO" ] && echo si || echo no)"
                check_eq "nuevo/ no tiene otros archivos" 1 "$(find nuevo -mindepth 1 | wc -l)" ;;
            copia_rec)
                inciso "nueva/"
                if [ ! -d nueva ]; then fail "existe nueva/"; continue; fi
                check_eq "no se creó nueva/plantilla/ (el contenido va directo en nueva/)" no "$([ -e nueva/plantilla ] && echo si || echo no)"
                local faltan=0 f
                for f in "${PL_FILES[@]}"; do [ "$(cat "nueva/$f" 2>/dev/null)" = "ID:$f" ] || faltan=$(( faltan + 1 )); done
                check_eq "nueva/ tiene todos los archivos de plantilla/, ocultos incluidos" "0 faltantes" "$faltan faltantes"
                local enc; enc=$(find nueva -mindepth 1 -type f -printf '%P\n' | wc -l)
                check_eq "nueva/ no tiene archivos de más" "${#PL_FILES[@]}" "$enc"
                faltan=0
                for f in "${PL_FILES[@]}"; do [ "$(cat "plantilla/$f" 2>/dev/null)" = "ID:$f" ] || faltan=$(( faltan + 1 )); done
                check_eq "plantilla/ sigue intacta" 0 "$faltan" ;;
            preservar)
                inciso "archivo/$DOC"
                if [ ! -f "archivo/$DOC" ]; then fail "existe archivo/$DOC"; continue; fi
                check_eq "archivo/$DOC tiene el contenido original" "ID:$DOC" "$(cat "archivo/$DOC")"
                check_eq "archivo/$DOC conserva la fecha de modificación del original" \
                    "$(date -d "@$(stat -c %Y "oficina/$DOC" 2>/dev/null || date -d "$FECHA" +%s)" '+%F %R')" \
                    "$(date -d "@$(stat -c %Y "archivo/$DOC")" '+%F %R')"
                check_eq "oficina/$DOC sigue en su lugar" si "$([ -f "oficina/$DOC" ] && echo si || echo no)" ;;
            borrar)
                inciso "temp/"
                check_eq "temp/ ya no existe" no "$([ -e temp ] && echo si || echo no)"
                check_eq "temp-guardar/ sigue intacta" "ID:importante" "$(cat temp-guardar/importante.txt 2>/dev/null || echo '<borrada>')" ;;
        esac
    done
}

_resolver_impl() {
    local roto=$1 t s
    for t in "${TAREAS[@]}"; do
        case $t in
            estructura) for s in "${TOPS[@]}"; do (cd "$PROY" && eval "mkdir -p $s/{$(IFS=,; echo "${SUBS[*]}")}"); done ;;
            renombrar) if [ "$roto" = renombrar ]; then cp "viejo/$RN_VIEJO" "nuevo/$RN_NUEVO"; else mv "viejo/$RN_VIEJO" "nuevo/$RN_NUEVO"; fi ;;
            copia_rec)
                if [ "$roto" = copia_rec ]; then mkdir -p nueva; cp -r plantilla/* nueva/
                else mkdir -p nueva; cp -a plantilla/. nueva/; fi ;;
            preservar) mkdir -p archivo; if [ "$roto" = preservar ]; then cp "oficina/$DOC" archivo/; else cp -p "oficina/$DOC" archivo/; fi ;;
            borrar) if [ "$roto" = borrar ]; then rm -rf temp*; else rm -r temp; fi ;;
        esac
    done
}
resolver() { _resolver_impl ""; }
mutante() {
    local t
    for t in copia_rec borrar preservar renombrar; do tiene "$t" && { _resolver_impl "$t"; return; }; done
}

pista1() {
    tiene estructura && echo "Estructura: ¿hace falta un mkdir por carpeta? El shell puede GENERAR muchos nombres a partir de una lista entre llaves. ¿Y si la carpeta padre todavía no existe?"
    tiene renombrar && echo "Renombrar: en Linux, mover y renombrar son la misma operación. ¿Qué pasa si el destino de mv es un nombre de archivo y no una carpeta?"
    tiene copia_rec && echo "Copia: ¿qué hace cp con una carpeta si no le pedís recursividad? ¿El * incluye los ocultos? ¿Y qué cambia si el destino ya existe?"
    tiene preservar && echo "Fecha: una copia normal es un archivo NUEVO (fecha de hoy). ¿cp tiene alguna forma de conservar los atributos del original?"
    tiene borrar && echo "Borrar: rm no borra carpetas con contenido si no se lo pedís. Y antes de usar un comodín, ¿qué otras cosas coincidirían?"
    return 0
}

pista2() {
    echo "Dónde leer:"
    tiene estructura && echo "  man mkdir → /-p   ·  man bash → /Brace Expansion"
    tiene renombrar && echo "  man mv → la SINOPSIS: 'mv SOURCE DEST' (renombrar)"
    tiene copia_rec && echo "  man cp → /-r  y  /-a  (archive).  Para copiar el CONTENIDO de una carpeta: pensá en 'plantilla/.'"
    tiene preservar && echo "  man cp → /-p  y  /--preserve"
    tiene borrar && echo "  man rm → /-r  ·  probá tu patrón antes con: ls -d temp*"
    return 0
}

pista3() {
    echo "Del manual:"
    echo
    tiene estructura && { man_opcion mkdir -p; man_extracto bash '^ {3}Brace Expansion' '^ {7}A sequence expression' 14; }
    tiene copia_rec && { man_opcion cp -r; man_opcion cp -a; }
    tiene preservar && man_opcion cp -p
    tiene borrar && echo "── man rm: -r (o -R) borra carpetas y todo su contenido; -f no pregunta ni avisa si algo no existe."
    return 0
}

solucion() {
    echo "Una solución (hay otras):"
    echo
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            estructura) echo "  mkdir -p $PROY/{$(IFS=,; echo "${TOPS[*]}")}/{$(IFS=,; echo "${SUBS[*]}")}   # las llaves se combinan" ;;
            renombrar)  echo "  mv viejo/$RN_VIEJO nuevo/$RN_NUEVO" ;;
            copia_rec)  echo "  cp -a plantilla/. nueva/      # 'plantilla/.' = el contenido, ocultos incluidos (-a = -r + conservar atributos)" ;;
            preservar)  echo "  mkdir -p archivo && cp -p oficina/$DOC archivo/" ;;
            borrar)     echo "  rm -r temp                    # NO 'rm -rf temp*': se llevaría temp-guardar/" ;;
        esac
    done
}

despues() {
    cat <<EOF
- Las llaves {a,b} las expande bash y se combinan: dir/{a,b}/{x,y} = 4 rutas. {1..5} genera secuencias.
- mkdir -p crea los padres que falten y no da error si ya existe.
- mv ORIGEN DESTINO renombra; si DESTINO es una carpeta existente, mueve adentro.
- cp -r copia carpetas; cp -a además conserva permisos, dueño, fechas y enlaces (ideal para respaldos).
- 'cp -r origen destino': si destino NO existe, se crea como copia; si EXISTE, queda destino/origen/.
  'cp -a origen/. destino/' copia el contenido siempre, ocultos incluidos.
- * no incluye ocultos; por eso 'cp -r plantilla/* nueva/' pierde .config y .env.ejemplo.
- rm -r borra recursivamente; -f no pregunta. Mirá siempre qué coincide (ls -d patrón) antes de borrar con comodín.
Para explorar: cp -i/-n/-u/-v, rm -i/-I, mv -i/-n/-b, rmdir, install -d, mkdir -m.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué 'cp -r plantilla nueva' da un resultado distinto según nueva/ exista o no?
¿Por qué 'cp -r plantilla/* nueva/' no copió todo? ¿Qué cambia con 'plantilla/.'?
¿Qué conserva cp -p que una copia normal pierde? ¿Por qué importa en un respaldo?
¿Por qué 'rm -rf temp*' era peligroso en esta sala? ¿Cómo lo comprobás antes de ejecutarlo?
EOF
}
