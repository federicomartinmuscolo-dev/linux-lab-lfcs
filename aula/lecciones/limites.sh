# Lección del Aula · hora y límites, parte 2 de 2: los límites de recursos (ulimit, limits.d y los
# servicios) (desbloquea "hora-limites"). Versión 4 (cápsula). Cierra la serie hora → limites. Adentro
# del contenedor lab, como root; preparar crea a ana y a bruno (del grupo devs) y el servicio app.
LECCION_ID=limites
LECCION_VERSION=4
LECCION_LXD=1
LECCION_TITULO="Hora y límites 2/2: los límites de recursos (ulimit, limits.d y los servicios)"
LECCION_ATOMO=hora-limites
LECCION_MINUTOS=25
LECCION_COMANDOS="ulimit"
LECCION_INSTALAR="hacé primero la lección lxd (aula empezar lxd)"
LECCION_APRENDES='ulimit: los límites de un proceso (archivos abiertos, procesos), blando y duro; /etc/security/limits.d: usuario o @grupo, soft o hard, ítem y valor; se aplican al ENTRAR (su -, ssh), no a la sesión que ya está abierta; sin root se baja el blando, pero no se pasa el duro; un servicio de systemd no lee limits.d: LimitNOFILE= en su unidad'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: un techo por proceso, blando y duro"
teoria_1() {
    cat <<'EOF'
Repaso de la parte 1: la hora del kernel va en UTC y la zona son anteojos (timedatectl).

Cada proceso tiene TECHOS para lo que puede usar: cuántos archivos abiertos, cuántos
procesos puede tener su usuario, cuánta memoria… Se heredan: lo que tiene tu shell, lo
tienen los programas que lanzás desde ella. Cada techo tiene dos valores:

   BLANDO (soft)   el que vale ahora. El proceso lo puede subir… hasta el duro
   DURO   (hard)   el techo del techo. Sin root, solo se puede BAJAR (y no se vuelve a subir)

   ulimit -a           todos los blandos de tu shell (ulimit es de bash: help ulimit)
   ulimit -n           archivos abiertos (blando)     ulimit -Hn   el duro
   ulimit -u           procesos de tu usuario         ulimit -Hu   el duro
   ulimit -n 2048      cambiarlo para esta shell y sus hijos (sin root: hasta el duro)

¿Para qué sirve? "Too many open files" en una base de datos o un servidor web es el blando
de archivos (1024 por defecto) quedándose corto. Y un techo de procesos frena una "bomba
de procesos" (un script que se multiplica sin fin) antes de que tire la máquina.

   cat /proc/PID/limits    los techos de CUALQUIER proceso (lección del mapa del sistema)

Demo 1: los límites de ana al entrar, y los de un proceso en /proc.
EOF
}

TEORIA_TIT[2]="Para siempre: limits.d (al entrar) y los servicios (en su unidad)"
teoria_2() {
    cat <<'EOF'
ulimit cambia la shell actual. Para que una cuenta entre siempre con otros techos, van en
/etc/security/limits.conf o, mejor, un archivo por tema en /etc/security/limits.d/:

   /etc/security/limits.d/60-ana.conf
   # quién     tipo    ítem      valor
     ana       soft    nofile    2048        archivos abiertos, blando
     ana       hard    nofile    4096        archivos abiertos, duro
     @devs     hard    nproc     50          los del grupo devs: 50 procesos como mucho
     *         soft    core      0           todos: sin volcados de memoria

   (tipo "-" pone los dos a la vez. Ítems: nofile, nproc, core, fsize, memlock, cpu…)

Los aplica pam_limits AL ENTRAR (lección de cuentas: su -, ssh, la consola): la sesión que
ya estaba abierta sigue con los de antes. Para probar: su - ana -c 'ulimit -n'.

Los SERVICIOS de systemd no entran por ninguna puerta de esas: no leen limits.d. Su techo
va en la unidad, con un agregado (lección de servicios de systemd):

   systemctl edit app            crea /etc/systemd/system/app.service.d/override.conf
       [Service]
       LimitNOFILE=16384
   systemctl daemon-reload && systemctl restart app
   systemctl show app -p LimitNOFILE      y /proc/PID/limits para verlo de verdad

Demo 2: el servicio app, su techo en systemd y en /proc.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ escribís limits.d y la sesión abierta no cambia
    Se aplica al entrar.   → su - USUARIO, o salir y volver a entrar
  ✘ ulimit -n 8192 sin root: "Operation not permitted"
    Más alto que el duro.   → el duro lo sube root, en limits.d
  ✘ "devs hard nproc 50" y a los del grupo no les cambia nada
    Sin @ es un usuario llamado devs.   → @devs
  ✘ limits.d para el servicio de la base de datos, y sigue con 1024
    Los servicios no pasan por pam_limits.   → LimitNOFILE= en la unidad
  ✘ cambiás la unidad y el proceso no cambia
    Falta releer y reiniciar.   → systemctl daemon-reload && systemctl restart

Machete:

  ulimit -a · ulimit -n / -Hn · ulimit -u / -Hu · ulimit -n N (hasta el duro)
  /etc/security/limits.d/NN.conf:  usuario|@grupo|*  soft|hard|-  nofile|nproc|core  valor
  su - USUARIO -c 'ulimit -n'           probarlo como al entrar
  systemctl edit SERVICIO → [Service] LimitNOFILE=N · daemon-reload · restart
  systemctl show SERVICIO -p LimitNOFILE · cat /proc/PID/limits

Dónde leerlo:

  help ulimit · man limits.conf  →  /<item>   (la lista de ítems)
  man systemd.exec  →  /LimitNOFILE
EOF
}

