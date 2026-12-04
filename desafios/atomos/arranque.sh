# Átomo: el arranque de tu VM (un módulo que carga al arrancar con una opción, un módulo bloqueado del
# todo, el menú de GRUB y un parámetro del kernel sin pisar los demás). Se juega en tu VM, con sudo:
# todo va en archivos practica-*, y cada sala empieza borrándolos (arranque_limpiar).
# Spoiler: contiene la solución.

ATOMO_ID="arranque"
ATOMO_TITULO="arranque: módulos del kernel y GRUB, que duren"
ATOMO_ACTO="VIII"
ATOMO_COMANDOS="modprobe lsmod modinfo update-grub"
ATOMO_TIEMPO_BASE=480
ATOMO_REQUIERE="modprobe update-grub"
ATOMO_INSTALAR="(vienen con Ubuntu: kmod y grub2-common)"
ATOMO_SUDO=1

_NOMBRES=(lab red curso)

plan() {
    case $NIVEL in
        0) TAREAS=(modulo) ;;
        1) TAREAS=(modulo bloquear) ;;
        2) TAREAS=(menu param) ;;
        *) rnd 2
           if [ "$R" = 0 ]; then TAREAS=(modulo bloquear param); else TAREAS=(bloquear menu param); fi ;;
    esac
    ordenar_tareas modulo bloquear menu param
    elegir "${_NOMBRES[@]}"; T_ARCH=practica-$E
    elegir 2 3 4; T_N=$E
    elegir floppy pcspkr; T_MOD=$E
    elegir 3 5 10; T_SEG=$E
    elegir consoleblank=300 consoleblank=900 panic=10; T_PARAM=$E
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · archivos $T_ARCH · dummy×$T_N · bloquear $T_MOD · menú ${T_SEG}s · $T_PARAM"
}

_carga=/etc/modules-load.d
_opc=/etc/modprobe.d
_grubd=/etc/default/grub.d

generar() {
    arranque_limpiar >/dev/null 2>&1 || { echo "no pude limpiar los archivos practica* (¿sudo?)" >&2; return 1; }
    return 0
}

consigna() {
    local t k=1
    echo "En tu VM, con sudo. Lo que configures va en archivos con $T_ARCH en el nombre (y la"
    echo "extensión que corresponda), en las carpetas de siempre; nada más."
    for t in "${TAREAS[@]}"; do
        case $t in
            modulo)   echo "$k. Que el módulo dummy se cargue en cada arranque con $T_N interfaces, y que ahora mismo"
                      echo "   también haya $T_N." ;;
            bloquear) echo "$k. Que el módulo $T_MOD no se cargue nunca: ni solo, ni aunque alguien lo pida a mano." ;;
            menu)     echo "$k. Que en el próximo arranque el menú de GRUB se vea, durante $T_SEG segundos." ;;
            param)    echo "$k. Que el kernel arranque con el parámetro $T_PARAM, sin perder ninguno de los que ya recibe." ;;
        esac
        k=$(( k + 1 ))
    done
}

# lo que hay en los .conf de modprobe.d con el nombre de la sala (zz-practica-x.conf también vale)
_opciones() { cat "$_opc"/*"$T_ARCH"*.conf 2>/dev/null; }
# numdummies de la ÚLTIMA línea options de dummy que lee modprobe (es la que gana): systemd.conf trae
# numdummies=0, y un archivo que se lea antes que él pierde
_gana() { modprobe -c 2>/dev/null | grep -E '^options +dummy ' | tail -n1 | grep -oE 'numdummies=[0-9]+' | tail -n1 | cut -d= -f2; }

# los parámetros que había sin los practica* (los que no se pueden perder)
_previos() {
    ( set +u; . /etc/default/grub; for f in "$_grubd"/*.cfg; do case $f in */practica*) continue ;; esac; [ -r "$f" ] && . "$f"; done
      printf '%s' "${GRUB_CMDLINE_LINUX_DEFAULT:-}" ) 2>/dev/null
}

