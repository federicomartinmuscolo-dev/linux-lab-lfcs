# Lección del Aula · cron, parte 1 de 2: el servicio y los cinco campos (sin desafío propio: lo
# desbloquea cron-entorno). Versión 4 (cápsula). Las líneas se practican en tareas.cron, un archivo
# del sandbox que no se instala. Parte 2: el entorno de cron y una tarea de verdad (cron-entorno).
LECCION_ID=cron
LECCION_VERSION=4
LECCION_TITULO="cron 1/2: el servicio que despierta cada minuto, y los cinco campos"
LECCION_ATOMO=
LECCION_MINUTOS=25
LECCION_COMANDOS="cron crontab"
# systemctl is-active (paso 1): se explica ahí; su lección es la de systemd
LECCION_ADELANTA="systemctl"
LECCION_REQUIERE="crontab"
LECCION_APRENDES='cron: un servicio que cada minuto revisa las tablas; tu crontab: crontab -l y -e; los cinco campos: MIN HORA DÍA MES DÍASEM; * , - y /; los atajos @daily @reboot'

# ── teoría ──────────────────────────────────────────────────────────────────
TEORIA_TIT[1]="El modelo: un servicio que despierta cada minuto"
teoria_1() {
    cat <<'EOF'
cron es un servicio (un demonio, crond o cron) que se despierta UNA VEZ POR MINUTO, mira las
listas de tareas programadas, y corre las que tocan en ese minuto.

   Cada usuario tiene su lista: su CRONTAB (cron table).
      crontab -l          ver la tuya
      crontab -e          editarla (con tu EDITOR; la primera vez te pregunta cuál)
      crontab ARCHIVO     reemplazarla ENTERA por el contenido de ARCHIVO
      crontab -r          ⚠ borrarla entera, sin preguntar (la r está al lado de la e)

   Las tareas corren con TU identidad, como si las corrieras vos, pero sin terminal: no hay
   pantalla para mostrar nada.

   Además están las del sistema (con root):
      /etc/crontab y /etc/cron.d/*     como un crontab, pero con un campo más: el usuario
      /etc/cron.daily/ · .hourly/ · .weekly/ · .monthly/     scripts que se corren solos
      (ahí están, por ejemplo, la rotación de logs y la limpieza de apt: lección de apt)

¿cron o un timer de systemd (lección de systemd)? Hacen lo mismo. cron es más viejo, está en
todos lados y la LFCS lo pide; los timers dejan cada ejecución en el journal y recuperan lo
que se perdió con la máquina apagada (Persistent). En un servidor vas a ver los dos.

El examen y la vida real piden sobre todo dos cosas: escribir bien los cinco campos, y
entender por qué una tarea que anda en la terminal NO anda en cron (parte 2).

Demo 1: el servicio, tu crontab y los del sistema.
EOF
}

TEORIA_TIT[2]="Los cinco campos"
teoria_2() {
    cat <<'EOF'
Cada línea de un crontab: CUÁNDO (cinco campos) y QUÉ (el comando).

   ┌───────────── minuto        (0-59)
   │ ┌─────────── hora          (0-23)
   │ │ ┌───────── día del mes   (1-31)
   │ │ │ ┌─────── mes           (1-12, o jan…dec)
   │ │ │ │ ┌───── día de la semana (0-7: 0 y 7 son domingo; o sun…sat)
   │ │ │ │ │
   30 2 * * *   /usr/local/bin/respaldo.sh        todos los días a las 2:30

   *         cualquier valor                  5,35    en el 5 y en el 35
   1-5       del 1 al 5                       */15    cada 15 (0, 15, 30, 45)

   Ejemplos:
   0 * * * *          al minuto 0 de cada hora (cada hora en punto)
   */10 * * * *       cada 10 minutos
   0 18 * * 1-5       de lunes a viernes a las 18:00
   0 0 1 * *          el día 1 de cada mes, a medianoche
   15 4 * * 0         los domingos a las 4:15
   0 9,13,17 * * *    a las 9, a las 13 y a las 17

   Atajos: @reboot (al arrancar la máquina), @hourly, @daily, @weekly, @monthly.

   ⚠ * * * * * es CADA MINUTO. Un error clásico es querer 'una vez a las 2' y escribir
     * 2 * * *  (que corre 60 veces: cada minuto entre las 2:00 y las 2:59). Va 0 2 * * *.
   ⚠ si ponés día del mes Y día de la semana, cron corre cuando se cumple CUALQUIERA de los
     dos, no los dos juntos.

Demo 2: leer líneas de cron en voz alta.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ * 2 * * * comando   para 'una vez a las 2'
    Corre cada minuto de 2:00 a 2:59.   → 0 2 * * *
  ✘ 0 18 * * 1-5  leído como 'del 1 al 5 del mes'
    El quinto campo es el día de la SEMANA (0 o 7 = domingo).
  ✘ crontab -r   queriendo hacer crontab -e
    Borraste todo.   → crontab -l > ~/crontab.bak antes de tocarlo

Machete:

  crontab -l · crontab -e · crontab -l > respaldo · crontab -r (¡cuidado!)
  MIN HORA DÍA MES DÍASEM comando      * , - /      @reboot @daily @hourly @weekly
  0 2 * * * · */15 * * * * · 0 18 * * 1-5 · 0 0 1 * * · 0 9,13 * * *

Dónde leerlo:

  man 5 crontab   →  /^ +The time and date fields   (los cinco campos y los atajos)
  man crontab     →  /-e   /-l   /-r     (el comando)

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
DEMO_TIT[1]="el servicio, tu crontab y los del sistema (systemctl: lección de systemd)"
DEMO_CMD[1]='systemctl is-active cron
crontab -l 2>&1 | head -5
ls /etc/cron.d /etc/cron.daily
grep -v "^#" /etc/crontab | grep .'
DEMO_TXT[1]="cron está corriendo. Tu crontab puede estar vacío ('no crontab for…'). Los del sistema
están en /etc/cron.d y /etc/cron.daily (la rotación de logs, apt…). /etc/crontab tiene el campo extra
del usuario (root) antes del comando."

DEMO_TIT[2]="leer líneas de cron en voz alta"
DEMO_UNO[2]=1
DEMO_CMD[2]='while read -r mi ho di me se cmd; do
  printf "%-14s → minuto %s, hora %s, día %s, mes %s, día de semana %s: %s\n" "$mi $ho $di $me $se" "$mi" "$ho" "$di" "$me" "$se" "$cmd"
done <<EOF
30 2 * * * respaldo
*/15 * * * * chequeo
0 18 * * 1-5 informe
0 0 1 * * factura
EOF'
DEMO_TXT[2]="Cada línea, campo por campo. Leela así hasta que te salga sola: 'minuto 30, hora 2, cualquier
día, cualquier mes, cualquier día de la semana' → todos los días a las 2:30."

# ── pasos ───────────────────────────────────────────────────────────────────
PASO_TIPO[1]=respuesta
PASO_TXT[1]="¿Está corriendo el servicio cron en esta máquina? (lo que dice systemctl is-active cron)"
PASO_RESP[1]='@systemctl is-active cron'
PASO_AYUDA[1]="systemctl is-active NOMBRE pregunta si un servicio está corriendo (systemctl tiene su lección
más adelante, la de systemd)."
PASO_AYUDA2[1]="cron es un servicio del sistema: systemctl is-active cron contesta con una palabra."
PASO_SOL[1]='systemctl is-active cron'
PASO_OK[1]="active: cron se despierta cada minuto y revisa los crontab. Si estuviera parado, ninguna
tarea programada correría (y nadie te avisaría).
En otras distros el servicio se llama crond."

