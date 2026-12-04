# Lección del Aula · el arranque, parte 3 de 3: GRUB y la línea del kernel (el menú, los parámetros,
# update-grub). Versión 4 (cápsula). Cierra la serie targets → modulos → grub y desbloquea el desafío
# "arranque". En tu VM, con sudo, en /etc/default/grub.d/practica.cfg (sin tocar /etc/default/grub).
LECCION_ID=grub
LECCION_VERSION=4
LECCION_SUDO=1
LECCION_TITULO="El arranque 3/3: GRUB y la línea del kernel (grub.d, update-grub y /proc/cmdline)"
LECCION_ATOMO="arranque"
LECCION_MINUTOS=20
LECCION_COMANDOS="update-grub grub-mkconfig"
LECCION_REQUIERE="update-grub"
LECCION_INSTALAR="(viene con Ubuntu: paquete grub2-common; si tu VM arranca con otro cargador, esta lección no aplica)"
LECCION_APRENDES='GRUB arranca el kernel con una línea de parámetros: la de ahora está en /proc/cmdline; se configura en /etc/default/grub y en /etc/default/grub.d/*.cfg (el último que asigna gana); update-grub regenera /boot/grub/grub.cfg (que no se edita a mano); al agregar un parámetro, conservar los que ya había: "$GRUB_CMDLINE_LINUX_DEFAULT …"'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: de un par de variables a grub.cfg"
teoria_1() {
    cat <<'EOF'
GRUB es el cargador: lo primero tuyo que corre al encender. Muestra (o no) un menú y arranca
el kernel con una LÍNEA de parámetros: dónde está la raíz, qué consola usar, qué target…

   cat /proc/cmdline        la línea con la que arrancó ESTE kernel (sin root)

GRUB lee /boot/grub/grub.cfg, un archivo largo que NO se edita a mano: se GENERA.

   /etc/default/grub              las variables (lo que vos cambiás)
   /etc/default/grub.d/*.cfg      más variables, leídas DESPUÉS, en orden alfabético
        │
        ▼   sudo update-grub   (= grub-mkconfig -o /boot/grub/grub.cfg)
   /boot/grub/grub.cfg            lo que lee GRUB al arrancar

   GRUB_TIMEOUT=5                   cuántos segundos espera el menú
   GRUB_TIMEOUT_STYLE=menu          menu: se ve; hidden: oculto (Esc o Shift para verlo)
   GRUB_CMDLINE_LINUX_DEFAULT="…"   parámetros extra para el kernel (arranque normal)
   GRUB_CMDLINE_LINUX="…"           parámetros para TODAS las entradas (también recovery)

Los .cfg son líneas de shell: el último que asigna una variable gana. Un archivo propio en
grub.d (en esta lección, practica.cfg) cambia lo que necesitás sin tocar el de Ubuntu.

Demo 1: la línea del kernel de tu VM, y lo que dicen los archivos.
EOF
}

TEORIA_TIT[2]="Agregar sin pisar, y el menú cuando algo falla"
teoria_2() {
    cat <<'EOF'
La trampa de los parámetros: grub.d ya puede tener archivos que agregan los suyos (en
Ubuntu Server, kdump-tools.cfg suma crashkernel=…). Si tu archivo ASIGNA de cero, los borra:

   ✘ GRUB_CMDLINE_LINUX_DEFAULT="consoleblank=600"                     pisa lo anterior
   ✔ GRUB_CMDLINE_LINUX_DEFAULT="$GRUB_CMDLINE_LINUX_DEFAULT consoleblank=600"   agrega

Y nada cambia hasta update-grub; y en el kernel, hasta reiniciar (recién ahí /proc/cmdline
lo muestra). Para ver el valor que va a usar update-grub, leé los archivos en orden:

   bash -c '. /etc/default/grub; for f in /etc/default/grub.d/*.cfg; do . $f; done
            echo "$GRUB_CMDLINE_LINUX_DEFAULT"'

En la consola, cuando algo no arranca: en el menú, e edita la entrada UNA vez (al final de
la línea que empieza con linux: systemd.unit=rescue.target, lección de targets) y Ctrl+x
arranca. La entrada "Advanced options… (recovery mode)" hace algo parecido, con un menú.

En otras distribuciones el comando cambia: grub2-mkconfig -o /boot/grub2/grub.cfg (o grubby
para un parámetro). El modelo es el mismo: variables → generar → grub.cfg.

Demo 2: grub.cfg no se lee sin root, pero su fecha dice cuándo se regeneró.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ editar /boot/grub/grub.cfg
    El próximo update-grub (o un kernel nuevo) lo reescribe.   → las variables, y update-grub
  ✘ cambiar la variable y no correr update-grub
    grub.cfg sigue igual.   → sudo update-grub
  ✘ PARAM="nuevo" en grub.d
    Borra lo que agregaban los otros .cfg.   → "$PARAM nuevo"
  ✘ buscar el parámetro en /proc/cmdline sin reiniciar
    Es la línea del arranque ACTUAL.   → aparece en el próximo

Machete:

  cat /proc/cmdline · ls /etc/default/grub.d · sudo update-grub
  /etc/default/grub.d/X.cfg:  GRUB_TIMEOUT=N · GRUB_TIMEOUT_STYLE=menu
                              GRUB_CMDLINE_LINUX_DEFAULT="$GRUB_CMDLINE_LINUX_DEFAULT param=valor"
  en el menú: e (editar una vez) · Ctrl+x (arrancar) · Esc o Shift (ver el menú oculto)

Dónde leerlo:

  info -f grub -n "Simple configuration"   cada variable GRUB_…, explicada
  man update-grub · man grub-mkconfig      (son cortas: el detalle está en info)
  man bootparam (si está) o la documentación del kernel: los parámetros del kernel
EOF
}

preparar() {
    arranque_limpiar >/dev/null 2>&1 || return 1
}

_cfg=/etc/default/grub.d/practica.cfg
_root() { tr ' ' '\n' < /proc/cmdline | sed -n 's/^root=//p' | head -n1; }
# los parámetros que había sin practica.cfg (los que no se pueden perder)
_previos() {
    ( set +u; . /etc/default/grub; for f in /etc/default/grub.d/*.cfg; do case $f in */practica*) continue ;; esac; [ -r "$f" ] && . "$f"; done
      printf '%s' "${GRUB_CMDLINE_LINUX_DEFAULT:-}" ) 2>/dev/null
}

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="la línea del kernel de tu VM, y lo que dicen los archivos"
DEMO_CMD[1]='cat /proc/cmdline
grep -E "^GRUB_(TIMEOUT|CMDLINE)" /etc/default/grub
ls /etc/default/grub.d'
DEMO_TXT[1]="root= dice dónde está la raíz (en Ubuntu Server, un volumen de LVM) y ro que se monta de solo
lectura hasta que systemd la revisa. Lo que hay en grub.d se suma: si ves kdump-tools.cfg,
de ahí sale el crashkernel=… de la línea."

