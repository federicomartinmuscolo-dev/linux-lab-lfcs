# Lección del Aula · systemd, parte 2 de 3: escribir un servicio, y su journal (sin desafío propio:
# lo desbloquea timers). Versión 4 (cápsula). Todo con tu systemd de usuario (--user), sin root.
LECCION_ID=servicio
LECCION_VERSION=4
LECCION_TITULO="systemd 2/3: escribir un servicio ([Unit], [Service], [Install]) y leer su journal"
LECCION_ATOMO=
LECCION_MINUTOS=25
LECCION_COMANDOS="journalctl systemd-run"
LECCION_REQUIERE="systemctl journalctl"
LECCION_APRENDES='una unidad es un archivo de texto con secciones: [Unit] [Service] [Install]; ExecStart con la ruta completa y Restart=on-failure; tu systemd de usuario: systemctl --user y link; daemon-reload después de editar; journalctl -u: lo que escribió el servicio'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: un servicio es un archivo con [Unit], [Service] e [Install]"
teoria_1() {
    cat <<'EOF'
Un .service tiene tres secciones. Esto es un servicio completo:

   [Unit]
   Description=Eco: escribe un latido cada 5 segundos
   After=network.target           ordenar: arrancar DESPUÉS de esto (no lo arranca)

   [Service]
   Type=simple                    el programa queda corriendo (lo más común)
   ExecStart=/home/alumno/eco.sh  ¡ruta COMPLETA! systemd no usa tu PATH ni tu carpeta
   Restart=on-failure             si termina con error, volver a arrancarlo
   RestartSec=3                   esperando 3 segundos
   Environment=MODO=prueba        variables de entorno

   [Install]
   WantedBy=default.target        qué target lo 'quiere' cuando lo habilitás
                                  (default.target en --user; multi-user.target en sistema)

   Type=oneshot     corre, termina, y listo (para tareas: un respaldo, una limpieza)
   Restart=always   volver a arrancarlo siempre, aunque haya terminado bien
   User=www-data    (solo en el sistema) correr con otra identidad

Lo que el programa escribe en la salida (echo) va al JOURNAL, el registro de systemd: no
hace falta que tu script maneje archivos de log.

El ciclo de trabajo, siempre igual:

   1. escribir o editar el archivo
   2. systemctl --user daemon-reload      ← si cambiaste un archivo que ya estaba cargado
   3. systemctl --user start x  (o restart)
   4. systemctl --user status x  /  journalctl --user -u x

   Sin daemon-reload, systemd sigue usando la versión VIEJA del archivo (y status te avisa:
   'unit file changed on disk').

En el sistema, para cambiar un servicio de un paquete NO se edita /usr/lib: se usa
systemctl edit ssh (ssh: lección de ssh), que crea un agregado (drop-in) en
/etc/systemd/system/ssh.service.d/.

Demo 1: un servicio de usuario completo, arrancado con systemd-run (sin archivo).
EOF
}

# ── práctica ───────────────────────────────────────────────────────────────
_limpiar_unidades() {
    local u
    for u in aula-eco.service aula-foto.timer aula-foto.service; do
        systemctl --user disable --now "$u" >/dev/null 2>&1
        rm -f "$HOME/.config/systemd/user/$u"
    done
    systemctl --user daemon-reload >/dev/null 2>&1
    systemctl --user reset-failed aula-eco.service aula-foto.service >/dev/null 2>&1
    return 0
}

