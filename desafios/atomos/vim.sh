# Átomo: vim (agregar, borrar una línea, reemplazar en todo el archivo, borrar las que coinciden,
# mover una línea, cambiar un valor, guardar con otro nombre). Se verifica el archivo; la consigna
# pide hacerlo con vim. Spoiler: contiene la solución (las referencias usan vim -es).

ATOMO_ID="vim"
ATOMO_TITULO="vim: editar sin salir corriendo"
ATOMO_ACTO="II½"
ATOMO_COMANDOS="vim"
ATOMO_TIEMPO_BASE=360
ATOMO_REQUIERE="vim"
ATOMO_INSTALAR="sudo apt install vim"

_PALABRAS=("gato|perro" "rojo|verde" "lunes|martes" "norte|sur" "papel|lapiz")
_CLAVES=(puerto usuario modo timeout nivel)

_campo() { local IFS='|'; local -a p; read -r -a p <<< "$1"; printf '%s' "${p[$2]}"; }

plan() {
    local -a pool=()
    case $NIVEL in
        0) TAREAS=(agregar) ;;
        1) TAREAS=(borrar reemplazar) ;;
        2) TAREAS=(global mover cambiar) ;;
        *) pool=(agregar borrar reemplazar global mover cambiar copia); tomar pool 3 TAREAS ;;
    esac
    ordenar_tareas agregar borrar reemplazar global mover cambiar copia
    rnd 900; T_FRASE="anotado el $(( R + 100 ))"
    rnd_entre 2 5; T_BORRA=$R
    elegir "${_PALABRAS[@]}"; T_PAL=$E
    elegir ERROR DEBUG WARN; T_PAT=$E
    rnd_entre 1 4; T_MUEVE=$R
    elegir "${_CLAVES[@]}"; T_CLAVE=$E; rnd 9000; T_VALOR=$(( R + 1000 ))
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · borrar línea $T_BORRA · $(_campo "$T_PAL" 0)→$(_campo "$T_PAL" 1) · sin $T_PAT · mover línea $T_MUEVE · $T_CLAVE=$T_VALOR"
}

generar() {
    local a; a=$(_campo "$T_PAL" 0)
    printf 'diario de la mazmorra\nentrada uno\n' > diario.txt
    printf 'línea 1\nlínea 2\nlínea 3\nlínea 4\nlínea 5\nlínea 6\n' > lineas.txt
    printf 'el %s duerme\nun %s y otro %s\nla %sa no cuenta\nnada por acá\n' "$a" "$a" "$a" "$a" > texto.txt
    printf 'INFO uno\n%s dos\nINFO tres\n%s cuatro\nINFO cinco\n%s seis\n' "$T_PAT" "$T_PAT" "$T_PAT" > eventos.log
    printf 'alfa\nbeta\ngamma\ndelta\nepsilon\n' > orden.txt
    { echo "[app]"; for c in "${_CLAVES[@]}"; do echo "$c=viejo"; done; } > ajustes.ini
    printf '#!/bin/bash\necho "versión estable"\n' > estable.sh
    return 0
}

consigna() {
    local t k=1
    echo "Hacelo con vim (las ediciones se revisan en el archivo)."
    for t in "${TAREAS[@]}"; do
        case $t in
            agregar)    echo "$k. Agregá al final de diario.txt una línea que diga: $T_FRASE" ;;
            borrar)     echo "$k. Borrá la línea $T_BORRA de lineas.txt (solo esa)." ;;
            reemplazar) echo "$k. En texto.txt, cambiá cada palabra '$(_campo "$T_PAL" 0)' por '$(_campo "$T_PAL" 1)' (todas, también si hay dos en una línea;"
                        echo "   '$(_campo "$T_PAL" 0)a' no es la palabra, no se toca)." ;;
            global)     echo "$k. En eventos.log, borrá todas las líneas que contienen $T_PAT." ;;
            mover)      echo "$k. En orden.txt, mové la línea $T_MUEVE al final del archivo (que ya no esté en su lugar)." ;;
            cambiar)    echo "$k. En ajustes.ini, que $T_CLAVE valga $T_VALOR (las demás claves no se tocan)." ;;
            copia)      echo "$k. Guardá una copia de estable.sh como estable.sh.bak (estable.sh queda igual)." ;;
        esac
        k=$(( k + 1 ))
    done
}

