# Lección del Aula · cron, parte 2 de 2: el entorno de cron y las tareas del sistema (desbloquea
# "cron"). Versión 4 (cápsula). Se instala una tarea de verdad en tu crontab, marcada con
# '# aula-cron', y el último paso la saca.
LECCION_ID=cron-entorno
LECCION_VERSION=4
LECCION_TITULO="cron 2/2: por qué anda en la terminal y no en cron, y las tareas del sistema"
LECCION_ATOMO=cron
LECCION_MINUTOS=25
LECCION_COMANDOS="crontab run-parts"
# systemctl en el demo 2 (el estado del servicio): se explica ahí; su lección es la de systemd
LECCION_ADELANTA="systemctl"
LECCION_REQUIERE="crontab"
LECCION_APRENDES='el entorno de cron es mínimo: rutas completas y PATH=; la salida se pierde: >> log 2>&1; el % es especial: \%; /etc/crontab y /etc/cron.d llevan el USUARIO; cron.daily y anacron'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="Por qué anda en la terminal y no en cron: el entorno"
teoria_1() {
    cat <<'EOF'
cron corre tus tareas con un entorno MÍNIMO: no lee tu .bashrc ni tu .profile (lección de
entorno). Casi todos los 'en la terminal anda y en cron no' son esto:

   PATH      /usr/bin:/bin y poco más. Lo de /usr/local/bin o ~/bin no lo encuentra.
             → rutas COMPLETAS (/usr/local/bin/respaldo.sh), o un PATH=… arriba del crontab
   SHELL     /bin/sh, no bash.        → SHELL=/bin/bash arriba, o #!/bin/bash en el script
   carpeta   tu HOME, no la carpeta donde estabas   → rutas completas, o cd en el script
   %         en un crontab, % significa 'nueva línea': date +%F se rompe
             → escapalo: date +\%F   (o poné el comando en un script)

   Arriba del crontab podés poner variables, que valen para todas las líneas:
      PATH=/usr/local/bin:/usr/bin:/bin
      SHELL=/bin/bash
      MAILTO=""                 no mandar mails

La SALIDA: lo que la tarea imprime no va a ninguna pantalla. cron intenta mandarlo por
mail al usuario (MAILTO); si no hay sistema de mail, se pierde. Por eso se redirige:

   30 2 * * * /usr/local/bin/respaldo.sh >> /var/log/respaldo.log 2>&1
                                         └ salida y errores a un log (lección de redirecciones)

¿Corrió? cron deja una línea por cada ejecución en el registro del sistema:

   journalctl -u cron        (journalctl: lección de systemd) o grep CRON /var/log/syslog

Demo 1: el entorno que ve una tarea de cron, comparado con el de tu terminal.
EOF
}

