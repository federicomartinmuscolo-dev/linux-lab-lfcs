# Átomo: git (commitear solo una parte, .gitignore, ramas, merge, deshacer lo preparado, buscar en
# la historia, contar commits de un archivo, resolver un conflicto). Cada sala arma repositorios con
# historia al azar (con identidad local: no toca tu ~/.gitconfig). Spoiler: contiene la solución.

ATOMO_ID="git"
ATOMO_TITULO="git: commits, ramas, merge e historia"
ATOMO_ACTO="II½"
ATOMO_COMANDOS="git"
ATOMO_TIEMPO_BASE=480
ATOMO_REQUIERE="git"
ATOMO_INSTALAR="sudo apt install git"

_RAMAS=(arreglo-login nueva-api docs-instalacion fix-puerto mejora-logs)
_FRASES=("puerto=8080" "usuario=admin" "modo=produccion" "timeout=30" "reintentos=5" "log=debug")

plan() {
    local -a pool=() f
    case $NIVEL in
        0) TAREAS=(commitear) ;;
        1) TAREAS=(rama merge) ;;
        2) TAREAS=(deshacer ignorar buscar) ;;
        *) pool=(commitear ignorar rama merge deshacer buscar contar conflicto); tomar pool 3 TAREAS ;;
    esac
    ordenar_tareas commitear ignorar rama merge deshacer buscar contar conflicto
    elegir "${_RAMAS[@]}"; T_RAMA=$E
    tomar _FRASES 6 f; T_FRASES=("${f[@]}")
    rnd 6; T_BUSCA=$R
    rnd_entre 2 5; T_TOQUES=$R
    elegir tmp bak cache; T_IGN=$E
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · rama $T_RAMA · buscar '${T_FRASES[T_BUSCA]}' · $T_TOQUES commits tocan datos.csv · ignorar *.$T_IGN"
}

_ini() { git init -q -b main "$1" && git -C "$1" config user.name "Mazmorra" && git -C "$1" config user.email "rogue@example.com"; }
_cm() { local r=$1; shift; git -C "$r" add -A && git -C "$r" commit -qm "$*"; }

generar() {
    local i
    if tiene commitear; then
        _ini trabajo; echo base > trabajo/c.txt; _cm trabajo "Agrega c.txt"
        echo nuevo-a > trabajo/a.txt; echo nuevo-b > trabajo/b.txt; echo cambio >> trabajo/c.txt
    fi
    if tiene ignorar; then
        _ini limpio; echo app > limpio/app.sh; _cm limpio "Agrega app.sh"
        echo x > "limpio/sesion.$T_IGN"; echo y > "limpio/otro.$T_IGN"; mkdir -p limpio/build; echo bin > limpio/build/app.bin
    fi
    if tiene rama; then _ini web; echo v1 > web/index.html; _cm web "Primera versión"; fi
    if tiene merge; then
        _ini sitio; echo v1 > sitio/index.html; _cm sitio "Primera versión"

        git -C sitio switch -qc "$T_RAMA"; echo arreglo > sitio/arreglo.txt; _cm sitio "Arreglo de $T_RAMA"
        echo "más" >> sitio/arreglo.txt; _cm sitio "Completa el arreglo"; git -C sitio switch -q main
    fi
    if tiene deshacer; then
        _ini deshacer; printf 'linea buena\n' > deshacer/notas.txt; _cm deshacer "Notas"
        echo "línea que no va" >> deshacer/notas.txt; git -C deshacer add notas.txt; echo "y otra peor" >> deshacer/notas.txt
    fi
    if tiene buscar; then
        _ini historia; : > historia/config.ini; _cm historia "Crea config.ini"
        for i in 0 1 2 3 4 5; do echo "${T_FRASES[i]}" >> historia/config.ini; _cm historia "Cambio $((i + 1)) de la configuración"; done
    fi
    if tiene contar; then
        _ini cuentas; echo a > cuentas/otro.txt; _cm cuentas "Agrega otro.txt"
        for (( i = 1; i <= T_TOQUES; i++ )); do echo "fila $i" >> cuentas/datos.csv; _cm cuentas "Fila $i de datos"; echo "x$i" >> cuentas/otro.txt; _cm cuentas "Toca otro.txt ($i)"; done
    fi
    if tiene conflicto; then
        _ini choque; printf 'nombre=app\npuerto=80\n' > choque/config.txt; _cm choque "Configuración inicial"
        git -C choque switch -qc cambio; sed -i 's/puerto=80/puerto=8080/' choque/config.txt; _cm choque "Puerto 8080"
        git -C choque switch -q main; sed -i 's/puerto=80/puerto=443/' choque/config.txt; _cm choque "Puerto 443"
    fi
    return 0
}

