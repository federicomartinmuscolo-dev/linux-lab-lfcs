# Lección del Aula · la FHS, parte 3 de 3: /var, /tmp y las carpetas personales (desbloquea "fhs")
# Versión 4 (cápsula). Cierra la serie fhs-etc → fhs-usr → fhs-var: el último paso repasa las tres.
LECCION_ID=fhs-var
LECCION_VERSION=4
LECCION_TITULO="La FHS 3/3: /var/log, /tmp y las carpetas personales"
LECCION_ATOMO=fhs
LECCION_MINUTOS=25
LECCION_COMANDOS="tail grep"
LECCION_APRENDES="/var es lo que los programas escriben, y /var/log los logs; /tmp contra /var/tmp; /home/USUARIO es tu ~; /root no es /"

# ── teoría ──────────────────────────────────────────────────────────────────
TEORIA_TIT[1]="El modelo: lo que los programas escriben va en /var"
teoria_1() {
    cat <<'EOF'
Repaso: la configuración está en /etc (parte 1) y los programas en /usr (parte 2). Las dos
cambian poco: cuando instalás o configurás. Hoy, lo que cambia TODO el tiempo.

La pregunta de hoy, para cualquier archivo:

   ¿lo ESCRIBE un programa mientras anda?     → /var  (los logs, en /var/log)
   ¿es un temporal?                           → /tmp  o  /var/tmp
   ¿es de una PERSONA?                        → /home/USUARIO  (o /root, si es de root)

/var/log — los LOGS: lo que los programas anotan mientras andan. Lo primero que se mira
   cuando algo falla.

   /var/log/syslog           lo general del sistema
   /var/log/auth.log         quién entró y quién usó sudo (sudo: lección de tee)
   /var/log/apt/history.log  qué se instaló o quitó con apt (lección de apt)
   /var/log/dpkg.log         lo mismo, paquete por paquete

   Lo nuevo está al FINAL: se leen con tail, o con grep para quedarte con lo que importa.

Demo 1: /var/log por dentro.
EOF
}

TEORIA_TIT[2]="Temporales y carpetas personales: /tmp, /var/tmp, /home y /root"
teoria_2() {
    cat <<'EOF'
/tmp      temporales que se BORRAN al reiniciar. Cualquiera puede escribir ahí.
/var/tmp  temporales que SOBREVIVEN a un reinicio. Si lo vas a necesitar mañana, acá.

/home     una carpeta por persona: /home/alumno, /home/ana. La tuya es ~ (lección de
          primeros pasos). Es lo único que un usuario común puede tocar sin root.
/root     la carpeta personal de root. NO es /: a / se le dice 'la raíz' del árbol, y a
          root 'el superusuario'; su casa está aparte, fuera de /home, para que root
          tenga dónde entrar aunque /home esté en otro disco que falló.

Con esto tenés el mapa de todos los días completo:

   /etc  configuración       /usr/bin  programas       /usr/local/bin  los tuyos
   /var/log  logs            /tmp · /var/tmp  temporales
   /home/USUARIO · /root  las carpetas personales

Demo 2: las carpetas personales y los temporales.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ buscar el log de un servicio en /etc
    /etc es lo que se configura; lo que el programa ESCRIBE va en /var.  → /var/log
  ✘ guardar algo importante en /tmp
    Se borra al reiniciar.                                         → /var/tmp, o tu ~
  ✘ 'la raíz' = /root
    / es el principio del árbol; /root es la carpeta de root.
  ✘ leer un log desde arriba
    Lo nuevo está al final: tail -n 20, no cat.

Machete:

   /var/log  logs (syslog, auth.log, apt/history.log, dpkg.log)
   /tmp se borra · /var/tmp sobrevive
   /home/USUARIO (~) · /root  las carpetas personales

Dónde leerlo:

   man hier   →  /\/var\/log   /\/var\/tmp   /\/root

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    cat > casos.txt <<'EOF'
1 la configuración de un servicio nuevo, nginx
2 los logs que escribe nginx
3 un script que escribiste vos, para que lo usen todos los usuarios
4 un temporal que puede desaparecer al reiniciar
5 un temporal que tiene que seguir ahí mañana, después de reiniciar
6 la carpeta personal de la usuaria ana
EOF
}

