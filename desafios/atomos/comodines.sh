# Átomo: comodines del shell (* ? [a-c] [!0-9]) para seleccionar archivos
# Spoiler: contiene la solución.

ATOMO_ID="comodines"
ATOMO_TITULO="comodines del shell"
ATOMO_ACTO="I"
ATOMO_COMANDOS="mv cp mkdir ls"
ATOMO_TIEMPO_BASE=420

# Variables de plan():
#   F_NOM[] (archivos en entrada/)  TAREAS (ext uno rango neg)  DIR[tarea]
#   EXT  Q (trimestre)  MESES_TXT  EXP_<tarea> (líneas esperadas en el destino)
plan() {
    elegir jpg png gif; EXT=$E
    rnd_entre 1 4; Q=$R
    local -a meses=(enero febrero marzo abril mayo junio julio agosto septiembre octubre noviembre diciembre)
    local m1=$(( (Q - 1) * 3 + 1 ))
    MESES_TXT="${meses[m1-1]} a ${meses[m1+1]} de 2025"

    F_NOM=()
    local i
    # imágenes
    local -a otras=(jpg png gif); local o
    for (( i = 1; i <= 4; i++ )); do rnd_entre 100 999; F_NOM+=("img_$R.$EXT"); done
    for o in "${otras[@]}"; do [ "$o" != "$EXT" ] && { rnd_entre 100 999; F_NOM+=("img_$R.$o"); }; done
    F_NOM+=("img_final.$EXT.bak")
    (( NIVEL >= 1 )) && F_NOM+=(".miniatura.$EXT")
    # reportes
    local -a cs=(1 2 3 4 5 6 7 8 9 A B) un
    tomar cs 4 un
    for o in "${un[@]}"; do F_NOM+=("reporte$o.csv"); done
    F_NOM+=("reporte.csv" "reporte10.csv" "reporte12.csv" "reporte7.csv.old")
    # logs: todos los meses de 2025 y algunos de 2024 como señuelo
    for (( i = 1; i <= 12; i++ )); do F_NOM+=("$(printf 'log-2025-%02d.txt' "$i")"); done
    (( NIVEL >= 2 )) && F_NOM+=("$(printf 'log-2024-%02d.txt' "$m1")" "$(printf 'log-2024-%02d.txt' $(( m1 + 1 )))")
    # notas .md
    F_NOM+=(notas.md guia.md _borrador.md "2025-plan.md" "9-lista.md" "0-indice.md")
    (( NIVEL >= 1 )) && F_NOM+=(".privado.md")
    barajar F_NOM

    local -a pool=()
    case $NIVEL in
        0) TAREAS=(ext uno) ;;
        1) TAREAS=(ext rango) ;;
        2) pool=(ext uno rango neg); tomar pool 3 TAREAS ;;
        *) TAREAS=(uno rango neg) ;;
    esac
    ordenar_tareas ext uno rango neg
    declare -gA DIR=([ext]=imagenes [uno]=cortos [rango]=trimestre [neg]=respaldo)
    PRECREAR=$(( NIVEL == 0 ? 1 : 0 ))

    # lo esperado se calcula con la regla, igual que lo haría el shell (los ocultos no entran)
    EXP_ext=""; EXP_uno=""; EXP_rango=""; EXP_neg=""
    local f mes
    for f in "${F_NOM[@]}"; do
        [[ $f == .* ]] && continue
        [[ $f == *."$EXT" ]] && EXP_ext+="$f"$'\n'
        [[ $f == reporte?.csv ]] && EXP_uno+="$f"$'\n'
        if [[ $f =~ ^log-2025-([0-9]{2})\.txt$ ]]; then
            mes=$(( 10#${BASH_REMATCH[1]} ))
            (( mes >= m1 && mes <= m1 + 2 )) && EXP_rango+="$f"$'\n'
        fi
        [[ $f == [!0-9]*.md ]] && EXP_neg+="$f"$'\n'
    done
    MUTANTE_APLICA=0
    { tiene ext && (( NIVEL >= 1 )); } && MUTANTE_APLICA=1
    tiene uno && MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · .$EXT · trimestre $Q"
}

generar() {
    local f
    mkdir -p entrada
    for f in "${F_NOM[@]}"; do printf 'ID:%s\n' "$f" > "entrada/$f"; done
    if (( PRECREAR )); then for f in "${TAREAS[@]}"; do mkdir -p "${DIR[$f]}"; done; fi
    return 0
}

consigna() {
    echo "En entrada/ se juntaron archivos de todo tipo. Ordenalos:"
    echo
    local t k=1
    for t in "${TAREAS[@]}"; do
        case $t in
            ext)   echo "$k. Mové a ${DIR[ext]}/ todos los archivos que terminan en .$EXT." ;;
            uno)   echo "$k. Mové a ${DIR[uno]}/ los reportes cuyo nombre es \"reporte\" + EXACTAMENTE un carácter + \".csv\"." ;;
            rango) echo "$k. Mové a ${DIR[rango]}/ los logs de $MESES_TXT (se llaman log-AAAA-MM.txt)." ;;
            neg)   echo "$k. COPIÁ (no muevas) a ${DIR[neg]}/ los .md cuyo nombre NO empieza con un dígito." ;;
        esac
        k=$(( k + 1 ))
    done
    echo
    echo "  - Los archivos ocultos no se tocan: se quedan en entrada/."
    echo "  - No borres ni cambies el nombre de nada."
    (( PRECREAR )) || echo "  - Las carpetas de destino todavía no existen."
    return 0
}