TEORIA_TIT[2]="journalctl, errores típicos y dónde leerlo"
teoria_2() {
    cat <<'EOF'
journalctl lee el journal: lo que escriben los servicios, el kernel y systemd.
   journalctl -u ssh  [--user -u aula-eco]   los mensajes de una unidad
   -n 20 las últimas · -f seguir en vivo · --since '1 hour ago' · -p err solo errores
   -b desde el último arranque · -o cat solo los mensajes · --no-pager sin less
   Demo 2.

  ✘ ExecStart=eco.sh   y 'Executable path is not absolute'   → la ruta completa
  ✘ editaste la unidad y sigue igual: tiene la vieja   → daemon-reload, después restart
  ✘ el servicio queda en 'failed'      → systemctl status x  y  journalctl -u x -n 50
  ✘ sin --user en tus unidades: son dos systemd distintos, cada uno ve las suyas

Dónde leerlo:

  man systemd.service  →  /ExecStart=   /Restart=
  man journalctl  →  /-u   /--since   /-p

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    _limpiar_unidades
    cat > eco.sh <<'EOF'
#!/bin/bash
# eco: escribe un latido cada 5 segundos (y se corta solo a la media hora)
for (( i = 1; i <= 360; i++ )); do
    echo "latido $i"
    sleep 5
done
EOF
    cat > foto.sh <<'EOF'
#!/bin/bash
# foto: anota la hora en fotos.log y termina
cd "${0%/*}" && date '+%F %T' >> fotos.log
EOF
    chmod +x eco.sh foto.sh
}

_u() { systemctl --user "$@" 2>/dev/null; }
_prop() { systemctl --user show "$1" -p "$2" --value 2>/dev/null; }

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="un servicio al vuelo con systemd-run, y su journal"
DEMO_UNO[1]=1
DEMO_CMD[1]='systemd-run --user --unit=demo-vuelo -q bash -c "echo hola desde systemd; echo mi PID es \$\$"
sleep 1
systemctl --user status demo-vuelo --no-pager 2>&1 | head -4
journalctl --user -u demo-vuelo -o cat --no-pager | tail -3'
DEMO_TXT[1]="systemd-run creó un servicio temporal (sin escribir archivo) y lo arrancó. Lo que el
programa escribió con echo no fue a la pantalla: fue al journal. Ya terminó, así que status
lo muestra inactivo (o directamente no lo encuentra), pero su log queda."

DEMO_TIT[2]="el journal de una unidad: -n, -o cat, --since"
DEMO_CMD[2]='journalctl --user -u demo-vuelo --no-pager -n 3
journalctl --user -u demo-vuelo -o cat --no-pager --since "10 min ago"
journalctl --user -p err --since today --no-pager | tail -3'
DEMO_TXT[2]="-n limita a las últimas líneas; -o cat deja solo el mensaje (sin fecha, máquina ni
proceso); --since filtra por tiempo. -p err muestra solo errores: si no hay ninguno de hoy,
no aparece nada (o '-- No entries --')."

# ── pasos ───────────────────────────────────────────────────────────────────
PASO_TXT[1]="Escribí la unidad aula-eco.service (acá, en esta carpeta) para que corra eco.sh: con una
descripción, Type=simple, y que se pueda habilitar para tu sesión (default.target). Ojo:
ExecStart necesita la ruta COMPLETA de eco.sh."
PASO_AYUDA[1]="Tres secciones: [Unit] con Description, [Service] con Type y ExecStart, e [Install]
con WantedBy."
PASO_AYUDA2[1]="La ruta completa es la de pwd más /eco.sh. Con un editor, o con printf y \$PWD:
printf '[Unit]\\nDescription=Eco\\n[Service]\\nType=simple\\nExecStart=%s/eco.sh\\n[Install]\\nWantedBy=default.target\\n' \"\$PWD\" > aula-eco.service"
PASO_SOL[1]="printf '[Unit]\nDescription=Eco de práctica\n[Service]\nType=simple\nExecStart=%s/eco.sh\n[Install]\nWantedBy=default.target\n' \"\$PWD\" > aula-eco.service"
PASO_OK[1]="aula-eco.service tiene las tres secciones: qué es ([Unit]), cómo se corre ([Service]) y
quién lo quiere al habilitarlo ([Install]).
Con ExecStart=eco.sh (sin ruta), systemd la rechazaba: no usa tu carpeta ni tu PATH.
En el sistema sería igual, en /etc/systemd/system y con WantedBy=multi-user.target."
verificar_1() {
    [ -f aula-eco.service ] || { fail "existe aula-eco.service" "el archivo de la unidad" "no existe"; return; }
    local f=aula-eco.service exe
    grep -qx '\[Service\]' $f && pass "tiene la sección [Service]" || fail "tiene la sección [Service]" "[Service]" "no está"
    exe=$(sed -n 's/^ExecStart=[[:space:]]*//p' $f | head -n1)
    if [ "$exe" = "$PWD/eco.sh" ] || [ "$exe" = "$(pwd -P)/eco.sh" ]; then pass "ExecStart tiene la ruta completa de eco.sh"
    else fail "ExecStart tiene la ruta completa de eco.sh" "$PWD/eco.sh" "${exe:-sin ExecStart}"; fi
    grep -q '^Type=simple' $f && pass "Type=simple" || fail "Type=simple" "Type=simple" "$(grep '^Type=' $f || echo 'no está')"
    grep -q '^WantedBy=default.target' $f && pass "[Install] con WantedBy=default.target" || fail "[Install] con WantedBy=default.target" "WantedBy=default.target" "$(grep '^WantedBy=' $f || echo 'no está')"
}

