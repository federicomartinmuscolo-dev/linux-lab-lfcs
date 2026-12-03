# Átomo: scripts de bash II (for con "$@", for sobre archivos, while read con IFS, case, while
# contador, set -euo pipefail, here-doc). Cada sala pide scripts con una especificación y el
# verificador los corre con casos de prueba. Spoiler: contiene la solución.

ATOMO_ID="bucles"
ATOMO_TITULO="Scripts II: for, while read, case y scripts robustos"
ATOMO_ACTO="II½"
ATOMO_COMANDOS="bash for while read case"
ATOMO_TIEMPO_BASE=540

_EXT=("jpeg|jpg" "htm|html" "markdown|md" "txt|log" "yml|yaml")
_SHELLS=(/bin/bash /bin/zsh /usr/sbin/nologin)
# palabra|respuesta para el menú
_MENU=("iniciar|iniciando" "detener|deteniendo" "estado|activo" "reiniciar|reiniciando" "limpiar|limpiando" "ayuda|leé man")

_campo() { local IFS='|'; local -a p; read -r -a p <<< "$1"; printf '%s' "${p[$2]}"; }

plan() {
    local -a pool=() m
    case $NIVEL in
        0) TAREAS=(numerar) ;;
        1) TAREAS=(renombrar regresiva) ;;
        2) TAREAS=(filtrar menu robusto) ;;
        *) pool=(numerar renombrar regresiva filtrar menu robusto plantilla); tomar pool 3 TAREAS ;;
    esac
    ordenar_tareas numerar renombrar regresiva filtrar menu robusto plantilla
    elegir "${_EXT[@]}"; T_EXT=$E
    elegir "${_SHELLS[@]}"; T_SHELL=$E
    tomar _MENU 3 m; T_M1=${m[0]}; T_M2=${m[1]}; T_M3=${m[2]}
    elegir despegue ignición "¡fuego!"; T_FIN=$E
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · .$(_campo "$T_EXT" 0)→.$(_campo "$T_EXT" 1) · shell $T_SHELL · menú $(_campo "$T_M1" 0)/$(_campo "$T_M2" 0)/$(_campo "$T_M3" 0)"
}

generar() {
    cat > cuentas.txt <<'EOF'
root:x:0:0:root:/root:/bin/bash
ana:x:1000:1000:Ana:/home/ana:/bin/bash
bruno:x:1001:1001:Bruno:/home/bruno:/bin/zsh
carla:x:1002:1002:Carla:/home/carla:/usr/sbin/nologin
dario:x:1003:1003:Dario:/home/dario:/bin/zsh
elena:x:1004:1004:Elena:/home/elena:/bin/bash
www-data:x:33:33:www-data:/var/www:/usr/sbin/nologin
pepe:x:1006:1006:usaba /bin/zsh y /bin/bash:/home/pepe:/usr/sbin/nologin
quique:x:1007:1007:antes /usr/sbin/nologin:/home/quique:/bin/zsh
EOF
    printf '#!/bin/bash\n# copia el respaldo de hoy: si algo falla, NO tiene que seguir\ncd /carpeta/que/no/existe\ntouch respaldo-listo.txt\n' > respaldo.sh
    chmod +x respaldo.sh
    return 0
}

consigna() {
    local t k=1 a b
    echo "Cada script va en la sala, con #!/bin/bash y permiso de ejecución. Se prueban con varios casos."
    for t in "${TAREAS[@]}"; do
        case $t in
            numerar)    echo "$k. numerar.sh ARG… → imprime cada argumento en su línea, numerado: 1) primero, 2) segundo…"
                        echo "   (un argumento con espacios va entero)." ;;
            renombrar)  a=$(_campo "$T_EXT" 0); b=$(_campo "$T_EXT" 1)
                        echo "$k. renombrar.sh CARPETA → cambia la extensión .$a por .$b a todos los archivos .$a de esa carpeta"
                        echo "   (también con espacios en el nombre), sin tocar los demás." ;;
            regresiva)  echo "$k. regresiva.sh N → imprime N, N-1, … hasta 1 (uno por línea) y al final: $T_FIN" ;;
            filtrar)    echo "$k. filtrar.sh ARCHIVO → lee ARCHIVO (formato de /etc/passwd) y imprime el nombre de los usuarios"
                        echo "   cuya shell es $T_SHELL, uno por línea, en el orden del archivo." ;;
            menu)       echo "$k. menu.sh OPCIÓN → $(_campo "$T_M1" 0): imprime '$(_campo "$T_M1" 1)' · $(_campo "$T_M2" 0): '$(_campo "$T_M2" 1)' · $(_campo "$T_M3" 0): '$(_campo "$T_M3" 1)'."
                        echo "   Cualquier otra cosa (o nada): 'uso: menu.sh $(_campo "$T_M1" 0)|$(_campo "$T_M2" 0)|$(_campo "$T_M3" 0)' a stderr y código 2." ;;
            robusto)    echo "$k. respaldo.sh (ya está en la sala) sigue aunque falle su cd, y crea respaldo-listo.txt igual. Hacé que"
                        echo "   se corte apenas algo falle, también con variables inexistentes y pipes a medias (sin cambiar"
                        echo "   sus comandos)." ;;
            plantilla)  echo "$k. plantilla.sh NOMBRE [PUERTO] → crea NOMBRE.conf con estas tres líneas (PUERTO es 80 si no se pasa):"
                        echo "     servicio=NOMBRE"
                        echo "     puerto=PUERTO"
                        echo "     activo=si" ;;
        esac
        k=$(( k + 1 ))
    done
}