verificar() {
    local t v p w falta cfg=$_grubd/$T_ARCH.cfg
    for t in "${TAREAS[@]}"; do
        case $t in
            modulo)   inciso "el módulo dummy"
                      if grep -qx ' *dummy *' "$_carga/$T_ARCH.conf" 2>/dev/null; then pass "carga al arrancar"; else fail "carga al arrancar" "dummy en $_carga/$T_ARCH.conf" "no está"; fi
                      if _opciones | grep -qE "^ *options +dummy +numdummies=$T_N *\$"; then pass "con la opción, en un .conf $T_ARCH"; else fail "con la opción, en un .conf $T_ARCH" "una línea options en $_opc" "no está"; fi
                      check_eq "y es la que gana (la última que lee modprobe)" "$T_N" "$(_gana)"
                      check_eq "interfaces dummy ahora" "$T_N" "$(dummies)" ;;
            bloquear) inciso "el módulo $T_MOD"
                      if _opciones | grep -qE "^ *blacklist +$T_MOD *\$"; then pass "no se carga solo"; else fail "no se carga solo" "la lista negra, en un .conf $T_ARCH de $_opc" "no está"; fi
                      case $(modprobe -n -v "$T_MOD" 2>&1) in *"install /bin/false"*|*"install /usr/bin/false"*|*"install /bin/true"*|*"install /usr/bin/true"*) pass "ni a mano" ;;
                          *) fail "ni a mano" "que modprobe -n -v $T_MOD no cargue nada" "$(modprobe -n -v "$T_MOD" 2>&1 | head -n1 | cut -c1-60)" ;; esac ;;
            menu)     inciso "el menú de GRUB"
                      check_eq "segundos (el valor que va a usar update-grub)" "$T_SEG" "$(grub_valor GRUB_TIMEOUT)"
                      check_eq "a la vista" menu "$(grub_valor GRUB_TIMEOUT_STYLE)"
                      if grep -q '^ *GRUB_TIMEOUT=' "$cfg" 2>/dev/null; then pass "en $T_ARCH.cfg"; else fail "en $T_ARCH.cfg" "en $cfg" "no está ahí"; fi
                      if grub_al_dia "$cfg"; then pass "y GRUB se enteró"; else fail "y GRUB se enteró" "grub.cfg regenerado después" "grub.cfg es más viejo (o no hay $T_ARCH.cfg)"; fi ;;
            param)    inciso "el parámetro $T_PARAM"
                      v=" $(grub_valor GRUB_CMDLINE_LINUX_DEFAULT) "; p=$(_previos); falta=""
                      case $v in *" $T_PARAM "*) pass "está en la línea del kernel" ;; *) fail "está en la línea del kernel" "$T_PARAM" "${v# }" ;; esac
                      for w in $p; do case $v in *" $w "*) ;; *) falta+="$w " ;; esac; done
                      if [ -z "$falta" ]; then pass "sin perder los que ya había"; else fail "sin perder los que ya había" "$(wc -w <<< "$p") que ya estaban" "faltan $(wc -w <<< "$falta")"; fi
                      if grep -q 'GRUB_CMDLINE_LINUX' "$cfg" 2>/dev/null; then pass "en $T_ARCH.cfg"; else fail "en $T_ARCH.cfg" "en $cfg" "no está ahí"; fi
                      if grub_al_dia "$cfg"; then pass "y GRUB se enteró"; else fail "y GRUB se enteró" "grub.cfg regenerado después" "grub.cfg es más viejo"; fi ;;
        esac
    done
}

_resolver_impl() {
    local roto=$1 t cfg=$_grubd/$T_ARCH.cfg
    for t in "${TAREAS[@]}"; do
        case $t in
            modulo)   echo dummy | sudo tee "$_carga/$T_ARCH.conf"
                      # el error típico: un archivo que se lee antes que systemd.conf (su numdummies=0 gana)
                      if [ "$roto" = modulo ]; then echo "options dummy numdummies=$T_N" | sudo tee -a "$_opc/$T_ARCH.conf"
                      else echo "options dummy numdummies=$T_N" | sudo tee -a "$_opc/zz-$T_ARCH.conf"; fi
                      sudo modprobe -r dummy; sudo modprobe dummy ;;
            bloquear) echo "blacklist $T_MOD" | sudo tee -a "$_opc/zz-$T_ARCH.conf"
                      [ "$roto" = bloquear ] || echo "install $T_MOD /bin/false" | sudo tee -a "$_opc/zz-$T_ARCH.conf" ;;
            menu)     printf 'GRUB_TIMEOUT=%s\nGRUB_TIMEOUT_STYLE=menu\n' "$T_SEG" | sudo tee -a "$cfg" ;;
            param)    if [ "$roto" = param ]; then echo "GRUB_CMDLINE_LINUX_DEFAULT=\"$T_PARAM\"" | sudo tee -a "$cfg"
                      else echo "GRUB_CMDLINE_LINUX_DEFAULT=\"\$GRUB_CMDLINE_LINUX_DEFAULT $T_PARAM\"" | sudo tee -a "$cfg"; fi ;;
        esac
    done >/dev/null 2>&1
    # update-grub una vez al final; el error típico del menú es justamente olvidarlo
    { tiene menu || tiene param; } && [ "$roto" != menu ] && sudo update-grub >/dev/null 2>&1
    return 0
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

pista1() {
    tiene modulo && echo "¿Qué carpeta dice QUÉ módulos cargar al arrancar, y cuál dice CÓMO cargarlos? ¿Las opciones se aplican a un módulo ya cargado?"
    tiene modulo && echo "Si otro .conf del sistema también le da una opción a dummy, ¿cuál de las dos gana?"
    tiene bloquear && echo "¿La lista negra frena una carga pedida a mano? ¿Qué otra línea reemplaza la carga por otra cosa?"
    tiene menu && echo "¿Qué dos variables deciden si el menú se ve y cuánto? ¿Qué falta para que GRUB lea tu cambio?"
    tiene param && echo "¿Qué otros archivos de grub.d tocan la línea del kernel? ¿Cómo agregás sin pisarlos?"
    return 0
}

