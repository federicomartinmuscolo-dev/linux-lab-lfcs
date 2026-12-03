# Átomo: sudo y sudoers (sudo por grupo, reglas por comando, NOPASSWD, como otro usuario, arreglar
# un archivo roto o mal nombrado, permisos, quitar sudo). Se juega ADENTRO del contenedor lab:
# cada sala lo restaura a su snapshot limpio. Spoiler: contiene la solución.

ATOMO_ID="sudoers"
ATOMO_TITULO="sudo y sudoers con visudo"
ATOMO_ACTO="V"
ATOMO_COMANDOS="visudo sudo gpasswd usermod"
ATOMO_TIEMPO_BASE=480
ATOMO_INSTALAR="(hacé la lección lxd: aula empezar lxd)"
ATOMO_LXD=1

_PERSONAS=(ana bruno carla dario elena fede gabi hugo ines)
_GRUPOS=(soporte guardia redes backup-ops)
# comando que se pide|su ruta completa con argumentos
_CMDS=("reiniciar ssh|/usr/bin/systemctl restart ssh" "leer los logs con journalctl|/usr/bin/journalctl"
       "ver la configuración de red con ip|/usr/sbin/ip" "refrescar el catálogo de apt|/usr/bin/apt update")
_ROTURAS=(coma ruta punto)

_campo() { local IFS='|'; local -a p; read -r -a p <<< "$1"; printf '%s' "${p[$2]}"; }

plan() {
    local -a pool=() p c
    case $NIVEL in
        0) TAREAS=(total) ;;
        1) TAREAS=(regla nopasswd) ;;
        2) TAREAS=(arreglar comootro permisos) ;;
        *) pool=(total regla nopasswd comootro arreglar permisos quitar); tomar pool 3 TAREAS ;;
    esac
    ordenar_tareas total regla nopasswd comootro arreglar permisos quitar
    tomar _PERSONAS 7 p
    T_TOTAL=${p[0]}; T_MIEMBRO=${p[1]}; T_NOPW=${p[2]}; T_OTRO=${p[3]}; T_ROTO=${p[4]}; T_PERM=${p[5]}; T_QUITA=${p[6]}
    elegir "${_GRUPOS[@]}"; T_G=$E
    tomar _CMDS 2 c; T_C1=${c[0]}; T_C2=${c[1]}
    elegir "${_ROTURAS[@]}"; T_ROTURA=$E
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · total $T_TOTAL · %$T_G: $(_campo "$T_C1" 1) · nopasswd $T_NOPW: $(_campo "$T_C2" 1) · roto ($T_ROTURA) de $T_ROTO"
}

generar() {
    lab_restaurar || { echo "no pude restaurar $LAB" >&2; return 1; }
    local u
    en_lab "groupadd $T_G
        for u in $T_TOTAL $T_MIEMBRO $T_NOPW $T_OTRO $T_ROTO $T_PERM $T_QUITA; do useradd -m -s /bin/bash \$u; echo \"\$u:Clave123!\" | chpasswd; done
        usermod -aG $T_G $T_MIEMBRO" >/dev/null 2>&1
    if tiene arreglar; then
        case $T_ROTURA in
            coma)  en_lab "echo '$T_ROTO ALL=(root) /usr/bin/journalctl,' > /etc/sudoers.d/$T_ROTO; chmod 0440 /etc/sudoers.d/$T_ROTO" ;;
            ruta)  en_lab "echo '$T_ROTO ALL=(root) journalctl' > /etc/sudoers.d/$T_ROTO; chmod 0440 /etc/sudoers.d/$T_ROTO" ;;
            punto) en_lab "echo '$T_ROTO ALL=(root) /usr/bin/journalctl' > /etc/sudoers.d/$T_ROTO.conf; chmod 0440 /etc/sudoers.d/$T_ROTO.conf" ;;
        esac >/dev/null 2>&1
    fi
    if tiene permisos; then en_lab "echo '$T_PERM ALL=(root) /usr/bin/journalctl' > /etc/sudoers.d/$T_PERM; chmod 0666 /etc/sudoers.d/$T_PERM" >/dev/null 2>&1; fi
    if tiene quitar; then en_lab "usermod -aG sudo $T_QUITA; echo '$T_QUITA ALL=(root) /usr/bin/journalctl' > /etc/sudoers.d/$T_QUITA; chmod 0440 /etc/sudoers.d/$T_QUITA" >/dev/null 2>&1; fi
    return 0
}

