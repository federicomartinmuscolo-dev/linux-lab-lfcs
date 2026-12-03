# Lección del Aula · hora y límites, parte 1 de 2: la zona horaria y la hora de red (timedatectl y
# chrony). Versión 4 (cápsula). Abre la serie hora → limites (el desafío "hora-limites" lo desbloquea la
# parte 2). Adentro del contenedor lab, como root.
LECCION_ID=hora
LECCION_VERSION=4
LECCION_LXD=1
LECCION_TITULO="Hora y límites 1/2: la zona horaria y la hora de red (timedatectl y chrony)"
LECCION_ATOMO=""
LECCION_MINUTOS=20
LECCION_COMANDOS="timedatectl chronyc chronyd"
LECCION_INSTALAR="hacé primero la lección lxd (aula empezar lxd)"
LECCION_APRENDES='el reloj del kernel va en UTC; la zona horaria solo cambia cómo se MUESTRA; timedatectl: ver y cambiar la zona (/etc/localtime es un enlace); chrony mantiene la hora con servidores NTP: server o pool en /etc/chrony/sources.d/*.sources; en un contenedor el reloj es del kernel de tu VM: chrony no corre'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: un reloj en UTC, y la zona como anteojos"
teoria_1() {
    cat <<'EOF'
El kernel lleva UNA hora: UTC (la del meridiano de Greenwich, sin horario de verano). La
zona horaria no cambia esa hora: cambia cómo se MUESTRA. Son anteojos.

   reloj del kernel: 03:00 UTC
      con la zona America/Argentina/Buenos_Aires  →  date dice 00:00 -03
      con la zona Europe/Madrid                    →  date dice 04:00 CET

Por eso los servidores suelen quedar en UTC (los registros de varias máquinas se comparan
sin cuentas), y la zona se cambia cuando una persona o un programa necesita la hora local.

   timedatectl                          todo: hora local, UTC, zona, si está sincronizado
   timedatectl list-timezones           las zonas (cientos: filtralas con grep)
   timedatectl set-timezone ZONA        cambiarla (con root)
   timedatectl show -p Timezone --value solo la zona, para un script

Por dentro, la zona es un ENLACE simbólico (lección de enlaces):

   /etc/localtime → /usr/share/zoneinfo/America/Argentina/Buenos_Aires

timedatectl set-timezone cambia ese enlace. (ln -sf a mano hace lo mismo; con
timedatectl no te equivocás de ruta.) Para UN programa, sin tocar el sistema:
TZ=Europe/Madrid date (una variable de entorno, lección de variables).

Demo 1: la zona de lab, el enlace, y la misma hora con otros anteojos.
EOF
}

TEORIA_TIT[2]="La hora de red: NTP y chrony (y por qué en lab no corre)"
teoria_2() {
    cat <<'EOF'
Un reloj solo se atrasa o se adelanta. NTP lo corrige preguntándole la hora a servidores
de la red. En Ubuntu lo hace chrony (el servicio chrony, el demonio chronyd):

   /etc/chrony/chrony.conf               la configuración general (mejor no tocarla)
      sourcedir /etc/chrony/sources.d    ← lee las fuentes de esta carpeta…
   /etc/chrony/sources.d/NOMBRE.sources  ← …pero SOLO los archivos que terminan en .sources
       server hora.example.org iburst    un servidor (iburst: las primeras consultas, rápidas)
       pool 2.ubuntu.pool.ntp.org iburst un grupo de servidores (elige varios)

   chronyc sources            a quién le pregunta y cuánto difiere cada uno
   chronyc tracking           cuánto se corrigió, y si está sincronizado
   chronyc reload sources     releer sources.d sin reiniciar
   timedatectl                "System clock synchronized: yes"

En lab, chronyc dice "506 Cannot talk to daemon": chrony no corre en contenedores. El reloj
es del kernel, y lab comparte el kernel de tu VM (como vm.swappiness en la lección de
sysctl): la hora de lab la sincroniza tu VM. La configuración de las fuentes igual se
escribe y se revisa (y en tu VM, o en el servidor del examen, chrony sí corre).

Demo 2: el estado de chrony en lab, y las fuentes que ya trae.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ cambiar la hora para "arreglar" la zona
    La hora está bien: lo que falta son los anteojos.   → timedatectl set-timezone
  ✘ export TZ=… y creer que cambió el sistema
    TZ es de tu shell (y sus hijos).   → timedatectl set-timezone, para todos
  ✘ un archivo lab.conf en /etc/chrony/sources.d
    sourcedir lee solo *.sources: ese se ignora, sin aviso.   → lab.sources
  ✘ chronyc dice 506 en un contenedor
    No es un error tuyo: el reloj es del anfitrión.   → mirá timedatectl en la VM

Machete:

  timedatectl · timedatectl list-timezones | grep -i ciudad · timedatectl set-timezone ZONA
  timedatectl show -p Timezone --value · readlink /etc/localtime · TZ=ZONA date
  /etc/chrony/sources.d/NOMBRE.sources:  server HOST iburst  |  pool HOST iburst
  chronyc sources · chronyc tracking · chronyc reload sources · systemctl status chrony

Dónde leerlo:

  man timedatectl    →  /set-timezone   /show
  man chrony.conf    →  /^ +server   /^ +pool   /sourcedir   (qué archivos lee)
  man chronyc        →  /^ +sources   /^ +tracking
EOF
}

