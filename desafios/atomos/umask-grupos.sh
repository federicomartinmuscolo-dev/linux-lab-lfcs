# Átomo: dueños, grupos y umask (calcular la umask, chgrp, /etc/passwd y /etc/group). Spoiler: contiene la solución.

ATOMO_ID="umask-grupos"
ATOMO_TITULO="dueños, grupos y umask"
ATOMO_ACTO="III"
ATOMO_COMANDOS="umask id chgrp chmod getent"
ATOMO_TIEMPO_BASE=420

# umask|archivo|carpeta
_UMASKS=("022|644|755" "002|664|775" "027|640|750" "077|600|700" "007|660|770" "037|640|740" "026|640|751")
_NOMBRES=(ana beto carla dani eli fede gabi hugo ines juan kari lola)
_GRUPOS=(devs web backup audit ventas soporte dba)

_campo() { local IFS='|'; local -a p; read -r -a p <<< "$1"; printf '%s' "${p[$2]}"; }

plan() {
    local -a pool=() u=() g=()
    case $NIVEL in
        0) TAREAS=(calcular) ;;
        1) TAREAS=(calcular grupo) ;;
        2) TAREAS=(inversa grupo miembros) ;;
        *) pool=(calcular inversa grupo miembros); tomar pool 2 TAREAS; TAREAS+=(primario) ;;
    esac
    ordenar_tareas calcular inversa grupo miembros primario
    elegir "${_UMASKS[@]}"; T_CALC=$E
    elegir arch carpeta; T_CALC_QUE=$E
    elegir "${_UMASKS[@]}"; T_INV=$E
    # un grupo SECUNDARIO tuyo de verdad (para chgrp): el motor lo toma de id
    local -a mios; read -r -a mios <<< "$(id -Gn 2>/dev/null)"
    T_GRUPO=""
    local x; for x in "${mios[@]:1}"; do [ "$x" = users ] && T_GRUPO=users; done
    [ -z "$T_GRUPO" ] && T_GRUPO=${mios[1]:-${mios[0]}}
    # un passwd y un group de mentira, para leer
    tomar _NOMBRES 6 u; tomar _GRUPOS 4 g
    USU=("${u[@]}"); GRU=("${g[@]}")
    local i
    GID=(); for i in 0 1 2 3; do rnd_entre 2000 2999; GID[i]=$(( R + i * 1000 )); done
    # cada usuario: su grupo primario (uno de los 4) y la membresía secundaria en otros
    PRIM=(); for i in 0 1 2 3 4 5; do rnd 4; PRIM[i]=$R; done
    MIEMB=(); for i in 0 1 2 3; do MIEMB[i]=""; done
    local j
    for i in 0 1 2 3 4 5; do for j in 0 1 2 3; do
        [ "$j" = "${PRIM[i]}" ] && continue
        rnd 3; [ "$R" = 0 ] && MIEMB[j]+="${MIEMB[j]:+,}${USU[i]}"
    done; done
    # el usuario de las preguntas: uno que esté como secundario en al menos un grupo
    T_USU=${USU[0]}; T_USU_I=0
    for i in 0 1 2 3 4 5; do for j in 0 1 2 3; do [[ ",${MIEMB[j]}," == *",${USU[i]},"* ]] && { T_USU=${USU[i]}; T_USU_I=$i; break 2; }; done; done
    rnd 6; T_PRIM_I=$R
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · calc $(_campo "$T_CALC" 0) $T_CALC_QUE · inversa $(_campo "$T_INV" 1)/$(_campo "$T_INV" 2) · grupo $T_GRUPO · usuario $T_USU · primario de ${USU[T_PRIM_I]}"
}

_secundarios_de() {   # USUARIO → sus grupos secundarios (uno por línea), según el group de mentira
    local j; for j in 0 1 2 3; do [[ ",${MIEMB[j]}," == *",$1,"* ]] && echo "${GRU[j]}"; done
}

generar() {
    local i j
    {
        echo "root:x:0:0:root:/root:/bin/bash"
        for i in 0 1 2 3 4 5; do
            echo "${USU[i]}:x:$(( 1001 + i )):${GID[PRIM[i]]}:${USU[i]^}:/home/${USU[i]}:/bin/bash"
        done
    } > passwd.txt
    {
        echo "root:x:0:"
        for j in 0 1 2 3; do echo "${GRU[j]}:x:${GID[j]}:${MIEMB[j]}"; done
    } > group.txt
    printf 'reporte trimestral\n' > reporte.txt; chmod 644 reporte.txt
    return 0
}

