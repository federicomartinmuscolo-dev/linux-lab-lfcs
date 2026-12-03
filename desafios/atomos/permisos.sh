# Átomo: permisos (rwx, chmod octal y simbólico, carpetas, -R con X). Spoiler: contiene la solución.

ATOMO_ID="permisos"
ATOMO_TITULO="permisos y chmod"
ATOMO_ACTO="III"
ATOMO_COMANDOS="chmod stat ls"
ATOMO_TIEMPO_BASE=420

# permisos de archivo que se piden con palabras
_MODOS_ARCH=(600 640 644 660 664 700 744 750 755 400 440 444)
# permisos de carpeta: modo|qué tiene que poder hacer cada uno
_MODOS_DIR=(
    "700|vos: entrar, listar y crear; el grupo y otros: nada"
    "750|vos: todo; tu grupo: entrar y listar (sin crear ni borrar); otros: nada"
    "770|vos y tu grupo: entrar, listar y crear; otros: nada"
    "755|vos: todo; tu grupo y otros: entrar y listar"
    "711|vos: todo; tu grupo y otros: solo entrar (si saben el nombre), sin poder listar"
    "555|nadie (ni vos) puede crear ni borrar adentro; todos pueden entrar y listar"
)
# árboles: carpetas|archivos
_ARBOLES=("755|644" "750|640" "700|600")

_dig() {  # DÍGITO → palabras (para archivos)
    case $1 in
        7) echo "leer, escribir y ejecutar" ;; 6) echo "leer y escribir" ;; 5) echo "leer y ejecutar" ;;
        4) echo "solo leer" ;; 0) echo "nada" ;; *) echo "?" ;;
    esac
}
_letras() {  # MODO → rwxr-x---
    local m=$1 i d s=""
    for (( i = 0; i < 3; i++ )); do
        d=${m:i:1}
        (( d & 4 )) && s+=r || s+=-
        (( d & 2 )) && s+=w || s+=-
        (( d & 1 )) && s+=x || s+=-
    done
    printf '%s' "$s"
}
_campo() { local IFS='|'; local -a p; read -r -a p <<< "$1"; printf '%s' "${p[$2]}"; }

plan() {
    local -a pool=()
    case $NIVEL in
        0) elegir leer aplicar; TAREAS=("$E") ;;
        1) TAREAS=(leer aplicar) ;;
        2) TAREAS=(convertir cambiar carpeta) ;;
        *) pool=(leer convertir aplicar cambiar carpeta); tomar pool 2 TAREAS; TAREAS+=(arbol) ;;
    esac
    ordenar_tareas leer convertir aplicar cambiar carpeta arbol
    elegir "${_MODOS_ARCH[@]}"; M_LEER=$E
    elegir 640 750 751 604 710 664 755 700 620 444; M_CONV=$E
    elegir 600 640 644 660 750 744 400 440; M_APLICAR=$E
    # cambiar: un archivo con un modo de partida y un cambio simbólico
    elegir 644 640 600 664 755; M_INI=$E
    elegir "g+w" "o-r" "u+x" "go-r" "g=r" "o=" "a+r" "u-w"; M_CAMBIO=$E
    M_CAMBIADO=$(_aplicar_simbolico "$M_INI" "$M_CAMBIO")
    elegir "${_MODOS_DIR[@]}"; M_DIR=$E
    elegir "${_ARBOLES[@]}"; M_ARBOL=$E
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · leer $M_LEER · conv $M_CONV · aplicar $M_APLICAR · $M_INI $M_CAMBIO → $M_CAMBIADO · dir $(_campo "$M_DIR" 0) · árbol $M_ARBOL"
}

# _aplicar_simbolico MODO CAMBIO → el modo resultante (solo para u/g/o/a con + - =, sin X)
_aplicar_simbolico() {
    local m=$1 c=$2 quien op letras i bits=0 d nuevo=""
    quien=${c%%[-+=]*}; op=${c:${#quien}:1}; letras=${c:${#quien}+1}
    [ "$quien" = a ] && quien=ugo
    [[ $letras == *r* ]] && (( bits |= 4 ))
    [[ $letras == *w* ]] && (( bits |= 2 ))
    [[ $letras == *x* ]] && (( bits |= 1 ))
    local -a cl=(u g o)
    for i in 0 1 2; do
        d=${m:i:1}
        if [[ $quien == *${cl[i]}* ]]; then
            case $op in
                +) (( d |= bits )) ;;
                -) (( d &= ~bits & 7 )) ;;
                =) d=$bits ;;
            esac
        fi
        nuevo+=$d
    done
    printf '%s' "$nuevo"
}

