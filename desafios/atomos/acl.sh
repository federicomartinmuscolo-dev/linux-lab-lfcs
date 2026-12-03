# Átomo: ACL (entradas de usuario y grupo, la máscara, ACL por defecto, sacar, restaurar). Spoiler: contiene la solución.

ATOMO_ID="acl"
ATOMO_TITULO="ACL: permisos para alguien más"
ATOMO_ACTO="III"
ATOMO_COMANDOS="getfacl setfacl"
ATOMO_TIEMPO_BASE=420
ATOMO_REQUIERE="setfacl getfacl"
ATOMO_INSTALAR="sudo apt install acl"

# entrada|máscara|efectivo  (siempre recortado: la trampa es contestar la entrada)
_LEER=("rwx|r--|r--" "rw-|r--|r--" "rwx|r-x|r-x" "rw-|r-x|r--" "rwx|rw-|rw-" "r-x|r--|r--" "rw-|---|---" "rwx|--x|--x")
_PERM=("r--|leer" "rw-|leer y escribir")

_campo() { local IFS='|'; local -a p; read -r -a p <<< "$1"; printf '%s' "${p[$2]}"; }

plan() {
    local -a pool=()
    case $NIVEL in
        0) TAREAS=(usuario) ;;
        1) TAREAS=(leer usuario) ;;
        2) TAREAS=(mascara defecto sacar) ;;
        *) pool=(leer usuario grupo sacar restaurar); tomar pool 2 TAREAS
           elegir mascara defecto; TAREAS+=("$E") ;;
    esac
    ordenar_tareas leer usuario grupo mascara defecto sacar restaurar
    elegir nobody daemon; T_USR=$E
    elegir users adm; T_GRP=$E
    elegir "${_LEER[@]}"; T_LEER=$E
    elegir "${_PERM[@]}"; T_PERM=$E
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · usuario $T_USR · grupo $T_GRP · leer $T_LEER · permiso $(_campo "$T_PERM" 0)"
}

# _efectivo ARCHIVO PREFIJO → permisos efectivos de la entrada (con #effective si lo hay)
_efectivo() {
    getfacl -p --omit-header "$1" 2>/dev/null | awk -v pre="$2" '
        index($0, pre) == 1 { if (match($0, /effective:.../)) print substr($0, RSTART + 10, 3); else print substr($1, length(pre) + 1, 3); exit }'
}
_entrada() { getfacl -p --omit-header "$1" 2>/dev/null | awk -v pre="$2" 'index($0, pre) == 1 { print substr($1, length(pre) + 1, 3); exit }'; }
_base() { getfacl -p --omit-header "$1" 2>/dev/null | grep -E '^(user|group|other)::' | cut -c1-12 | tr '\n' ' '; }
# rw / rw- / -w- → rw-
_letras() { local s=$1 o=""; [[ $s == *r* ]] && o+=r || o+=-; [[ $s == *w* ]] && o+=w || o+=-; [[ $s == *x* ]] && o+=x || o+=-; printf '%s' "$o"; }

generar() {
    printf 'nadie sabe qué hay acá\n' > misterio.txt; chmod 640 misterio.txt
    setfacl -m "u:$T_USR:$(_campo "$T_LEER" 0)" misterio.txt; setfacl -m "m::$(_campo "$T_LEER" 1)" misterio.txt
    printf 'informe trimestral\n' > informe.txt; chmod 640 informe.txt
    mkdir -p datos/sub; printf 'uno\n' > datos/a.txt; printf 'dos\n' > datos/sub/b.txt
    chmod 640 datos/a.txt datos/sub/b.txt; chmod 750 datos datos/sub
    printf 'pedidos\n' > roto.txt; chmod 640 roto.txt; setfacl -m "u:$T_USR:rw" roto.txt; chmod g-w roto.txt
    mkdir -p equipo; chmod 750 equipo
    printf 'archivo viejo\n' > viejo.txt; chmod 640 viejo.txt; setfacl -m "u:$T_USR:r,g:$T_GRP:rw" viejo.txt
    mkdir -p proyecto/src; printf 'x\n' > proyecto/leame.txt; printf 'y\n' > proyecto/src/main.c
    setfacl -m "g:$T_GRP:rwx" proyecto proyecto/src; setfacl -m "u:$T_USR:r" proyecto/leame.txt
    getfacl -R proyecto > acl-respaldo.txt 2>/dev/null
    setfacl -R -b proyecto
    return 0
}