_listado() { [ -d "$1" ] && ls -A "$1"; }

verificar() {
    local t esp f quedan
    for t in "${TAREAS[@]}"; do
        inciso "${DIR[$t]}/"
        if [ ! -d "${DIR[$t]}" ]; then fail "existe ${DIR[$t]}/"; continue; fi
        esp=EXP_$t
        check_conjunto_txt "${DIR[$t]}/ tiene exactamente los archivos pedidos" "$(_listado "${DIR[$t]}")" "${!esp}"
        if [ "$t" != neg ]; then
            quedan=0
            while IFS= read -r f; do [ -n "$f" ] && [ -e "entrada/$f" ] && quedan=$(( quedan + 1 )); done <<< "${!esp}"
            check_eq "los de ${DIR[$t]}/ se movieron (no quedan copias en entrada/)" 0 "$quedan"
        fi
    done
    inciso "entrada/"
    local movidos="" perdidos=0
    for t in ext uno rango; do tiene "$t" && { esp=EXP_$t; movidos+="${!esp}"; }; done
    for f in "${F_NOM[@]}"; do
        [[ $'\n'"$movidos" == *$'\n'"$f"$'\n'* ]] && continue
        [ "$(cat "entrada/$f" 2>/dev/null)" = "ID:$f" ] || perdidos=$(( perdidos + 1 ))
    done
    check_eq "todo lo demás (ocultos incluidos) sigue en entrada/, intacto" "0 archivos fuera de lugar" "$perdidos archivos fuera de lugar"
}

_patron_rango() {
    case $Q in 1) echo 'log-2025-0[1-3].txt' ;; 2) echo 'log-2025-0[4-6].txt' ;; 3) echo 'log-2025-0[7-9].txt' ;; 4) echo 'log-2025-1[0-2].txt' ;; esac
}

