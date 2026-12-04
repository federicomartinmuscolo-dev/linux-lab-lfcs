# Lección del Aula · el arranque, parte 2 de 3: los módulos del kernel (cargar, con opciones, que
# carguen al arrancar y bloquearlos). Versión 4 (cápsula). Sigue a targets. En tu VM, con sudo: un
# contenedor comparte el kernel de la VM y no puede cargar módulos. Todo va en archivos practica*.
LECCION_ID=modulos
LECCION_VERSION=4
LECCION_SUDO=1
LECCION_TITULO="El arranque 2/3: los módulos del kernel (modprobe, modules-load.d y modprobe.d)"
LECCION_ATOMO=""
LECCION_MINUTOS=25
LECCION_COMANDOS="lsmod modinfo modprobe insmod rmmod"
LECCION_REQUIERE="lsmod modinfo modprobe"
LECCION_INSTALAR="(vienen con Ubuntu: paquete kmod)"
LECCION_APRENDES='un módulo es un pedazo del kernel que se carga cuando hace falta (un .ko de /lib/modules); lsmod y modinfo para mirar; modprobe y modprobe -r para cargar y descargar, con sus dependencias; /etc/modules-load.d: qué módulos cargar al arrancar; /etc/modprobe.d: options, blacklist e install'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: el kernel, por piezas"
teoria_1() {
    cat <<'EOF'
El kernel no trae todo adentro: los controladores de cada placa, de cada sistema de archivos
o de cada protocolo vienen como MÓDULOS, archivos .ko que se cargan cuando hacen falta:

   /lib/modules/$(uname -r)/kernel/…     los módulos de ESTE kernel (uname -r: su versión)

   lsmod                  los cargados ahora (nombre, tamaño, cuántos lo usan, quiénes)
   modinfo NOMBRE         qué es: description, depends, filename y sus parm (las opciones)
   sudo modprobe NOMBRE   cargarlo, con los que necesite antes (depends)
   sudo modprobe NOMBRE opción=valor   cargarlo con una opción
   sudo modprobe -r NOMBRE            descargarlo (si nadie lo usa)

insmod y rmmod hacen lo mismo pero a mano: sin dependencias y con la ruta del .ko. Se usa
modprobe. Los módulos son del kernel: un contenedor (como lab) usa el de tu VM y no puede
cargarlos. Por eso esta lección va en tu VM, con sudo.

Para practicar, dummy: crea interfaces de red de mentira (dummy0, dummy1…), sin cables ni
riesgo. Su opción numdummies dice cuántas. Se ven con ip -br link show type dummy.

Demo 1: lo que hay cargado, y la ficha de dummy.
EOF
}

TEORIA_TIT[2]="Que dure: modules-load.d y modprobe.d"
teoria_2() {
    cat <<'EOF'
modprobe vale hasta reiniciar. Para que dure, dos carpetas con archivos .conf:

   /etc/modules-load.d/NOMBRE.conf   QUÉ cargar al arrancar: un módulo por línea
       dummy
   /etc/modprobe.d/NOMBRE.conf       CÓMO cargarlos (lo lee modprobe, siempre):
       options dummy numdummies=3    las opciones de un módulo
       blacklist floppy              que no se cargue SOLO (por el hardware que aparece)
       install floppy /bin/false     que no se cargue NUNCA: modprobe corre /bin/false

blacklist frena la carga automática, pero un sudo modprobe floppy lo carga igual. Para
bloquearlo del todo, la línea install. Y ojo: options se aplica al CARGAR; si el módulo
ya estaba cargado, hay que descargarlo y volver a cargarlo.

   modprobe -n -v NOMBRE                qué haría, sin hacerlo (-n: en seco)
   modprobe --showconfig | grep NOMBRE  lo que leyó, en el orden en que lo leyó

El orden importa: modprobe junta los .conf de /etc/modprobe.d y de /usr/lib/modprobe.d (los
del sistema), los lee por orden alfabético y, si una opción se repite, gana la ÚLTIMA. systemd
trae systemd.conf con options dummy numdummies=0 (para que dummy no cree interfaces solo): un
practica.conf va antes y pierde. Por eso acá el de las opciones se llama zz-practica.conf.

En esta lección los archivos llevan practica en el nombre: así se distinguen de los del
sistema, y la próxima lección (o una sala) los limpia.

Demo 2: lo que ya bloquea Ubuntu en modprobe.d.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ options en un archivo y el módulo ya cargado
    No cambia nada hasta recargarlo.   → modprobe -r y modprobe
  ✘ blacklist y creer que está bloqueado
    A mano se carga igual.   → install NOMBRE /bin/false
  ✘ la opción está en el archivo y no se aplica
    Otro .conf que se lee después la pisa.   → modprobe --showconfig | grep NOMBRE
  ✘ un archivo sin .conf en modprobe.d
    Se ignora.   → NOMBRE.conf
  ✘ modules-load.d con options adentro
    Ahí va solo el nombre.   → las opciones, en modprobe.d

Machete:

  lsmod · modinfo NOMBRE · modinfo -F parm NOMBRE · sudo modprobe NOMBRE [opción=valor]
  sudo modprobe -r NOMBRE · modprobe -n -v NOMBRE · modprobe --showconfig
  /etc/modules-load.d/X.conf: NOMBRE   ·   /etc/modprobe.d/X.conf: options | blacklist | install

Dónde leerlo:

  man modprobe          →  /-r, --remove   /-n, --dry-run
  man modprobe.d        →  /^ +options   /^ +blacklist   /^ +install   /PRECEDENCE
  man modules-load.d    →  el formato (un nombre por línea)
EOF
}