preparar() {
    lab_restaurar || return 1
}

_zona() { en_lab 'timedatectl show -p Timezone --value' 2>/dev/null; }
_localtime() { en_lab 'readlink /etc/localtime' 2>/dev/null; }
_localtime_abs() { en_lab 'readlink -f /etc/localtime' 2>/dev/null; }

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="la zona de lab, el enlace, y la misma hora con otros anteojos"
DEMO_CMD[1]='lxc exec $LAB -- timedatectl
lxc exec $LAB -- ls -l /etc/localtime
lxc exec $LAB -- bash -c "date; TZ=America/Argentina/Buenos_Aires date; TZ=Asia/Tokyo date"'
DEMO_TXT[1]="La zona de lab es Etc/UTC y /etc/localtime es un enlace a ese archivo de zoneinfo. Las tres
líneas de date son el MISMO instante con tres anteojos: el reloj no se movió. TZ= vale solo
para ese date."

DEMO_TIT[2]="chrony en lab: el servicio, las fuentes, y el 506"
DEMO_CMD[2]='lxc exec $LAB -- bash -c "systemctl is-active chrony; ls /etc/chrony/sources.d; grep sourcedir /etc/chrony/chrony.conf"
lxc exec $LAB -- bash -c "chronyc sources 2>&1"'
DEMO_TXT[2]="chrony está instalado pero inactivo, y chronyc no tiene con quién hablar (506): en un
contenedor no arranca. Las fuentes se leen de los sourcedir: /run/chrony-dhcp (las que da la
red) y /etc/chrony/sources.d (las tuyas)."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TIPO[1]=respuesta
PASO_TXT[1]="Adentro de lab: ¿qué zona horaria tiene hoy? (Como la nombra timedatectl.)"
PASO_RESP[1]='Etc/UTC|UTC'
PASO_AYUDA[1]="timedatectl, sin nada más, lo muestra en la línea Time zone."
PASO_AYUDA2[1]="timedatectl (línea 'Time zone: …'), o solo el nombre: timedatectl show -p Timezone --value"
PASO_SOL[1]="timedatectl show -p Timezone --value"
PASO_OK[1]="Etc/UTC: la hora local es la misma que la universal. Es lo normal en un servidor (y en las
imágenes de la nube): los registros de distintas máquinas se comparan sin hacer cuentas.
Si un día ves horas 'corridas' tres horas en un log, empezá por acá."

