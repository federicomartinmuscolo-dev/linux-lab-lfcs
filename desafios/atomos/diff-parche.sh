# Átomo: diff, patch y cmp (parches unificados, aplicar, comparar)
# Spoiler: contiene la solución.

ATOMO_ID="diff-parche"
ATOMO_TITULO="diff, patch y comparar"
ATOMO_ACTO="I"
ATOMO_COMANDOS="diff patch cmp"
ATOMO_TIEMPO_BASE=480

_CLAVES=(puerto host usuario timeout workers log_nivel cache max_conexiones idioma zona ruta_datos modo)

# _texto ARRAY → imprime las líneas clave=valor
_texto() { local -n _tx=$1; printf '%s\n' "# configuración generada" "${_tx[@]}"; }

plan() {
    local -a cl; tomar _CLAVES $(( 8 + NIVEL )) cl
    ORIG=(); local c
    for c in "${cl[@]}"; do rnd_entre 1 999; ORIG+=("$c=$R"); done
    # versión nueva: cambia 2–3 valores, agrega una línea y (desde nivel 2) borra otra
    NUEVO=("${ORIG[@]}")
    local i; rnd_entre 1 3; i=$R
    NUEVO[i]="${NUEVO[i]%%=*}=cambiado$i"
    NUEVO[i+3]="${NUEVO[i+3]%%=*}=cambiado$((i + 3))"
    NUEVO+=("nueva_opcion=si")
    (( NIVEL >= 2 )) && unset 'NUEVO[0]' && NUEVO=("${NUEVO[@]}")
    # servidor.conf + arreglo.patch → servidor arreglado
    SERV=("${ORIG[@]}")
    SERV_FIX=("${SERV[@]}"); SERV_FIX[2]="${SERV_FIX[2]%%=*}=arreglado"
    # versiones/: algunas idénticas a la base
    VERS=(v1.conf v2.conf v3.conf v4.conf v5.conf)
    VERS_IGUAL=()
    local v; for v in "${VERS[@]}"; do elegir 0 1; [ "$E" = 1 ] && VERS_IGUAL+=("$v"); done
    (( ${#VERS_IGUAL[@]} == 0 )) && VERS_IGUAL=(v2.conf)
    (( ${#VERS_IGUAL[@]} == 5 )) && VERS_IGUAL=(v1.conf v3.conf v4.conf)

    case $NIVEL in
        0) TAREAS=(aplicar iguales) ;;
        1) TAREAS=(crear aplicar) ;;
        *) TAREAS=(crear aplicar iguales) ;;
    esac
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · ${#VERS_IGUAL[@]} versiones iguales$( (( NIVEL >= 2 )) && echo " · con línea borrada")"
}

generar() {
    _texto ORIG > app.conf.orig
    _texto NUEVO > app.conf.nuevo
    if tiene aplicar; then
        _texto SERV > servidor.conf
        _texto SERV_FIX > /tmp/.rogue-fix.$$
        diff -u servidor.conf /tmp/.rogue-fix.$$ | sed -e '1s#.*#--- servidor.conf#' -e '2s#.*#+++ servidor.conf#' > arreglo.patch
        rm -f /tmp/.rogue-fix.$$
    fi
    if tiene iguales; then
        mkdir -p versiones
        _texto ORIG > base.conf
        local v
        for v in "${VERS[@]}"; do
            if [[ " ${VERS_IGUAL[*]} " == *" $v "* ]]; then _texto ORIG > "versiones/$v"
            else _texto ORIG | sed "s/=\([0-9]*\)\$/=\1/; $(( ${#v} % 4 + 3 ))s/=.*/=distinto/" > "versiones/$v"; fi
        done
    fi
    return 0
}

consigna() {
    local t k=1
    for t in "${TAREAS[@]}"; do
        case $t in
            crear) echo "$k. Generá cambios.patch: un diff en formato UNIFICADO que convierta app.conf.orig en app.conf.nuevo."
                   echo "   (No modifiques esos dos archivos.)" ;;
            aplicar) echo "$k. Un compañero te mandó arreglo.patch para servidor.conf. Aplicalo." ;;
            iguales) echo "$k. Escribí en iguales.txt los nombres de los archivos de versiones/ que son"
                     echo "   IDÉNTICOS a base.conf (solo el nombre, uno por línea)." ;;
        esac
        k=$(( k + 1 ))
    done
}

verificar() {
    local t tmp
    for t in "${TAREAS[@]}"; do
        case $t in
            crear)
                inciso "cambios.patch"
                if [ ! -f cambios.patch ]; then fail "existe cambios.patch"; continue; fi
                check_eq "está en formato unificado (encabezados ---/+++ y bloques @@)" si \
                    "$(grep -q '^--- ' cambios.patch && grep -q '^+++ ' cambios.patch && grep -q '^@@ ' cambios.patch && echo si || echo no)"
                tmp=$(mktemp -d)
                _texto ORIG > "$tmp/x"
                if patch -s -f "$tmp/x" < cambios.patch >/dev/null 2>&1 && [ "$(cat "$tmp/x")" = "$(_texto NUEVO)" ]; then
                    pass "aplicado a una copia de app.conf.orig da exactamente app.conf.nuevo"
                else fail "aplicado a una copia de app.conf.orig da exactamente app.conf.nuevo" "igual a app.conf.nuevo" "no aplica o queda distinto"; fi
                rm -rf "$tmp"
                check_eq "app.conf.orig y app.conf.nuevo siguen intactos" si \
                    "$([ "$(cat app.conf.orig)" = "$(_texto ORIG)" ] && [ "$(cat app.conf.nuevo)" = "$(_texto NUEVO)" ] && echo si || echo no)" ;;
            aplicar)
                inciso "servidor.conf"
                check_contenido "servidor.conf tiene el arreglo aplicado" servidor.conf "$(_texto SERV_FIX)"$'\n' ;;
            iguales)
                inciso "iguales.txt"
                check_conjunto "iguales.txt tiene exactamente las versiones idénticas" iguales.txt "$(printf '%s\n' "${VERS_IGUAL[@]}")" ;;
        esac
    done
}

