# Lección del Aula · el arranque, parte 1 de 3: los targets de systemd (el modo en que arranca la
# máquina). Versión 4 (cápsula). Abre la serie targets → modulos → grub (el desafío "arranque" lo
# desbloquea la parte 3). Adentro del contenedor lab, como root.
LECCION_ID=targets
LECCION_VERSION=4
LECCION_LXD=1
LECCION_TITULO="El arranque 1/3: los targets de systemd (get-default, set-default e isolate)"
LECCION_ATOMO=""
LECCION_MINUTOS=20
LECCION_COMANDOS="systemctl"
LECCION_INSTALAR="hacé primero la lección lxd (aula empezar lxd)"
LECCION_APRENDES='un target es un grupo de unidades: el "modo" en que queda la máquina; graphical, multi-user, rescue y emergency; get-default y set-default (el enlace /etc/systemd/system/default.target); isolate: cambiar de target ahora, sin reiniciar; list-dependencies: qué arrastra un target'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: el arranque termina en un target"
teoria_1() {
    cat <<'EOF'
Al encender: el firmware (BIOS o UEFI) carga GRUB; GRUB carga el kernel; el kernel arranca
systemd, el proceso 1. Y systemd levanta… ¿qué? Lo que pida el TARGET por defecto.

Un target es una unidad (como un .service) que no hace nada por sí misma: AGRUPA. Dice "para
estar en este modo, tienen que estar estas unidades". Los de siempre:

   graphical.target     todo, más el escritorio (si lo hay)       ← multi-user + pantalla
   multi-user.target    todos los servicios, red, varios usuarios ← un servidor
   rescue.target        lo mínimo, con / montado, para reparar (pide la clave de root)
   emergency.target     menos todavía: / de solo lectura, casi nada más

   systemctl get-default                 con cuál arranca
   systemctl set-default multi-user.target    cambiarlo (para el próximo arranque)
   systemctl list-dependencies multi-user.target   qué arrastra (en árbol)

El por defecto es un ENLACE (lección de enlaces): /etc/systemd/system/default.target.
set-default lo crea o lo cambia; si no existe, vale el de /usr/lib/systemd/system.

En un servidor sin escritorio, graphical y multi-user quedan casi iguales: graphical
"quiere" multi-user y agrega poco. Igual, en el examen se pide el que digan.

Demo 1: el target de lab, de dónde sale, y qué arrastra multi-user.
EOF
}

TEORIA_TIT[2]="Cambiar de modo ya: isolate (y rescue en el arranque)"
teoria_2() {
    cat <<'EOF'
set-default vale para el PRÓXIMO arranque. Para cambiar de modo AHORA:

   systemctl isolate multi-user.target   arranca lo que pide ese target y DETIENE lo demás
   systemctl rescue                      lo mismo que isolate rescue.target
   systemctl is-active graphical.target  para comprobar en cuál estás

isolate es fuerte: lo que no forma parte del target nuevo se apaga (en un servidor de
verdad, rescue corta la red y te deja en la consola). Por eso, sobre ssh, mejor no.

¿Y si la máquina no arranca? En el menú de GRUB, la tecla e edita la línea del kernel por
UNA vez; al final de la línea que empieza con linux se agrega:

   systemd.unit=rescue.target            arrancar en rescue (o emergency.target)

y Ctrl+x arranca con eso. Es la llave para reparar un fstab roto o una contraseña olvidada
(eso es en la consola de la máquina: en lab no hay GRUB, la lección de grub lo muestra).

Demo 2: los targets activos en lab ahora mismo.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ set-default y esperar que cambie algo ya
    Vale al arrancar.   → isolate, si lo querés ahora
  ✘ isolate rescue.target por ssh
    Corta la red: te quedás afuera.   → en la consola, o set-default y reiniciar
  ✘ ln -s a mano al target equivocado
    Funciona, pero es fácil errarle a la ruta.   → systemctl set-default
  ✘ systemctl enable graphical.target
    Los targets por defecto no se "habilitan".   → set-default

Machete:

  systemctl get-default · systemctl set-default NOMBRE.target
  systemctl isolate NOMBRE.target · systemctl is-active NOMBRE.target
  systemctl list-dependencies NOMBRE.target · systemctl list-units --type=target
  readlink /etc/systemd/system/default.target
  en GRUB (una vez): e, y al final de la línea linux: systemd.unit=rescue.target

Dónde leerlo:

  man systemctl        →  /get-default   /isolate
  man systemd.special  →  /multi-user.target   /rescue.target   /emergency.target
  man bootup           →  el arranque, de punta a punta, en un dibujo
EOF
}

preparar() {
    lab_restaurar || return 1
}

_default() { en_lab 'systemctl get-default' 2>/dev/null; }
_enlace() { en_lab 'readlink /etc/systemd/system/default.target' 2>/dev/null; }
_enlace_abs() { en_lab 'readlink -f /etc/systemd/system/default.target' 2>/dev/null; }

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="el target de lab, de dónde sale, y qué arrastra multi-user"
DEMO_CMD[1]='lxc exec $LAB -- systemctl get-default
lxc exec $LAB -- bash -c "ls -l /etc/systemd/system/default.target 2>&1; ls -l /usr/lib/systemd/system/default.target"
lxc exec $LAB -- systemctl list-dependencies --no-pager multi-user.target | head -n 8'
DEMO_TXT[1]="lab arranca en graphical.target, y todavía no hay enlace en /etc/systemd/system: vale el
de /usr/lib (el que trae el paquete). list-dependencies muestra el árbol: multi-user arrastra
servicios como cron y dbus (● activos, ○ no)."

