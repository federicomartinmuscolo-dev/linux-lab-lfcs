# Átomo: buscar ayuda (apropos, --help, man y sus secciones). Spoiler: contiene la solución.
# La habilidad: encontrar en la documentación lo que NO sabés de memoria.

ATOMO_ID="buscar-ayuda"
ATOMO_TITULO="buscar en la documentación"
ATOMO_ACTO="0"
ATOMO_COMANDOS="apropos whatis man"
ATOMO_TIEMPO_BASE=360

# comando|descripción (en castellano: la palabra en inglés la tenés que pensar vos)
_COMANDOS=(
    "tac|escribe las líneas de un archivo al revés: la última primero"
    "nl|numera las líneas de un archivo"
    "shuf|mezcla las líneas al azar"
    "split|parte un archivo en varios pedazos"
    "factor|muestra los factores primos de un número"
    "nproc|dice cuántos núcleos de procesador hay disponibles"
    "expand|convierte las tabulaciones en espacios"
    "fold|corta las líneas largas en un ancho fijo"
    "comm|compara dos archivos ORDENADOS, línea por línea"
    "paste|une las líneas de varios archivos, una al lado de la otra"
    "truncate|achica o agranda un archivo hasta un tamaño dado"
    "rev|invierte cada línea, carácter por carácter"
    "column|acomoda una lista en columnas"
    "tty|muestra el nombre de la terminal conectada a la entrada estándar"
)
# comando|qué hace la opción|respuestas aceptadas (separadas por espacio)
_OPCIONES=(
    "ls|ordena por tamaño, el más grande primero|-S --sort=size"
    "ls|ordena por fecha de modificación, el más nuevo primero|-t --sort=time"
    "df|muestra el TIPO de cada sistema de archivos|-T --print-type"
    "head|muestra los primeros N BYTES (no líneas)|-c --bytes"
    "cp|copia solo si el origen es más nuevo que el destino|-u --update"
    "mkdir|crea la carpeta con los permisos que le digas|-m --mode"
    "uniq|compara sin distinguir mayúsculas de minúsculas|-i --ignore-case"
    "date|muestra la hora en UTC|-u --utc --universal"
    "seq|completa con ceros para que todos los números tengan el mismo ancho|-w --equal-width"
    "tail|se queda mirando el archivo y muestra lo que se le va agregando|-f --follow"
    "wc|muestra el largo de la línea más larga|-L --max-line-length"
    "du|muestra solo el total de cada argumento, sin las subcarpetas|-s --summarize"
    "touch|usa la fecha que le das, en vez de la de ahora|-d --date"
    "split|parte cada N líneas|-l --lines"
)
# página|qué describe|sección
_SECCIONES=(
    "passwd|el FORMATO del archivo /etc/passwd|5"
    "group|el formato del archivo /etc/group|5"
    "shadow|el formato de /etc/shadow, donde están las contraseñas|5"
    "crontab|el formato de las tablas de cron (el archivo, no el comando)|5"
    "hosts|el formato de /etc/hosts|5"
    "fstab|el formato de /etc/fstab|5"
    "glob|cómo funcionan los comodines del shell|7"
    "regex|las expresiones regulares|7"
    "signal|las señales (SIGTERM, SIGKILL…)|7"
    "useradd|el comando de administración que crea usuarios|8"
    "mount|el comando de administración que monta sistemas de archivos|8"
    "shutdown|el comando de administración que apaga el sistema|8"
)

_campo() { local IFS='|'; local -a p; read -r -a p <<< "$1"; printf '%s' "${p[$2]}"; }

plan() {
    local -a pool=() idx=()
    case $NIVEL in
        0) elegir comando opcion; TAREAS=("$E") ;;
        1) TAREAS=(comando opcion) ;;
        2) TAREAS=(comando opcion seccion) ;;
        *) pool=(comando opcion seccion opcion2); tomar pool 3 TAREAS ;;
    esac
    ordenar_tareas comando opcion seccion opcion2
    # los primeros 8 comandos son los más fáciles de encontrar; desde el nivel 2, todos
    local nc=${#_COMANDOS[@]}; (( NIVEL < 2 )) && nc=8
    rnd "$nc"; T_CMD=${_COMANDOS[R]}
    local -a ops=("${!_OPCIONES[@]}"); tomar ops 2 idx
    T_OP=${_OPCIONES[idx[0]]}; T_OP2=${_OPCIONES[idx[1]]}
    rnd "${#_SECCIONES[@]}"; T_SEC=${_SECCIONES[R]}
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · comando: $(_campo "$T_CMD" 0) · opción: $(_campo "$T_OP" 0) $(_campo "$T_OP" 2 | cut -d' ' -f1)$(tiene opcion2 && echo " · opción2: $(_campo "$T_OP2" 0) $(_campo "$T_OP2" 2 | cut -d' ' -f1)")$(tiene seccion && echo " · sección: $(_campo "$T_SEC" 0)($(_campo "$T_SEC" 2))")"
}

