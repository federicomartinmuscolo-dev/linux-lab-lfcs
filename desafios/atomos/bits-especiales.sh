# Átomo: bits especiales (setgid de equipo, sticky, auditar setuid/setgid, sacar el setgid). Spoiler: contiene la solución.

ATOMO_ID="bits-especiales"
ATOMO_TITULO="setuid, setgid y sticky"
ATOMO_ACTO="III"
ATOMO_COMANDOS="chmod chgrp find stat"
ATOMO_TIEMPO_BASE=420

# permisos en letras (con los bits) → para la tarea de leer
_LEER=("drwxrwsr-x|2775" "drwxrwxrwt|1777" "-rwsr-xr-x|4755" "drwxrws---|2770" "drwxrws--T|3770"
       "-rwxr-sr-x|2755" "drwx--S---|2700" "drwxrwx--T|1770" "-rwsr-sr-x|6755")
_EQUIPO=("2775|rwx para vos y el grupo, r-x para otros" "2770|rwx para vos y el grupo, nada para otros"
         "2750|rwx para vos, r-x para el grupo, nada para otros")
_PUBLICA=("1777|todos pueden crear archivos" "1770|vos y el grupo pueden crear archivos; otros, nada"
          "3770|vos y el grupo pueden crear archivos; otros, nada; y lo que se cree hereda el grupo")
_NOMBRES=(backup informe notas script datos tarea clave pago visor lector)

_campo() { local IFS='|'; local -a p; read -r -a p <<< "$1"; printf '%s' "${p[$2]}"; }

plan() {
    local -a pool=()
    case $NIVEL in
        0) TAREAS=(leer) ;;
        1) TAREAS=(leer equipo) ;;
        2) TAREAS=(equipo publica auditar) ;;
        *) pool=(leer equipo publica auditar); tomar pool 2 TAREAS; TAREAS+=(quitar) ;;
    esac
    ordenar_tareas leer equipo publica auditar quitar
    elegir "${_LEER[@]}"; T_LEER=$E
    elegir "${_EQUIPO[@]}"; T_EQ=$E
    elegir "${_PUBLICA[@]}"; T_PUB=$E
    elegir setuid setgid ambos; T_AUD=$E
    # el grupo secundario tuyo (para chgrp)
    local -a mios; read -r -a mios <<< "$(id -Gn 2>/dev/null)"
    T_GRUPO=""; local x; for x in "${mios[@]:1}"; do [ "$x" = users ] && T_GRUPO=users; done
    [ -z "$T_GRUPO" ] && T_GRUPO=${mios[1]:-${mios[0]}}
    # sospechosos/: cada archivo con un modo; algunos con bits
    local -a n; tomar _NOMBRES 8 n
    SOSP=("${n[@]}"); MODO=()
    local -a modos=(4755 2755 6755 0755 0644 4711 2711 0700)
    barajar modos
    MODO=("${modos[@]}")
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · leer $(_campo "$T_LEER" 0) · equipo $(_campo "$T_EQ" 0) · pública $(_campo "$T_PUB" 0) · auditar $T_AUD"
}