verificar() {
    local t a b esp i
    for t in "${TAREAS[@]}"; do
        case $t in
            agregar)    inciso "diario.txt"; check_eq "diario.txt termina con la línea pedida" "$(printf 'diario de la mazmorra\nentrada uno\n%s' "$T_FRASE")" "$(cat diario.txt)" ;;
            borrar)     inciso "lineas.txt"; esp=$(for i in 1 2 3 4 5 6; do [ "$i" = "$T_BORRA" ] || echo "línea $i"; done)
                        check_eq "lineas.txt sin la línea $T_BORRA" "$esp" "$(cat lineas.txt)" ;;
            reemplazar) inciso "texto.txt"; a=$(_campo "$T_PAL" 0); b=$(_campo "$T_PAL" 1)
                        check_eq "texto.txt con todos los reemplazos" "$(printf 'el %s duerme\nun %s y otro %s\nla %sa no cuenta\nnada por acá' "$b" "$b" "$b" "$a")" "$(cat texto.txt)" ;;
            global)     inciso "eventos.log"; check_eq "eventos.log sin $T_PAT" "$(printf 'INFO uno\nINFO tres\nINFO cinco')" "$(cat eventos.log)" ;;
            mover)      inciso "orden.txt"; local -a w=(alfa beta gamma delta epsilon)
                        esp=$(for i in 0 1 2 3 4; do [ $(( i + 1 )) = "$T_MUEVE" ] || echo "${w[i]}"; done; echo "${w[T_MUEVE-1]}")
                        check_eq "orden.txt con la línea $T_MUEVE al final" "$esp" "$(cat orden.txt)" ;;
            cambiar)    inciso "ajustes.ini"
                        esp=$( echo "[app]"; for c in "${_CLAVES[@]}"; do [ "$c" = "$T_CLAVE" ] && echo "$c=$T_VALOR" || echo "$c=viejo"; done )
                        check_eq "ajustes.ini con $T_CLAVE=$T_VALOR" "$esp" "$(cat ajustes.ini)" ;;
            copia)      inciso "estable.sh.bak"; check_existe "existe estable.sh.bak" estable.sh.bak f
                        check_eq "es igual a estable.sh" "$(cat estable.sh)" "$(cat estable.sh.bak 2>/dev/null)" ;;
        esac
    done
}

_v() { local f=$1; shift; local -a c=(); local x; for x in "$@"; do c+=(-c "$x"); done; vim -es "${c[@]}" -c wq "$f" >/dev/null 2>&1; }
_resolver_impl() {
    local roto=$1 t a b
    for t in "${TAREAS[@]}"; do
        case $t in
            agregar)    if [ "$roto" = agregar ]; then _v diario.txt "call append(0, \"$T_FRASE\")"; else _v diario.txt "call append(line(\"\$\"), \"$T_FRASE\")"; fi ;;
            borrar)     if [ "$roto" = borrar ]; then _v lineas.txt "$(( T_BORRA + 1 ))d"; else _v lineas.txt "${T_BORRA}d"; fi ;;
            reemplazar) a=$(_campo "$T_PAL" 0); b=$(_campo "$T_PAL" 1)
                        if [ "$roto" = reemplazar ]; then _v texto.txt "%s/$a/$b/"; else _v texto.txt "%s/\\<$a\\>/$b/g"; fi ;;
            global)     if [ "$roto" = global ]; then _v eventos.log "/$T_PAT/d"; else _v eventos.log "g/$T_PAT/d"; fi ;;
            mover)      if [ "$roto" = mover ]; then _v orden.txt "normal ${T_MUEVE}GyyGp"; else _v orden.txt "normal ${T_MUEVE}GddGp"; fi ;;
            cambiar)    if [ "$roto" = cambiar ]; then _v ajustes.ini "%s/viejo/$T_VALOR/"; else _v ajustes.ini "/^$T_CLAVE=/s/=.*/=$T_VALOR/"; fi ;;
            copia)      if [ "$roto" = copia ]; then _v estable.sh "normal Go# cambio" "w estable.sh.bak"; else vim -es -c 'w estable.sh.bak' -c q estable.sh >/dev/null 2>&1; fi ;;
        esac
    done
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