_resolver_impl() {
    local roto=$1 t
    for t in "${TAREAS[@]}"; do mkdir -p "${DIR[$t]}"; done
    for t in "${TAREAS[@]}"; do
        case $t in
            ext) if [ "$roto" = ext ]; then find entrada -name "*.$EXT" -exec mv -t "${DIR[ext]}" {} +
                 else mv entrada/*."$EXT" "${DIR[ext]}/"; fi ;;
            uno) if [ "$roto" = uno ]; then mv entrada/reporte*.csv "${DIR[uno]}/"
                 else mv entrada/reporte?.csv "${DIR[uno]}/"; fi ;;
            rango) mv entrada/$(_patron_rango) "${DIR[rango]}/" ;;
            neg) cp entrada/[!0-9]*.md "${DIR[neg]}/" ;;
        esac
    done
}
resolver() { _resolver_impl ""; }
mutante() { if tiene ext && (( NIVEL >= 1 )); then _resolver_impl ext; else _resolver_impl uno; fi; }

pista1() {
    cat <<EOF
El shell expande los comodines ANTES de ejecutar el comando: mv nunca ve el '*', recibe
la lista de nombres ya armada. Probá tu patrón con ls (o echo) antes de mover nada.
Para cada tarea preguntate: ¿cuántos caracteres puede reemplazar cada comodín? ¿uno?
¿cualquier cantidad? ¿uno de un conjunto? ¿y uno que NO esté en un conjunto?
EOF
    tiene rango && echo "Para los meses: ¿un solo [ ] alcanza para describir 10, 11 y 12?"
    return 0
}

pista2() {
    cat <<EOF
Abrí 'man bash' y buscá /Pattern Matching (sección "Pathname Expansion"). Leé:
  *   ?   [...]   y qué hace ! o ^ como primer carácter dentro de los corchetes.
Y en la misma sección, el párrafo sobre el punto inicial (por qué * no ve los ocultos).
Probá sin riesgo:  ls entrada/<patrón>   o   echo entrada/<patrón>
EOF
}

pista3() {
    echo "Del manual (man bash):"
    echo
    man_extracto bash '^ {3}Pathname Expansion' '^ {7}Pattern Matching' 28
    man_extracto bash '^ {7}Pattern Matching' '^ {3}[A-Z]' 40
}

solucion() {
    echo "Una solución (hay otras):"
    echo
    local t d=""
    for t in "${TAREAS[@]}"; do d+=" ${DIR[$t]}"; done
    echo "  mkdir -p$d"
    for t in "${TAREAS[@]}"; do
        case $t in
            ext)   echo "  mv entrada/*.$EXT ${DIR[ext]}/            # * no ve los ocultos: .miniatura se queda" ;;
            uno)   echo "  mv entrada/reporte?.csv ${DIR[uno]}/      # ? = exactamente un carácter (reporte10 no entra)" ;;
            rango) echo "  mv entrada/$(_patron_rango) ${DIR[rango]}/   # [ ] = UN carácter de un conjunto" ;;
            neg)   echo "  cp entrada/[!0-9]*.md ${DIR[neg]}/        # [!0-9] = un carácter que NO es dígito" ;;
        esac
    done
}

despues() {
    cat <<EOF
- El SHELL expande los comodines antes de ejecutar el comando ("globbing" o "pathname expansion").
- *  cualquier cantidad de caracteres (también cero) · ?  exactamente uno · [abc] [a-c]  uno del conjunto · [!a-c] [^a-c]  uno que no esté.
- Un [ ] describe UN solo carácter: los meses 10–12 son '1[0-2]', no '[10-12]'.
- * y ? no coinciden con un punto inicial: los ocultos quedan afuera (find, en cambio, sí los ve).
- Si ningún archivo coincide, bash deja el patrón literal (mv: cannot stat 'x*'). Mirá shopt nullglob y failglob.
- Llaves {a,b} y {1..5} no son comodines: generan texto aunque los archivos no existan (mkdir -p dir/{a,b}).
Para explorar: shopt -s dotglob, shopt -s extglob (!(patrón), +(a|b)), shopt -s globstar (**), ls -d.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué 'mv entrada/*.jpg destino/' no movió el archivo oculto, y qué comando sí lo habría encontrado?
¿Qué diferencia hay entre reporte?.csv y reporte*.csv? Dá un nombre que entra en uno y no en el otro.
¿Por qué [10-12] no sirve para los meses octubre a diciembre? ¿Qué entiende el shell?
¿Quién interpreta el *, mv o bash? ¿Cómo lo podés comprobar?
EOF
}
