# Lección del Aula · systemd, parte 1 de 3: unidades, y mirar y manejar (sin desafío propio: lo
# desbloquea timers). Versión 4 (cápsula). Solo mira servicios del sistema, sin root.
# Parte 2: escribir un servicio (servicio). Parte 3: timers (timers).
LECCION_ID=systemd
LECCION_VERSION=4
LECCION_TITULO="systemd 1/3: las unidades, y mirarlas y manejarlas con systemctl"
LECCION_ATOMO=
LECCION_MINUTOS=20
LECCION_COMANDOS="systemctl"
LECCION_REQUIERE="systemctl journalctl"
LECCION_APRENDES='systemd arranca y vigila UNIDADES: servicios, timers, targets; arrancar (start) no es habilitar (enable); systemctl status, is-active e is-enabled; list-units --state=failed; enable es un enlace simbólico'

# ── teoría ──────────────────────────────────────────────────────────────────
TEORIA_TIT[1]="El modelo: systemd administra UNIDADES"
teoria_1() {
    cat <<'EOF'
systemd es el PID 1 de Ubuntu (lección de procesos): lo primero que arranca y el que arranca
todo lo demás. Pero no lanza programas sueltos: administra UNIDADES, cada una descrita en
un archivo de texto chico. El tipo va en la extensión:

   .service    un programa que corre: cron, ssh (lección de ssh), tu script
   .timer      un reloj que arranca un .service cuando toca (el reemplazo moderno de cron)
   .target     un grupo de unidades, un 'momento' del arranque: multi-user.target,
               graphical.target. Para el que lo administra, hace el papel de los 'runlevels'
   .socket, .mount, .path…   otras formas de arrancar cosas (por conexión, por montaje…)

Hay DOS instancias de systemd corriendo:

   la del SISTEMA (PID 1)       servicios de toda la máquina, como root
      archivos: /usr/lib/systemd/system (los de los paquetes, no se tocan)
                /etc/systemd/system     (los tuyos, y los cambios a los de paquetes)
      se maneja con:  systemctl …        (cambiar cosas pide root)

   la del USUARIO (una por usuario con sesión: systemd --user)
      servicios tuyos, con tu identidad. No hace falta root
      archivos: ~/.config/systemd/user
      se maneja con:  systemctl --user …

   Es el MISMO programa con las mismas reglas: lo que practicás con --user es lo que en el
   examen (y en un servidor) hacés sin --user y con sudo. Por eso esta lección usa --user.

Dos ideas que hay que separar desde el principio:

   ARRANCAR (start / stop)        ahora mismo. No dice nada del próximo arranque
   HABILITAR (enable / disable)   que arranque solo en el próximo inicio (o en la próxima
                                  sesión, en --user). No lo arranca ahora

   Un servicio puede estar corriendo y deshabilitado, o habilitado y parado. Para las dos
   cosas a la vez: enable --now (y disable --now).

Demo 1: las dos instancias, y una unidad del sistema por dentro.
EOF
}

TEORIA_TIT[2]="systemctl: mirar y manejar"
teoria_2() {
    cat <<'EOF'
Mirar (esto no pide root, ni siquiera para las del sistema):

   systemctl status ssh              estado, PID principal, memoria y las últimas líneas
                                     del log. Lo primero que se mira cuando algo falla
   systemctl is-active ssh           una palabra: active, inactive, failed…  (para scripts)
   systemctl is-enabled ssh          enabled, disabled, static, masked…
   systemctl list-units --type=service              las cargadas (corriendo o fallidas)
   systemctl list-units --type=service --state=failed   solo las que fallaron
   systemctl list-unit-files --type=service   todas las que existen, y si están habilitadas
   systemctl cat ssh                 el archivo de la unidad (y sus agregados)
   systemctl show ssh -p MainPID,Restart   propiedades sueltas (--value: solo el valor)

Manejar (en el sistema, con sudo; con --user, no):

   start · stop · restart          arrancar, parar, parar y arrancar
   reload                          que relea su configuración sin cortar (si sabe)
   enable · disable [--now]        habilitar o no para el próximo arranque
   mask · unmask                   que NO se pueda arrancar ni a mano (enlace a /dev/null)
   daemon-reload                   releer los ARCHIVOS de unidad después de editarlos
   reset-failed                    olvidar que una unidad falló

   ¿Qué hace enable por dentro? Crea un enlace simbólico (lección de enlaces) en la carpeta
   NOMBRE.target.wants/ del target que dice la unidad en [Install]. Cuando ese target
   arranca, arranca lo que tiene 'wanted'. disable borra el enlace. Nada más.

   systemctl --user link /ruta/x.service   usar un archivo que está FUERA de las carpetas de
                                            systemd (lo enlaza en ~/.config/systemd/user)

Demos 2 y 3: status e is-active de un servicio del sistema, y lo que hace enable.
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

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ enable x   y 'x no corre': enable es para el PRÓXIMO arranque  → start, o enable --now
  ✘ el servicio queda en 'failed'      → systemctl status x  (y su log, en la parte 2)
  ✘ systemctl start x   sin sudo, en un servicio del sistema   → manejar los del sistema
    es de root; mirarlos, no

Machete:

  systemctl status · is-active · is-enabled · cat · list-units --type=service [--state=failed]
  start / stop / restart · enable / disable [--now] · mask · daemon-reload   (con sudo)

Dónde leerlo:

  man systemctl  →  /^ *is-active   /^ *enable   /^ *list-units
  man systemd.unit   →  qué es una unidad, y dónde están sus archivos

Con esto ya podés ir a los pasos: aula paso
EOF
}
_fallidas() { systemctl list-units --state=failed --no-legend 2>/dev/null | wc -l; }
_activo() { systemctl is-active cron 2>/dev/null; }
_habilitado() { systemctl is-enabled cron 2>/dev/null; }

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
DEMO_TIT[1]="las dos instancias, y una unidad del sistema por dentro"
DEMO_CMD[1]='ps -o pid,user,cmd -C systemd
systemctl cat systemd-journald.service | head -16'
DEMO_TXT[1]="Hay un systemd como PID 1 (root) y otro por cada usuario con sesión (systemd --user).
El archivo de una unidad es texto común, con secciones [Unit], [Service] e [Install]: lo que
vas a escribir en esta lección."