# casos: número → carpetas aceptadas (la respuesta puede ser esa carpeta o una adentro)
_CASOS=([1]="/etc" [2]="/var/log" [3]="/usr/local/bin" [4]="/tmp" [5]="/var/tmp" [6]="/home/ana")
_acepta() {   # RESPUESTA LISTA → 0 si la respuesta es una de la lista o está adentro
    local r=${1%/} a
    for a in $2; do [ "$r" = "$a" ] || [[ $r == "$a"/* ]] && return 0; done
    return 1
}

# ── demos ───────────────────────────────────────────────────────────────────
DEMO_TIT[1]="/var/log por dentro"
DEMO_CMD[1]='ls /var/log | head -12
tail -n 3 /var/log/dpkg.log'
DEMO_TXT[1]="Un archivo o carpeta de log por cada parte del sistema. dpkg.log anota cada paquete que
se instaló, actualizó o quitó, con la hora: lo último está al final, por eso tail."

DEMO_TIT[2]="las carpetas personales y los temporales"
DEMO_CMD[2]='ls /home
ls -d /root
ls -ld /tmp /var/tmp'
DEMO_TXT[2]="Una carpeta por persona en /home. /root está aparte, en el primer nivel. Y los dos
temporales: la t al final de los permisos (drwxrwxrwt) es el sticky bit, que ves en la
lección de bits especiales: todos escriben, pero nadie borra lo de otro."

# ── pasos ───────────────────────────────────────────────────────────────────
PASO_TIPO[1]=respuesta
PASO_TXT[1]="¿Cuál es la ruta completa del log que anota quién entró a la máquina y quién usó sudo?"
PASO_RESP[1]='/var/log/auth.log'
PASO_AYUDA[1]="Lo que un programa escribe mientras anda → /var/log. El nombre viene de 'authentication'."
PASO_AYUDA2[1]="ls /var/log muestra los logs. El de las entradas y de sudo empieza con auth."
PASO_SOL[1]='echo /var/log/auth.log'
PASO_OK[1]="/var/log/auth.log: cada login, cada sudo y cada intento fallido de contraseña.
Es el primer lugar que mira alguien de seguridad cuando sospecha que entraron.
Leerlo necesita permisos (grupo adm): sin ellos, 'Permission denied'."

PASO_TXT[2]="Guardá en historial-apt.txt las líneas 'Commandline:' del log de apt (lo que se instaló o
quitó con apt en esta máquina)."
PASO_AYUDA[2]="El log de apt está en su carpeta, dentro de /var/log."
PASO_AYUDA2[2]="/var/log/apt/history.log anota cada vez que se usó apt: la hora, el comando
(Commandline:) y qué paquetes cambiaron. grep se queda con las líneas que te interesan:
grep '^Commandline' /var/log/apt/history.log > historial-apt.txt"
PASO_SOL[2]="grep '^Commandline' /var/log/apt/history.log > historial-apt.txt"
PASO_OK[2]="Ese es el historial de apt de la máquina: qué se instaló, en orden.
Cuando 'algo dejó de andar desde ayer', este log y /var/log/dpkg.log son lo primero.
Los logs viejos rotan: history.log.1.gz y otros (zgrep los lee sin descomprimir)."
verificar_2() { check_conjunto "historial-apt.txt tiene las líneas Commandline del log de apt" historial-apt.txt "$(grep '^Commandline' /var/log/apt/history.log 2>/dev/null)"; }

PASO_TXT[3]="Guardá en ultimos-paquetes.txt las últimas 5 líneas del log de dpkg (lo último que cambió,
paquete por paquete)."
PASO_AYUDA[3]="El log de dpkg está directo en /var/log. Lo nuevo está al final."
PASO_AYUDA2[3]="tail -n 5 te da las últimas 5 líneas (lección de ver archivos), y > las guarda:
tail -n 5 /var/log/dpkg.log > ultimos-paquetes.txt"
PASO_SOL[3]='tail -n 5 /var/log/dpkg.log > ultimos-paquetes.txt'
PASO_OK[3]="Cada línea: fecha, hora, qué pasó (install, upgrade, remove, status) y el paquete.
tail y no head porque los logs crecen hacia abajo: lo de arriba es lo más viejo.
Para seguirlo en vivo mientras instalás algo: tail -f /var/log/dpkg.log (Ctrl+C para salir)."
verificar_3() { check_conjunto "ultimos-paquetes.txt tiene las últimas 5 líneas del log de dpkg" ultimos-paquetes.txt "$(tail -n 5 /var/log/dpkg.log 2>/dev/null)"; }

PASO_TIPO[4]=respuesta
PASO_TXT[4]="Tenés que dejar un archivo temporal que un script va a leer mañana, después de reiniciar la
máquina. ¿En qué carpeta lo dejás?"
PASO_RESP[4]='/var/tmp'
PASO_AYUDA[4]="Hay dos carpetas de temporales. Una se vacía al reiniciar; la otra, no."
PASO_AYUDA2[4]="/tmp se borra en cada arranque. La que está dentro de /var (lo que cambia, pero dura)
sobrevive."
PASO_SOL[4]='echo /var/tmp'
PASO_OK[4]="/var/tmp: sobrevive al reinicio. /tmp suele estar en memoria (tmpfs) y arranca vacía.
Las dos tienen limpieza automática de lo viejo (días o semanas), así que tampoco son para
guardar para siempre: lo importante va en tu ~."

PASO_TIPO[5]=respuesta
PASO_TXT[5]="¿Cuál es la carpeta personal del usuario root? (la ruta completa)"
PASO_RESP[5]='/root'
PASO_AYUDA[5]="No es /, aunque a las dos se les diga 'raíz'. Y no está en /home."
PASO_AYUDA2[5]="ls / la muestra: está en el primer nivel, al lado de /home. ls -d /root te confirma que
existe (adentro no podés mirar sin ser root)."
PASO_SOL[5]='ls -d /root'
PASO_OK[5]="/root. 'La raíz' (/) es el principio del árbol; /root es la casa de root.
Está fuera de /home a propósito: si /home está en otro disco y falla, root igual tiene
dónde entrar."

PASO_TXT[6]="Repaso de las tres partes: casos.txt tiene 6 cosas. Escribí en ubicacion.txt, para cada
una, en qué carpeta va, una por línea: el número y la carpeta (por ejemplo: 1 /alguna/carpeta)."
PASO_AYUDA[6]="Para cada una: ¿es configuración (parte 1), un programa tuyo (parte 2), un log, un
temporal o de una persona (hoy)?"
PASO_AYUDA2[6]="Una línea por caso, con > la primera y >> las demás (lección de ver archivos):
  echo '1 /alguna/carpeta' > ubicacion.txt
  echo '2 /otra' >> ubicacion.txt
Los dos temporales no van al mismo lugar: uno se borra al reiniciar y el otro no.
cat ubicacion.txt para mirarlo: el número, UN espacio y la carpeta."
PASO_SOL[6]="echo '1 /etc/nginx' > ubicacion.txt
echo '2 /var/log/nginx' >> ubicacion.txt
echo '3 /usr/local/bin' >> ubicacion.txt
echo '4 /tmp' >> ubicacion.txt
echo '5 /var/tmp' >> ubicacion.txt
echo '6 /home/ana' >> ubicacion.txt"
PASO_OK[6]="Esas son las respuestas de la norma, y de cualquier servidor que vayas a tocar.
Las trampas: el LOG de nginx no va con su configuración en /etc, tu script no va en
/usr/bin (apt podría pisarlo), y el temporal de mañana va en /var/tmp, no en /tmp.
Con esto aprobás la serie y se desbloquea el desafío fhs: man hier cuando dudes."
verificar_6() {
    [ -f ubicacion.txt ] || { fail "existe ubicacion.txt" "un archivo" "no existe"; return; }
    local n d bien=0 mal=""
    for n in 1 2 3 4 5 6; do
        d=$(awk -v n="$n" '$1 == n {print $2; exit}' ubicacion.txt | tr -d '\r')
        if [ -n "$d" ] && _acepta "$d" "${_CASOS[n]}"; then bien=$(( bien + 1 )); else mal+="$n "; fi
    done
    if [ "$bien" = 6 ]; then pass "los 6 casos están en su carpeta"
    else fail "los 6 casos están en su carpeta" "6 de 6" "$bien de 6 (revisá: ${mal% })"; fi
}

cierre() {
    cat <<'EOF'
  1. ¿Por qué el log de un servicio no va con su configuración?
  2. ¿Qué diferencia hay entre /tmp y /var/tmp?
  3. ¿Qué diferencia hay entre / y /root?
  4. Sin mirar: ¿dónde buscás la configuración, el programa y el log de un servicio?
EOF
}