generar() {
    printf '%s\n' "Respuestas: un archivo por pregunta, con la respuesta sola (ver la consigna)." > LEEME.txt
}

consigna() {
    local t k=1
    echo "Sin internet y sin adivinar: encontrá cada respuesta en la documentación del sistema."
    echo
    for t in "${TAREAS[@]}"; do
        case $t in
            comando) echo "$k. Hay un comando que $(_campo "$T_CMD" 1)."
                     echo "   Escribí su nombre en comando.txt" ;;
            opcion)  echo "$k. ¿Qué opción de $(_campo "$T_OP" 0) $(_campo "$T_OP" 1)?"
                     echo "   Escribila en opcion.txt (la corta o la larga, por ejemplo -x o --algo)" ;;
            opcion2) echo "$k. ¿Qué opción de $(_campo "$T_OP2" 0) $(_campo "$T_OP2" 1)?"
                     echo "   Escribila en opcion2.txt (la corta o la larga)" ;;
            seccion) echo "$k. ¿En qué sección del manual está la página de $(_campo "$T_SEC" 0) que describe"
                     echo "   $(_campo "$T_SEC" 1)? Escribí el número en seccion.txt" ;;
        esac
        k=$(( k + 1 ))
    done
}

_chequear_opcion() {   # DESC ARCHIVO ENTRADA
    local arch=$2 ent=$3 r ok=0 a
    [ -f "$arch" ] || { fail "$1" "existe $arch" "no existe"; return; }
    r=$(tr -d ' \t\r\n' < "$arch")
    for a in $(_campo "$ent" 2); do
        [ "$r" = "$a" ] && ok=1
        [[ $a == --* && $r == "$a="* ]] && ok=1
    done
    if [ "$ok" = 1 ]; then pass "$1"
    elif [ -z "$r" ]; then fail "$1" "una opción" "el archivo está vacío"
    elif [[ $r != -* ]]; then fail "$1" "una opción (empieza con -)" "no empieza con guion"
    else fail "$1" "la opción que hace eso" "otra opción"; detalle "escribiste $r"; fi
}

verificar() {
    local t r c
    for t in "${TAREAS[@]}"; do
        case $t in
            comando) inciso "comando.txt"
                     c=$(_campo "$T_CMD" 0)
                     if [ ! -f comando.txt ]; then fail "comando.txt tiene el comando pedido" "existe comando.txt" "no existe"
                     else
                         r=$(tr -d ' \t\r\n' < comando.txt)
                         if [ "$r" = "$c" ] || [ "$r" = "gnu$c" ] || [ "$r" = "rust-$c" ]; then pass "comando.txt tiene el comando pedido"
                         else fail "comando.txt tiene el comando pedido" "el comando que hace eso" "otro comando"; detalle "escribiste $r"; fi
                     fi ;;
            opcion)  inciso "opcion.txt";  _chequear_opcion "opcion.txt tiene la opción pedida" opcion.txt "$T_OP" ;;
            opcion2) inciso "opcion2.txt"; _chequear_opcion "opcion2.txt tiene la opción pedida" opcion2.txt "$T_OP2" ;;
            seccion) inciso "seccion.txt"; check_numero "seccion.txt tiene la sección correcta" seccion.txt "$(_campo "$T_SEC" 2)" ;;
        esac
    done
}

_resolver_impl() {
    local roto=$1 t
    for t in "${TAREAS[@]}"; do
        case $t in
            comando) if [ "$roto" = comando ]; then echo cat > comando.txt
                     else _campo "$T_CMD" 0 > comando.txt; fi ;;
            opcion)  if [ "$roto" = opcion ]; then echo -x > opcion.txt
                     else _campo "$T_OP" 2 | cut -d' ' -f1 > opcion.txt; fi ;;
            opcion2) _campo "$T_OP2" 2 | cut -d' ' -f1 > opcion2.txt ;;
            seccion) if [ "$roto" = seccion ]; then echo 1 > seccion.txt
                     else _campo "$T_SEC" 2 > seccion.txt; fi ;;
        esac
    done
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

pista1() {
    echo "No hace falta saber la respuesta: hace falta saber DÓNDE buscarla."
    tiene comando && echo "Si no sabés el nombre de un comando, ¿qué herramienta busca comandos por lo que hacen? ¿En qué idioma están esas descripciones?"
    { tiene opcion || tiene opcion2; } && echo "Si sabés el comando pero no la opción, ¿cuál es la forma más rápida de ver todas sus opciones y quedarte con la línea que importa?"
    tiene seccion && echo "Una misma palabra puede tener páginas en varias secciones del manual. ¿Qué herramienta te las lista todas?"
    return 0
}