DEMO_TIT[2]="status e is-active de un servicio del sistema (sin root)"
DEMO_CMD[2]='systemctl status systemd-journald --no-pager -n 3
systemctl is-active systemd-journald
systemctl is-enabled systemd-journald
systemctl list-units --type=service --state=failed --no-legend | head -5'
DEMO_TXT[2]="status junta todo: si está cargado, activo, desde cuándo, el PID principal y las
últimas líneas del log. is-active e is-enabled dan una sola palabra, para scripts. 'static'
quiere decir que no tiene [Install]: no se habilita, lo arranca otra unidad."

DEMO_TIT[3]="por dentro: enable es un enlace simbólico"
DEMO_UNO[3]=1
DEMO_CMD[3]='printf "[Service]\nExecStart=/bin/sleep 60\n[Install]\nWantedBy=default.target\n" > demo-lab.service
systemctl --user link "$PWD/demo-lab.service" 2>&1
systemctl --user enable demo-lab 2>&1
ls -l ~/.config/systemd/user/default.target.wants/ | grep demo-lab
systemctl --user is-active demo-lab
systemctl --user disable demo-lab 2>&1'
DEMO_TXT[3]="link puso un enlace al archivo en ~/.config/systemd/user. enable no arrancó nada: creó
OTRO enlace, en default.target.wants/, que es lo que systemd mira al arrancar. Por eso
is-active dice inactive. disable borró los enlaces."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TIPO[1]=respuesta
PASO_TXT[1]="¿Está corriendo el servicio cron? Respondé con la palabra que da systemctl is-active."
PASO_RESP[1]='@_activo'
PASO_AYUDA[1]="is-active contesta con una sola palabra: active, inactive, failed…"
PASO_AYUDA2[1]="systemctl is-active cron. No pide root: mirar los servicios del sistema lo puede cualquiera."
PASO_SOL[1]='systemctl is-active cron'
PASO_OK[1]="Esa es la palabra que usan los scripts para preguntar si un servicio anda.
Además de imprimirla, termina con código 0 si está active: if systemctl is-active -q cron.
-q (quiet) no imprime nada: solo el código."

PASO_TIPO[2]=uso
PASO_RC_LIBRE[2]=1
PASO_TXT[2]="Mirá el estado COMPLETO del servicio cron: su PID, desde cuándo anda y sus últimas líneas de log."
PASO_USO[2]='systemctl +status +cron'
PASO_AYUDA[2]="El subcomando que muestra todo lo que systemd sabe de una unidad."
PASO_AYUDA2[2]="systemctl status cron. Si la salida es larga, sale en less: q para salir (o --no-pager)."
PASO_SOL[2]='systemctl status cron --no-pager'
PASO_OK[2]="Loaded dice de qué archivo sale la unidad y si está habilitada; Active, si corre y desde
cuándo; Main PID, el proceso principal. Abajo, las últimas líneas de su log.
Es lo primero que se mira cuando un servicio falla."

PASO_TIPO[3]=respuesta
PASO_TXT[3]="¿cron arranca solo en el próximo inicio? Respondé con la palabra que da systemctl is-enabled."
PASO_RESP[3]='@_habilitado'
PASO_AYUDA[3]="is-enabled es la pregunta del próximo arranque; is-active, la de ahora."
PASO_AYUDA2[3]="systemctl is-enabled cron: enabled, disabled, static, masked…"
PASO_SOL[3]='systemctl is-enabled cron'
PASO_OK[3]="Las dos preguntas son independientes: un servicio puede estar corriendo y deshabilitado
(lo arrancaron a mano), o habilitado y parado (lo pararon a mano).
enable --now hace las dos cosas: lo habilita y lo arranca."

PASO_TIPO[4]=respuesta
PASO_TXT[4]="¿Cuántas unidades del sistema están en estado failed ahora?"
PASO_RESP[4]='@_fallidas'
PASO_AYUDA[4]="list-units con un filtro de estado. --no-legend saca los títulos, para contar."
PASO_AYUDA2[4]="systemctl list-units --state=failed --no-legend | wc -l"
PASO_SOL[4]='systemctl list-units --state=failed --no-legend | wc -l'
PASO_OK[4]="Si es 0, todo bien. Si hay alguna, systemctl status NOMBRE te dice por qué falló.
Es una de las primeras cosas que se miran en un servidor que 'anda raro'.
systemctl reset-failed (con root) las olvida, cuando ya lo arreglaste."

cierre() {
    cat <<'EOF'
  1. ¿Qué es una unidad? Nombrá tres tipos.
  2. ¿Qué diferencia hay entre arrancar y habilitar un servicio?
  3. ¿Qué hace enable por dentro?
EOF
}