generar() {
    printf 'contenido\n' > misterio.txt; chmod "$M_LEER" misterio.txt
    printf 'fecha,monto\n2026-11-01,100\n' > datos.csv; chmod 666 datos.csv
    printf 'registro\n' > cambio.log; chmod "$M_INI" cambio.log
    mkdir -p entrega; printf 'tp final\n' > entrega/tp.txt; chmod 644 entrega/tp.txt; chmod 777 entrega
    mkdir -p sitio/css sitio/img/fondos
    printf 'hola\n' > sitio/index.html; chmod 666 sitio/index.html
    printf 'body{}\n' > sitio/css/estilo.css; chmod 600 sitio/css/estilo.css
    printf 'png\n' > sitio/img/logo.png; chmod 777 sitio/img/logo.png
    printf 'jpg\n' > sitio/img/fondos/mar.jpg; chmod 604 sitio/img/fondos/mar.jpg
    chmod 700 sitio/css; chmod 777 sitio/img; chmod 711 sitio/img/fondos; chmod 755 sitio
    return 0
}

consigna() {
    local t k=1 c a
    for t in "${TAREAS[@]}"; do
        case $t in
            leer)      echo "$k. ¿Qué permisos tiene misterio.txt? Escribí el número octal (tres dígitos) en octal.txt" ;;
            convertir) echo "$k. Convertí a octal estos permisos:  $(_letras "$M_CONV")   y escribí el número en convertido.txt" ;;
            aplicar)   echo "$k. Dejá datos.csv así: el dueño puede $(_dig "${M_APLICAR:0:1}"), el grupo $(_dig "${M_APLICAR:1:1}"),"
                       echo "   y otros $(_dig "${M_APLICAR:2:1}")." ;;
            cambiar)   echo "$k. A cambio.log aplicale exactamente este cambio, sin tocar nada más:  $M_CAMBIO" ;;
            carpeta)   echo "$k. Dejá la carpeta entrega/ así: $(_campo "$M_DIR" 1)." ;;
            arbol)     c=$(_campo "$M_ARBOL" 0); a=$(_campo "$M_ARBOL" 1)
                       echo "$k. En sitio/ (con todo lo que tiene adentro): todas las CARPETAS en $c y todos los ARCHIVOS"
                       echo "   en $a." ;;
        esac
        k=$(( k + 1 ))
    done
}

verificar() {
    local t c a n
    for t in "${TAREAS[@]}"; do
        case $t in
            leer)      inciso "octal.txt"; check_numero "octal.txt tiene los permisos de misterio.txt" octal.txt "$M_LEER" ;;
            convertir) inciso "convertido.txt"; check_numero "convertido.txt tiene el número octal" convertido.txt "$M_CONV" ;;
            aplicar)   inciso "datos.csv"; check_eq "datos.csv tiene los permisos pedidos" "$(_letras "$M_APLICAR")" "$(stat -c %A datos.csv 2>/dev/null | cut -c2-)" ;;
            cambiar)   inciso "cambio.log"; check_eq "cambio.log quedó con el cambio aplicado" "$(_letras "$M_CAMBIADO")" "$(stat -c %A cambio.log 2>/dev/null | cut -c2-)" ;;
            carpeta)   inciso "entrega/"
                       check_eq "entrega/ tiene los permisos pedidos" "$(_letras "$(_campo "$M_DIR" 0)")" "$(stat -c %A entrega 2>/dev/null | cut -c2-)"
                       check_existe "entrega/tp.txt sigue ahí" entrega/tp.txt f ;;
            arbol)     inciso "sitio/"; c=$(_campo "$M_ARBOL" 0); a=$(_campo "$M_ARBOL" 1)
                       chmod u+rx sitio 2>/dev/null   # para poder revisar aunque la hayan cerrado
                       n=$(find sitio -type d ! -perm "$c" 2>/dev/null | wc -l)
                       check_eq "todas las carpetas de sitio/ tienen $c" 0 "$n"
                       n=$(find sitio -type f ! -perm "$a" 2>/dev/null | wc -l)
                       check_eq "todos los archivos de sitio/ tienen $a" 0 "$n"
                       check_eq "siguen estando los 4 archivos" 4 "$(find sitio -type f 2>/dev/null | wc -l)" ;;
        esac
    done
}

_resolver_impl() {
    local roto=$1 t c a
    for t in "${TAREAS[@]}"; do
        case $t in
            leer)      if [ "$roto" = leer ]; then echo 777 > octal.txt; else stat -c %a misterio.txt > octal.txt; fi ;;
            convertir) if [ "$roto" = convertir ]; then echo 000 > convertido.txt; else echo "$M_CONV" > convertido.txt; fi ;;
            aplicar)   if [ "$roto" = aplicar ]; then chmod 777 datos.csv; else chmod "$M_APLICAR" datos.csv; fi ;;
            cambiar)   if [ "$roto" = cambiar ]; then chmod 777 cambio.log; else chmod "$M_CAMBIO" cambio.log; fi ;;
            carpeta)   if [ "$roto" = carpeta ]; then chmod 777 entrega; else chmod "$(_campo "$M_DIR" 0)" entrega; fi ;;
            arbol)     c=$(_campo "$M_ARBOL" 0); a=$(_campo "$M_ARBOL" 1)
                       if [ "$roto" = arbol ]; then chmod -R "$a" sitio 2>/dev/null
                       else find sitio -type d -exec chmod "$c" {} +; find sitio -type f -exec chmod "$a" {} +; fi ;;
        esac
    done
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