PASO_TXT[2]="Que lab muestre la hora de Buenos Aires (la zona de Argentina con ese nombre)."
PASO_AYUDA[2]="Buscá el nombre exacto de la zona en la lista y cambiala con timedatectl."
PASO_AYUDA2[2]="timedatectl list-timezones | grep -i buenos → America/Argentina/Buenos_Aires.
timedatectl set-timezone America/Argentina/Buenos_Aires"
PASO_SOL[2]="timedatectl set-timezone America/Argentina/Buenos_Aires"
PASO_OK[2]="date ya dice -03: los mismos segundos, otros anteojos. timedatectl cambió el enlace
/etc/localtime y todos los programas que arranquen de ahora en adelante lo ven.
Con export TZ=… solo habría cambiado tu shell; los servicios seguirían en UTC."
verificar_2() {
    check_eq "timedatectl dice la zona pedida" America/Argentina/Buenos_Aires "$(_zona)"
    case $(_localtime) in */zoneinfo/America/Argentina/Buenos_Aires) pass "/etc/localtime apunta a esa zona" ;;
        *) fail "/etc/localtime apunta a esa zona" "…/zoneinfo/America/Argentina/Buenos_Aires" "$(_localtime)" ;; esac
}

PASO_TIPO[3]=respuesta
PASO_TXT[3]="¿A qué archivo apunta ahora /etc/localtime? (Lo que dice el enlace.)"
PASO_RESP[3]='@_localtime|@_localtime_abs'
PASO_AYUDA[3]="Es un enlace simbólico: hay un comando que muestra a dónde apunta."
PASO_AYUDA2[3]="readlink /etc/localtime (o ls -l, lo que sigue a la flecha)."
PASO_SOL[3]="readlink /etc/localtime"
PASO_OK[3]="Un archivo de /usr/share/zoneinfo: ahí están las reglas de cada zona (cuándo cambia la
hora, cuántas horas de diferencia). La zona del sistema no es más que este enlace; por eso
ln -sf a mano también funciona, pero timedatectl no se equivoca de ruta."

PASO_TXT[4]="Agregá una fuente de hora para chrony: el servidor hora.example.org, con iburst, en un archivo
tuyo de /etc/chrony/sources.d que chrony de verdad lea."
PASO_AYUDA[4]="Una línea server, en sources.d. Fijate qué archivos lee sourcedir (man chrony.conf)."
PASO_AYUDA2[4]="echo 'server hora.example.org iburst' > /etc/chrony/sources.d/lab.sources (con .sources: un
lab.conf se ignora). En un servidor con chrony corriendo: chronyc reload sources."
PASO_SOL[4]="echo 'server hora.example.org iburst' > /etc/chrony/sources.d/lab.sources"
PASO_OK[4]="Con chrony corriendo, chronyc reload sources la sumaría y chronyc sources la mostraría.
El nombre del archivo importa: sourcedir lee solo los que terminan en .sources. Un lab.conf
quedaría ahí, prolijo e ignorado, sin un solo aviso."
verificar_4() {
    if en_lab 'grep -qE "^ *server +hora\.example\.org( .*)? iburst" /etc/chrony/sources.d/*.sources' 2>/dev/null; then pass "la fuente está en un .sources de sources.d"; else fail "la fuente está en un .sources de sources.d" "server hora.example.org iburst" "no está (¿otro nombre de archivo?)"; fi
}

PASO_TIPO[5]=respuesta
PASO_TXT[5]="¿El servicio chrony está activo en lab? Respondé con la palabra que da systemctl."
PASO_RESP[5]='inactive|inactivo'
PASO_AYUDA[5]="systemctl tiene un subcomando que contesta con una palabra (lección de systemd)."
PASO_AYUDA2[5]="systemctl is-active chrony. Y systemctl status chrony te dice por qué (la condición)."
PASO_SOL[5]="systemctl is-active chrony"
PASO_OK[5]="inactive: chrony no arranca en un contenedor (su unidad lo condiciona: no tiene sentido
ajustar un reloj que es del kernel de tu VM). Tu fuente queda escrita para cuando corra
en una máquina de verdad; en el examen, chronyc sources tiene que mostrarla."

cierre() {
    cat <<'EOF'
  1. Si cambiás la zona horaria, ¿cambia la hora del kernel? ¿Qué cambia?
  2. ¿Qué es /etc/localtime, y qué hace timedatectl set-timezone con él?
  3. ¿Por qué una fuente en sources.d/lab.conf no hace nada?
  4. ¿Por qué chrony no corre adentro de lab?
EOF
}