preparar() {
    arranque_limpiar >/dev/null 2>&1 || return 1
}

_conf() { cat /etc/modprobe.d/zz-practica.conf 2>/dev/null; }

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="lo que hay cargado, y la ficha de dummy"
DEMO_CMD[1]='lsmod | head -n 6
lsmod | grep -c .
modinfo dummy | grep -E "^(filename|description|depends|parm)"'
DEMO_TXT[1]="Más de cien módulos cargados: controladores de VMware, de discos, de red. La columna Used by
dice quién depende de cada uno. dummy no está cargado; su ficha dice dónde está el .ko y
que acepta una opción: numdummies."

DEMO_TIT[2]="lo que ya bloquea Ubuntu en modprobe.d"
DEMO_CMD[2]='ls /etc/modprobe.d
grep -h "^blacklist" /etc/modprobe.d/*.conf | head -n 5'
DEMO_TXT[2]="Ubuntu ya trae listas negras: módulos que no quiere que se carguen solos (controladores viejos
o que chocan con otros). Tu practica.conf va a ir al lado, con el mismo formato."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TIPO[1]=respuesta
PASO_TXT[1]="¿Cómo se llama la opción (el parámetro) que acepta el módulo dummy?"
PASO_RESP[1]='numdummies'
PASO_AYUDA[1]="La ficha del módulo lista sus parámetros en las líneas parm."
PASO_AYUDA2[1]="modinfo dummy (línea parm), o solo eso: modinfo -F parm dummy"
PASO_SOL[1]="modinfo -F parm dummy | cut -d: -f1"
PASO_OK[1]="numdummies: cuántas interfaces dummy crea al cargarse. Antes de usar un módulo, modinfo:
qué hace, de qué depende y qué opciones tiene. Una opción mal escrita no da error al
cargar: el kernel la ignora (con un aviso en su registro) y queda el valor por defecto."

PASO_TXT[2]="Cargá el módulo dummy, ahora, con DOS interfaces."
PASO_AYUDA[2]="modprobe, con sudo, el nombre y la opción con su valor."
PASO_AYUDA2[2]="sudo modprobe dummy numdummies=2. Comprobalo: lsmod | grep dummy y ip -br link show type dummy"
PASO_SOL[2]="sudo modprobe dummy numdummies=2"
PASO_OK[2]="lsmod ya lo lista e ip muestra dummy0 y dummy1: el kernel ganó un controlador sin
reiniciar. Pero es hasta el próximo arranque: después, dummy no se carga.
Sin numdummies=2 habría creado una sola (el valor por defecto)."
verificar_2() {
    if lsmod | grep '^dummy ' >/dev/null; then pass "dummy está cargado"; else fail "dummy está cargado" "en lsmod" "no está"; fi
    check_eq "con dos interfaces" 2 "$(dummies)"
}

PASO_TXT[3]="Que dure: que dummy se cargue al arrancar, con TRES interfaces. Usá /etc/modules-load.d/practica.conf
y /etc/modprobe.d/zz-practica.conf, y recargalo para que ahora también sean tres."
PASO_AYUDA[3]="En uno va el nombre; en el otro, una línea options. Después, descargalo y cargalo de nuevo."
PASO_AYUDA2[3]="echo dummy | sudo tee /etc/modules-load.d/practica.conf
echo 'options dummy numdummies=3' | sudo tee /etc/modprobe.d/zz-practica.conf
sudo modprobe -r dummy && sudo modprobe dummy   (sin opción: la toma del archivo)"
PASO_SOL[3]="echo dummy | sudo tee /etc/modules-load.d/practica.conf >/dev/null && echo 'options dummy numdummies=3' | sudo tee /etc/modprobe.d/zz-practica.conf >/dev/null && sudo modprobe -r dummy && sudo modprobe dummy"
PASO_OK[3]="Tres interfaces, y el modprobe sin opciones las creó: la opción salió de zz-practica.conf,
que se lee después de systemd.conf (con practica.conf, ganaba su numdummies=0). Al arrancar, systemd lee modules-load.d y carga dummy, con la misma opción. Sin recargar, el
archivo estaba bien pero seguían siendo dos."
verificar_3() {
    if grep -qx ' *dummy *' /etc/modules-load.d/practica.conf 2>/dev/null; then pass "modules-load.d/practica.conf carga dummy"; else fail "modules-load.d/practica.conf carga dummy" "una línea: dummy" "$(cat /etc/modules-load.d/practica.conf 2>/dev/null | head -n1)"; fi
    if _conf | grep -qE '^ *options +dummy +numdummies=3 *$'; then pass "modprobe.d/zz-practica.conf tiene la opción"; else fail "modprobe.d/zz-practica.conf tiene la opción" "options dummy numdummies=3" "$(_conf | head -n1)"; fi
    check_eq "y ahora son tres interfaces" 3 "$(dummies)"
}

PASO_TXT[4]="En el mismo /etc/modprobe.d/zz-practica.conf (sin borrar la opción): que el módulo floppy no se
cargue solo NI a mano."
PASO_AYUDA[4]="Dos líneas: la de la lista negra, y la que reemplaza la carga por un comando que no hace nada."
PASO_AYUDA2[4]="printf 'blacklist floppy\ninstall floppy /bin/false\n' | sudo tee -a /etc/modprobe.d/zz-practica.conf
(-a: agregar). Comprobalo: modprobe -n -v floppy"
PASO_SOL[4]="printf 'blacklist floppy\ninstall floppy /bin/false\n' | sudo tee -a /etc/modprobe.d/zz-practica.conf >/dev/null"
PASO_OK[4]="modprobe -n -v floppy ya no dice insmod: dice install /bin/false. Si alguien (o algo) pide
floppy, corre /bin/false y falla. La opción de dummy sigue ahí: tee -a agrega; sin -a, la
habrías borrado."
verificar_4() {
    if _conf | grep -qE '^ *options +dummy +numdummies=3'; then pass "la opción de dummy sigue"; else fail "la opción de dummy sigue" "options dummy numdummies=3" "no está (¿se pisó el archivo?)"; fi
    if _conf | grep -qE '^ *blacklist +floppy *$'; then pass "floppy en la lista negra"; else fail "floppy en la lista negra" "blacklist floppy" "no está"; fi
    case $(modprobe -n -v floppy 2>&1) in *"install /bin/false"*|*"install /usr/bin/false"*|*"install /bin/true"*|*"install /usr/bin/true"*) pass "y no se carga ni a mano" ;;
        *) fail "y no se carga ni a mano" "modprobe -n -v floppy: install /bin/false" "$(modprobe -n -v floppy 2>&1 | head -n1)" ;; esac
}

PASO_TIPO[5]=respuesta
PASO_TXT[5]="Si practica.conf tuviera SOLO blacklist floppy (sin la línea install), ¿sudo modprobe floppy lo cargaría? sí o no."
PASO_RESP[5]='sí|si'
PASO_AYUDA[5]="¿Qué frena blacklist: la carga automática o cualquier carga?"
PASO_AYUDA2[5]="man modprobe.d → /^ +blacklist"
PASO_SOL[5]="echo sí"
PASO_OK[5]="Sí: blacklist solo frena la carga automática (cuando aparece un hardware que lo pide). A mano
se carga igual; para cerrarlo del todo, install. Lo que dejaste en practica.conf queda en tu
VM: la próxima lección del arranque (o una sala) lo limpia."

cierre() {
    cat <<'EOF'
  1. ¿Qué es un módulo, y por qué un contenedor no puede cargar uno?
  2. ¿Qué diferencia hay entre modprobe y insmod?
  3. ¿Qué va en modules-load.d y qué en modprobe.d?
  4. ¿Por qué blacklist no alcanza para bloquear un módulo?
EOF
}