DEMO_TIT[2]="grub.cfg no se lee sin root, pero su fecha dice cuándo se regeneró"
DEMO_CMD[2]='ls -l /boot/grub/grub.cfg
head -n 3 /boot/grub/grub.cfg 2>&1'
DEMO_TXT[2]="Permisos rw------- de root: sin sudo no se lee (y no hace falta: se genera). La fecha sí se
ve: si es anterior a tu último cambio en grub.d, falta un update-grub."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TIPO[1]=respuesta
PASO_TXT[1]="¿Qué valor tiene root= en la línea con la que arrancó tu kernel? (Lo que sigue al =.)"
PASO_RESP[1]='@_root'
PASO_AYUDA[1]="La línea del arranque actual está en un archivo de /proc."
PASO_AYUDA2[1]="cat /proc/cmdline, y lo que sigue a root= (hasta el espacio)."
PASO_SOL[1]="tr ' ' '\n' < /proc/cmdline | sed -n 's/^root=//p'"
PASO_OK[1]="Ese es el dispositivo de la raíz: el kernel lo monta antes que nada. Si root= apuntara a algo
que no existe, la máquina no pasaría de ahí: por eso los parámetros se tocan con cuidado.
/proc/cmdline no se edita: es lo que GRUB le pasó al kernel en ESTE arranque."

PASO_TXT[2]="Que el menú de GRUB se vea, 5 segundos: en /etc/default/grub.d/practica.cfg, y que GRUB se entere."
PASO_AYUDA[2]="Dos variables (cuánto espera y que no esté oculto) en tu .cfg, y el comando que regenera grub.cfg."
PASO_AYUDA2[2]="printf 'GRUB_TIMEOUT=5\nGRUB_TIMEOUT_STYLE=menu\n' | sudo tee /etc/default/grub.d/practica.cfg
sudo update-grub"
PASO_SOL[2]="printf 'GRUB_TIMEOUT=5\nGRUB_TIMEOUT_STYLE=menu\n' | sudo tee $_cfg >/dev/null && sudo update-grub >/dev/null 2>&1"
PASO_OK[2]="update-grub leyó /etc/default/grub y después tu practica.cfg (gana el último), y reescribió
grub.cfg. En el próximo arranque vas a ver el menú 5 segundos. Sin update-grub, el archivo
estaba bien y GRUB no se enteraba."
verificar_2() {
    check_eq "GRUB_TIMEOUT (el que va a usar update-grub)" 5 "$(grub_valor GRUB_TIMEOUT)"
    check_eq "GRUB_TIMEOUT_STYLE" menu "$(grub_valor GRUB_TIMEOUT_STYLE)"
    if grep -q '^ *GRUB_TIMEOUT=' "$_cfg" 2>/dev/null; then pass "está en practica.cfg"; else fail "está en practica.cfg" "GRUB_TIMEOUT=5 en $_cfg" "no está ahí"; fi
    if grub_al_dia "$_cfg"; then pass "grub.cfg se regeneró después"; else fail "grub.cfg se regeneró después" "update-grub después de tocar el .cfg" "grub.cfg es más viejo"; fi
}