PASO_TXT[2]="En tareas.cron (solo un archivo de práctica, no se instala) escribí la línea que corre
/usr/local/bin/respaldo.sh todos los días a las 2:30."
PASO_AYUDA[2]="Cinco campos: minuto, hora, día del mes, mes y día de la semana, y después el comando."
PASO_AYUDA2[2]="Minuto 30, hora 2, y * en los otros tres (cualquier día, mes y día de la semana):
echo '30 2 * * * /usr/local/bin/respaldo.sh' >> tareas.cron"
PASO_SOL[2]="echo '30 2 * * * /usr/local/bin/respaldo.sh' >> tareas.cron"
PASO_OK[2]="30 2 * * *: a las 2:30, todos los días. La ruta completa del script, porque el PATH de cron
es mínimo.
Con * 2 * * * habría corrido 60 veces: cada minuto entre las 2:00 y las 2:59."
verificar_2() { if _linea respaldo.sh 30 2 '*' '*' '*'; then pass "la línea del respaldo diario a las 2:30"; else fail "la línea del respaldo diario a las 2:30" "30 2 * * * …respaldo.sh" "no hay una línea así"; fi; }

PASO_TXT[3]="Agregá a tareas.cron una línea que corra /usr/local/bin/chequeo.sh cada 15 minutos."
PASO_AYUDA[3]="Hay una forma de decir 'cada N' en el campo de los minutos."
PASO_AYUDA2[3]="*/15 en el minuto es 'cada 15' (0, 15, 30 y 45). El resto, *."
PASO_SOL[3]="echo '*/15 * * * * /usr/local/bin/chequeo.sh' >> tareas.cron"
PASO_OK[3]="*/15 * * * *: en los minutos 0, 15, 30 y 45 de cada hora. Escribir 0,15,30,45 era lo mismo.
Para cada 15 minutos pero solo de día: */15 8-20 * * *
Con 15 * * * * habría corrido una vez por hora (en el minuto 15), no cada 15 minutos."
verificar_3() { if _linea chequeo.sh '*/15|0,15,30,45' '*' '*' '*' '*'; then pass "la línea del chequeo cada 15 minutos"; else fail "la línea del chequeo cada 15 minutos" "*/15 * * * * …chequeo.sh" "no hay una línea así"; fi; }

