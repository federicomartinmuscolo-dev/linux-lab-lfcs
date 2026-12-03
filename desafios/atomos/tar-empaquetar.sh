# Átomo: tar — crear con rutas relativas (-C), formatos, excluir, listar y extraer un miembro
# Spoiler: contiene la solución.

ATOMO_ID="tar-empaquetar"
ATOMO_TITULO="tar: empaquetar y extraer"
ATOMO_ACTO="I"
ATOMO_COMANDOS="tar grep mkdir"
ATOMO_TIEMPO_BASE=540

_PROY=(faro condor puma lince quena tango ombu yacare)
_PAQ=(entrega release paquete despliegue)
_SRC=(app.py util.py modelo.py rutas.py servicio.conf base.conf tareas.py)
_DOCS=(manual.txt cambios.txt guia.md faq.txt)
_LOGS=(debug.log acceso.log error.log)

# Variables que deja plan():
#   PROY  P_FILES[] (rutas dentro de PROY)  ENT (entrega.tar.gz)  PAQ (dir raíz del archivo)
#   E_FILES[] (miembros del archivo, con PAQ/ adelante)  E_CONF[] (los .conf)  MIEMBRO (a extraer)
#   TAREAS (crear_rel crear_xz excluir listar extraer_uno)  ARCH[tarea]  RESTAURADO PRECREAR
plan() {
    elegir "${_PROY[@]}"; PROY="proyecto-$E"
    local -a s d l
    tomar _SRC $(( NIVEL >= 2 ? 4 : 3 )) s
    tomar _DOCS 2 d
    tomar _LOGS 2 l
    P_FILES=(LEEME.txt .env)
    local x
    for x in "${s[@]}"; do P_FILES+=("src/$x"); done
    for x in "${d[@]}"; do P_FILES+=("docs/$x"); done
    for x in "${l[@]}"; do P_FILES+=("logs/$x"); done
    (( NIVEL >= 3 )) && P_FILES+=("src/lib/core.py" "logs/viejos/2025.log")

    elegir "${_PAQ[@]}"; ENT="$E.tar.gz"
    rnd_entre 2 9; PAQ="$E-v$R"
    local -a confs=(etc/app.conf etc/red.conf datos/export.conf etc/extra/cache.conf) cs
    tomar confs $(( NIVEL >= 2 ? 3 : 2 )) cs
    E_FILES=(); E_CONF=()
    for x in "${cs[@]}"; do E_FILES+=("$PAQ/$x"); E_CONF+=("$PAQ/$x"); done
    E_FILES+=("$PAQ/bin/iniciar.sh" "$PAQ/datos/clientes.csv" "$PAQ/datos/ventas.csv" "$PAQ/notas/leeme.txt")
    if (( NIVEL >= 2 )); then   # señuelos para un grep sin ancla
        E_FILES+=("$PAQ/etc/app.conf.bak" "$PAQ/notas/conf-pendientes.txt")
    fi
    local -a cand=("$PAQ/bin/iniciar.sh" "$PAQ/datos/clientes.csv" "$PAQ/datos/ventas.csv" "$PAQ/notas/leeme.txt")
    elegir "${cand[@]}"; MIEMBRO=$E

    local -a pool=()
    case $NIVEL in
        0) TAREAS=(crear_rel listar) ;;
        1) TAREAS=(crear_rel extraer_uno) ;;
        2) pool=(crear_rel crear_xz listar extraer_uno); tomar pool 2 TAREAS ;;
        *) pool=(crear_xz excluir listar extraer_uno); tomar pool 3 TAREAS ;;
    esac
    local -a orden=(crear_rel crear_xz excluir listar extraer_uno) t2=()
    for x in "${orden[@]}"; do [[ " ${TAREAS[*]} " == *" $x "* ]] && t2+=("$x"); done
    TAREAS=("${t2[@]}")

    declare -gA ARCH=()
    elegir backup-src.tar.gz fuentes.tar.gz src.tar.gz;  ARCH[crear_rel]=$E
    elegir docs.tar.xz manuales.tar.xz;                    ARCH[crear_xz]=$E
    ARCH[excluir]="${PROY}-sin-logs.tar.gz"
    elegir confs.txt lista-conf.txt;                       ARCH[listar]=$E
    elegir restaurado recuperado;                          RESTAURADO=$E
    ARCH[extraer_uno]=$RESTAURADO
    PRECREAR=$(( NIVEL <= 1 ? 1 : 0 ))

    rnd 100000; SAL=$R
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]}$( (( NIVEL >= 2 )) && echo " · señuelos .conf")$( (( NIVEL >= 3 )) && echo " · subcarpetas")"
}