pista1() {
    echo "Cada clase (dueño, grupo, otros) tiene tres permisos, y cada uno vale un número que se suma."
    { tiene leer || tiene convertir; } && echo "¿Cuánto valen r, w y x? ¿Cómo se juntan tres letras en un solo dígito?"
    { tiene aplicar || tiene carpeta; } && echo "¿Te conviene escribir el resultado completo de una vez, o cambiar una parte?"
    tiene cambiar && echo "Te piden un cambio, no un resultado: ¿qué forma de chmod deja intacto lo que no nombrás?"
    tiene carpeta && echo "En una carpeta, ¿qué permiso es listar, cuál es crear o borrar, y cuál es entrar?"
    tiene arbol && echo "Archivos y carpetas quieren permisos distintos. ¿Un solo chmod -R con un número alcanza?"
    return 0
}

pista2() {
    echo "Dónde leer:"
    echo "  man gnuchmod → /symbolic mode   (la página de GNU explica el modo simbólico y el octal)"
    { tiene leer || tiene aplicar || tiene cambiar; } && echo "  man stat → /%a   (stat -c %a ARCHIVO te da el número)"
    tiene carpeta && echo "  info coreutils 'Mode Structure'   (qué significa cada permiso en una carpeta)"
    tiene arbol && echo "  man gnuchmod → /X   (la X mayúscula)   ·   o con find: man find → /-type"
    return 0
}

pista3() {
    echo "Del manual (man gnuchmod):"
    echo
    { tiene leer || tiene convertir || tiene aplicar || tiene carpeta; } && man_extracto gnuchmod 'A +numeric +mode +is' 'chmod +doesn.t +change' 6
    { tiene cambiar || tiene arbol; } && man_extracto gnuchmod 'The +format +of +a +symbolic' 'A +numeric +mode +is' 14
    return 0
}

solucion() {
    echo "Una solución (hay otras):"
    echo
    local t c a
    for t in "${TAREAS[@]}"; do
        case $t in
            leer)      echo "  stat -c %a misterio.txt > octal.txt          # era $M_LEER ($(_letras "$M_LEER"))" ;;
            convertir) echo "  echo $M_CONV > convertido.txt               # $(_letras "$M_CONV"): de a tres, r=4 w=2 x=1" ;;
            aplicar)   echo "  chmod $M_APLICAR datos.csv" ;;
            cambiar)   echo "  chmod $M_CAMBIO cambio.log                    # de $M_INI a $M_CAMBIADO" ;;
            carpeta)   echo "  chmod $(_campo "$M_DIR" 0) entrega" ;;
            arbol)     c=$(_campo "$M_ARBOL" 0); a=$(_campo "$M_ARBOL" 1)
                       echo "  find sitio -type d -exec chmod $c {} +"
                       echo "  find sitio -type f -exec chmod $a {} +"
                       [ "$c|$a" = "755|644" ] && echo "  # o en uno solo: chmod -R u=rwX,go=rX sitio   (ojo: X deja la x de logo.png, que tenía 777)" ;;
        esac
    done
    echo
    echo "La trampa: un chmod -R con un número le pone lo mismo a archivos y carpetas; y la X mayúscula"
    echo "conserva la x de los archivos que ya la tenían."
}

despues() {
    cat <<EOF
- r=4 w=2 x=1, sumados por clase: dueño, grupo, otros. 644 archivos comunes, 600 privados, 755 carpetas y
  programas, 750/640 para vos y tu grupo. stat -c '%a %A' te da el número y las letras.
- Si sos el dueño, valen SOLO los permisos del dueño: las clases no se suman.
- En una carpeta: r listar, w crear/borrar/renombrar, x entrar. Borrar un archivo depende de la w de la CARPETA.
- Octal para poner el resultado completo; letras (u+x, go-w, o=) para cambiar una parte sin tocar el resto.
- -R le pone lo mismo a todo. La X mayúscula da x a las carpetas, pero también a los archivos que ya tenían
  x para alguien: para mezclas, find -type d/-type f con -exec chmod es lo más exacto.
Para explorar: chmod --reference, chmod -v, namei -l, find -perm, umask (lección siguiente).
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué un archivo tuyo con permisos ---rwxrwx no lo podés leer vos?
¿Qué significa la x en una carpeta, y qué pasa si la tiene r pero no x?
¿Por qué un chmod -R 644 sobre un proyecto deja todas las carpetas inaccesibles?
¿Cuándo conviene el modo simbólico (g+w) en vez del octal?
EOF
}