consigna() {
    local t k=1
    for t in "${TAREAS[@]}"; do
        case $t in
            calcular) echo "$k. Con umask $(_campo "$T_CALC" 0), ¿con qué permisos nace $( [ "$T_CALC_QUE" = arch ] && echo "un ARCHIVO creado con touch" || echo "una CARPETA creada con mkdir")?"
                      echo "   Escribí el número octal en nace.txt" ;;
            inversa)  echo "$k. ¿Qué umask hace que los archivos nuevos nazcan con $(_campo "$T_INV" 1) y las carpetas con $(_campo "$T_INV" 2)?"
                      echo "   Escribila en umask.txt (tres dígitos)" ;;
            grupo)    echo "$k. Hacé que reporte.txt sea del grupo $T_GRUPO (uno de tus grupos), y que ese grupo lo pueda"
                      echo "   LEER y ESCRIBIR. Otros, que no puedan nada." ;;
            miembros) echo "$k. passwd.txt y group.txt son copias de /etc/passwd y /etc/group de otra máquina. ¿En qué grupos"
                      echo "   está $T_USU como miembro SECUNDARIO? Escribilos en secundarios.txt, uno por línea." ;;
            primario) echo "$k. En esos mismos archivos: ¿cuál es el NOMBRE del grupo PRIMARIO de ${USU[T_PRIM_I]}?"
                      echo "   Escribilo en primario.txt" ;;
        esac
        k=$(( k + 1 ))
    done
}

_norm_umask() { local r; r=$(tr -d ' \t\r\n' < "$1" 2>/dev/null); [[ $r =~ ^[0-7]{1,4}$ ]] && printf '%03o' "$(( 8#$r ))"; }

verificar() {
    local t esp r
    for t in "${TAREAS[@]}"; do
        case $t in
            calcular) inciso "nace.txt"
                      [ "$T_CALC_QUE" = arch ] && esp=$(_campo "$T_CALC" 1) || esp=$(_campo "$T_CALC" 2)
                      check_numero "nace.txt tiene los permisos con que nace" nace.txt "$esp" ;;
            inversa)  inciso "umask.txt"
                      if [ ! -f umask.txt ]; then fail "umask.txt tiene la umask" "existe umask.txt" "no existe"
                      else check_eq "umask.txt tiene la umask" "$(_campo "$T_INV" 0)" "$(_norm_umask umask.txt)"; fi ;;
            grupo)    inciso "reporte.txt"
                      check_eq "reporte.txt es del grupo $T_GRUPO" "$T_GRUPO" "$(stat -c %G reporte.txt 2>/dev/null)"
                      r=$(stat -c %A reporte.txt 2>/dev/null)
                      check_eq "el grupo lee y escribe, otros nada" "rw----" "${r:4:6}" ;;
            miembros) inciso "secundarios.txt"; check_conjunto "secundarios.txt tiene los grupos secundarios de $T_USU" secundarios.txt "$(_secundarios_de "$T_USU")" ;;
            primario) inciso "primario.txt"; check_numero "primario.txt tiene el grupo primario de ${USU[T_PRIM_I]}" primario.txt "${GRU[PRIM[T_PRIM_I]]}" ;;
        esac
    done
}

_resolver_impl() {
    local roto=$1 t g
    for t in "${TAREAS[@]}"; do
        case $t in
            calcular) if [ "$roto" = calcular ]; then echo 666 > nace.txt
                      elif [ "$T_CALC_QUE" = arch ]; then ( umask "$(_campo "$T_CALC" 0)"; rm -f .n; touch .n; stat -c %a .n > nace.txt; rm -f .n )
                      else ( umask "$(_campo "$T_CALC" 0)"; rm -rf .n; mkdir .n; stat -c %a .n > nace.txt; rmdir .n ); fi ;;
            inversa)  if [ "$roto" = inversa ]; then echo 777 > umask.txt; else _campo "$T_INV" 0 > umask.txt; fi ;;
            grupo)    if [ "$roto" = grupo ]; then chmod 666 reporte.txt
                      else chgrp "$T_GRUPO" reporte.txt; chmod 660 reporte.txt; fi ;;
            miembros) if [ "$roto" = miembros ]; then grep -c . group.txt > secundarios.txt
                      else grep -E "[:,]$T_USU(,|$)" group.txt | cut -d: -f1 > secundarios.txt; fi ;;
            primario) if [ "$roto" = primario ]; then echo root > primario.txt
                      else g=$(grep "^${USU[T_PRIM_I]}:" passwd.txt | cut -d: -f4); awk -F: -v g="$g" '$3 == g {print $1}' group.txt > primario.txt; fi ;;
        esac
    done
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