_contenido() { printf 'archivo %s · lote %s\n' "$1" "$SAL"; }

# _esperados TAREA → miembros esperados (archivos), uno por línea, ordenados
_esperados() {
    local f
    case $1 in
        crear_rel) for f in "${P_FILES[@]}"; do [[ $f == src/* ]] && echo "$f"; done ;;
        crear_xz)  for f in "${P_FILES[@]}"; do [[ $f == docs/* ]] && echo "$f"; done ;;
        excluir)   for f in "${P_FILES[@]}"; do [[ $f != *.log ]] && echo "$PROY/$f"; done ;;
    esac | LC_ALL=C sort
}

_miembros() {  # archivo → miembros que no son directorios, sin ./ inicial, ordenados
    tar -tf "$1" 2>/dev/null | sed 's#^\./##' | grep -v '/$' | LC_ALL=C sort
}

_formato() {  # archivo → gzip | xz | otro
    local m; m=$(od -An -tx1 -N6 "$1" 2>/dev/null | tr -d ' \n')
    case $m in
        1f8b*) echo gzip ;;
        fd377a585a00) echo xz ;;
        *) echo otro ;;
    esac
}

generar() {
    local f
    for f in "${P_FILES[@]}"; do mkdir -p "$PROY/$(dirname "$f")"; _contenido "$f" > "$PROY/$f"; done
    local tmp; tmp=$(mktemp -d)
    for f in "${E_FILES[@]}"; do mkdir -p "$tmp/$(dirname "$f")"; _contenido "$f" > "$tmp/$f"; done
    tar -czf "$ENT" -C "$tmp" "$PAQ"
    rm -rf "$tmp"
    (( PRECREAR )) && [[ " ${TAREAS[*]} " == *" extraer_uno "* ]] && mkdir -p "$RESTAURADO"
    return 0
}

consigna() {
    echo "En la sala está el proyecto $PROY/ y un archivo que llegó de otro equipo: $ENT."
    echo "Todo lo que crees va en la sala misma (al lado de $PROY/), salvo que se indique otra carpeta."
    echo
    local t k=1
    for t in "${TAREAS[@]}"; do
        case $t in
            crear_rel) echo "$k. Creá ${ARCH[crear_rel]} (comprimido con gzip) con la carpeta src/ de $PROY."
                       echo "   Dentro del archivo las rutas tienen que empezar con src/ (no con $PROY/ ni con /)." ;;
            crear_xz)  echo "$k. Creá ${ARCH[crear_xz]} (comprimido con xz) con la carpeta docs/ de $PROY."
                       echo "   Dentro del archivo las rutas tienen que empezar con docs/." ;;
            excluir)   echo "$k. Creá ${ARCH[excluir]} (gzip) con TODO $PROY/ (rutas que empiezan con $PROY/),"
                       echo "   pero sin ningún archivo .log, estén donde estén." ;;
            listar)    echo "$k. Sin extraer nada, guardá en ${ARCH[listar]} la ruta interna de cada archivo"
                       echo "   terminado en .conf que hay dentro de $ENT, uno por línea." ;;
            extraer_uno) echo "$k. De $ENT extraé SOLO el archivo $MIEMBRO dentro de $RESTAURADO/,"
                         echo "   conservando su ruta interna. No extraigas nada más."
                         (( PRECREAR )) || echo "   $RESTAURADO/ todavía no existe." ;;
        esac
        k=$(( k + 1 ))
    done
    echo
    echo "No borres ni modifiques $PROY/ ni $ENT."
}

_check_creado() {  # TAREA FORMATO
    local a=${ARCH[$1]} esp enc
    if [ ! -f "$a" ]; then
        local donde; donde=$(find "$PROY" -name "$a" -print -quit 2>/dev/null)
        if [ -n "$donde" ]; then
            fail "existe $a en la sala" "~/rogue/sala/$a" "está en $donde (y ahí modifica el proyecto)"
        else
            fail "existe $a en la sala"
        fi
        return
    fi
    check_eq "$a está comprimido con $2" "$2" "$(_formato "$a")"
    esp=$(_esperados "$1"); enc=$(_miembros "$a")
    if [ "$esp" = "$enc" ]; then
        pass "$a contiene exactamente los archivos pedidos, con las rutas pedidas"
    else
        local -a e f
        mapfile -t e <<< "$esp"; mapfile -t f <<< "$enc"; [ -z "$enc" ] && f=()
        fail "$a contiene exactamente los archivos pedidos, con las rutas pedidas" \
             "${#e[@]} archivos, p. ej.: $(lista_corta "${e[@]:0:2}")" \
             "${#f[@]} archivos, p. ej.: $(lista_corta "${f[@]:0:2}")"
    fi
}

verificar() {
    local t f
    for t in "${TAREAS[@]}"; do
        inciso "${ARCH[$t]}"
        case $t in
            crear_rel|excluir) _check_creado "$t" gzip ;;
            crear_xz) _check_creado "$t" xz ;;
            listar)
                if [ ! -f "${ARCH[listar]}" ]; then fail "existe ${ARCH[listar]}"; continue; fi
                local esp enc
                esp=$(printf '%s\n' "${E_CONF[@]}" | LC_ALL=C sort)
                enc=$(sed -e 's#^\./##' -e 's/[[:space:]]*$//' "${ARCH[listar]}" | grep -v '^$' | LC_ALL=C sort)
                check_eq "${ARCH[listar]} tiene exactamente los .conf del archivo" \
                    "${#E_CONF[@]} rutas" "$(printf '%s' "$enc" | grep -c '') rutas$( [ "$esp" != "$enc" ] && echo ' (no coinciden)')" ;;
            extraer_uno)
                if [ ! -d "$RESTAURADO" ]; then fail "existe $RESTAURADO/"; continue; fi
                if [ "$(cat "$RESTAURADO/$MIEMBRO" 2>/dev/null)" = "$(_contenido "$MIEMBRO")" ]; then
                    pass "$RESTAURADO/$MIEMBRO existe con su contenido original"
                else
                    fail "$RESTAURADO/$MIEMBRO existe con su contenido original" "el archivo en esa ruta" "no está (o cambió)"
                fi
                check_eq "$RESTAURADO/ no tiene otros archivos" 1 "$(find "$RESTAURADO" -type f | wc -l)" ;;
        esac
    done
    inciso "originales"
    local faltan=0
    for f in "${P_FILES[@]}"; do [ "$(cat "$PROY/$f" 2>/dev/null)" = "$(_contenido "$f")" ] || faltan=$(( faltan + 1 )); done
    check_eq "$PROY/ está intacto" "0 archivos tocados" "$faltan archivos tocados"
    check_eq "$ENT sigue en la sala" si "$([ -f "$ENT" ] && echo si || echo no)"
    if [[ " ${TAREAS[*]} " == *" listar "* || " ${TAREAS[*]} " == *" extraer_uno "* ]]; then
        check_eq "no se extrajo $ENT completo en la sala" "no existe $PAQ/" "$([ -e "$PAQ" ] && echo "existe $PAQ/" || echo "no existe $PAQ/")"
    fi
}

_resolver_impl() {   # $1 = tarea a resolver MAL (mutante) o vacío
    local roto=$1 t
    for t in "${TAREAS[@]}"; do
        case $t in
            crear_rel)
                if [ "$roto" = crear_rel ]; then tar -czf "${ARCH[crear_rel]}" "$PROY/src"
                else tar -czf "${ARCH[crear_rel]}" -C "$PROY" src; fi ;;
            crear_xz)
                if [ "$roto" = crear_xz ]; then tar -czf "${ARCH[crear_xz]}" -C "$PROY" docs
                else tar -cJf "${ARCH[crear_xz]}" -C "$PROY" docs; fi ;;
            excluir)
                if [ "$roto" = excluir ]; then tar -czf "${ARCH[excluir]}" "$PROY"
                else tar -czf "${ARCH[excluir]}" --exclude='*.log' "$PROY"; fi ;;
            listar)
                if [ "$roto" = listar ]; then tar -xzf "$ENT"; find "$PAQ" -name '*.conf' > "${ARCH[listar]}"
                else tar -tzf "$ENT" | grep '\.conf$' > "${ARCH[listar]}"; fi ;;
            extraer_uno)
                mkdir -p "$RESTAURADO"
                if [ "$roto" = extraer_uno ]; then tar -xzf "$ENT" -C "$RESTAURADO"
                else tar -xzf "$ENT" -C "$RESTAURADO" "$MIEMBRO"; fi ;;
        esac
    done
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

pista1() {
    cat <<EOF
tar trabaja en modos: crear, listar o extraer. En todos necesita saber cuál es el archivo .tar.
Para las rutas de adentro: tar guarda las rutas tal como se las nombrás. Si nombrás
"$PROY/src", eso queda adentro. ¿Podés hacer que tar "se pare" en otro directorio sin hacer cd?
EOF
    [[ " ${TAREAS[*]} " == *" listar "* ]] && echo "Para ver qué hay adentro: ¿hace falta extraer, o tar puede mostrar el índice?"
    [[ " ${TAREAS[*]} " == *" extraer_uno "* ]] && echo "Para extraer uno solo: ¿qué pasa si después del nombre del .tar escribís la ruta de un miembro?"
    [[ " ${TAREAS[*]} " == *" excluir "* ]] && echo "Para dejar afuera archivos por patrón: tar tiene una opción con nombre largo que lo hace."
    return 0
}

pista2() {
    cat <<EOF
Abrí 'man tar' y buscá (tecla /):
  /-c, --create   /-t, --list   /-x, --extract   /-f, --file
  /-z, --gzip     /-J, --xz     (compresión)
  /-C, --directory   (cambia de directorio ANTES de leer o escribir los archivos)
EOF
    [[ " ${TAREAS[*]} " == *" excluir "* ]] && echo "  /--exclude=PATTERN  (poné el patrón entre comillas)"
    [[ " ${TAREAS[*]} " == *" listar "* ]] && echo "Para filtrar la lista: 'man grep' y el ancla \$ para 'termina en' (¡el punto en regex es comodín!)."
    echo "Ojo: -f va pegado al nombre del archivo: 'tar -czf x.tar.gz …', no 'tar -cfz …'."
}

pista3() {
    echo "Del manual (man tar):"
    echo
    man_extracto tar '^ {7}-c, --create' '^ {7}-[a-zA-Z]'
    man_extracto tar '^ {7}-t, --list' '^ {7}-[a-zA-Z]'
    man_extracto tar '^ {7}-C, --directory' '^ {7}-[a-zA-Z]'
    [[ " ${TAREAS[*]} " == *" excluir "* ]] && man_extracto tar '^ {7}--exclude=PATTERN' '^ {7}-[a-zA-Z]'
    man_extracto tar '^ {7}-J, --xz' '^ {7}-[a-zA-Z]'
    man_extracto tar '^ {7}-z, --gzip' '^ {7}-[a-zA-Z]'
    return 0
}

solucion() {
    echo "Una solución (hay otras):"
    echo
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            crear_rel) echo "  tar -czf ${ARCH[crear_rel]} -C $PROY src        # -C: tar se para en $PROY y guarda 'src/...'" ;;
            crear_xz)  echo "  tar -cJf ${ARCH[crear_xz]} -C $PROY docs         # J mayúscula = xz" ;;
            excluir)   echo "  tar -czf ${ARCH[excluir]} --exclude='*.log' $PROY" ;;
            listar)    echo "  tar -tzf $ENT | grep '\\.conf\$' > ${ARCH[listar]}   # -t lista sin extraer; \\. es un punto literal" ;;
            extraer_uno) echo "  mkdir -p $RESTAURADO && tar -xzf $ENT -C $RESTAURADO $MIEMBRO" ;;
        esac
    done
}

despues() {
    cat <<EOF
- Modos: -c crear, -t listar, -x extraer. -f ARCHIVO siempre (y va al final del grupo de letras).
- Compresión: -z gzip (.tar.gz), -J xz (.tar.xz), -j bzip2 (.tar.bz2). Al extraer o listar, GNU tar la detecta solo.
- -C DIR: cambia de directorio antes de empaquetar (rutas relativas limpias) o antes de extraer (destino).
- Al extraer, los nombres que pongas después del archivo son los miembros a extraer (ruta interna exacta).
- --exclude='PATRÓN' con comillas, para que el shell no expanda el comodín antes que tar.
- Regla de oro: listá (-t) antes de extraer un archivo que no armaste vos.
Para explorar después: -v, --strip-components, -r (agregar), --wildcards, -p, tar -d (comparar), -a (compresión por extensión).
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué conviene usar -C en vez de nombrar proyecto/src al crear un archivo tar?
¿Por qué es buena práctica listar (-t) un .tar antes de extraerlo?
¿Por qué el patrón de --exclude va entre comillas?
En 'grep .conf', ¿qué significa el punto y por qué podría encontrar líneas que no terminan en .conf?
EOF
}
