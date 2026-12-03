# Lección del Aula · LXD, parte 2 de 2: snapshots, la red de seguridad (desbloquea "lxd")
# Versión 4 (cápsula). Cierra la serie lxd → snapshots. Necesita el contenedor lab de la parte 1.
LECCION_ID=snapshots
LECCION_VERSION=4
LECCION_TITULO="LXD 2/2: snapshots, la red de seguridad del laboratorio"
LECCION_ATOMO=lxd
LECCION_MINUTOS=20
LECCION_COMANDOS="lxc cloud-init"
LECCION_REQUIERE="lxc"
LECCION_INSTALAR="hacé primero la parte 1 (aula empezar lxd)"
LECCION_APRENDES='un snapshot es una foto del contenedor; lxc snapshot lab NOMBRE la saca; lxc restore lab NOMBRE vuelve a ella; lxc info lab los lista; lxc delete lab/NOMBRE borra uno'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: un snapshot es una foto del contenedor"
teoria_1() {
    cat <<'EOF'
Un SNAPSHOT es una foto del contenedor completo en un momento: archivos, usuarios,
configuración. Volver a él deshace TODO lo que pasó después.

   lxc snapshot lab limpio         sacar la foto (con nombre)
   lxc info lab                    la lista de snapshots, al final
   lxc restore lab limpio          volver a esa foto (lo de después se pierde)
   lxc delete lab/limpio           borrar un snapshot
   lxc copy lab/limpio otro        un contenedor nuevo a partir de un snapshot

El laboratorio del Acto V funciona así:

   1. al terminar esta lección, lab tiene un snapshot 'limpio'
   2. cada lección y cada sala con root empieza con lxc restore lab limpio
   3. adentro hacés lo que pida (crear cuentas, dar sudo, cambiar dueños…) y el motor
      lo revisa desde afuera
   4. si rompés algo, no importa: la próxima vez arranca de 'limpio' otra vez

   Si un día querés empezar de cero:  lxc restore lab limpio  (y listo).

Compará con tu VM: un snapshot de VMware hace lo mismo, pero tarda y pesa GBs. En LXD es
instantáneo, y por eso se puede usar en cada sala.

Demo 1: un snapshot por dentro: cuánto pesa y cómo se ve en lxc info. Demo 2: LXD en tu VM.
EOF
}

TEORIA_TIT[2]="Errores típicos, machete y dónde leerlo"
teoria_2() {
    cat <<'EOF'
Los errores que más aparecen, y POR QUÉ pasan:

  ✘ 'permission denied' en el socket de lxd
    No estás en el grupo lxd (o no volviste a entrar después de agregarte).   → id

  ✘ lxc launch   y 'No storage pool found'
    Falta inicializar.   → lxd init --auto

  ✘ lxc exec lab bash -c 'ls -l'   y lxc se queja de la opción -l
    Faltó el --: lxc creyó que -c y -l eran para él.   → lxc exec lab -- bash -c 'ls -l'

  ✘ el contenedor no tiene IP (lxc list vacío en IPV4)
    Todavía está arrancando (DHCP).   → esperá unos segundos

  ✘ lxc delete lab   y 'The instance is currently running'
    Primero pararlo.   → lxc stop lab, o lxc delete -f lab

  ✘ hiciste lxc restore y desapareció lo que habías hecho
    Es exactamente lo que hace: vuelve a la foto.

  ✘ dar el grupo lxd (o docker: lección de docker) a cualquiera
    Equivale a darle root.

Machete:

  lxd init --auto · lxc storage list · lxc network list · lxc profile show default
  lxc remote list · lxc image list [ubuntu: 26.04] · lxc launch IMAGEN NOMBRE
  lxc list · lxc info NOMBRE · lxc stop/start/restart · lxc delete [-f] NOMBRE
  lxc exec NOMBRE -- COMANDO · lxc exec NOMBRE -- bash · lxc exec NOMBRE -- su - ubuntu
  lxc file push ARCH NOMBRE/RUTA/ · lxc file pull NOMBRE/RUTA . · lxc file edit
  lxc snapshot NOMBRE FOTO · lxc restore NOMBRE FOTO · lxc delete NOMBRE/FOTO

Dónde leerlo:

  lxc no trae página de man: man lxc no existe. La ayuda está en el mismo comando:
     lxc --help · lxc launch --help · lxc help snapshot
  Y en la documentación oficial, documentation.ubuntu.com/lxd (no hay internet en el
  examen: lo que vale es --help).

Con esto ya podés ir a los pasos: aula paso
EOF
}