_c() { local s=$1; shift; local o r; o=$(bash "$s" "$@" 2>/dev/null); r=$?; printf '%s|%s' "$o" "$r"; }
_script_ok() {
    local s=$1
    if [ ! -f "$s" ]; then fail "$s existe" "un script $s" "no existe"; return 1; fi
    if head -n1 "$s" | grep -qE '^#! ?(/usr)?/bin/(env +)?bash'; then pass "$s tiene el shebang de bash"; else fail "$s tiene el shebang de bash" "#!/bin/bash" "$(head -n1 "$s")"; fi
    if [ -x "$s" ]; then pass "$s es ejecutable"; else fail "$s es ejecutable" "permiso x" "sin x"; fi
    return 0
}

verificar() {
    local t d a b esp
    for t in "${TAREAS[@]}"; do
        case $t in
            numerar)   inciso "numerar.sh"; _script_ok numerar.sh || continue
                       check_eq "numera los argumentos (respetando espacios)" "$(printf '1) uno\n2) dos tres\n3) 4')|0" "$(_c numerar.sh uno 'dos tres' 4)" ;;
            renombrar) inciso "renombrar.sh"; _script_ok renombrar.sh || continue
                       a=$(_campo "$T_EXT" 0); b=$(_campo "$T_EXT" 1)
                       d=$(mktemp -d); for x in uno "dos tres" cuatro; do echo "$x" > "$d/$x.$a"; done; echo z > "$d/otro.dat"
                       bash renombrar.sh "$d" >/dev/null 2>&1
                       check_eq "renombra .$a a .$b (y no toca lo demás)" "cuatro.$b|dos tres.$b|otro.dat|uno.$b" "$(ls "$d" | sort | paste -sd'|')"
                       rm -rf "$d" ;;
            regresiva) inciso "regresiva.sh"; _script_ok regresiva.sh || continue
                       check_eq "regresiva.sh 3" "$(printf '3\n2\n1\n%s' "$T_FIN")|0" "$(_c regresiva.sh 3)"
                       check_eq "regresiva.sh 1" "$(printf '1\n%s' "$T_FIN")|0" "$(_c regresiva.sh 1)" ;;
            filtrar)   inciso "filtrar.sh"; _script_ok filtrar.sh || continue
                       esp=$(awk -F: -v s="$T_SHELL" '$7 == s {print $1}' cuentas.txt)
                       check_eq "imprime los usuarios con $T_SHELL" "$esp" "$(bash filtrar.sh cuentas.txt 2>/dev/null)"
                       d=$(mktemp); printf 'zoe:x:1:1::/h:%s\nyago:x:2:2::/h:/bin/sh\n' "$T_SHELL" > "$d"
                       check_eq "y con otro archivo" zoe "$(bash filtrar.sh "$d" 2>/dev/null)"; rm -f "$d" ;;
            menu)      inciso "menu.sh"; _script_ok menu.sh || continue
                       local m; for m in "$T_M1" "$T_M2" "$T_M3"; do check_eq "menu.sh $(_campo "$m" 0)" "$(_campo "$m" 1)|0" "$(_c menu.sh "$(_campo "$m" 0)")"; done
                       check_eq "otra opción termina con 2" "|2" "$(_c menu.sh cualquiera)"
                       check_eq "sin opción termina con 2" "|2" "$(_c menu.sh)" ;;
            robusto)   inciso "respaldo.sh"
                       d=$(mktemp -d); cp respaldo.sh "$d/"; ( cd "$d" && bash respaldo.sh >/dev/null 2>&1 ); local rc=$?
                       [ "$rc" != 0 ] && pass "termina con error" || fail "termina con error" "un código distinto de 0" 0
                       [ -e "$d/respaldo-listo.txt" ] && fail "no crea respaldo-listo.txt" "que se corte en el cd" "lo creó" || pass "no crea respaldo-listo.txt"
                       if grep -qE 'set +-[a-z]*e[a-z]*u[a-z]*o +pipefail|set +-euo +pipefail|set +-e +-u +-o +pipefail' respaldo.sh || { grep -q 'set -e' respaldo.sh && grep -q 'set -u' respaldo.sh && grep -q 'pipefail' respaldo.sh; }; then pass "tiene -e, -u y pipefail"
                       else fail "tiene -e, -u y pipefail" "set -euo pipefail" "falta alguna"; fi
                       rm -rf "$d" ;;
            plantilla) inciso "plantilla.sh"; _script_ok plantilla.sh || continue
                       d=$(mktemp -d); cp plantilla.sh "$d/"
                       ( cd "$d" && bash plantilla.sh web 8080 >/dev/null 2>&1 && bash plantilla.sh api >/dev/null 2>&1 )
                       check_eq "web.conf (con puerto)" "$(printf 'servicio=web\npuerto=8080\nactivo=si')" "$(cat "$d/web.conf" 2>/dev/null)"
                       check_eq "api.conf (puerto por defecto)" "$(printf 'servicio=api\npuerto=80\nactivo=si')" "$(cat "$d/api.conf" 2>/dev/null)"
                       rm -rf "$d" ;;
        esac
    done
}