consigna() {
    local t k=1
    for t in "${TAREAS[@]}"; do
        case $t in
            leer)      echo "$k. ¿Qué puede hacer REALMENTE el usuario $T_USR con misterio.txt? Escribí sus permisos efectivos en"
                       echo "   efectivo.txt, como en ls (rwx, r-x, r--, ---…)." ;;
            usuario)   echo "$k. El usuario $T_USR tiene que poder $(_campo "$T_PERM" 1) informe.txt. Sin cambiar el dueño, el grupo"
                       echo "   ni los permisos de siempre (y sin darles nada a 'otros')." ;;
            grupo)     echo "$k. El grupo $T_GRP tiene que poder leer todo lo que hay en datos/ y entrar a todas sus carpetas,"
                       echo "   sin cambiar el grupo de nada y sin darle ejecución a los archivos." ;;
            mascara)   echo "$k. roto.txt ya tiene una entrada que deja escribir a $T_USR, pero $T_USR no puede. Arreglalo sin"
                       echo "   darles nada a 'otros'." ;;
            defecto)   echo "$k. equipo/ es una carpeta para el grupo $T_GRP: que pueda usarla con todo (rwx) desde ya, y que lo"
                       echo "   que se cree adentro de ahora en más también le dé rwx, sin arreglarlo a mano." ;;
            sacar)     echo "$k. viejo.txt: $T_USR ya no tiene que tener ningún acceso especial; lo de $T_GRP se queda como está." ;;
            restaurar) echo "$k. Alguien borró las ACL de proyecto/. Por suerte hay un respaldo en acl-respaldo.txt: dejalas"
                       echo "   como estaban." ;;
        esac
        k=$(( k + 1 ))
    done
}

verificar() {
    local t base="user::rw- group::r-- other::--- "
    for t in "${TAREAS[@]}"; do
        case $t in
            leer)      inciso "efectivo.txt"
                       if [ ! -f efectivo.txt ]; then fail "efectivo.txt tiene los permisos efectivos" "existe efectivo.txt" "no existe"
                       else check_eq "efectivo.txt tiene los permisos efectivos" "$(_campo "$T_LEER" 2)" "$(_letras "$(tr -d ' \t\r\n' < efectivo.txt)")"; fi ;;
            usuario)   inciso "informe.txt"
                       check_eq "$T_USR puede (efectivamente) lo pedido" "$(_campo "$T_PERM" 0)" "$(_efectivo informe.txt "user:$T_USR:")"
                       check_eq "los permisos de siempre no cambiaron" "$base" "$(_base informe.txt)"
                       check_eq "dueño y grupo no cambiaron" "$(id -un):$(id -gn)" "$(stat -c %U:%G informe.txt 2>/dev/null)" ;;
            grupo)     inciso "datos/"
                       local f mal=0 tot=0
                       for f in datos datos/sub; do tot=$((tot+1)); [ "$(_efectivo "$f" "group:$T_GRP:")" = r-x ] || mal=$((mal+1)); done
                       for f in datos/a.txt datos/sub/b.txt; do tot=$((tot+1)); [ "$(_efectivo "$f" "group:$T_GRP:")" = r-- ] || mal=$((mal+1)); done
                       check_eq "todo datos/ quedó bien para $T_GRP (carpetas r-x, archivos r--)" "0 de $tot mal" "$mal de $tot mal"
                       check_eq "el grupo de datos/ no cambió" "$(id -gn)" "$(stat -c %G datos 2>/dev/null)" ;;
            mascara)   inciso "roto.txt"
                       check_eq "$T_USR puede escribir roto.txt (efectivo)" rw- "$(_efectivo roto.txt "user:$T_USR:")"
                       check_eq "'otros' sigue sin nada" "other::---" "$(getfacl -p --omit-header roto.txt 2>/dev/null | grep '^other::')" ;;
            defecto)   inciso "equipo/"
                       check_eq "$T_GRP puede usar equipo/ ya mismo (efectivo)" rwx "$(_efectivo equipo "group:$T_GRP:")"
                       check_eq "lo que se cree adentro le va a dar rwx a $T_GRP" rwx "$(_efectivo equipo "default:group:$T_GRP:")" ;;
            sacar)     inciso "viejo.txt"
                       check_eq "$T_USR no tiene entrada en viejo.txt" "" "$(_entrada viejo.txt "user:$T_USR:")"
                       check_eq "la entrada de $T_GRP sigue igual" rw- "$(_entrada viejo.txt "group:$T_GRP:")" ;;
            restaurar) inciso "proyecto/"
                       local ok=0
                       [ "$(_entrada proyecto "group:$T_GRP:")" = rwx ] && ok=$((ok+1))
                       [ "$(_entrada proyecto/src "group:$T_GRP:")" = rwx ] && ok=$((ok+1))
                       [ "$(_entrada proyecto/leame.txt "user:$T_USR:")" = r-- ] && ok=$((ok+1))
                       check_eq "las ACL de proyecto/ volvieron (entradas en su lugar)" "3 de 3" "$ok de 3" ;;
        esac
    done
}