consigna() {
    local t k=1
    echo "Todo esto se hace ADENTRO del contenedor $LAB, como root:  lxc exec $LAB -- bash"
    for t in "${TAREAS[@]}"; do
        case $t in
            total)    echo "$k. Dale a $T_TOTAL sudo completo, de la forma estándar de Ubuntu (sin escribir ninguna regla)." ;;
            regla)    echo "$k. Que el grupo $T_G pueda $(_campo "$T_C1" 0) como root, y nada más (con visudo, en /etc/sudoers.d)." ;;
            nopasswd) echo "$k. Que $T_NOPW pueda $(_campo "$T_C2" 0) como root SIN que sudo le pida la contraseña (solo eso)." ;;
            comootro) echo "$k. Que $T_OTRO pueda correr /usr/bin/whoami como el usuario www-data (no como root)." ;;
            arreglar) echo "$k. A $T_ROTO le escribieron una regla para usar journalctl como root, pero no funciona. Arreglala,"
                      echo "   y que visudo -c no encuentre errores." ;;
            permisos) echo "$k. La regla de $T_PERM en /etc/sudoers.d no hace efecto (sudo la rechaza). Arreglalo sin tocar la regla." ;;
            quitar)   echo "$k. $T_QUITA se fue de la empresa: que no le quede ningún sudo (ni por grupo ni por archivo)." ;;
        esac
        k=$(( k + 1 ))
    done
}

_sl() { en_lab "sudo -l -U $1 2>/dev/null" 2>/dev/null; }

verificar() {
    local t l
    for t in "${TAREAS[@]}"; do
        case $t in
            total)    inciso "$T_TOTAL"
                      if _sl "$T_TOTAL" | grep -q '(ALL : ALL) ALL'; then pass "$T_TOTAL tiene sudo completo"; else fail "$T_TOTAL tiene sudo completo" "(ALL : ALL) ALL" "no lo tiene"; fi
                      check_eq "por el grupo sudo, sin reglas propias" 0 "$(en_lab "grep -rlw $T_TOTAL /etc/sudoers.d 2>/dev/null | wc -l" 2>/dev/null)" ;;
            regla)    inciso "%$T_G"; l=$(_sl "$T_MIEMBRO")
                      if grep -qF "$(_campo "$T_C1" 1)" <<< "$l"; then pass "el grupo $T_G puede lo pedido"; else fail "el grupo $T_G puede lo pedido" "$(_campo "$T_C1" 0), con la ruta completa" "no está en sudo -l de un miembro"; fi
                      if grep -qE '\) (NOPASSWD: )?ALL$' <<< "$l"; then fail "y nada más" "solo ese comando" "puede todo"; else pass "y nada más"; fi ;;
            nopasswd) inciso "$T_NOPW"; l=$(_sl "$T_NOPW")
                      if grep -qF "NOPASSWD: $(_campo "$T_C2" 1)" <<< "$l"; then pass "$T_NOPW puede lo pedido sin contraseña"; else fail "$T_NOPW puede lo pedido sin contraseña" "NOPASSWD: y el comando con ruta completa" "no está"; fi
                      if grep -q 'NOPASSWD: ALL' <<< "$l"; then fail "solo eso sin contraseña" "NOPASSWD solo para ese comando" "NOPASSWD: ALL"; else pass "solo eso sin contraseña"; fi ;;
            comootro) inciso "$T_OTRO"; l=$(_sl "$T_OTRO")
                      if grep -qE '\(www-data\) (NOPASSWD: )?/usr/bin/whoami' <<< "$l"; then pass "$T_OTRO puede whoami como www-data"; else fail "$T_OTRO puede whoami como www-data" "(www-data) /usr/bin/whoami" "no está"; fi
                      if grep -qE '\((root|ALL)( : ALL)?\)' <<< "$l"; then fail "y no como root" "solo como www-data" "también como root"; else pass "y no como root"; fi ;;
            arreglar) inciso "la regla de $T_ROTO"
                      if en_lab 'visudo -c >/dev/null 2>&1' 2>/dev/null; then pass "visudo -c no encuentra errores"; else fail "visudo -c no encuentra errores" "parsed OK" "hay errores"; fi
                      if _sl "$T_ROTO" | grep -qF '/usr/bin/journalctl'; then pass "$T_ROTO puede usar journalctl como root"; else fail "$T_ROTO puede usar journalctl como root" "su regla funcionando" "sudo no la aplica"; fi ;;
            permisos) inciso "la regla de $T_PERM"
                      if _sl "$T_PERM" | grep -qF '/usr/bin/journalctl'; then pass "la regla de $T_PERM hace efecto"; else fail "la regla de $T_PERM hace efecto" "sudo la aplica" "la sigue rechazando"; fi
                      check_eq "el archivo quedó en 440" 440 "$(en_lab "stat -c %a /etc/sudoers.d/$T_PERM" 2>/dev/null)" ;;
            quitar)   inciso "$T_QUITA"
                      if _sl "$T_QUITA" | grep -q 'not allowed'; then pass "$T_QUITA ya no puede usar sudo"; else fail "$T_QUITA ya no puede usar sudo" "not allowed to run sudo" "todavía puede algo"; fi ;;
        esac
    done
}