PASO_TXT[4]="Una más: /usr/local/bin/informe.sh de lunes a viernes a las 18:00."
PASO_AYUDA[4]="El quinto campo es el día de la semana: 1 es lunes. Y un rango se escribe con guion."
PASO_AYUDA2[4]="Minuto 0, hora 18, día y mes *, día de la semana 1-5 (de lunes a viernes; mon-fri también
sirve): 0 18 * * 1-5"
PASO_SOL[4]="echo '0 18 * * 1-5 /usr/local/bin/informe.sh' >> tareas.cron"
PASO_OK[4]="0 18 * * 1-5: a las 18:00, solo los días hábiles. 0 y 7 son domingo, 6 es sábado.
Con 18 * * * 1-5 (el minuto y la hora al revés), habría corrido a las 18 de cada hora… que no
existe: cron no lo habría corrido nunca."
verificar_4() { if _linea informe.sh '0|00' 18 '*' '*' '1-5|mon-fri|1,2,3,4,5'; then pass "la línea del informe de lunes a viernes a las 18"; else fail "la línea del informe de lunes a viernes a las 18" "0 18 * * 1-5 …informe.sh" "no hay una línea así"; fi; }

PASO_TXT[5]="Y /usr/local/bin/factura.sh el día 1 de cada mes, a medianoche."
PASO_AYUDA[5]="Ahora el que no es * es el día del mes."
PASO_AYUDA2[5]="Minuto 0, hora 0, día del mes 1, mes y día de la semana *: 0 0 1 * *  (o el atajo @monthly)."
PASO_SOL[5]="echo '0 0 1 * * /usr/local/bin/factura.sh' >> tareas.cron"
PASO_OK[5]="0 0 1 * *: a las 00:00 del día 1. @monthly hace exactamente eso.
Si además pusieras un día de la semana (0 0 1 * 1), cron correría el 1 Y todos los lunes: con
los dos campos, alcanza con que se cumpla UNO."
verificar_5() {
    if _linea factura.sh '0|00' '0|00' 1 '*' '*' || grep -qE '^@monthly .*factura\.sh' tareas.cron 2>/dev/null; then pass "la línea de la factura del día 1"
    else fail "la línea de la factura del día 1" "0 0 1 * * …factura.sh" "no hay una línea así"; fi
}

cierre() {
    cat <<'EOF'
  1. ¿Qué es cron, y cada cuánto revisa las tablas?
  2. ¿Qué significa cada uno de los cinco campos? ¿Qué hacen * , - y / ?
  3. ¿Por qué  * 2 * * *  no es 'una vez a las 2'?
EOF
}