_tiene_snap() { lxc info "$LAB" 2>/dev/null | grep -qw "$1"; }

preparar() {
    printf 'nota que viene de la VM\n' > nota.txt
}

# ── demos ───────────────────────────────────────────────────────────────────
DEMO_TIT[2]="LXD en tu VM: la versión, el almacenamiento y la red"
DEMO_CMD[2]='lxc version
lxc storage list
lxc network list | grep -E "NAME|lxdbr0"'
DEMO_TXT[2]="lxc version muestra el cliente y el servidor (el demonio lxd). El almacenamiento 'default'
y la red lxdbr0 los creó lxd init: todos los contenedores van a usar esos dos. La red tiene
su propia IP (10.x.x.1): es la puerta de enlace de los contenedores."

DEMO_TIT[1]="los contenedores y sus snapshots"
DEMO_CMD[1]='lxc list -c ns4S
lxc storage info default | grep -E "space used|total space"'
DEMO_TXT[1]="lxc list con columnas a elección: nombre, estado, IPv4 y cuántos snapshots tiene. El
almacenamiento muestra cuánto ocupan todos los contenedores juntos: un Ubuntu entero cabe
en unos cientos de MB porque no trae kernel ni drivers."

# ── pasos ───────────────────────────────────────────────────────────────────
_ip_lab() { local r; r=$(lxc list "$LAB" -c 4 -f csv 2>/dev/null); echo "${r%% *}"; }

PASO_TXT[1]="Sacale a lab un snapshot llamado limpio. (Es el que van a usar las lecciones con root.) Antes,
asegurate de que terminó su primer arranque: lxc exec lab -- cloud-init status --wait"
PASO_AYUDA[1]="lxc tiene un subcomando para sacar la foto, con nombre."
PASO_AYUDA2[1]="lxc snapshot CONTENEDOR NOMBRE. Después, lxc info lab lo muestra al final, en Snapshots.
La forma: lxc snapshot lab limpio. (cloud-init status --wait espera a que cloud-init, el que
arma la máquina en el primer arranque, termine: crea el usuario ubuntu, entre otras cosas.)"
PASO_SOL[1]='lxc exec $LAB -- cloud-init status --wait >/dev/null; lxc snapshot $LAB limpio'
PASO_OK[1]="lab tiene su snapshot limpio: una foto con hola.txt y nota.txt adentro.
Cada lección y cada sala del Acto V empiezan volviendo a esta foto, así que lo que hagas
adentro nunca se acumula. Si alguna vez lo querés rehacer: lxc delete lab/limpio y otra vez.
¿Por qué esperar a cloud-init? Si la foto se saca antes de que cree al usuario ubuntu, lo
crea de nuevo en CADA restauración, con el primer UID libre: los UID cambian solos."
verificar_1() { if [ -z "$(lab_falta)" ]; then pass "lab tiene el snapshot limpio"; else fail "lab tiene el snapshot limpio" "un snapshot llamado limpio" "$(lab_falta)"; fi; }