consigna() {
    local t k=1
    for t in "${TAREAS[@]}"; do
        case $t in
            commitear) echo "$k. En trabajo/ hay tres cambios. Hacé un commit con a.txt y c.txt, SIN b.txt (que quede sin seguimiento)," ;;
            ignorar)   echo "$k. En limpio/: que git ignore los archivos *.$T_IGN y la carpeta build/, y que git status quede sin nada pendiente." ;;
            rama)      echo "$k. En web/: creá la rama $T_RAMA y commiteá en ella un archivo nuevo, arreglo.txt. main no tiene que cambiar." ;;
            merge)     echo "$k. En sitio/ hay una rama $T_RAMA con dos commits. Traelos a main (que main quede con arreglo.txt)." ;;
            deshacer)  echo "$k. En deshacer/, notas.txt tiene cambios preparados y sin preparar que no sirven. Dejalo como en el"
                       echo "   último commit, sin nada pendiente (y sin borrar commits)." ;;
            buscar)    echo "$k. En historia/: ¿qué commit agregó la línea '${T_FRASES[T_BUSCA]}' a config.ini? Escribí su MENSAJE en mensaje.txt." ;;
            contar)    echo "$k. En cuentas/: ¿cuántos commits cambiaron datos.csv? Escribí el número en cuantos.txt." ;;
            conflicto) echo "$k. En choque/, la rama cambio y main tocaron la misma línea. Traé cambio a main y resolvé el conflicto"
                       echo "   quedándote con el puerto de la rama cambio (8080). Que el merge quede terminado (commiteado)." ;;
        esac
        [ "$t" = commitear ] && echo "   con el mensaje: Agrega a y cambia c"
        k=$(( k + 1 ))
    done
}

_leer() { [ -f "$1" ] && head -n1 "$1" | tr -d '\r' | sed 's/^[[:space:]]*//; s/[[:space:]]*$//'; }

verificar() {
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            commitear) inciso "trabajo/"
                       check_eq "hay un commit nuevo con el mensaje pedido" "Agrega a y cambia c" "$(git -C trabajo log -1 --format=%s 2>/dev/null)"
                       check_eq "ese commit tiene a.txt y c.txt" "a.txt c.txt" "$(git -C trabajo show --name-only --format= HEAD 2>/dev/null | sort | tr '\n' ' ' | sed 's/ $//')"
                       check_eq "b.txt quedó sin seguimiento" "?? b.txt" "$(git -C trabajo status --porcelain 2>/dev/null)" ;;
            ignorar)   inciso "limpio/"
                       if git -C limpio check-ignore -q "sesion.$T_IGN" && git -C limpio check-ignore -q build/app.bin; then pass "ignora *.$T_IGN y build/"; else fail "ignora *.$T_IGN y build/" "reglas en .gitignore" "falta alguna"; fi
                       check_eq "git status sin nada pendiente" "" "$(git -C limpio status --porcelain 2>/dev/null)" ;;
            rama)      inciso "la rama $T_RAMA"
                       check_eq "$T_RAMA tiene un commit más que main" 1 "$(git -C web rev-list --count "main..$T_RAMA" 2>/dev/null)"
                       check_eq "y en él está arreglo.txt" arreglo.txt "$(git -C web ls-tree --name-only "$T_RAMA" 2>/dev/null | grep -x arreglo.txt)"
                       check_eq "main no cambió" 1 "$(git -C web rev-list --count main 2>/dev/null)" ;;
            merge)     inciso "el merge"
                       check_eq "main tiene los commits de $T_RAMA" 0 "$(git -C sitio rev-list --count "main..$T_RAMA" 2>/dev/null)"
                       check_eq "main tiene arreglo.txt" arreglo.txt "$(git -C sitio ls-tree --name-only main 2>/dev/null | grep -x arreglo.txt)" ;;
            deshacer)  inciso "deshacer/"
                       check_eq "notas.txt como en el último commit" "linea buena" "$(cat deshacer/notas.txt 2>/dev/null)"
                       check_eq "nada pendiente" "" "$(git -C deshacer status --porcelain 2>/dev/null)"
                       check_eq "el commit sigue" 1 "$(git -C deshacer rev-list --count HEAD 2>/dev/null)" ;;
            buscar)    inciso "mensaje.txt"; check_eq "mensaje.txt tiene el mensaje del commit" "Cambio $(( T_BUSCA + 1 )) de la configuración" "$(_leer mensaje.txt)" ;;
            contar)    inciso "cuantos.txt"; check_numero "cuantos.txt tiene la cantidad de commits que tocaron datos.csv" cuantos.txt "$T_TOQUES" ;;
            conflicto) inciso "choque/"
                       check_eq "config.txt quedó con el puerto de cambio" "$(printf 'nombre=app\npuerto=8080')" "$(cat choque/config.txt 2>/dev/null)"
                       if [ -e choque/.git/MERGE_HEAD ]; then fail "el merge quedó commiteado" "sin MERGE_HEAD" "el merge está a medias"; else pass "el merge quedó commiteado"; fi
                       check_eq "main tiene el commit de cambio" 0 "$(git -C choque rev-list --count main..cambio 2>/dev/null)"
                       check_eq "sin marcas de conflicto" 0 "$(grep -c '^<<<<<<<\|^>>>>>>>' choque/config.txt 2>/dev/null)" ;;
        esac
    done
}