pista2() {
    echo "Dónde leer:"
    { tiene modulo || tiene bloquear; } && echo "  man modprobe.d → /^ +options   /^ +blacklist   /^ +install   ·   man modules-load.d"
    tiene modulo && echo "  modinfo dummy (parm)   ·   man modprobe → /-r, --remove   ·   modprobe --showconfig | grep dummy"
    tiene modulo && echo "  man modprobe.d → /PRECEDENCE   (en qué orden lee los archivos)"
    { tiene menu || tiene param; } && echo "  info -f grub -n \"Simple configuration\"   ·   man update-grub   ·   ls /etc/default/grub.d"
    return 0
}

# _info_grub REGEX MAX → el párrafo de una variable en info grub (Simple configuration)
_info_grub() {
    local txt; txt=$(info -f grub -n "Simple configuration" -o - 2>/dev/null)
    [ -n "$txt" ] || { echo "(no encontré 'info grub'; está en el paquete grub2-common)"; return; }
    awk -v a="$1" -v max="$2" '$0 ~ a {p=1} p { print; if (++n >= max) exit }' <<< "$txt"
}

pista3() {
    { tiene modulo || tiene bloquear; } && { echo "Del manual (man modprobe.d):"; echo; man_extracto modprobe.d '^ +install +modulename' '^ +options +modulename' 8; }
    tiene modulo && { echo; man_extracto modprobe.d '^ +options +modulename' '^ +[a-z]+ +modulename|^[A-Z]' 5; }
    tiene modulo && { echo; man_extracto modprobe.d '^CONFIGURATION DIRECTORIES' '^COMMANDS' 10; }
    tiene menu && { echo "Del manual (info grub, Simple configuration):"; echo; _info_grub "^.GRUB_TIMEOUT_STYLE.\$" 9; }
    tiene param && { echo; echo "Del manual (info grub):"; echo; _info_grub "^.GRUB_CMDLINE_LINUX_DEFAULT.\$" 6; }
    return 0
}

solucion() {
    local t f=$T_ARCH
    echo "Una solución (hay otras), en tu VM:"
    echo
    for t in "${TAREAS[@]}"; do
        case $t in
            modulo)   echo "  echo dummy | sudo tee $_carga/$f.conf"
                      echo "  echo 'options dummy numdummies=$T_N' | sudo tee -a $_opc/zz-$f.conf"
                      echo "  sudo modprobe -r dummy; sudo modprobe dummy      # recargar: la opción se lee al cargar" ;;
            bloquear) echo "  printf 'blacklist $T_MOD\ninstall $T_MOD /bin/false\n' | sudo tee -a $_opc/zz-$f.conf" ;;
            menu)     echo "  printf 'GRUB_TIMEOUT=$T_SEG\nGRUB_TIMEOUT_STYLE=menu\n' | sudo tee -a $_grubd/$f.cfg" ;;
            param)    echo "  echo 'GRUB_CMDLINE_LINUX_DEFAULT=\"\$GRUB_CMDLINE_LINUX_DEFAULT $T_PARAM\"' | sudo tee -a $_grubd/$f.cfg" ;;
        esac
    done
    { tiene menu || tiene param; } && echo "  sudo update-grub"
    echo
    tiene modulo && echo "  (zz-: modprobe lee los .conf en orden alfabético y gana la última opción; systemd.conf trae numdummies=0)"
    echo "La trampa: options no cambia un módulo ya cargado (recargalo); blacklist no frena la carga a mano"
    echo "(install … /bin/false); sin update-grub, GRUB no se entera; y un parámetro asignado de cero pisa"
    echo "los que agregan los otros .cfg (como el crashkernel de kdump)."
}

despues() {
    cat <<EOF
- Módulos: lsmod, modinfo (parm), modprobe [opción=valor], modprobe -r. Que duren: modules-load.d (qué)
  y modprobe.d (cómo: options, blacklist, install). modprobe -n -v para ver qué haría.
  modprobe.d y /usr/lib/modprobe.d se leen juntos, en orden alfabético: si una opción se repite, gana
  la última (systemd.conf pone numdummies=0, y un practica.conf que va antes pierde).
- GRUB: /etc/default/grub y grub.d/*.cfg (el último gana) → update-grub → /boot/grub/grub.cfg.
  Para sumar un parámetro: "\$GRUB_CMDLINE_LINUX_DEFAULT nuevo". Se ve en /proc/cmdline al reiniciar.
Para explorar: modprobe --showconfig, systemctl status systemd-modules-load, GRUB_CMDLINE_LINUX (también
para recovery), GRUB_DEFAULT, y en el menú: e y systemd.unit=rescue.target.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué un options en modprobe.d no cambia un módulo que ya está cargado?
¿Qué diferencia hay entre blacklist e install … /bin/false?
¿Por qué hace falta update-grub después de tocar grub.d?
¿Qué pasa con crashkernel=… si tu .cfg asigna GRUB_CMDLINE_LINUX_DEFAULT de cero?
EOF
}