pista1() {
    echo "En vim: Esc para volver a modo normal, : para comandos, i/a/o para escribir. :wq guarda y sale."
    tiene agregar && echo "¿Qué tecla te lleva a la última línea, y cuál abre una línea nueva debajo?"
    tiene borrar && echo "¿Cómo vas a una línea por su número? ¿Qué borra una línea entera?"
    tiene reemplazar && echo "¿Cómo reemplazás en TODO el archivo, y todas las de cada línea? ¿Y solo la palabra entera?"
    tiene global && echo "¿Hay un comando que haga algo en cada línea que contenga un patrón?"
    tiene mover && echo "Mover es cortar y pegar: ¿qué corta una línea, y qué la pega?"
    tiene cambiar && echo "¿Cómo encontrás la línea de esa clave sin tocar las demás?"
    tiene copia && echo "¿:w acepta un nombre de archivo?"
    return 0
}

pista2() {
    echo "Dónde leer:"
    echo "  vimtutor   (el tutorial)   ·   adentro de vim: :help"
    tiene reemplazar && echo "  :help :s   y   :help /\\<   (el borde de palabra)"
    tiene global && echo "  :help :g"
    { tiene borrar || tiene mover; } && echo "  :help dd   ·   :help p   ·   :help G"
    tiene copia && echo "  :help :w"
    return 0
}

pista3() {
    echo "Del manual de vim (man vim) y su ayuda:"
    echo
    man_extracto vim '^ +[+][[]num[]]' '^ +[+][{]command[}]' 8
    man_opcion vim -R 4
    echo "  En modo comando:  :%s/viejo/nuevo/g   todo el archivo  ·  :g/patrón/d   borrar las que coinciden"
    echo "                    :N   ir a la línea N  ·  :w archivo   guardar como"
    echo "  En modo normal:   dd borrar línea · yy copiar · p pegar debajo · G última línea · o línea nueva"
    return 0
}

solucion() {
    echo "Una solución (hay otras), adentro de vim:"
    echo
    local t a b
    for t in "${TAREAS[@]}"; do
        case $t in
            agregar)    echo "  vim diario.txt → G o (escribís: $T_FRASE) Esc :wq" ;;
            borrar)     echo "  vim lineas.txt → ${T_BORRA}G dd :wq" ;;
            reemplazar) a=$(_campo "$T_PAL" 0); b=$(_campo "$T_PAL" 1)
                        echo "  vim texto.txt → :%s/\\<$a\\>/$b/g :wq      # sin g, queda uno; sin \\< \\>, cambia ${a}a" ;;
            global)     echo "  vim eventos.log → :g/$T_PAT/d :wq" ;;
            mover)      echo "  vim orden.txt → ${T_MUEVE}G dd G p :wq       # yy en vez de dd la duplica" ;;
            cambiar)    echo "  vim ajustes.ini → /^$T_CLAVE= → cambiar el valor (o :s/=.*/=$T_VALOR/) :wq" ;;
            copia)      echo "  vim estable.sh → :w estable.sh.bak :q" ;;
        esac
    done
    echo
    echo "La trampa: :%s sin g cambia solo la primera de cada línea; yy copia (no mueve); escribir en modo normal son comandos."
}

despues() {
    cat <<EOF
- Modos: normal (moverse/editar), inserción (i a o A), comando (:). Esc siempre vuelve a normal.
- :w :q :wq :x :q! · :w otro · gg G NG · dd yy p P x u Ctrl+r . · 3dd · v V.
- /texto n N · :%s/a/b/g[c] · :%s/\\<pal\\>/x/g (palabra entera) · :g/pat/d · :v/pat/d.
- ~/.vimrc (set number, syntax on) · EDITOR=vim · sudoedit para archivos de root · vimtutor.
Para explorar: :set paste, vimdiff, :%!sort, Ctrl+v (bloque), q (macros).
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué al abrir vim y ponerte a escribir pasan cosas raras?
¿Qué diferencia hay entre :%s/a/b/ y :%s/a/b/g?
¿Cómo movés una línea a otro lugar con dd y p?
¿Para qué sirve sudoedit en vez de sudo vim?
EOF
}