_resolver_impl() {
    local roto=$1 t v
    for t in "${TAREAS[@]}"; do
        case $t in
            crear) if [ "$roto" = crear ]; then diff app.conf.orig app.conf.nuevo > cambios.patch; else diff -u app.conf.orig app.conf.nuevo > cambios.patch; fi ;;
            aplicar) if [ "$roto" = aplicar ]; then patch -R -s servidor.conf < arreglo.patch 2>/dev/null >&2 || true; else patch -s servidor.conf < arreglo.patch; fi ;;
            iguales)
                : > iguales.txt
                for v in versiones/*; do
                    if [ "$roto" = iguales ]; then [ "$(wc -l < "$v")" = "$(wc -l < base.conf)" ] && basename "$v" >> iguales.txt
                    else cmp -s "$v" base.conf && basename "$v" >> iguales.txt; fi
                done ;;
        esac
    done
    return 0
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

pista1() {
    cat <<EOF
diff compara dos archivos y describe cómo pasar del primero al segundo; patch lee esa
descripción y la aplica. Hay varios FORMATOS de diff: ¿cuál es el que usan casi todos los
proyectos (git incluido), con líneas que empiezan con - y +?
EOF
    tiene iguales && echo "Para saber si dos archivos son idénticos no hace falta ver las diferencias: ¿hay un comando que solo responda sí o no?"
    return 0
}

pista2() {
    echo "Dónde leer:"
    tiene crear && echo "  man diff → /-u   (unified)"
    tiene aplicar && echo "  man patch → la SINOPSIS (patch [opciones] [archivo_original [archivo_parche]]) y /-i  /-p"
    tiene iguales && echo "  man cmp → /-s  (silencioso: solo el código de salida)   ·  man diff → /-q  /-s"
    return 0
}

pista3() {
    echo "Del manual:"
    echo
    tiene crear && man_extracto diff '^ {7}-u, -U NUM, --unified' '^ {7}-[a-zA-Z]'
    tiene aplicar && man_extracto patch '^DESCRIPTION' '^ {7}With context diffs' 12
    tiene iguales && man_extracto cmp '^ {7}-s, --quiet' '^ {7}-[a-zA-Z]'
    return 0
}

solucion() {
    echo "Una solución (hay otras):"
    echo
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            crear) echo "  diff -u app.conf.orig app.conf.nuevo > cambios.patch     # el ORDEN importa: viejo primero" ;;
            aplicar) echo "  patch servidor.conf < arreglo.patch                      # o: patch -i arreglo.patch servidor.conf" ;;
            iguales) echo "  for v in versiones/*; do cmp -s \"\$v\" base.conf && basename \"\$v\"; done > iguales.txt"
                     echo "  # sin bucle: cd versiones && sha256sum * | grep \$(sha256sum < ../base.conf | cut -d' ' -f1)" ;;
        esac
    done
}

despues() {
    cat <<EOF
- diff A B describe cómo convertir A en B. diff -u (unificado): '---' archivo viejo, '+++' nuevo,
  '@@ -l,n +l,n @@' dónde, líneas con '-' salen, con '+' entran, con ' ' son contexto.
- patch ARCHIVO < PARCHE aplica; patch -R lo revierte; --dry-run prueba sin tocar; -p1 quita un nivel de ruta (parches de git).
- diff sale con 0 si son iguales, 1 si difieren y 2 si hay error. cmp -s solo devuelve ese código: ideal en scripts.
- diff -r compara carpetas enteras; diff -q solo dice SI difieren.
Para explorar: diff -y (lado a lado), diff --color, diff -w (ignora espacios), patch -b (backup), cmp -l, comm.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué en 'diff -u viejo nuevo' importa el orden de los archivos? ¿Qué pasa si los invertís?
¿Qué significa una línea que empieza con @@ en un parche unificado?
¿Por qué 'cmp -s' es más cómodo que 'diff' dentro de un if?
¿Para qué sirve 'patch --dry-run' antes de aplicar un parche que te mandó otra persona?
EOF
}