TEORIA_TIT[2]="Las tareas del sistema: /etc/cron.d, cron.daily y anacron"
teoria_2() {
    cat <<'EOF'
Tu crontab es tuyo. Las tareas de la MÁQUINA (las de los paquetes, las de root) van en otros
lugares, todos con root:

   /etc/crontab           un crontab con un campo más: el USUARIO, antes del comando
      17 *  * * *   root   cd / && run-parts --report /etc/cron.hourly
   /etc/cron.d/NOMBRE     igual que /etc/crontab (con usuario), un archivo por tarea: es lo que
                          dejan los paquetes, y donde conviene poner las tuyas de sistema
   /etc/cron.hourly/  /etc/cron.daily/  /etc/cron.weekly/  /etc/cron.monthly/
                          carpetas de SCRIPTS (sin los cinco campos): run-parts corre todos los
                          ejecutables de la carpeta a su hora. La rotación de logs y la
                          limpieza de apt (lección de apt) están en cron.daily.

   ⚠ los nombres de /etc/cron.d/ y de las carpetas cron.*: sin puntos (como en sudoers.d),
     o run-parts los saltea. 'respaldo' sí; 'respaldo.sh' no.

¿Y si la máquina estaba apagada a la hora de la tarea? cron la saltea. anacron (en Ubuntu,
para cron.daily/weekly/monthly) anota cuándo corrió cada cosa y, al arrancar, corre lo que
quedó pendiente. Los timers de systemd con Persistent=true hacen lo mismo.

Quién puede usar crontab: /etc/cron.allow (solo los que estén ahí) y /etc/cron.deny (todos
menos esos). Si no existe ninguno, en Ubuntu puede cualquiera.

Demo 2: /etc/crontab y las carpetas del sistema, mirados con esto en mente.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ respaldo.sh   y en cron 'command not found'
    El PATH de cron es mínimo.   → /usr/local/bin/respaldo.sh
  ✘ date +%F en el crontab   y la línea se corta
    % es 'nueva línea' para cron.   → date +\%F
  ✘ la tarea corre, pero 'no hace nada'
    Su salida y sus errores se pierden.   → >> log 2>&1, y mirá el log
  ✘ editaste /etc/crontab como un crontab de usuario
    El del sistema lleva un campo más: el USUARIO, antes del comando.

Machete:

  crontab ARCHIVO · crontab -l > respaldo
  PATH=… · SHELL=/bin/bash · MAILTO="" · comando >> log 2>&1 · \%
  /etc/crontab y /etc/cron.d/ (con usuario) · /etc/cron.daily/ … · journalctl -u cron

Dónde leerlo:

  man 5 crontab   →  /%     (el porcentaje)    /PATH    (el entorno)
  man cron        →  cómo funciona el servicio

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() { printf '# tareas.cron: tus líneas de práctica (no se instalan)\n' > tareas.cron; }

# ¿hay en tareas.cron una línea con estos campos (con alternativas) que corra algo que contenga TEXTO?
# _linea TEXTO MIN HORA DIA MES SEM   (cada campo puede traer alternativas con |)
_linea() {
    local txt=$1; shift
    awk -v txt="$txt" -v m="$1" -v h="$2" -v d="$3" -v me="$4" -v s="$5" '
        function ok(v, alts,   a, n, i) { n = split(alts, a, "|"); for (i = 1; i <= n; i++) if (tolower(v) == a[i]) return 1; return 0 }
        /^[[:space:]]*#/ || NF < 6 { next }
        index($0, txt) && ok($1, m) && ok($2, h) && ok($3, d) && ok($4, me) && ok($5, s) { hay = 1 }
        END { exit !hay }' tareas.cron 2>/dev/null
}
_instalada() { crontab -l 2>/dev/null | grep -F 'aula-cron'; }

# ── demos ───────────────────────────────────────────────────────────────────
DEMO_TIT[2]="el servicio, tu crontab y los del sistema (systemctl: lección de systemd)"
DEMO_CMD[2]='systemctl is-active cron
crontab -l 2>&1 | head -5
ls /etc/cron.d /etc/cron.daily
grep -v "^#" /etc/crontab | grep .'
DEMO_TXT[2]="cron está corriendo. Tu crontab puede estar vacío ('no crontab for…'). Los del sistema
están en /etc/cron.d y /etc/cron.daily (la rotación de logs, apt…). /etc/crontab tiene el campo extra
del usuario (root) antes del comando."

DEMO_TIT[1]="por dentro: el entorno de una tarea de cron"
DEMO_UNO[1]=1
DEMO_CMD[1]='echo "tu terminal:  PATH=$PATH"
echo "             SHELL=$SHELL"
env -i HOME="$HOME" LOGNAME="$USER" PATH=/usr/bin:/bin SHELL=/bin/sh /bin/sh -c "echo \"como cron:    PATH=\$PATH\"; echo \"             SHELL=\$SHELL  carpeta=\$(pwd)\"" '
DEMO_TXT[1]="Simulamos el entorno de cron (env -i lo vacía y le damos lo poco que da cron). El PATH es corto,
la shell es sh y la carpeta es el home: lo que dependa de tu .bashrc, de ~/bin o de la carpeta
actual, en cron falla."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TXT[1]="Ahora una tarea DE VERDAD en tu crontab: que cada minuto agregue la fecha (date) al final de
latido.log en ESTA carpeta (con su ruta completa). Terminá la línea con el comentario # aula-cron,
para reconocerla."
PASO_AYUDA[1]="crontab -e y agregás la línea; o, sin editor: (crontab -l; echo 'LÍNEA') | crontab -"
PASO_AYUDA2[1]="La línea: * * * * * date >> RUTA/latido.log # aula-cron  (RUTA es la de pwd: cron corre en tu
home, no acá). Sin editor, conservando lo que ya tenías:
( crontab -l 2>/dev/null; echo \"* * * * * date >> \$PWD/latido.log # aula-cron\" ) | crontab -"
PASO_SOL[1]="( crontab -l 2>/dev/null; echo \"* * * * * date >> \$PWD/latido.log # aula-cron\" ) | crontab -"
PASO_OK[1]="crontab -l ya la muestra. En el próximo cambio de minuto, cron la corre por primera vez.
Con 'latido.log' sin ruta, el archivo habría aparecido en tu home (ahí corre cron).
crontab - (con guion) lee la lista nueva de la entrada: así se instala desde un script."
verificar_1() {
    local l; l=$(_instalada)
    [ -n "$l" ] || { fail "hay una tarea # aula-cron en tu crontab" "la línea del latido" "no está"; return; }
    pass "hay una tarea # aula-cron en tu crontab"
    if [[ $l == '* * * * *'* ]] && [[ $l == *"$(pwd -P)/latido.log"* || $l == *"$PWD/latido.log"* ]]; then pass "corre cada minuto y escribe en latido.log de esta carpeta"
    else fail "corre cada minuto y escribe en latido.log de esta carpeta" "* * * * * … >> $PWD/latido.log" "$l"; fi
}

PASO_TXT[2]="Esperá a que cron la corra (hasta un minuto) y comprobá que latido.log ya tiene al menos una
línea. Mirá también el registro: journalctl -u cron -n 5"
PASO_AYUDA[2]="Es esperar: cron se despierta al cambiar de minuto."
PASO_AYUDA2[2]="cat latido.log cuando pase el minuto. En journalctl -u cron vas a ver una línea por ejecución:
(TU_USUARIO) CMD (date >> …)."
PASO_SOL[2]='for i in $(seq 75); do [ -s latido.log ] && break; sleep 1; done; true'
PASO_OK[2]="latido.log tiene la fecha: cron corrió la tarea, sin terminal, como vos.
journalctl -u cron muestra cada ejecución: así se comprueba que una tarea corrió, aunque no
deje nada a la vista. Si no aparecía nada, ahí estaría el error."
verificar_2() { if [ -s latido.log ]; then pass "cron corrió la tarea (latido.log tiene algo)"; else fail "cron corrió la tarea (latido.log tiene algo)" "al menos una línea" "vacío o no existe: ¿pasó el minuto?"; fi; }

PASO_TIPO[3]=respuesta
PASO_TXT[3]="Si en la línea hubieras puesto date +%F, ¿qué carácter tendrías que escapar con una barra
para que cron no la corte?"
PASO_RESP[3]='%|el %|porcentaje|el porcentaje'
PASO_AYUDA[3]="Para cron, ese carácter significa 'nueva línea' en el comando."
PASO_AYUDA2[3]="man 5 crontab: en el comando, un % sin escapar termina el comando (lo que sigue va como
entrada). Se escribe \\%."
PASO_SOL[3]='echo %'
PASO_OK[3]="El %: date +\\%F. Es el error más raro de cron, porque en la terminal anda perfecto.
Sin la barra, cron corta el comando en el % y le pasa el resto como entrada: date recibe '+'.
La forma más prolija: poner el comando en un script (ahí % es normal) y llamar al script."