_resolver_impl() {
    local roto=$1 t c=""
    for t in "${TAREAS[@]}"; do
        case $t in
            total)    [ "$roto" = total ] && c+="echo '$T_TOTAL ALL=(ALL:ALL) ALL' > /etc/sudoers.d/$T_TOTAL; chmod 0440 /etc/sudoers.d/$T_TOTAL;" || c+="usermod -aG sudo $T_TOTAL;" ;;
            regla)    [ "$roto" = regla ] && c+="echo '%$T_G ALL=(ALL) ALL' > /etc/sudoers.d/$T_G;" || c+="echo '%$T_G ALL=(root) $(_campo "$T_C1" 1)' > /etc/sudoers.d/$T_G;"
                      c+="chmod 0440 /etc/sudoers.d/$T_G;" ;;
            nopasswd) [ "$roto" = nopasswd ] && c+="echo '$T_NOPW ALL=(root) NOPASSWD: ALL' > /etc/sudoers.d/$T_NOPW;" || c+="echo '$T_NOPW ALL=(root) NOPASSWD: $(_campo "$T_C2" 1)' > /etc/sudoers.d/$T_NOPW;"
                      c+="chmod 0440 /etc/sudoers.d/$T_NOPW;" ;;
            comootro) [ "$roto" = comootro ] && c+="echo '$T_OTRO ALL=(ALL) /usr/bin/whoami' > /etc/sudoers.d/$T_OTRO;" || c+="echo '$T_OTRO ALL=(www-data) /usr/bin/whoami' > /etc/sudoers.d/$T_OTRO;"
                      c+="chmod 0440 /etc/sudoers.d/$T_OTRO;" ;;
            arreglar) if [ "$roto" = arreglar ]; then c+="true;"
                      else c+="rm -f /etc/sudoers.d/$T_ROTO /etc/sudoers.d/$T_ROTO.conf; echo '$T_ROTO ALL=(root) /usr/bin/journalctl' > /etc/sudoers.d/$T_ROTO; chmod 0440 /etc/sudoers.d/$T_ROTO;"; fi ;;
            permisos) [ "$roto" = permisos ] && c+="chmod 0644 /etc/sudoers.d/$T_PERM;" || c+="chmod 0440 /etc/sudoers.d/$T_PERM;" ;;
            quitar)   [ "$roto" = quitar ] && c+="gpasswd -d $T_QUITA sudo;" || c+="gpasswd -d $T_QUITA sudo; rm -f /etc/sudoers.d/$T_QUITA;" ;;
        esac
    done
    en_lab "$c" >/dev/null 2>&1
    return 0
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

pista1() {
    echo "sudo lee /etc/sudoers y /etc/sudoers.d/: sudo -l -U USUARIO te dice qué le quedó a cada uno."
    tiene total && echo "¿Ubuntu ya trae una regla que da todo a un grupo? ¿Cuál?"
    { tiene regla || tiene nopasswd || tiene comootro; } && echo "Una regla tiene cuatro partes: quién, dónde, como quién y qué. ¿Cómo se escribe el qué?"
    tiene nopasswd && echo "¿Qué etiqueta, puesta antes del comando, hace que no pida contraseña?"
    tiene comootro && echo "¿Cuál de las cuatro partes dice COMO quién se corre?"
    tiene arreglar && echo "¿Qué dice visudo -c? Y si no dice nada, ¿sudo lee todos los nombres de archivo de sudoers.d?"
    tiene permisos && echo "¿Qué permisos acepta sudo para sus archivos? ¿Y si cualquiera puede escribirlo?"
    tiene quitar && echo "¿De dónde le puede venir sudo a alguien? Revisá todas las fuentes."
    return 0
}

