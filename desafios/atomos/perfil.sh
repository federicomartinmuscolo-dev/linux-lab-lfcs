# Átomo: AppArmor en tu VM. Escribir y cargar un perfil para un programa de práctica (que lea unos
# archivos y otros no), dejarlo en complain, o desactivar del todo un perfil viejo. Cada sala empieza con
# apparmor_limpiar (solo toca lo practica*). Spoiler: contiene la solución.

ATOMO_ID="perfil"
ATOMO_TITULO="perfil: una jaula de AppArmor a medida"
ATOMO_ACTO="IX"
ATOMO_COMANDOS="apparmor_parser aa-status aa-complain aa-enforce aa-disable"
ATOMO_TIEMPO_BASE=480
ATOMO_REQUIERE="aa-status apparmor_parser aa-complain aa-enforce aa-disable"
ATOMO_INSTALAR="sudo apt install apparmor-utils"
ATOMO_SUDO=1

_PROGS=(practica-visor practica-informe practica-copista)
_ARCHIVOS=(ventas.txt clientes.txt claves.txt notas.txt sueldos.txt)

plan() {
    case $NIVEL in
        0|1) TAREAS=(perfil) ;;
        2) TAREAS=(perfil complain) ;;
        *) TAREAS=(perfil desactivar) ;;
    esac
    ordenar_tareas perfil complain desactivar
    elegir "${_PROGS[@]}"; T_PROG=$E
    T_DIR=/srv/practica-aa-${T_PROG#practica-}
    local -a _tres=(); tomar _ARCHIVOS 3 _tres
    if [ "$NIVEL" -ge 1 ]; then T_SI=("${_tres[0]}" "${_tres[1]}"); T_NO=("${_tres[2]}")
    else T_SI=("${_tres[0]}"); T_NO=("${_tres[1]}" "${_tres[2]}"); fi
    T_VIEJO=practica-viejo
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · $T_PROG lee ${T_SI[*]} (no ${T_NO[*]}) en $T_DIR"
}

generar() {
    apparmor_limpiar >/dev/null 2>&1 || { echo "no pude limpiar lo de AppArmor (¿sudo?)" >&2; return 1; }
    apparmor_programa "$T_PROG" >/dev/null 2>&1 || return 1
    apparmor_archivos "$T_DIR" "${T_SI[@]}" "${T_NO[@]}" >/dev/null 2>&1
    if tiene desactivar; then
        apparmor_programa "$T_VIEJO" >/dev/null 2>&1
        apparmor_perfil "$T_VIEJO" "$T_DIR/** r" | sudo tee "/etc/apparmor.d/$T_VIEJO" >/dev/null
        sudo apparmor_parser -r "/etc/apparmor.d/$T_VIEJO" >/dev/null 2>&1
    fi
    return 0
}

consigna() {
    local t k=1 si
    si=$(printf '%s, ' "${T_SI[@]}"); si=${si%, }
    echo "En tu VM, con sudo. El programa /usr/local/bin/$T_PROG ARCHIVO muestra un archivo; en $T_DIR hay"
    echo "$(( ${#T_SI[@]} + ${#T_NO[@]} )) archivos que cualquiera puede leer."
    for t in "${TAREAS[@]}"; do
        case $t in
            perfil)     if tiene complain; then
                            echo "$k. Un perfil de AppArmor, /etc/apparmor.d/$T_PROG, que le permita leer $si y ningún otro"
                            echo "   archivo de $T_DIR. Cargado."
                        else
                            echo "$k. $T_PROG puede leer $si y ningún otro archivo de $T_DIR, aunque lo corra root."
                            echo "   Con un perfil de AppArmor en /etc/apparmor.d/$T_PROG, cargado en el kernel."
                        fi ;;
            complain)   echo "$k. Ese perfil todavía está a prueba: que no bloquee nada, pero que anote lo que bloquearía." ;;
            desactivar) echo "$k. Hay un perfil viejo, $T_VIEJO: que salga del kernel y no se cargue al arrancar (sin borrarlo)." ;;
        esac
        k=$(( k + 1 ))
    done
}

_leer() { "/usr/local/bin/$T_PROG" "$T_DIR/$1" 2>/dev/null; }

verificar() {
    local t f n
    for t in "${TAREAS[@]}"; do
        case $t in
            perfil)     inciso "el perfil de $T_PROG"
                        if [ -f "/etc/apparmor.d/$T_PROG" ]; then pass "está en /etc/apparmor.d"; else fail "está en /etc/apparmor.d" "/etc/apparmor.d/$T_PROG" "no está"; fi
                        if tiene complain; then
                            case $(aa_modo "$T_PROG") in complain|enforce) pass "cargado en el kernel" ;; *) fail "cargado en el kernel" "en sudo aa-status" "no está cargado" ;; esac
                            n=0; for f in "${T_SI[@]}"; do grep -qE "^[^#]*$T_DIR/$f +r" "/etc/apparmor.d/$T_PROG" 2>/dev/null && n=$((n+1)); done
                            check_eq "permite leer los archivos pedidos (reglas RUTA r)" "${#T_SI[@]}" "$n"
                            n=0; for f in "${T_NO[@]}"; do grep -qE "^[^#]*$T_DIR/($f|\*\*?)( |,)" "/etc/apparmor.d/$T_PROG" 2>/dev/null && n=$((n+1)); done
                            check_eq "y ninguno de los otros" 0 "$n"
                        else
                            check_eq "cargado, en modo enforce" enforce "$(aa_modo "$T_PROG")"
                            n=0; for f in "${T_SI[@]}"; do [ -n "$(_leer "$f")" ] && n=$((n+1)); done
                            check_eq "archivos pedidos que lee" "${#T_SI[@]}" "$n"
                            n=0; for f in "${T_NO[@]}"; do [ -n "$(_leer "$f")" ] && n=$((n+1)); done
                            check_eq "otros archivos que lee" 0 "$n"
                        fi ;;
            complain)   inciso "a prueba"
                        check_eq "en modo complain" complain "$(aa_modo "$T_PROG")"
                        n=0; for f in "${T_SI[@]}" "${T_NO[@]}"; do [ -n "$(_leer "$f")" ] && n=$((n+1)); done
                        check_eq "no bloquea: lee todos los archivos" "$(( ${#T_SI[@]} + ${#T_NO[@]} ))" "$n" ;;
            desactivar) inciso "el perfil viejo"
                        if [ -f "/etc/apparmor.d/$T_VIEJO" ]; then pass "el archivo sigue"; else fail "el archivo sigue" "/etc/apparmor.d/$T_VIEJO" "no está"; fi
                        check_eq "fuera del kernel" "" "$(aa_modo "$T_VIEJO")"
                        if [ -e "/etc/apparmor.d/disable/$T_VIEJO" ]; then pass "y no se carga al arrancar"; else fail "y no se carga al arrancar" "anotado para que no se cargue" "no está anotado"; fi ;;
        esac
    done
}