PASO_TXT[2]="Ahora rompé algo a propósito: borrá /root/hola.txt adentro de lab."
PASO_AYUDA[2]="Un rm adentro, con lxc exec."
PASO_AYUDA2[2]="lxc exec lab -- rm /root/hola.txt (no hace falta bash -c: no hay redirecciones ni
comodines que tenga que procesar la shell de adentro)."
PASO_SOL[2]='lxc exec $LAB -- rm -f /root/hola.txt'
PASO_OK[2]="hola.txt ya no está adentro. En una máquina de verdad, sin respaldo, eso sería para
siempre.
En tu VM no cambió nada: el rm corrió en el árbol de archivos del contenedor.
Ahora vas a ver para qué sacaste la foto."
verificar_2() { if en_lab 'test -e /root/hola.txt' 2>/dev/null; then fail "/root/hola.txt ya no está" "borrado" "sigue ahí"; else pass "/root/hola.txt ya no está"; fi; }

PASO_TXT[3]="Volvé lab a su snapshot limpio, y comprobá que hola.txt volvió."
PASO_AYUDA[3]="El subcomando para volver a una foto."
PASO_AYUDA2[3]="lxc restore CONTENEDOR FOTO. Deshace TODO lo que pasó después de la foto (no solo el
borrado). La forma: lxc restore lab limpio"
PASO_SOL[3]='lxc restore $LAB limpio; sleep 2'
PASO_OK[3]="hola.txt está de vuelta: el contenedor quedó exactamente como en la foto.
Así funciona el laboratorio del Acto V: rompés tranquilo, y la próxima lección empieza de
cero sola. (lxc restore lab limpio también te sirve a vos, cuando quieras.)"
verificar_3() {
    check_eq "hola.txt volvió" "hola desde afuera" "$(en_lab 'cat /root/hola.txt' 2>/dev/null)"
    check_eq "lab sigue corriendo" RUNNING "$(lxc list "$LAB" -c s -f csv 2>/dev/null)"
}

PASO_TXT[4]="Sacale a lab otro snapshot más, llamado con-nota."
PASO_AYUDA[4]="El mismo comando del paso 1, con otro nombre."
PASO_AYUDA2[4]="lxc snapshot lab con-nota. Después mirá lxc info lab: al final, en Snapshots, están los dos."
PASO_SOL[4]='lxc snapshot $LAB con-nota'
PASO_OK[4]="lab tiene dos fotos: limpio y con-nota. Podés tener las que quieras: cada una guarda
solo lo que cambió desde la anterior, así que pesan poco.
En un servidor de verdad: un snapshot antes de cada cambio grande (un upgrade, una migración)."
verificar_4() { if _tiene_snap con-nota; then pass "lab tiene el snapshot con-nota"; else fail "lab tiene el snapshot con-nota" "un snapshot llamado con-nota" "no está en lxc info"; fi; }

PASO_TXT[5]="Para cerrar: borrá el snapshot con-nota (limpio se queda: lo usan las lecciones con root)."
PASO_AYUDA[5]="Un snapshot se nombra como CONTENEDOR/SNAPSHOT, y se borra con delete."
PASO_AYUDA2[5]="lxc delete lab/con-nota. ¡Ojo con la barra! lxc delete lab, sin la barra, borraría el
contenedor entero."
PASO_SOL[5]='lxc delete $LAB/con-nota'
PASO_OK[5]="Se fue con-nota y quedó limpio. lxc delete lab/NOMBRE borra una foto; lxc delete lab, el
contenedor con todas sus fotos (y si está corriendo, pide -f).
Por eso conviene leer dos veces un delete antes del Enter."
verificar_5() { if _tiene_snap con-nota; then fail "ya no está el snapshot con-nota" "borrado" "sigue en lxc info"; else pass "ya no está el snapshot con-nota"; fi; _tiene_snap limpio && pass "limpio sigue ahí" || fail "limpio sigue ahí" "el snapshot limpio" "no está"; }

cierre() {
    cat <<'EOF'
  1. ¿Qué es un snapshot, y por qué pesa poco?
  2. ¿Qué diferencia hay entre lxc delete lab y lxc delete lab/limpio?
  3. ¿Por qué cada lección con root empieza volviendo a limpio?
EOF
}