PASO_TXT[3]="Agregale al kernel el parámetro consoleblank=600, en el mismo practica.cfg y SIN perder los que
ya agregan los otros archivos de grub.d. Y que GRUB se entere."
PASO_AYUDA[3]="GRUB_CMDLINE_LINUX_DEFAULT, pero sumando a lo que ya vale (con la variable adentro)."
PASO_AYUDA2[3]="echo 'GRUB_CMDLINE_LINUX_DEFAULT=\"\$GRUB_CMDLINE_LINUX_DEFAULT consoleblank=600\"' | sudo tee -a $_cfg
(comillas simples afuera: el \$ tiene que llegar al archivo) y sudo update-grub"
PASO_SOL[3]="echo 'GRUB_CMDLINE_LINUX_DEFAULT=\"\$GRUB_CMDLINE_LINUX_DEFAULT consoleblank=600\"' | sudo tee -a $_cfg >/dev/null && sudo update-grub >/dev/null 2>&1"
PASO_OK[3]="consoleblank=600 (apagar la consola tras 10 minutos sin uso) queda al final de lo que ya había.
Con comillas dobles afuera, tu shell habría reemplazado \$GRUB_CMDLINE_LINUX_DEFAULT por nada
ANTES de escribir, y el archivo pisaría crashkernel y compañía."
verificar_3() {
    local v p w falta=""
    v=" $(grub_valor GRUB_CMDLINE_LINUX_DEFAULT) "; p=$(_previos)
    case $v in *" consoleblank=600 "*) pass "consoleblank=600 en la línea" ;; *) fail "consoleblank=600 en la línea" "consoleblank=600" "${v# }" ;; esac
    for w in $p; do case $v in *" $w "*) ;; *) falta+="$w " ;; esac; done
    if [ -z "$falta" ]; then pass "sin perder los parámetros que ya había"; else fail "sin perder los parámetros que ya había" "$(wc -w <<< "$p") que ya estaban" "faltan $(wc -w <<< "$falta")"; fi
    if grep -q 'GRUB_CMDLINE_LINUX_DEFAULT=.*\$' "$_cfg" 2>/dev/null; then pass "practica.cfg suma (usa la variable)"; else fail "practica.cfg suma (usa la variable)" "\"\$GRUB_CMDLINE_LINUX_DEFAULT …\"" "la asigna de cero (o no está)"; fi
    if grub_al_dia "$_cfg"; then pass "grub.cfg se regeneró después"; else fail "grub.cfg se regeneró después" "update-grub después de tocar el .cfg" "grub.cfg es más viejo"; fi
}

PASO_TIPO[4]=respuesta
PASO_TXT[4]="Después de reiniciar, ¿qué archivo te muestra la línea con consoleblank=600? (La ruta completa.)"
PASO_RESP[4]='/proc/cmdline'
PASO_AYUDA[4]="El mismo del paso 1: la línea con la que arrancó el kernel."
PASO_AYUDA2[4]="/proc/… (ahora todavía no lo tiene: es la línea de este arranque)."
PASO_SOL[4]="echo /proc/cmdline"
PASO_OK[4]="/proc/cmdline: ahí se comprueba que el parámetro llegó. Lo que dejaste en practica.conf y
practica.cfg queda en tu VM (un menú de 5 segundos no molesta); el desafío arranque lo limpia
al empezar cada sala."

cierre() {
    cat <<'EOF'
  1. ¿Por qué no se edita /boot/grub/grub.cfg?
  2. ¿En qué orden se leen /etc/default/grub y los .cfg de grub.d, y quién gana?
  3. ¿Por qué "$GRUB_CMDLINE_LINUX_DEFAULT …" y no el parámetro solo? ¿Y por qué comillas simples al escribirlo con echo?
  4. ¿Cuándo aparece un parámetro nuevo en /proc/cmdline?
EOF
}