_esperados_auditoria() {   # los archivos de sospechosos/ que tienen el bit pedido
    local i m
    for i in "${!SOSP[@]}"; do
        m=$(( 8#${MODO[i]} ))
        case $T_AUD in
            setuid) (( m & 8#4000 )) && echo "sospechosos/${SOSP[i]}" ;;
            setgid) (( m & 8#2000 )) && echo "sospechosos/${SOSP[i]}" ;;
            ambos)  (( (m & 8#6000) == 8#6000 )) && echo "sospechosos/${SOSP[i]}" ;;
        esac
    done
    return 0
}

generar() {
    local i
    mkdir -p sospechosos
    for i in "${!SOSP[@]}"; do printf 'binario %s\n' "${SOSP[i]}" > "sospechosos/${SOSP[i]}"; chmod "${MODO[i]}" "sospechosos/${SOSP[i]}"; done
    mkdir -p viejo-equipo; chmod 2775 viejo-equipo; printf 'acta\n' > viejo-equipo/acta.txt
    return 0
}

consigna() {
    local t k=1
    for t in "${TAREAS[@]}"; do
        case $t in
            leer)    echo "$k. ¿Qué número octal (cuatro dígitos) corresponde a estos permisos?  $(_campo "$T_LEER" 0)"
                     echo "   Escribilo en octal.txt" ;;
            equipo)  echo "$k. Creá la carpeta equipo/, del grupo $T_GRUPO, donde todo lo que se cree adentro herede ese"
                     echo "   grupo, con $(_campo "$T_EQ" 1)." ;;
            publica) echo "$k. Creá la carpeta publica/ donde $(_campo "$T_PUB" 1), pero cada uno solo pueda"
                     echo "   BORRAR sus propios archivos.$( [ "$(_campo "$T_PUB" 0)" != 1777 ] && echo " Que sea del grupo $T_GRUPO.")" ;;
            auditar) echo "$k. Auditoría: en sospechosos/ hay programas con bits especiales. Guardá en auditoria.txt la lista"
                     echo "   de los que tienen $( case $T_AUD in setuid) echo "setuid";; setgid) echo "setgid";; ambos) echo "setuid Y setgid (los dos a la vez)";; esac)"
                     echo "   (uno por línea, como sospechosos/nombre)." ;;
            quitar)  echo "$k. viejo-equipo/ tiene un bit especial que ya no se necesita. Dejala exactamente en 755, sin"
                     echo "   ningún bit especial (y sin tocar lo que tiene adentro)." ;;
        esac
        k=$(( k + 1 ))
    done
}

verificar() {
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            leer)    inciso "octal.txt"
                     if [ ! -f octal.txt ]; then fail "octal.txt tiene el número" "existe octal.txt" "no existe"
                     else local r; r=$(tr -d ' \t\r\n' < octal.txt); [[ $r =~ ^[0-7]+$ ]] && r=$(printf '%04o' "$(( 8#$r ))")
                          check_eq "octal.txt tiene el número" "$(_campo "$T_LEER" 1)" "$r"; fi ;;
            equipo)  inciso "equipo/"
                     check_existe "existe equipo/" equipo d
                     check_eq "equipo/ es del grupo $T_GRUPO" "$T_GRUPO" "$(stat -c %G equipo 2>/dev/null)"
                     check_eq "equipo/ tiene los permisos pedidos (con el bit que hereda el grupo)" "$(_campo "$T_EQ" 0)" "$(stat -c %a equipo 2>/dev/null)" ;;
            publica) inciso "publica/"
                     check_existe "existe publica/" publica d
                     check_eq "publica/ tiene los permisos pedidos" "$(_campo "$T_PUB" 0)" "$(stat -c %a publica 2>/dev/null)"
                     [ "$(_campo "$T_PUB" 0)" != 1777 ] && check_eq "publica/ es del grupo $T_GRUPO" "$T_GRUPO" "$(stat -c %G publica 2>/dev/null)" ;;
            auditar) inciso "auditoria.txt"; check_conjunto "auditoria.txt tiene los programas pedidos" auditoria.txt "$(_esperados_auditoria)" ;;
            quitar)  inciso "viejo-equipo/"
                     check_eq "viejo-equipo/ quedó en 755, sin bits especiales" 755 "$(stat -c %a viejo-equipo 2>/dev/null)"
                     check_existe "viejo-equipo/acta.txt sigue ahí" viejo-equipo/acta.txt f ;;
        esac
    done
}

_resolver_impl() {
    local roto=$1 t
    for t in "${TAREAS[@]}"; do
        case $t in
            leer)    if [ "$roto" = leer ]; then echo "${T_LEER##*|}" | cut -c2- > octal.txt; else _campo "$T_LEER" 1 > octal.txt; fi ;;
            equipo)  mkdir -p equipo; chgrp "$T_GRUPO" equipo
                     if [ "$roto" = equipo ]; then chmod "$(_campo "$T_EQ" 0 | cut -c2-)" equipo; chmod g-s equipo; else chmod "$(_campo "$T_EQ" 0)" equipo; fi ;;
            publica) mkdir -p publica; chgrp "$T_GRUPO" publica
                     if [ "$roto" = publica ]; then chmod 777 publica; chmod -t publica; else chmod "$(_campo "$T_PUB" 0)" publica; fi ;;
            auditar) case $T_AUD in
                         setuid) find sospechosos -type f -perm -4000 ;;
                         setgid) find sospechosos -type f -perm -2000 ;;
                         ambos)  find sospechosos -type f -perm -6000 ;;
                     esac > auditoria.txt
                     [ "$roto" = auditar ] && find sospechosos -type f -perm /6000 > auditoria.txt ;;
            quitar)  if [ "$roto" = quitar ]; then chmod 755 viejo-equipo; else chmod g-s,755 viejo-equipo 2>/dev/null || { chmod g-s viejo-equipo; chmod 755 viejo-equipo; }; fi ;;
        esac
    done
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