preparar() {
    lab_restaurar || return 1
    en_lab "groupadd devs; useradd -m -s /bin/bash ana; useradd -m -s /bin/bash -G devs bruno
        printf '[Unit]\nDescription=app de prueba\n[Service]\nExecStart=/usr/bin/sleep infinity\n[Install]\nWantedBy=multi-user.target\n' > /etc/systemd/system/app.service
        systemctl daemon-reload; systemctl start app" >/dev/null 2>&1
}

_como() { en_lab "su - $1 -c '$2' 2>/dev/null" 2>/dev/null; }
_ana_n() { _como ana 'ulimit -n'; }
_ana_8192() { _como ana 'ulimit -n 8192 2>/dev/null; ulimit -n'; }
_app_soft() { en_lab 'grep "open files" /proc/$(systemctl show app -p MainPID --value)/limits' 2>/dev/null | tr -s ' ' | cut -d' ' -f4; }

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="los límites de ana al entrar, y los de un proceso en /proc"
DEMO_CMD[1]='lxc exec $LAB -- su - ana -c "ulimit -a | head -n 12"
lxc exec $LAB -- su - ana -c "echo blando \$(ulimit -n), duro \$(ulimit -Hn)"
lxc exec $LAB -- bash -c "grep -E \"Limit|open files|processes\" /proc/1/limits"'
DEMO_TXT[1]="ana entra con 1024 archivos abiertos de blando y un duro mucho más alto: puede subir el suyo
hasta ahí, sin pedirle nada a nadie. /proc/1/limits muestra los de systemd (el proceso 1):
cada proceso tiene su tabla de techos, con las dos columnas."

DEMO_TIT[2]="el servicio app: su techo en systemd y en /proc"
DEMO_CMD[2]='lxc exec $LAB -- systemctl show app -p LimitNOFILE -p LimitNOFILESoft
lxc exec $LAB -- bash -c "grep \"open files\" /proc/\$(systemctl show app -p MainPID --value)/limits"'
DEMO_TXT[2]="app corre con lo que le da systemd (1024 de blando), no con lo de limits.d: un servicio no
entra por su - ni por ssh. LimitNOFILESoft es el blando y LimitNOFILE el duro."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TIPO[1]=respuesta
PASO_TXT[1]="Adentro de lab: ¿cuántos archivos abiertos puede tener ana (el límite blando) cuando entra?"
PASO_RESP[1]='@_ana_n'
PASO_AYUDA[1]="Entrá como ana, como si fuera un login, y preguntale a ulimit."
PASO_AYUDA2[1]="su - ana -c 'ulimit -n' (con el guion: un login de verdad, que pasa por pam_limits)."
PASO_SOL[1]="su - ana -c 'ulimit -n'"
PASO_OK[1]="1024: el blando de siempre. Para un usuario común alcanza; para una base de datos o un
servidor web con muchas conexiones, se queda corto ('Too many open files').
Sin el guion, su no hace un login y no pasa por todo lo que pasa al entrar."