_resolver_impl() {
    local roto=$1 t
    for t in "${TAREAS[@]}"; do
        case $t in
            commitear) if [ "$roto" = commitear ]; then git -C trabajo add -A; else git -C trabajo add a.txt c.txt; fi
                       git -C trabajo commit -qm "Agrega a y cambia c" ;;
            ignorar)   if [ "$roto" = ignorar ]; then printf '*.%s\n' "$T_IGN" > limpio/.gitignore; else printf '*.%s\nbuild/\n' "$T_IGN" > limpio/.gitignore; fi
                       git -C limpio add .gitignore; git -C limpio commit -qm "Ignora temporales" ;;
            rama)      if [ "$roto" = rama ]; then echo x > web/arreglo.txt; git -C web add arreglo.txt; git -C web commit -qm "Arreglo"
                       else git -C web switch -qc "$T_RAMA"; echo x > web/arreglo.txt; git -C web add arreglo.txt; git -C web commit -qm "Arreglo"; git -C web switch -q main; fi ;;
            merge)     [ "$roto" = merge ] || git -C sitio merge -q "$T_RAMA" ;;
            deshacer)  if [ "$roto" = deshacer ]; then git -C deshacer restore notas.txt
                       else git -C deshacer restore --staged notas.txt; git -C deshacer restore notas.txt; fi ;;
            buscar)    if [ "$roto" = buscar ]; then git -C historia log -1 --format=%s > mensaje.txt
                       else git -C historia log -S "${T_FRASES[T_BUSCA]}" --format=%s -- config.ini | tail -n1 > mensaje.txt; fi ;;
            contar)    if [ "$roto" = contar ]; then git -C cuentas log --oneline | wc -l > cuantos.txt
                       else git -C cuentas log --oneline -- datos.csv | wc -l > cuantos.txt; fi ;;
            conflicto) git -C choque merge -q cambio >/dev/null 2>&1
                       printf 'nombre=app\npuerto=8080\n' > choque/config.txt
                       if [ "$roto" = conflicto ]; then git -C choque add config.txt
                       else git -C choque add config.txt; git -C choque commit -qm "Merge de cambio: puerto 8080" --no-edit; fi ;;
        esac
    done
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