pista1() {
    { tiene calcular || tiene inversa; } && echo "¿Qué permisos PIDEN touch y mkdir al crear? La umask, ¿suma, resta o apaga?"
    tiene grupo && echo "Cambiar el grupo de un archivo y darle permisos a ese grupo, ¿es una sola cosa o dos?"
    tiene miembros && echo "En /etc/group, ¿qué campo lista a los miembros secundarios, y cómo están separados?"
    tiene primario && echo "El grupo primario no está en /etc/group como miembro: ¿qué campo de /etc/passwd lo dice, y cómo pasás de un número a un nombre?"
    return 0
}

pista2() {
    echo "Dónde leer:"
    { tiene calcular || tiene inversa; } && echo "  help umask   ·   probalo:  ( umask 027; touch x; mkdir y ); stat -c '%a %n' x y"
    tiene grupo && echo "  man chgrp   ·   man chmod (lección de permisos)"
    { tiene miembros || tiene primario; } && echo "  man 5 group → /member   ·   man 5 passwd → /group ID   (y cut -d: / grep / awk -F:)"
    return 0
}

pista3() {
    echo "De la documentación:"
    echo
    { tiene calcular || tiene inversa; } && help umask 2>/dev/null | head -n 12
    tiene grupo && man_extracto gnuchgrp '^DESCRIPTION' '^OPTIONS|^ *-c' 6
    { tiene miembros || tiene primario; } && man_extracto group.5 '^DESCRIPTION' '^FILES|^SEE ALSO' 22
    { tiene primario; } && man_extracto passwd.5 '^ *.?numerical group ID|group ID' '^ *.?user name or comment' 4
    return 0
}

solucion() {
    echo "Una solución (hay otras):"
    echo
    local t g
    for t in "${TAREAS[@]}"; do
        case $t in
            calcular) echo "  # $( [ "$T_CALC_QUE" = arch ] && echo "touch pide 666" || echo "mkdir pide 777"); la umask $(_campo "$T_CALC" 0) apaga sus bits"
                      echo "  echo $( [ "$T_CALC_QUE" = arch ] && _campo "$T_CALC" 1 || _campo "$T_CALC" 2) > nace.txt" ;;
            inversa)  echo "  echo $(_campo "$T_INV" 0) > umask.txt      # 666 → $(_campo "$T_INV" 1) y 777 → $(_campo "$T_INV" 2)" ;;
            grupo)    echo "  chgrp $T_GRUPO reporte.txt && chmod 660 reporte.txt" ;;
            miembros) echo "  grep -E '[:,]$T_USU(,|\$)' group.txt | cut -d: -f1 > secundarios.txt" ;;
            primario) g=$(grep "^${USU[T_PRIM_I]}:" passwd.txt 2>/dev/null | cut -d: -f4)
                      echo "  grep '^${USU[T_PRIM_I]}:' passwd.txt | cut -d: -f4      # el GID primario: $g"
                      echo "  awk -F: '\$3 == $g {print \$1}' group.txt > primario.txt" ;;
        esac
    done
    echo
    echo "La trampa: el grupo primario NO aparece como miembro en /etc/group; y cambiar el grupo no da permisos."
}

despues() {
    cat <<EOF
- Lo que creás es tuyo y de tu grupo PRIMARIO. chgrp a un grupo tuyo sí; chown a otro usuario, solo root.
- Cambiar el grupo no cambia los permisos: chgrp + chmod g+w son dos pasos.
- umask apaga bits de lo que pide el programa (666 archivos, 777 carpetas). 022 → 644/755, 002 → 664/775,
  027 → 640/750, 077 → 600/700. ( umask 077; cmd ) la cambia solo para un comando.
- /etc/passwd: el campo 4 es el GID del grupo primario. /etc/group: el campo 4 lista los miembros SECUNDARIOS.
  Para saber todos los grupos de alguien hay que mirar los dos (id usuario lo hace por vos en el sistema real).
Para explorar: id usuario, getent group GRUPO, groups usuario, sg, newgrp, umask -S.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué un archivo nuevo nunca nace con x aunque la umask sea 000?
¿Por qué el grupo primario de un usuario no aparece en la lista de miembros de /etc/group?
¿Por qué después de chgrp el grupo todavía no puede escribir el archivo?
¿Por qué podés hacer chgrp a un grupo tuyo pero nunca chown a otro usuario?
EOF
}