DEMO_TIT[2]="los targets activos en lab ahora mismo"
DEMO_CMD[2]='lxc exec $LAB -- systemctl list-units --type=target --no-pager --no-legend | head -n 12'
DEMO_TXT[2]="Varios a la vez: los targets se apilan (sysinit, basic, network, multi-user, graphical…).
Estar en graphical es tener activos todos los que él pide, en cadena."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TIPO[1]=respuesta
PASO_TXT[1]="Adentro de lab: ¿con qué target arranca hoy? (El nombre completo, como lo dice systemctl.)"
PASO_RESP[1]='graphical.target'
PASO_AYUDA[1]="systemctl tiene un subcomando que contesta solo eso."
PASO_AYUDA2[1]="systemctl get-default"
PASO_SOL[1]="systemctl get-default"
PASO_OK[1]="graphical.target: el que traen las imágenes de Ubuntu, aunque no haya escritorio. En un
servidor da casi lo mismo que multi-user, pero el examen va a pedir uno en particular.
Si no lo mirabas antes de cambiarlo, no sabrías a qué volver."

PASO_TXT[2]="Que lab arranque, de ahora en adelante, en el modo de servidor: multi-user.target."
PASO_AYUDA[2]="El subcomando que fija el target por defecto (el par de get-default)."
PASO_AYUDA2[2]="systemctl set-default multi-user.target"
PASO_SOL[2]="systemctl set-default multi-user.target 2>/dev/null"
PASO_OK[2]="systemctl dice 'Created symlink…': set-default no es más que un enlace. Vale para el próximo
arranque; ahora mismo lab sigue en graphical (lo vas a cambiar en el paso 4).
Sin set-default, al reiniciar lab volvería a graphical: isolate solo no dura."
verificar_2() {
    check_eq "el target por defecto" multi-user.target "$(_default)"
}

PASO_TIPO[3]=respuesta
PASO_TXT[3]="¿A qué archivo apunta ahora /etc/systemd/system/default.target?"
PASO_RESP[3]='@_enlace|@_enlace_abs'
PASO_AYUDA[3]="Es un enlace simbólico: hay un comando que muestra a dónde apunta."
PASO_AYUDA2[3]="readlink /etc/systemd/system/default.target (o ls -l, lo que sigue a la flecha)."
PASO_SOL[3]="readlink /etc/systemd/system/default.target"
PASO_OK[3]="A la unidad multi-user.target que trae systemd, en /usr/lib/systemd/system. Lo de /etc manda
sobre lo de /usr/lib: por eso basta un enlace en /etc para cambiar el arranque (y borrarlo
lo devuelve al de fábrica)."

PASO_TXT[4]="Sin reiniciar: pasá lab al modo multi-user ya mismo (que graphical.target deje de estar activo)."
PASO_AYUDA[4]="set-default no alcanza: hace falta el subcomando que cambia de target AHORA."
PASO_AYUDA2[4]="systemctl isolate multi-user.target. Comprobalo: systemctl is-active graphical.target"
PASO_SOL[4]="systemctl isolate multi-user.target"
PASO_OK[4]="graphical.target quedó inactive y multi-user sigue active. isolate apagó lo que no era parte
del target nuevo (acá, casi nada). Con rescue.target habría apagado la red: por ssh, nunca.
Con solo set-default (paso 2), lab seguiría en graphical hasta reiniciar."
verificar_4() {
    check_eq "graphical.target ya no está activo" inactive "$(en_lab 'systemctl is-active graphical.target' 2>/dev/null)"
    check_eq "multi-user.target sigue activo" active "$(en_lab 'systemctl is-active multi-user.target' 2>/dev/null)"
}

PASO_TIPO[5]=respuesta
PASO_TXT[5]="¿Qué target arranca lo MÍNIMO: la raíz de solo lectura y casi ningún servicio? (El nombre completo.)"
PASO_RESP[5]='emergency.target'
PASO_AYUDA[5]="Son dos los de reparar; uno monta todo y arranca lo básico, el otro casi nada."
PASO_AYUDA2[5]="man systemd.special → /emergency.target"
PASO_SOL[5]="echo emergency.target"
PASO_OK[5]="emergency.target: para cuando ni rescue arranca (por ejemplo, un fstab que traba el montaje
de lo demás). rescue monta todo y levanta lo básico. A los dos se llega desde GRUB con
systemd.unit=…, y piden la contraseña de root."

cierre() {
    cat <<'EOF'
  1. ¿Qué es un target, y en qué se diferencia de un servicio?
  2. ¿Qué cambia set-default, y cuándo se nota?
  3. ¿Por qué isolate rescue.target por ssh es mala idea?
  4. Si una máquina no arranca por un fstab roto, ¿cómo llegás a repararla?
EOF
}