pista2() {
    echo "Dónde leer:"
    tiene comando && echo "  apropos PALABRA (en inglés; afiná con -s 1, o con -a palabra1 palabra2)   ·   man apropos → /-a"
    tiene opcion && echo "  $(_campo "$T_OP" 0) --help | grep -i PALABRA   (si está en español, buscá en español)   ·   man $(_campo "$T_OP" 0) → /PALABRA"
    tiene opcion2 && echo "  $(_campo "$T_OP2" 0) --help | grep -i PALABRA   ·   man $(_campo "$T_OP2" 0) → /PALABRA"
    tiene seccion && echo "  whatis $(_campo "$T_SEC" 0)   (o man -f)   ·   la tabla de secciones: man man → /^ *1 +Executable"
    return 0
}

# el párrafo de la opción en la página de uutils (corta) y en la de GNU (gnuCMD, completa)
_pista_opcion() {
    local c=$1 o=$2
    echo "man $c:"
    man_opcion "$c" "$o" 6
    if man -w "gnu$c" >/dev/null 2>&1; then
        echo "man gnu$c (la versión GNU, más completa):"
        man_opcion "gnu$c" "$o" 6
    fi
}

pista3() {
    echo "Del manual:"
    echo
    tiene comando && man_opcion apropos -s 6
    tiene opcion && _pista_opcion "$(_campo "$T_OP" 0)" "$(_campo "$T_OP" 2 | cut -d' ' -f1)"
    tiene opcion2 && _pista_opcion "$(_campo "$T_OP2" 0)" "$(_campo "$T_OP2" 2 | cut -d' ' -f1)"
    tiene seccion && man_extracto man 'The table below shows' '^ *9 ' 14
    return 0
}

solucion() {
    echo "Una forma de encontrarlo (hay otras):"
    echo
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            comando) echo "  apropos -s 1 PALABRA     # la palabra en inglés; el comando era: $(_campo "$T_CMD" 0)"
                     echo "  echo $(_campo "$T_CMD" 0) > comando.txt" ;;
            opcion)  echo "  $(_campo "$T_OP" 0) --help | grep -i PALABRA     # era $(_campo "$T_OP" 2 | tr ' ' '/')"
                     echo "  echo $(_campo "$T_OP" 2 | cut -d' ' -f1) > opcion.txt" ;;
            opcion2) echo "  $(_campo "$T_OP2" 0) --help | grep -i PALABRA    # era $(_campo "$T_OP2" 2 | tr ' ' '/')"
                     echo "  echo $(_campo "$T_OP2" 2 | cut -d' ' -f1) > opcion2.txt" ;;
            seccion) echo "  whatis $(_campo "$T_SEC" 0)      # la sección que describe eso: $(_campo "$T_SEC" 2)"
                     echo "  echo $(_campo "$T_SEC" 2) > seccion.txt" ;;
        esac
    done
    echo
    echo "La trampa: buscar en castellano en apropos o en man (están en inglés), o leer la página entera"
    echo "en vez de buscar adentro con /."
}

despues() {
    cat <<EOF
- apropos (= man -k) busca comandos por su DESCRIPCIÓN de una línea, en inglés. No busca adentro de las páginas.
  Afiná con -s 1 (solo comandos) o -a palabra1 palabra2 (las dos). Si no encuentra nada, probá un sinónimo.
- cmd --help | grep -i palabra: la forma más rápida de encontrar una opción. Con el sistema en castellano, el --help de uutils está
  en español; LANG=C cmd --help lo muestra en inglés. Para patrones que empiezan con guion: grep -- -x
- En man: /palabra y n. /^ *-x busca la línea donde se DEFINE la opción. q sale.
- Secciones: 1 comandos, 5 formatos de archivo, 7 conceptos, 8 administración. man 5 passwd ≠ man passwd.
- whatis (= man -f) lista todas las páginas que tienen ese nombre, con su sección.
Para explorar: man -a, man -w, apropos -e, man -K (busca en el texto completo, lento), info coreutils.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué apropos encuentra un comando por su descripción pero no por una palabra que aparece solo adentro de su página?
¿Por qué man passwd no muestra el formato de /etc/passwd? ¿Qué número de sección necesitás y por qué?
¿Por qué conviene filtrar --help con grep en vez de leerlo entero? ¿Para qué sirve el -- de grep -- -x?
¿Qué palabra usaste para buscar el comando, y por qué tuvo que ser en inglés?
EOF
}