PASO_TXT[4]="Para terminar, sacá de tu crontab la tarea # aula-cron (sin tocar lo que ya tuvieras)."
PASO_AYUDA[4]="crontab -e y borrás la línea; o filtrás con grep -v y la volvés a instalar."
PASO_AYUDA2[4]="crontab -l | grep -v 'aula-cron' | crontab -  (lista actual, sin esa línea, como lista nueva).
Ojo: crontab -r borraría TODO."
PASO_SOL[4]="crontab -l 2>/dev/null | grep -v 'aula-cron' | crontab -"
PASO_OK[4]="La tarea ya no está; lo demás de tu crontab, intacto. latido.log deja de crecer.
Es el mismo patrón que para agregar: leer la lista, cambiarla, y volver a instalarla entera.
Para el sistema (con root), las tareas van en /etc/cron.d/, con el usuario antes del comando."
verificar_4() { if [ -z "$(_instalada)" ]; then pass "ya no hay tareas # aula-cron"; else fail "ya no hay tareas # aula-cron" "la línea fuera del crontab" "sigue"; fi; }

cierre() {
    cat <<'EOF'
  1. ¿Por qué una tarea que anda en la terminal puede fallar en cron?
  2. ¿Adónde va la salida de una tarea de cron? ¿Cómo la guardás?
  3. ¿Qué diferencia hay entre tu crontab y /etc/crontab?
EOF
}