_resolver_impl() {
    local roto=$1 f
    local -a reglas=()
    for f in "${T_SI[@]}"; do reglas+=("$T_DIR/$f r"); done
    {
        apparmor_perfil "$T_PROG" "${reglas[@]}" | sudo tee "/etc/apparmor.d/$T_PROG"
        if [ "$roto" != perfil ]; then
            if tiene complain && [ "$roto" != complain ]; then sudo aa-complain "/etc/apparmor.d/$T_PROG"
            else sudo apparmor_parser -r "/etc/apparmor.d/$T_PROG"; fi
        fi
        if tiene desactivar; then
            if [ "$roto" = desactivar ]; then sudo apparmor_parser -R "/etc/apparmor.d/$T_VIEJO"
            else sudo aa-disable "/etc/apparmor.d/$T_VIEJO"; fi
        fi
    } >/dev/null 2>&1
    return 0
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

pista1() {
    echo "¿Dónde viven los perfiles, y qué hace falta para que el kernel los use?"
    echo "¿Cómo se llama un perfil para un programa, y qué permiso necesita sobre un archivo para leerlo?"
    tiene complain && echo "¿Qué modo deja hacer todo pero anota? ¿Qué herramienta pasa un perfil a ese modo?"
    tiene desactivar && echo "Sacarlo del kernel no alcanza: ¿qué lo frena en el próximo arranque?"
    return 0
}

pista2() {
    echo "Dónde leer:"
    echo "  man apparmor.d → /Access Modes   ·   un perfil chico de ejemplo: /etc/apparmor.d/dig"
    echo "  man apparmor_parser → /--replace   ·   sudo aa-status   ·   sudo journalctl -k | grep $T_PROG"
    tiene complain && echo "  man aa-complain"
    tiene desactivar && echo "  man aa-disable   ·   ls -l /etc/apparmor.d/disable"
    return 0
}

pista3() {
    echo "Del manual (man apparmor.d):"
    echo
    man_extracto apparmor.d '^ +r +- read' '^ +[a-z]+ +- ' 4
    man_extracto apparmor.d '^ +ix +- ' '^ +[a-zA-Z]+ +- ' 4
    echo
    echo "Del manual (man apparmor_parser):"
    echo
    man_opcion apparmor_parser -r
    tiene complain && { echo; man_extracto aa-complain '^DESCRIPTION' '^[A-Z]' 6; }
    tiene desactivar && { echo; man_extracto aa-disable '^DESCRIPTION' '^[A-Z]' 6; }
    return 0
}

solucion() {
    local f
    local -a reglas=()
    for f in "${T_SI[@]}"; do reglas+=("$T_DIR/$f r"); done
    echo "Una solución (hay otras), en tu VM, con sudo nano o con tee:"
    echo
    echo "  /etc/apparmor.d/$T_PROG:"
    apparmor_perfil "$T_PROG" "${reglas[@]}" | sed 's/^/    /'
    echo
    if tiene complain; then echo "  sudo aa-complain /etc/apparmor.d/$T_PROG"
    else echo "  sudo apparmor_parser -r /etc/apparmor.d/$T_PROG     (o sudo aa-enforce)"; fi
    tiene desactivar && echo "  sudo aa-disable /etc/apparmor.d/$T_VIEJO"
    echo
    echo "La trampa: escribir el perfil y no cargarlo; /bin/bash en vez de /usr/bin/bash (AppArmor usa la"
    echo "ruta real); un comodín ($T_DIR/*) que deja leer de más; y apparmor_parser -R sin aa-disable vuelve al arrancar."
}

despues() {
    cat <<EOF
- Perfil: /etc/apparmor.d/NOMBRE · profile NOMBRE /ruta/real { include <abstractions/base>  RUTA r, }
- apparmor_parser -r (cargar o reemplazar) · -R (sacar) · aa-status · journalctl -k: DENIED o ALLOWED.
- aa-enforce · aa-complain (prueba) · aa-disable (enlace en disable/, no carga al arrancar).
Para explorar: aa-genprof y aa-logprof (armar un perfil mirando lo que hace el programa), los comodines
* y **, /etc/apparmor.d/local para agregar reglas sin tocar un perfil del sistema, y ps -Z.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué un archivo legible por todos puede no ser legible para un programa?
¿Para qué sirve complain antes de pasar un perfil a enforce?
¿Qué diferencia hay entre apparmor_parser -R y aa-disable?
¿Por qué el perfil nombra /usr/bin/bash y no /bin/bash?
EOF
}