PASO_TXT[2]="Que ana entre con 2048 archivos abiertos de blando y 4096 de duro, en
/etc/security/limits.d/60-ana.conf. Probalo entrando como ana."
PASO_AYUDA[2]="Dos líneas: ana, soft o hard, nofile y el valor."
PASO_AYUDA2[2]="printf 'ana soft nofile 2048\nana hard nofile 4096\n' > /etc/security/limits.d/60-ana.conf
y su - ana -c 'ulimit -n; ulimit -Hn'"
PASO_SOL[2]="printf 'ana soft nofile 2048\nana hard nofile 4096\n' > /etc/security/limits.d/60-ana.conf"
PASO_OK[2]="Al entrar, ana tiene 2048 y 4096: pam_limits leyó el archivo en el login. Las sesiones de
ana que ya estaban abiertas siguen con 1024 hasta que vuelva a entrar.
Con solo la línea soft por encima del duro de antes, no habría servido: el blando no pasa al duro."
verificar_2() {
    check_eq "ana entra con 2048 de blando" 2048 "$(_como ana 'ulimit -Sn')"
    check_eq "y 4096 de duro" 4096 "$(_como ana 'ulimit -Hn')"
}

PASO_TXT[3]="Que los del grupo devs (bruno es uno) no puedan tener más de 50 procesos (duro), en un
archivo de limits.d."
PASO_AYUDA[3]="Para un grupo, el nombre va con un signo adelante."
PASO_AYUDA2[3]="echo '@devs hard nproc 50' > /etc/security/limits.d/60-devs.conf y
su - bruno -c 'ulimit -Hu'"
PASO_SOL[3]="echo '@devs hard nproc 50' > /etc/security/limits.d/60-devs.conf"
PASO_OK[3]="bruno entra con un techo de 50 procesos: un script suyo que se multiplique sin fin choca
contra el techo en vez de tirar la máquina. ana (que no es de devs) no cambia.
Sin la @, la regla sería para un usuario llamado devs, y a bruno no le pasaría nada."
verificar_3() {
    check_eq "bruno (de devs) tiene 50 procesos de duro" 50 "$(_como bruno 'ulimit -Hu')"
    if [ "$(_como ana 'ulimit -Hu')" = 50 ]; then fail "ana (que no es de devs) no cambia" "otro valor" "también 50"; else pass "ana (que no es de devs) no cambia"; fi
}

PASO_TIPO[4]=respuesta
PASO_TXT[4]="Como ana (sin root), probá subir su blando a 8192: su - ana -c 'ulimit -n 8192; ulimit -n'.
¿Qué valor queda?"
PASO_RESP[4]='@_ana_8192'
PASO_AYUDA[4]="¿8192 es más que el duro de ana? Leé el error y el número que queda."
PASO_AYUDA2[4]="El duro de ana es 4096 (paso 2): sin root, ulimit no lo puede pasar. Da 'Operation not
permitted' y el blando queda como estaba."
PASO_SOL[4]="su - ana -c 'ulimit -n 8192 2>/dev/null; ulimit -n'"
PASO_OK[4]="2048: el pedido falló ('Operation not permitted') y el blando quedó igual. Sin root se
puede mover el blando solo por DEBAJO del duro. Con ulimit -n 4000 habría andado.
Por eso, para que alguien pueda subir más, el duro lo sube root, en limits.d."

PASO_TXT[5]="El servicio app no lee limits.d. Que corra con 16384 archivos abiertos (blando y duro), con
un agregado de su unidad, y que el proceso que corre de verdad lo tenga."
PASO_AYUDA[5]="Un agregado de systemd con LimitNOFILE en [Service], releer y reiniciar."
PASO_AYUDA2[5]="systemctl edit app (o a mano: /etc/systemd/system/app.service.d/limites.conf) con
[Service] y LimitNOFILE=16384. Después: systemctl daemon-reload && systemctl restart app"
PASO_SOL[5]="mkdir -p /etc/systemd/system/app.service.d && printf '[Service]\nLimitNOFILE=16384\n' > /etc/systemd/system/app.service.d/limites.conf && systemctl daemon-reload && systemctl restart app"
PASO_OK[5]="/proc/PID/limits de app dice 16384: systemd le puso el techo al arrancarlo. Si solo hacías
daemon-reload, systemctl show ya lo diría, pero el proceso viejo seguiría con 1024 hasta
el restart. Con limits.d, nada: un servicio no entra por su - ni por ssh."
verificar_5() {
    check_eq "systemd tiene LimitNOFILE=16384" 16384 "$(en_lab 'systemctl show app -p LimitNOFILE --value' 2>/dev/null)"
    check_eq "el proceso de app tiene 16384 de blando" 16384 "$(_app_soft)"
}

cierre() {
    cat <<'EOF'
  1. ¿Qué diferencia hay entre el límite blando y el duro? ¿Cuál puede mover un usuario?
  2. ¿Cuándo se aplica lo de /etc/security/limits.d?
  3. ¿Por qué un servicio de systemd no toma lo que dice limits.d?
  4. ¿Qué hace la @ en una línea de limits.d?
EOF
}