_escribir() { printf '#!/bin/bash\n%s\n' "$2" > "$1"; chmod +x "$1"; }
_resolver_impl() {
    local roto=$1 t a b
    for t in "${TAREAS[@]}"; do
        case $t in
            numerar)   if [ "$roto" = numerar ]; then _escribir numerar.sh 'i=1; for a in $@; do echo "$i) $a"; i=$((i+1)); done'
                       else _escribir numerar.sh 'i=1; for a in "$@"; do echo "$i) $a"; i=$((i+1)); done'; fi ;;
            renombrar) a=$(_campo "$T_EXT" 0); b=$(_campo "$T_EXT" 1)
                       if [ "$roto" = renombrar ]; then _escribir renombrar.sh "for f in \$(ls \"\$1\"/*.$a); do mv \"\$f\" \"\${f%.$a}.$b\"; done"
                       else _escribir renombrar.sh "for f in \"\$1\"/*.$a; do [ -e \"\$f\" ] || continue; mv \"\$f\" \"\${f%.$a}.$b\"; done"; fi ;;
            regresiva) if [ "$roto" = regresiva ]; then _escribir regresiva.sh "n=\$1; while [ \"\$n\" -ge 0 ]; do echo \"\$n\"; n=\$((n-1)); done; echo \"$T_FIN\""
                       else _escribir regresiva.sh "n=\$1; while [ \"\$n\" -gt 0 ]; do echo \"\$n\"; n=\$((n-1)); done; echo \"$T_FIN\""; fi ;;
            filtrar)   if [ "$roto" = filtrar ]; then _escribir filtrar.sh "grep '$T_SHELL' \"\$1\" | cut -d: -f1"
                       else _escribir filtrar.sh "while IFS=: read -r u _ _ _ _ _ s; do [ \"\$s\" = '$T_SHELL' ] && echo \"\$u\"; done < \"\$1\"; exit 0"; fi ;;
            menu)      local c="case \"\${1:-}\" in"
                       c+=$'\n'"  $(_campo "$T_M1" 0)) echo '$(_campo "$T_M1" 1)' ;;"
                       c+=$'\n'"  $(_campo "$T_M2" 0)) echo '$(_campo "$T_M2" 1)' ;;"
                       c+=$'\n'"  $(_campo "$T_M3" 0)) echo '$(_campo "$T_M3" 1)' ;;"
                       [ "$roto" = menu ] || c+=$'\n'"  *) echo 'uso: menu.sh $(_campo "$T_M1" 0)|$(_campo "$T_M2" 0)|$(_campo "$T_M3" 0)' >&2; exit 2 ;;"
                       c+=$'\n'"esac"
                       _escribir menu.sh "$c" ;;
            robusto)   if [ "$roto" = robusto ]; then sed -i '1a set -u' respaldo.sh; else sed -i '1a set -euo pipefail' respaldo.sh; fi ;;
            plantilla) if [ "$roto" = plantilla ]; then _escribir plantilla.sh $'cat > "$1.conf" <<\'EOF\'\nservicio=$1\npuerto=${2:-80}\nactivo=si\nEOF'
                       else _escribir plantilla.sh $'cat > "$1.conf" <<EOF\nservicio=$1\npuerto=${2:-80}\nactivo=si\nEOF'; fi ;;
        esac
    done
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

