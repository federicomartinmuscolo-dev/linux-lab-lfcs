# Lección del Aula · systemd, parte 3 de 3: timers (desbloquea el átomo "systemd")
# Versión 4 (cápsula). Cierra la serie systemd → servicio → timers. Con tu systemd de usuario.
LECCION_ID=timers
LECCION_VERSION=4
LECCION_TITULO="systemd 3/3: timers, el cron de systemd"
LECCION_ATOMO=systemd
LECCION_MINUTOS=25
LECCION_COMANDOS="systemd-analyze"
LECCION_REQUIERE="systemctl journalctl"
LECCION_APRENDES='un timer (.timer) arranca un servicio (.service) del mismo nombre; OnCalendar con fechas (Mon..Fri 08:15) y OnUnitActiveSec con intervalos; se habilita y arranca el .timer, no el .service; systemd-analyze calendar prueba una expresión; systemctl list-timers'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: un timer arranca un servicio, como cron"
teoria_1() {
    cat <<'EOF'
Un .timer arranca el .service de su MISMO nombre (respaldo.timer → respaldo.service).
El servicio suele ser Type=oneshot, y el que se habilita es el TIMER, no el servicio.

   [Unit]
   Description=Respaldo diario

   [Timer]
   OnCalendar=*-*-* 03:30:00     en una fecha y hora del calendario
   Persistent=true               si la máquina estaba apagada a esa hora, correrlo al volver

   [Install]
   WantedBy=timers.target

Las expresiones de OnCalendar:  DíaSemana Año-Mes-Día Hora:Minuto:Segundo

   *-*-* 03:30:00           todos los días a las 3:30          (= daily, a las 00:00)
   Mon *-*-* 08:15:00       los lunes a las 8:15                Mon..Fri  de lunes a viernes
   *-*-01 00:00:00          el 1 de cada mes                    (= monthly)
   *:0/15                   cada 15 minutos (minuto 0, 15, 30, 45)
   hourly · daily · weekly  atajos

   systemd-analyze calendar 'Mon *-*-* 08:15'     ¿está bien escrita? ¿cuándo toca?

O relativo a un momento (monotónicos):

   OnBootSec=5min           5 minutos después de arrancar la máquina
   OnUnitActiveSec=1h       una hora después de la última vez que corrió

Verlos:   systemctl list-timers  (--user)   cuándo tocan, y cuándo corrieron por última vez

¿Y cron? Sigue existiendo (crontab -e) y la LFCS lo pide. Los timers ganan en que cada
ejecución queda en el journal, se ve si falló, Persistent recupera lo perdido y se prueban
a mano con systemctl start x.service.

Demo 1: systemd-analyze calendar con varias expresiones, y demo 2: los timers del sistema.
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

TEORIA_TIT[2]="Errores típicos, machete y dónde leerlo"
teoria_2() {
    cat <<'EOF'
  ✘ habilitaste el .service del timer: el que se habilita y arranca es el .timer
  ✘ un OnCalendar mal escrito, y el timer no corre nunca
    → systemd-analyze calendar 'EXPR' antes de usarlo
  ✘ el servicio de un timer con Type=simple y un programa que termina enseguida
    → Type=oneshot: corre, termina, y el timer espera la próxima vez

Machete:

  systemctl [--user] enable --now X.timer · list-timers · disable --now X.timer
  OnCalendar=*-*-* 03:30 · Mon..Fri 08:15 · weekly · *:0/15     Persistent=true
  systemd-analyze calendar 'EXPR'      probar una expresión de OnCalendar

Dónde leerlo:

  man systemd.timer  →  /OnCalendar=   ·   man systemd.time  →  /CALENDAR EVENTS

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

DEMO_TIT[1]="systemd-analyze calendar: probar expresiones de OnCalendar"
DEMO_CMD[1]='systemd-analyze calendar "*-*-* 03:30" "Mon..Fri 08:15" "*:0/15" weekly 2>&1 | grep -E "Original|Normalized|Next"'
DEMO_TXT[1]="Para cada expresión, la forma normalizada (como la entiende systemd) y la próxima vez
que toca. Antes de poner un OnCalendar en un timer, probalo así: si está mal escrita, acá da
error."

DEMO_TIT[2]="los timers del sistema, y cuándo les toca"
DEMO_CMD[2]='systemctl list-timers --no-pager | head -8'
DEMO_TXT[2]="NEXT es la próxima vez que corre, LEFT cuánto falta, LAST la última, UNIT el timer y
ACTIVATES el servicio que arranca. Varias tareas del sistema (la rotación de logs, la de apt: lección de apt) ya no son de
cron: son timers."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TXT[1]="Un timer: escribí aula-foto.service (Type=oneshot, que corra foto.sh) y aula-foto.timer
que lo dispare cada 2 minutos con OnCalendar. Enlazá los dos y arrancá el timer."
PASO_AYUDA[1]="El timer arranca el .service de su mismo nombre. La expresión de 'cada 2 minutos' es
como la de 'cada 15' de la teoría."
PASO_AYUDA2[1]="aula-foto.service: [Service] con Type=oneshot y ExecStart=RUTA/foto.sh. aula-foto.timer:
[Timer] con OnCalendar=*:0/2 e [Install] con WantedBy=timers.target. Después link de los dos
(con la ruta completa) y systemctl --user start aula-foto.timer (el timer, no el service)."
PASO_SOL[1]="printf '[Service]\nType=oneshot\nExecStart=%s/foto.sh\n' \"\$PWD\" > aula-foto.service
printf '[Timer]\nOnCalendar=*:0/2\n[Install]\nWantedBy=timers.target\n' > aula-foto.timer
systemctl --user link \"\$PWD/aula-foto.service\" \"\$PWD/aula-foto.timer\" 2>/dev/null; systemctl --user start aula-foto.timer"
PASO_OK[1]="El timer está active (waiting): esperando el próximo minuto par. Cuando toque, arranca
aula-foto.service, que anota la hora en fotos.log y termina (oneshot).
Para probar el servicio sin esperar: systemctl --user start aula-foto.service.
Para que el timer arranque solo en cada sesión: enable aula-foto.timer (el timer)."
verificar_1() {
    grep -q '^Type=oneshot' aula-foto.service 2>/dev/null && pass "aula-foto.service es oneshot" || fail "aula-foto.service es oneshot" "Type=oneshot" "no está"
    check_eq "aula-foto.timer está activo" active "$(_u is-active aula-foto.timer)"
    local cal; cal=$(sed -n 's/^OnCalendar=[[:space:]]*//p' aula-foto.timer 2>/dev/null | head -n1)
    check_eq "OnCalendar es cada 2 minutos" '*-*-* *:00/2:00' "$(systemd-analyze calendar "$cal" 2>/dev/null | sed -n 's/^ *Normalized form: //p')"
}

PASO_TXT[2]="Escribí en calendario.txt la expresión de OnCalendar para 'todos los lunes a las 08:15'
(probala antes con systemd-analyze calendar)."
PASO_AYUDA[2]="DíaSemana Año-Mes-Día Hora:Minuto. Los días van en inglés y abreviados."
PASO_AYUDA2[2]="La forma es  DíaSemana *-*-* HH:MM  (con * en lo que no importa). El lunes es Mon.
systemd-analyze calendar 'TU EXPRESIÓN' te muestra cómo la entiende y cuándo toca."
PASO_SOL[2]="echo 'Mon *-*-* 08:15' > calendario.txt"
PASO_OK[2]="systemd la normaliza como Mon *-*-* 08:15:00: los lunes de cualquier año y mes, a las 8:15.
De lunes a viernes sería Mon..Fri; dos días, Mon,Thu.
Con crontab, lo mismo es  15 8 * * 1 : otro orden y números en vez de nombres."
verificar_2() {
    [ -f calendario.txt ] || { fail "existe calendario.txt" "la expresión" "no existe"; return; }
    check_eq "la expresión es los lunes a las 08:15" 'Mon *-*-* 08:15:00' "$(systemd-analyze calendar "$(head -n1 calendario.txt | tr -d '\r')" 2>/dev/null | sed -n 's/^ *Normalized form: //p')"
}

PASO_TXT[4]="Para terminar, dejá todo limpio: que aula-foto.timer (y aula-eco, si quedó de la parte 2) quede
parado y deshabilitado (sin que tu systemd los conozca más)."
PASO_AYUDA[4]="disable, con la opción que además para. Para las unidades enlazadas, disable también saca
el enlace de link."
PASO_AYUDA2[4]="disable --now hace stop + disable. En las unidades que agregaste con link, disable
también borra ese enlace, así que systemd deja de conocerlas (is-enabled → not-found):
systemctl --user disable --now aula-eco aula-foto.timer aula-foto.service"
PASO_SOL[4]='systemctl --user disable --now aula-eco.service aula-foto.timer aula-foto.service 2>/dev/null'
PASO_OK[4]="Las tres unidades quedaron paradas y fuera de ~/.config/systemd/user.
En un servidor, para un servicio que no querés que arranque NI a mano: systemctl mask.
Repasá con systemctl --user list-unit-files | grep aula : no debería quedar nada."
verificar_4() {
    local u e
    for u in aula-eco.service aula-foto.timer; do
        e=$(_u is-enabled "$u"); [ "$e" = enabled ] && fail "$u no está habilitado" "disabled o not-found" "$e" || pass "$u no está habilitado"
        e=$(_u is-active "$u"); [ "$e" = active ] && fail "$u no está corriendo" "inactive" "$e" || pass "$u no está corriendo"
    done
}

PASO_TIPO[3]=respuesta
PASO_TXT[3]="¿Qué comando lista los timers de tu systemd de usuario, con la próxima vez que corre cada uno?"
PASO_RESP[3]='systemctl --user list-timers|systemctl list-timers --user'
PASO_AYUDA[3]="Es un subcomando de systemctl: listar los timers. Y los tuyos van con --user."
PASO_AYUDA2[3]="systemctl --user list-timers. Sin --user, muestra los del sistema (demo 2)."
PASO_SOL[3]='echo systemctl --user list-timers'
PASO_OK[3]="systemctl --user list-timers: ahí tiene que aparecer aula-foto.timer, con su NEXT y LEFT.
Es la forma de comprobar que un timer quedó armado: si no aparece, no está habilitado o
no lo arrancaste (enable --now)."

cierre() {
    cat <<'EOF'
  1. ¿Qué relación hay entre un .timer y un .service?
  2. ¿Qué diferencia hay entre OnCalendar y OnUnitActiveSec?
  3. ¿Qué ventaja tiene un timer sobre una línea de cron?
EOF
}