_resolver_impl() {
    local roto=$1 t
    for t in "${TAREAS[@]}"; do
        case $t in
            leer)      if [ "$roto" = leer ]; then _campo "$T_LEER" 0 > efectivo.txt; else _campo "$T_LEER" 2 > efectivo.txt; fi ;;
            usuario)   if [ "$roto" = usuario ]; then chmod "o+$(_campo "$T_PERM" 0 | tr -d -)" informe.txt
                       else setfacl -m "u:$T_USR:$(_campo "$T_PERM" 0)" informe.txt; fi ;;
            grupo)     if [ "$roto" = grupo ]; then setfacl -m "g:$T_GRP:rX" datos; else setfacl -R -m "g:$T_GRP:rX" datos; fi ;;
            mascara)   if [ "$roto" = mascara ]; then setfacl -n -m "u:$T_USR:rw" roto.txt; else setfacl -m m::rw roto.txt; fi ;;
            defecto)   setfacl -d -m "g:$T_GRP:rwx" equipo
                       [ "$roto" = defecto ] || setfacl -m "g:$T_GRP:rwx" equipo ;;
            sacar)     if [ "$roto" = sacar ]; then setfacl -b viejo.txt; else setfacl -x "u:$T_USR" viejo.txt; fi ;;
            restaurar) if [ "$roto" = restaurar ]; then setfacl -m "g:$T_GRP:rwx" proyecto; else setfacl --restore=acl-respaldo.txt; fi ;;
        esac
    done
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

pista1() {
    echo "Los rwx de siempre describen a tres: el dueño, un grupo y los demás. Una ACL agrega entradas para alguien más."
    tiene leer && echo "Una entrada dice qué tiene alguien, pero ¿hay algo que pueda recortar lo que dice?"
    tiene usuario && echo "¿Cómo le das algo a UN usuario que no es el dueño ni está en el grupo, sin abrirlo a todos?"
    tiene grupo && echo "¿Cómo aplicás algo a una carpeta y a todo lo de adentro? ¿Y cómo das 'entrar' a las carpetas sin dar 'ejecutar' a los archivos?"
    tiene mascara && echo "Si la entrada está y no funciona, ¿qué la está limitando? ¿Qué cambió un chmod sobre ese archivo?"
    tiene defecto && echo "¿Qué ACL se aplica a la carpeta misma, y cuál a lo que se crea adentro? ¿Hacen falta las dos?"
    tiene sacar && echo "¿Querés borrar TODA la ACL o una sola entrada?"
    tiene restaurar && echo "El respaldo es la salida de un comando que ya conocés. ¿El otro comando sabe leerla de vuelta?"
    return 0
}