pista2() {
    echo "Dónde leer (adentro de lab):"
    { tiene regla || tiene nopasswd || tiene comootro || tiene total; } && echo "  man sudoers → /User specification   /NOPASSWD   /Runas_Spec"
    tiene arreglar && echo "  man visudo → /-c, --check   ·   man sudoers → /includedir   (qué nombres se ignoran)"
    tiene permisos && echo "  man sudo → /SECURITY NOTES   ·   man sudoers → /0440"
    tiene quitar && echo "  man gpasswd → /-d   ·   grep -r USUARIO /etc/sudoers /etc/sudoers.d"
    return 0
}

pista3() {
    echo "Del manual (man sudoers):"
    echo
    { tiene regla || tiene nopasswd || tiene comootro || tiene total || tiene quitar; } && man_extracto sudoers '^ +User specification' '^ +Runas_Spec|^ +Option_Spec' 18
    tiene nopasswd && man_extracto sudoers '^ +NOPASSWD and PASSWD' '^ +NOEXEC and EXEC' 10
    { tiene arreglar || tiene permisos; } && man_extracto sudoers 'includedir' 'Other special characters|^ +Other special' 22
    tiene arreglar && man_opcion visudo -c 6
    return 0
}

solucion() {
    echo "Una solución (hay otras), adentro de $LAB como root:"
    echo
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            total)    echo "  usermod -aG sudo $T_TOTAL" ;;
            regla)    echo "  visudo -f /etc/sudoers.d/$T_G      →  %$T_G ALL=(root) $(_campo "$T_C1" 1)" ;;
            nopasswd) echo "  visudo -f /etc/sudoers.d/$T_NOPW    →  $T_NOPW ALL=(root) NOPASSWD: $(_campo "$T_C2" 1)" ;;
            comootro) echo "  visudo -f /etc/sudoers.d/$T_OTRO    →  $T_OTRO ALL=(www-data) /usr/bin/whoami" ;;
            arreglar) case $T_ROTURA in
                          coma)  echo "  visudo -f /etc/sudoers.d/$T_ROTO    # una coma de más al final" ;;
                          ruta)  echo "  visudo -f /etc/sudoers.d/$T_ROTO    # journalctl sin ruta: /usr/bin/journalctl" ;;
                          punto) echo "  mv /etc/sudoers.d/$T_ROTO.conf /etc/sudoers.d/$T_ROTO    # con punto en el nombre, sudo lo ignora" ;;
                      esac
                      echo "  visudo -c" ;;
            permisos) echo "  chmod 0440 /etc/sudoers.d/$T_PERM     # 0666: cualquiera podía escribirlo, y sudo lo rechaza" ;;
            quitar)   echo "  gpasswd -d $T_QUITA sudo && rm /etc/sudoers.d/$T_QUITA" ;;
        esac
    done
    echo
    echo "La trampa: rutas completas; sudoers.d sin punto y en 0440; -G sin -a; sudo puede venir del grupo Y de un archivo."
}

despues() {
    cat <<EOF
- Regla: QUIÉN DÓNDE=(COMO) [NOPASSWD:] /ruta/completa [args] · %grupo · Cmnd_Alias / User_Alias.
- Ubuntu: %sudo ALL=(ALL:ALL) ALL → usermod -aG sudo USR. Lo tuyo, en /etc/sudoers.d/ (0440, sin punto).
- visudo -f ARCHIVO para editar, visudo -c para revisar todo. Un error: la línea se ignora (o sudo se rompe).
- sudo -l -U USR para mirar. Ubuntu 26.04 usa sudo-rs; el clásico es sudo.ws.
- Darle sudo sobre vim, less, find o python es darle una shell de root.
Para explorar: Defaults timestamp_timeout, sudo -u, sudoedit, journalctl _COMM=sudo.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué los comandos de una regla van con la ruta completa?
¿Por qué se edita con visudo y no con nano?
¿Por qué sudo ignora un archivo de sudoers.d que se llama algo.conf, o uno que cualquiera puede escribir?
¿Por qué dar sudo sobre vim equivale a dar sudo sobre todo?
EOF
}