pista1() {
    echo "Las piezas: for recorre una lista, while repite mientras algo salga bien, case elige entre patrones."
    tiene numerar && echo "¿Cómo recorrés los argumentos sin partir los que tienen espacios? ¿Y cómo llevás la cuenta?"
    tiene renombrar && echo "¿Qué pasa con los espacios si recorrés la salida de ls? ¿Cómo sacás una extensión del final de un nombre?"
    tiene regresiva && echo "¿Cuándo tiene que dejar de repetir el while? ¿Incluye al 0?"
    tiene filtrar && echo "¿Buscar el texto de la shell en toda la línea alcanza? ¿Cómo partís cada línea en sus campos?"
    tiene menu && echo "¿Qué patrón de case atrapa 'todo lo demás'?"
    tiene robusto && echo "¿Qué opciones de set hacen que un script se corte en un error, con variables inexistentes y en pipes?"
    tiene plantilla && echo "¿Un here-doc expande las variables? ¿Depende de las comillas en EOF? ¿Y cómo das un valor por defecto?"
    return 0
}

pista2() {
    echo "Dónde leer:"
    { tiene numerar || tiene renombrar; } && echo "  help for   ·   man bash → /^ +Parameter Expansion   (y /%word)"
    { tiene regresiva || tiene filtrar; } && echo "  help while   ·   help read   (-r, y la variable IFS)"
    tiene menu && echo "  help case"
    tiene robusto && echo "  help set   (-e, -u, -o pipefail)"
    tiene plantilla && echo "  man bash → /^ +Here Documents   ·   /:-word"
    return 0
}

pista3() {
    echo "De la ayuda de bash:"
    echo
    { tiene numerar || tiene renombrar; } && help for 2>/dev/null | sed -n '1,10p'
    { tiene regresiva || tiene filtrar; } && help read 2>/dev/null | sed -n '1,12p'
    tiene menu && help case 2>/dev/null | sed -n '1,8p'
    tiene robusto && help set 2>/dev/null | grep -E '^ +-(e|u) |pipefail' | head -5
    tiene plantilla && man_extracto bash '^ +Here Documents' '^ +Here Strings' 14
    return 0
}

solucion() {
    echo "Una solución (hay otras):"
    echo
    local t a b
    for t in "${TAREAS[@]}"; do
        case $t in
            numerar)   echo '  numerar.sh:   i=1; for a in "$@"; do echo "$i) $a"; i=$((i+1)); done' ;;
            renombrar) a=$(_campo "$T_EXT" 0); b=$(_campo "$T_EXT" 1)
                       echo "  renombrar.sh: for f in \"\$1\"/*.$a; do [ -e \"\$f\" ] || continue; mv \"\$f\" \"\${f%.$a}.$b\"; done" ;;
            regresiva) echo "  regresiva.sh: n=\$1; while [ \"\$n\" -gt 0 ]; do echo \"\$n\"; n=\$((n-1)); done; echo \"$T_FIN\"" ;;
            filtrar)   echo "  filtrar.sh:   while IFS=: read -r u _ _ _ _ _ s; do [ \"\$s\" = $T_SHELL ] && echo \"\$u\"; done < \"\$1\"" ;;
            menu)      echo "  menu.sh:      case \"\${1:-}\" in $(_campo "$T_M1" 0)) echo …;; …;; *) echo 'uso: …' >&2; exit 2;; esac" ;;
            robusto)   echo "  respaldo.sh:  set -euo pipefail   (en la segunda línea)" ;;
            plantilla) echo '  plantilla.sh: cat > "$1.conf" <<EOF ... puerto=${2:-80} ... EOF      # con <<'"'"'EOF'"'"' no expande' ;;
        esac
    done
    echo
    echo "La trampa: \$@ sin comillas y \$(ls) parten los espacios; grep en toda la línea encuentra de más; <<'EOF' no expande."
}

despues() {
    cat <<EOF
- for x in "\$@" · for f in DIR/*.ext (con [ -e "\$f" ] || continue) · for (( i=1; i<=n; i++ )).
- while CMD · while IFS=: read -r a b resto; do …; done < archivo (no con for sobre \$(cat …)).
- case "\${1:-}" in a|b) …;; *.txt) …;; *) uso >&2; exit 2;; esac.
- f() { local v=\$1; …; return N; } · set -euo pipefail · trap '…' EXIT · <<EOF (expande) / <<'EOF' (no).
Para explorar: bash -x, shellcheck, mapfile, select, getopts.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué for f in $(ls) falla con nombres con espacios?
¿Por qué conviene while read y no for para leer un archivo línea por línea?
¿Para qué sirve el *) al final de un case?
¿Qué hace cada parte de set -euo pipefail?
EOF
}