pista2() {
    echo "Dónde leer:"
    echo "  man setfacl → /ACL ENTRIES   y   /-m   (cómo se escribe u:USUARIO:PERMISOS)"
    tiene leer && echo "  man getfacl → /effective   ·   man 5 acl → /ACCESS CHECK ALGORITHM"
    tiene mascara && echo "  man 5 acl → /ACCESS CHECK ALGORITHM   (la máscara)   ·   man setfacl → /-n"
    tiene grupo && echo "  man setfacl → /-R   y   /ACL ENTRIES  (la X mayúscula)"
    tiene defecto && echo "  man setfacl → /-d, --default   ·   man 5 acl → /OBJECT CREATION"
    tiene sacar && echo "  man setfacl → /-x   y   /-b"
    tiene restaurar && echo "  man setfacl → /--restore"
    return 0
}

pista3() {
    echo "Del manual (man setfacl y man 5 acl):"
    echo
    man_extracto setfacl '^ +ACL ENTRIES' '^ +AUTOMATICALLY' 22
    { tiene leer || tiene mascara; } && man_extracto acl.5 '^ACCESS CHECK ALGORITHM' '^ACL TEXT FORMS' 30
    tiene defecto && man_opcion setfacl -d
    tiene sacar && { man_opcion setfacl -x; man_opcion setfacl -b; }
    tiene restaurar && man_opcion setfacl --restore
    tiene grupo && man_opcion setfacl -R
    return 0
}

solucion() {
    echo "Una solución (hay otras):"
    echo
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            leer)      echo "  getfacl misterio.txt   # user:$T_USR:$(_campo "$T_LEER" 0)  #effective:$(_campo "$T_LEER" 2)  (la máscara recorta)"
                       echo "  echo $(_campo "$T_LEER" 2) > efectivo.txt" ;;
            usuario)   echo "  setfacl -m u:$T_USR:$(_campo "$T_PERM" 0 | tr -d -) informe.txt" ;;
            grupo)     echo "  setfacl -R -m g:$T_GRP:rX datos      # X: x solo a las carpetas" ;;
            mascara)   echo "  setfacl -m m::rw roto.txt          # (o chmod g+w: con ACL, la columna del grupo es la máscara)" ;;
            defecto)   echo "  setfacl -m g:$T_GRP:rwx equipo && setfacl -d -m g:$T_GRP:rwx equipo" ;;
            sacar)     echo "  setfacl -x u:$T_USR viejo.txt        # -x sin permisos; -b borraría también la de $T_GRP" ;;
            restaurar) echo "  setfacl --restore=acl-respaldo.txt   # parado donde se hizo el respaldo" ;;
        esac
    done
    echo
    echo "La trampa: la máscara recorta las entradas del medio (y chmod g la mueve); la ACL por defecto no se aplica a la carpeta misma."
}

despues() {
    cat <<EOF
- La ACL agrega entradas u:USUARIO:rwx y g:GRUPO:rwx a los tres de siempre. ls -l lo avisa con un +.
- La máscara (m::) es el tope de las entradas del medio (usuarios y grupos con nombre, y group::). getfacl
  marca #effective cuando recorta. Con ACL, chmod g cambia la máscara, no group::.
- setfacl -m agrega o cambia (y recalcula la máscara, salvo -n) · -x saca una (sin permisos) · -b saca todas.
- -d: ACL por defecto, la heredan los que se crean adentro; no se aplica a la carpeta misma. -R: recursivo.
  rX: la X da x solo a las carpetas (y a lo que ya era ejecutable).
- cp pierde la ACL (cp -a la conserva; tar necesita --acls). Respaldo: getfacl -R d > r.txt · setfacl --restore=r.txt
Para explorar: getfacl -s -R, setfacl -k, setfacl --set, man 5 acl.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué una entrada de ACL con rw- puede terminar valiendo solo r--?
¿Por qué después de un chmod g-w cambia lo que pueden los usuarios con entrada en la ACL?
¿Por qué la ACL por defecto de una carpeta no alcanza para que el grupo pueda entrar a ella?
¿Qué diferencia hay entre setfacl -x y setfacl -b?
EOF
}