PASO_TXT[2]="Hacé que tu systemd conozca aula-eco.service (el archivo está FUERA de sus carpetas) y
arrancalo."
PASO_AYUDA[2]="Hay un subcomando para usar un archivo de otra carpeta, y después start."
PASO_AYUDA2[2]="systemd busca unidades en ~/.config/systemd/user. link pone ahí un enlace a tu archivo
(con la ruta completa). Después start. En dos líneas:
systemctl --user link \"\$PWD/aula-eco.service\"   y   systemctl --user start aula-eco"
PASO_SOL[2]='systemctl --user link "$PWD/aula-eco.service" 2>/dev/null; systemctl --user start aula-eco'
PASO_OK[2]="aula-eco está active (running): systemd lanzó eco.sh y lo vigila.
El enlace quedó en ~/.config/systemd/user/aula-eco.service. Copiar el archivo ahí también
servía (y es lo que se hace en /etc/systemd/system para el sistema).
Mirá systemctl --user status aula-eco: el PID, la memoria y los últimos latidos."
verificar_2() {
    check_eq "aula-eco está activo" active "$(_u is-active aula-eco)"
    local fr; fr=$(readlink -f "$(_prop aula-eco FragmentPath)" 2>/dev/null)
    check_eq "la unidad cargada es la de esta carpeta" "$(pwd -P)/aula-eco.service" "$fr"
}

PASO_TIPO[3]=uso
PASO_TXT[3]="Leé lo que escribió aula-eco, en el journal."
PASO_USO[3]='journalctl .*(--user|--user-unit).*aula-eco|journalctl .*aula-eco.*--user'
PASO_AYUDA[3]="journalctl, con la opción de tu instancia y la de 'una unidad'."
PASO_AYUDA2[3]="Lo que eco.sh escribe con echo no va a la pantalla ni a un archivo: va al journal.
journalctl --user muestra el tuyo, y -u filtra una unidad. Con -f lo seguís en vivo:
journalctl --user -u aula-eco -n 5"
PASO_SOL[3]='journalctl --user -u aula-eco -n 3 --no-pager'
PASO_OK[3]="Ahí están los latidos, con fecha, máquina y el nombre del proceso.
eco.sh no maneja ningún archivo de log: systemd captura su salida. Con -f lo seguís en vivo;
con -o cat ves solo los mensajes; con --since '5 min ago', solo lo reciente."

PASO_TXT[4]="Habilitá aula-eco para que arranque solo en tu próxima sesión."
PASO_AYUDA[4]="El subcomando del próximo arranque (no es start)."
PASO_AYUDA2[4]="enable crea un enlace en default.target.wants/ (por el WantedBy de [Install]). No lo
arranca ahora: eso ya lo hiciste con start. systemctl --user enable aula-eco"
PASO_SOL[4]='systemctl --user enable aula-eco 2>/dev/null'
PASO_OK[4]="is-enabled dice enabled: hay un enlace en ~/.config/systemd/user/default.target.wants/.
start es AHORA; enable es el PRÓXIMO arranque. Para las dos cosas juntas: enable --now.
Si faltaba [Install], enable se quejaba: no sabría dónde poner el enlace."
verificar_4() { check_eq "aula-eco está habilitado" enabled "$(_u is-enabled aula-eco)"; }