pista1() {
    echo "Tres lugares: la carpeta, lo preparado (add) y la historia (commit). git status te dice dónde está cada cosa."
    tiene commitear && echo "¿git add . agrega todo? ¿Cómo preparás solo algunos archivos?"
    tiene ignorar && echo "¿Qué archivo le dice a git qué no mirar? ¿Y cómo se escribe una carpeta ahí?"
    tiene rama && echo "¿Cómo creás una rama y te pasás a ella? ¿Y cómo volvés?"
    tiene merge && echo "¿Desde qué rama hay que estar parado para traer los cambios de otra?"
    tiene deshacer && echo "Hay dos cosas que deshacer: lo preparado y lo no preparado. ¿Un solo comando con una opción?"
    tiene buscar && echo "¿git log puede buscar el commit que AGREGÓ un texto?"
    tiene contar && echo "¿git log puede limitarse a los commits que tocaron UN archivo?"
    tiene conflicto && echo "Un conflicto se resuelve editando el archivo. ¿Y después, cómo le decís a git que terminaste?"
    return 0
}

pista2() {
    echo "Dónde leer:"
    { tiene commitear || tiene ignorar; } && echo "  git help add   ·   man gitignore"
    { tiene rama || tiene merge || tiene conflicto; } && echo "  git help switch   ·   git help merge   (/CONFLICTS)"
    tiene deshacer && echo "  git help restore   (/--staged)"
    { tiene buscar || tiene contar; } && echo "  git help log   (/-S<string>   y lo de -- <path>)"
    return 0
}

pista3() {
    echo "Del manual de git:"
    echo
    { tiene buscar || tiene contar; } && man_extracto git-log '^ +-S<string>' '^ +-G<regex>' 10
    tiene deshacer && man_opcion git-restore --staged 6
    tiene ignorar && man_extracto gitignore '^PATTERN FORMAT' '^CONFIGURATION|^NOTES' 14
    { tiene rama || tiene merge; } && man_opcion git-switch -c 6
    tiene conflicto && man_extracto git-merge '^HOW TO RESOLVE CONFLICTS' '^EXAMPLES' 14
    tiene commitear && man_opcion git-add -A 6
    return 0
}

solucion() {
    echo "Una solución (hay otras):"
    echo
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            commitear) echo "  git -C trabajo add a.txt c.txt && git -C trabajo commit -m 'Agrega a y cambia c'     # git add . sumaba b.txt" ;;
            ignorar)   echo "  printf '*.$T_IGN\\nbuild/\\n' > limpio/.gitignore && git -C limpio add .gitignore && git -C limpio commit -m …" ;;
            rama)      echo "  cd web && git switch -c $T_RAMA && (crear arreglo.txt) && git add arreglo.txt && git commit -m … && git switch main" ;;
            merge)     echo "  cd sitio && git switch main && git merge $T_RAMA" ;;
            deshacer)  echo "  cd deshacer && git restore --staged notas.txt && git restore notas.txt     # sin --staged queda lo preparado" ;;
            buscar)    echo "  git -C historia log -S '${T_FRASES[T_BUSCA]}' --format=%s -- config.ini" ;;
            contar)    echo "  git -C cuentas log --oneline -- datos.csv | wc -l" ;;
            conflicto) echo "  cd choque && git merge cambio      # conflicto en config.txt"
                       echo "  (editar: dejar puerto=8080, sacar las marcas) && git add config.txt && git commit" ;;
        esac
    done
    echo
    echo "La trampa: git add . agrega todo; restore sin --staged no saca lo preparado; un merge con conflicto termina con commit."
}

despues() {
    cat <<EOF
- Carpeta → git add → preparado → git commit → historia. git status y git diff [--staged] para mirar.
- .gitignore (patrones; carpeta/ con barra) · git check-ignore -v.
- git switch -c RAMA · git switch main · git merge RAMA · conflicto: editar, git add, git commit.
- git restore [--staged] · git revert · git log -S TEXTO · git log -- ARCHIVO · git blame.
- git clone · pull · push · remote -v.
Para explorar: git log --graph --oneline --all, git stash, git reflog, git diff HEAD~1.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué git tiene un área de preparación entre la carpeta y el commit?
¿Qué pasa con un archivo que ya estaba commiteado si después lo agregás a .gitignore?
¿Qué diferencia hay entre git restore y git restore --staged?
¿Cuándo un merge termina en conflicto, y cómo se termina?
EOF
}