pista1() {
    echo "Los bits especiales son un cuarto dígito, adelante de los tres de siempre."
    tiene leer && echo "¿Dónde se muestra cada bit en ls -l, y qué significa la letra en minúscula o en mayúscula?"
    tiene equipo && echo "¿Qué bit hace que lo que se crea en una carpeta herede el grupo de la carpeta?"
    tiene publica && echo "En una carpeta donde todos escriben, ¿qué bit impide borrar lo ajeno?"
    tiene auditar && echo "¿Cómo le pedís a find los archivos que tienen un bit? ¿Qué cambia entre -perm -MODO y -perm /MODO?"
    tiene quitar && echo "En una carpeta, ¿un chmod con tres dígitos saca los bits especiales?"
    return 0
}

pista2() {
    echo "Dónde leer:"
    echo "  man gnuchmod → /SETUID AND SETGID   ·   info coreutils 'Mode Structure'"
    tiene auditar && echo "  man find → /-perm mode   (y las formas -MODO y /MODO)"
    tiene quitar && echo "  man gnuchmod → /directories   (qué pasa con el setgid de las carpetas)"
    return 0
}

pista3() {
    echo "Del manual (man gnuchmod):"
    echo
    man_extracto gnuchmod '^SETUID AND SETGID BITS' '^RESTRICTED DELETION' 14
    { tiene publica || tiene leer; } && man_extracto gnuchmod '^RESTRICTED DELETION' '^OPTIONS' 8
    tiene auditar && man_extracto find '^ *-perm -mode' '^ *-perm /mode' 6
    return 0
}

solucion() {
    echo "Una solución (hay otras):"
    echo
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            leer)    echo "  echo $(_campo "$T_LEER" 1) > octal.txt       # $(_campo "$T_LEER" 0): 4 setuid, 2 setgid, 1 sticky + los rwx" ;;
            equipo)  echo "  mkdir equipo && chgrp $T_GRUPO equipo && chmod $(_campo "$T_EQ" 0) equipo" ;;
            publica) echo "  mkdir publica$( [ "$(_campo "$T_PUB" 0)" != 1777 ] && echo " && chgrp $T_GRUPO publica") && chmod $(_campo "$T_PUB" 0) publica" ;;
            auditar) echo "  find sospechosos -type f -perm -$( case $T_AUD in setuid) echo 4000;; setgid) echo 2000;; ambos) echo 6000;; esac) > auditoria.txt" ;;
            quitar)  echo "  chmod g-s viejo-equipo && chmod 755 viejo-equipo      # chmod 755 SOLO no saca el setgid de una carpeta" ;;
        esac
    done
    echo
    echo "La trampa: en una carpeta, chmod 755 conserva el setgid; y find -perm 4000 (sin signo) es 'exactamente'."
}

despues() {
    cat <<EOF
- 4 setuid · 2 setgid · 1 sticky: el dígito de adelante. Se ven en la x del dueño (s), del grupo (s) y de otros (t);
  en mayúscula (S, T) si falta la x.
- setuid/setgid en un programa: corre con la identidad del dueño o del grupo del programa (passwd → root). Linux
  lo ignora en scripts. Los setuid de root se auditan: find / -perm -4000 -type f 2>/dev/null
- setgid en una carpeta: lo que se CREA adentro hereda el grupo (mv no: conserva el suyo). Receta: chgrp + 2775
  + umask 002.
- sticky en una carpeta: solo el dueño borra o renombra (como /tmp, 1777).
- En carpetas, chmod 755 conserva el setgid: chmod g-s (o 00755) para sacarlo.
Para explorar: find -perm /MODO, stat -c %a, chmod 3770, ls -ld /tmp /var/tmp.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué passwd puede escribir /etc/shadow si vos no podés ni leerlo?
¿Por qué un archivo traído con mv a una carpeta con setgid no hereda el grupo?
¿Qué impide el sticky bit en /tmp, y por qué sin él cualquiera podría borrar lo ajeno?
¿Qué diferencia hay entre find -perm -4000 y find -perm 4000?
EOF
}