PASO_TXT[5]="Cambiá aula-eco.service para que, si eco.sh termina con ERROR, systemd lo vuelva a
arrancar. Y que systemd tome el cambio."
PASO_AYUDA[5]="Una línea en [Service], y después releer los archivos de unidad."
PASO_AYUDA2[5]="Restart=on-failure va en [Service]. Pero systemd tiene cargada la versión vieja del
archivo: hasta que no corras systemctl --user daemon-reload, no se entera. Agregar la línea:
sed -i '/^ExecStart=/a Restart=on-failure' aula-eco.service"
PASO_SOL[5]="sed -i '/^ExecStart=/a Restart=on-failure' aula-eco.service; systemctl --user daemon-reload"
PASO_OK[5]="systemctl --user show aula-eco -p Restart ahora dice on-failure.
Sin daemon-reload decía no: el archivo cambió en el disco, pero systemd seguía con lo que
había leído (status te avisa: 'changed on disk'). Para que el proceso use la versión nueva,
además, restart."
verificar_5() {
    grep -q '^Restart=on-failure' aula-eco.service 2>/dev/null && pass "el archivo tiene Restart=on-failure" || fail "el archivo tiene Restart=on-failure" "Restart=on-failure en [Service]" "no está"
    check_eq "systemd ya tomó el cambio" on-failure "$(_prop aula-eco Restart)"
}

PASO_TXT[6]="Pará aula-eco (sin deshabilitarlo)."
PASO_AYUDA[6]="El opuesto de start."
PASO_AYUDA2[6]="stop termina el servicio ahora (le manda TERM al proceso, lección de procesos). No toca
el enlace de enable: en la próxima sesión arrancaría igual. systemctl --user stop aula-eco"
PASO_SOL[6]='systemctl --user stop aula-eco'
PASO_OK[6]="aula-eco está inactive, pero sigue enabled: parado ahora, arranca en la próxima sesión.
Restart=on-failure no lo volvió a levantar: un stop a mano no es una falla.
Con kill -9 al proceso, en cambio, systemd lo habría vuelto a arrancar."
verificar_6() {
    check_eq "aula-eco está parado" inactive "$(_u is-active aula-eco)"
    check_eq "y sigue habilitado" enabled "$(_u is-enabled aula-eco)"
}

PASO_TXT[7]="Para terminar, dejá aula-eco parado y deshabilitado: que tu systemd no lo conozca más."
PASO_AYUDA[7]="disable, con la opción que además lo para."
PASO_AYUDA2[7]="systemctl --user disable --now aula-eco. Como lo agregaste con link, disable también saca
ese enlace: is-enabled va a decir not-found."
PASO_SOL[7]='systemctl --user disable --now aula-eco.service 2>/dev/null'
PASO_OK[7]="aula-eco quedó parado y fuera de ~/.config/systemd/user.
disable --now = stop + disable. Repasá con systemctl --user list-unit-files | grep aula.
En la parte 3, un servicio que no corre siempre: lo arranca un timer."
verificar_7() {
    local e
    e=$(_u is-enabled aula-eco.service); [ "$e" = enabled ] && fail "aula-eco no está habilitado" "disabled o not-found" "$e" || pass "aula-eco no está habilitado"
    e=$(_u is-active aula-eco.service); [ "$e" = active ] && fail "aula-eco no está corriendo" "inactive" "$e" || pass "aula-eco no está corriendo"
}

cierre() {
    cat <<'EOF'
  1. ¿Qué va en [Unit], en [Service] y en [Install]?
  2. ¿Para qué sirve daemon-reload? ¿Cuándo hace falta?
  3. ¿Adónde va lo que un servicio escribe con echo? ¿Cómo lo leés?
EOF
}
