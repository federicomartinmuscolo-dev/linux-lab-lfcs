# Lección del Aula · servicios de red, parte 2 de 2: compartir una carpeta por NFS (exportarla,
# montarla, que dure, y root_squash). Versión 4 (cápsula). Sigue a nginx. En tu VM, con sudo: el
# servidor y el cliente son la misma VM (un contenedor sin privilegios no puede ser servidor NFS).
# Todo va en /srv/practica-nfs, /mnt/practica-nfs y /etc/exports.d/practica.exports.
LECCION_ID=nfs
LECCION_VERSION=4
LECCION_SUDO=1
LECCION_TITULO="Servicios 2/2: compartir una carpeta por NFS (exports, mount, fstab y root_squash)"
LECCION_ATOMO="nfs"
LECCION_MINUTOS=25
LECCION_COMANDOS="exportfs showmount"
LECCION_REQUIERE="exportfs showmount mount.nfs"
LECCION_INSTALAR="sudo apt install nfs-kernel-server   (trae el servidor y el cliente)"
LECCION_APRENDES='NFS comparte una carpeta de un servidor para montarla en otras máquinas, como si fuera local; /etc/exports (o exports.d/*.exports): RUTA CLIENTE(opciones), sin espacio antes del paréntesis; exportfs -ra aplica y showmount -e muestra lo exportado; en el cliente, mount -t nfs y en fstab con _netdev y nofail; root_squash: el root del cliente es nobody en el servidor'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: una carpeta del servidor, montada en el cliente"
teoria_1() {
    cat <<'EOF'
NFS deja que una carpeta de un SERVIDOR se monte en otras máquinas (los CLIENTES), como si
fuera un disco local (lección de montar): los mismos archivos, para todos.

   servidor: /srv/practica-nfs   ──red──►   cliente: /mnt/practica-nfs
             (exportada)                            (montada)

En el servidor, qué se comparte y con quién va en /etc/exports, o en un archivo propio
/etc/exports.d/NOMBRE.exports (con esa terminación; si la carpeta no existe, se crea con
mkdir -p y exportfs la lee igual). Una línea por carpeta:

   /srv/practica-nfs   127.0.0.1(rw,sync,no_subtree_check)
   └─ RUTA             └─ CLIENTE(OPCIONES)    ⚠ sin espacio antes del paréntesis

   CLIENTE      una IP, una red (192.168.1.0/24), un nombre, o * (cualquiera)
   rw / ro      lectura y escritura, o solo lectura
   sync, async  escribir antes de contestar, o contestar antes (sync es lo seguro)
   no_subtree_check   evita un control lento e innecesario (el valor recomendado)

   sudo exportfs -ra         releer los exports y aplicarlos (sin reiniciar nada)
   sudo exportfs -v          lo que exporta ahora, con todas las opciones
   showmount -e SERVIDOR     lo que exporta un servidor, visto desde un cliente

En esta lección el servidor y el cliente son tu VM: el cliente es 127.0.0.1. Con otra
máquina, es lo mismo con su IP.

Demo 1: el servicio del servidor NFS, y lo que exporta hoy.
EOF
}

TEORIA_TIT[2]="Montarla, que dure, y quién es root del otro lado"
teoria_2() {
    cat <<'EOF'
En el cliente se monta como un disco, pero QUÉ es servidor:ruta:

   sudo mount -t nfs 127.0.0.1:/srv/practica-nfs /mnt/practica-nfs
   findmnt -t nfs4                    los montajes NFS (Ubuntu usa la versión 4)

En /etc/fstab, con dos opciones que importan:

   127.0.0.1:/srv/practica-nfs  /mnt/practica-nfs  nfs  defaults,_netdev,nofail  0 0

   _netdev     es de red: montarla DESPUÉS de que haya red (si no, falla al arrancar)
   nofail      si el servidor no contesta, arrancar igual (lección de montar)

ROOT_SQUASH. Del otro lado, el root del cliente NO es root: el servidor lo trata como
nobody (si no, cualquier root de cualquier cliente sería dueño de tus archivos). Por eso
una carpeta compartida para escribir suele quedar de nobody:nogroup:

   sudo chown nobody:nogroup /srv/practica-nfs

no_root_squash lo desactiva (root es root): solo para casos puntuales, y sabiendo por qué.
Los usuarios comunes se reconocen por su NÚMERO (UID), no por el nombre: el 1000 del
cliente es el 1000 del servidor, se llame como se llame.

Demo 2: lo que ve un cliente cuando le pregunta al servidor.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ 127.0.0.1 (rw)   con espacio
    rw se aplica a TODOS, y 127.0.0.1 queda con las opciones por defecto (ro).   → 127.0.0.1(rw)
  ✘ editar exports y no correr exportfs -ra
    El servidor sigue con lo de antes.   → sudo exportfs -ra
  ✘ en fstab sin _netdev
    Intenta montar antes de que haya red.   → defaults,_netdev,nofail
  ✘ "Permission denied" al escribir como root en el cliente
    root_squash: sos nobody del otro lado.   → chown nobody:nogroup (o un usuario común)

Machete:

  /etc/exports.d/X.exports:  RUTA CLIENTE(rw,sync,no_subtree_check)
  sudo exportfs -ra · sudo exportfs -v · showmount -e SERVIDOR
  sudo mount -t nfs SERVIDOR:RUTA PUNTO · findmnt -t nfs4 · sudo umount PUNTO
  fstab:  SERVIDOR:RUTA  PUNTO  nfs  defaults,_netdev,nofail  0 0

Dónde leerlo:

  man exports    →  /root_squash   /no_subtree_check   (y los ejemplos, al final: /EXAMPLE)
  man exportfs   →  /-r   /-a   ·   man nfs  →  /_netdev   (las opciones del cliente)
EOF
}

preparar() {
    nfs_limpiar >/dev/null 2>&1 || return 1
}

_srv=/srv/practica-nfs
_mnt=/mnt/practica-nfs

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="el servicio del servidor NFS, y lo que exporta hoy"
DEMO_CMD[1]='systemctl is-active nfs-server
ls /etc/exports.d 2>/dev/null; grep -v "^#" /etc/exports | grep -c .
cat /var/lib/nfs/etab'
DEMO_TXT[1]="nfs-server está active (lo arrancó el paquete) y no exporta nada: /etc/exports solo tiene
comentarios y etab, lo vigente, está vacío. Vas a sumar tu carpeta en exports.d."

DEMO_TIT[2]="lo que ve un cliente cuando le pregunta al servidor"
DEMO_CMD[2]='showmount -e 127.0.0.1'
DEMO_TXT[2]="La lista de exportaciones del servidor (vacía todavía). Es lo primero que se prueba desde un
cliente: si tu carpeta no aparece acá, el problema está en el servidor y no en el mount."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TXT[1]="En el servidor: creá /srv/practica-nfs, de nobody:nogroup, y exportala a 127.0.0.1 de lectura y
escritura (con sync y no_subtree_check), en /etc/exports.d/practica.exports. Aplicalo."
PASO_AYUDA[1]="mkdir y chown; una línea RUTA CLIENTE(opciones) en el archivo; y el comando que relee los exports."
PASO_AYUDA2[1]="sudo mkdir -p /srv/practica-nfs && sudo chown nobody:nogroup /srv/practica-nfs
echo '/srv/practica-nfs 127.0.0.1(rw,sync,no_subtree_check)' | sudo tee /etc/exports.d/practica.exports
sudo exportfs -ra   y   showmount -e 127.0.0.1"
PASO_SOL[1]="sudo mkdir -p $_srv && sudo chown nobody:nogroup $_srv && echo '$_srv 127.0.0.1(rw,sync,no_subtree_check)' | sudo tee /etc/exports.d/practica.exports >/dev/null && sudo exportfs -ra"
PASO_OK[1]="showmount -e 127.0.0.1 ya la lista: el servidor la ofrece. exportfs -ra leyó exports y
exports.d y aplicó todo, sin cortar a nadie. Sin -ra, el archivo estaba bien y el servidor
seguía exportando lo de antes (nada)."
verificar_1() {
    local o; o=$(nfs_exportado $_srv)
    case $o in 127.0.0.1\(*) pass "exporta $_srv a 127.0.0.1" ;; *) fail "exporta $_srv a 127.0.0.1" "en /var/lib/nfs/etab (exportfs -ra)" "${o:-no la exporta}" ;; esac
    case $o in *"(rw,"*|*",rw,"*) pass "de lectura y escritura" ;; *) fail "de lectura y escritura" "rw" "${o:-no la exporta}" ;; esac
    if grep -qE "^ *$_srv +127\.0\.0\.1\(" /etc/exports.d/practica.exports 2>/dev/null; then pass "en exports.d/practica.exports"; else fail "en exports.d/practica.exports" "$_srv 127.0.0.1(…)" "no está ahí (¿un espacio antes del paréntesis?)"; fi
    check_eq "la carpeta es de nobody:nogroup" "nobody:nogroup" "$(stat -c %U:%G $_srv 2>/dev/null)"
}

PASO_TXT[2]="En el cliente (la misma VM): montala en /mnt/practica-nfs."
PASO_AYUDA[2]="mount con el tipo nfs y QUÉ como servidor:ruta. La carpeta del punto de montaje, antes."
PASO_AYUDA2[2]="sudo mkdir -p /mnt/practica-nfs && sudo mount -t nfs 127.0.0.1:/srv/practica-nfs /mnt/practica-nfs
Comprobalo: findmnt -t nfs4"
PASO_SOL[2]="sudo mkdir -p $_mnt && sudo mount -t nfs 127.0.0.1:$_srv $_mnt"
PASO_OK[2]="findmnt dice nfs4 y 127.0.0.1:/srv/practica-nfs: lo que escribas en /mnt/practica-nfs va a
parar a /srv/practica-nfs, en el servidor. Con otra máquina sería igual, con su IP. Si el
export no estaba (paso 1), mount decía 'access denied by server'."
verificar_2() {
    check_eq "montada en $_mnt" "127.0.0.1:$_srv" "$(findmnt -no SOURCE $_mnt 2>/dev/null)"
    case $(findmnt -no FSTYPE $_mnt 2>/dev/null) in nfs*) pass "por NFS" ;; *) fail "por NFS" "nfs4" "$(findmnt -no FSTYPE $_mnt 2>/dev/null)" ;; esac
}

PASO_TXT[3]="Que se monte en cada arranque: una línea en /etc/fstab para /mnt/practica-nfs, de red y que no
trabe el arranque si el servidor no está. Probala con mount -a."
PASO_AYUDA[3]="QUÉ es servidor:ruta, el tipo es nfs y en opciones van las dos que dicen 'de red' y 'si falla, seguí'."
PASO_AYUDA2[3]="echo '127.0.0.1:/srv/practica-nfs /mnt/practica-nfs nfs defaults,_netdev,nofail 0 0' | sudo tee -a /etc/fstab
sudo systemctl daemon-reload; sudo umount /mnt/practica-nfs; sudo mount -a; findmnt -t nfs4"
PASO_SOL[3]="echo '127.0.0.1:$_srv $_mnt nfs defaults,_netdev,nofail 0 0' | sudo tee -a /etc/fstab >/dev/null && sudo systemctl daemon-reload && sudo umount $_mnt && sudo mount -a"
PASO_OK[3]="mount -a la volvió a montar desde fstab: al arrancar va a pasar lo mismo, después de que
haya red (_netdev). Si el servidor no contesta, nofail deja arrancar igual. Sin _netdev,
systemd podía intentar montarla antes de la red y fallar en cada arranque."
verificar_3() {
    local l; l=$(fstab_de $_mnt)
    check_eq "fstab tiene la línea, como nfs" "127.0.0.1:$_srv nfs" "$(awk '{print $1, $3}' <<< "$l")"
    case ,$(awk '{print $4}' <<< "$l"), in *,_netdev,*) pass "con _netdev" ;; *) fail "con _netdev" "defaults,_netdev,nofail" "${l:-sin línea}" ;; esac
    case ,$(awk '{print $4}' <<< "$l"), in *,nofail,*) pass "con nofail" ;; *) fail "con nofail" "defaults,_netdev,nofail" "${l:-sin línea}" ;; esac
    check_eq "y está montada" "127.0.0.1:$_srv" "$(findmnt -no SOURCE $_mnt 2>/dev/null)"
}

PASO_TIPO[4]=respuesta
PASO_TXT[4]="Como root en el cliente: sudo touch /mnt/practica-nfs/de-root.txt. En el servidor
(/srv/practica-nfs), ¿de qué usuario es ese archivo?"
PASO_RESP[4]='nobody'
PASO_AYUDA[4]="Crealo y miralo con ls -l del lado del servidor. ¿Qué le hace root_squash a root?"
PASO_AYUDA2[4]="sudo touch /mnt/practica-nfs/de-root.txt; ls -l /srv/practica-nfs/de-root.txt"
PASO_SOL[4]="sudo touch $_mnt/de-root.txt && stat -c %U $_srv/de-root.txt"
PASO_OK[4]="nobody: el root del cliente llega 'aplastado' (root_squash). Por eso la carpeta es de
nobody:nogroup; si fuera de root con 755, el touch daba 'Permission denied' aunque lo
hicieras con sudo. Un archivo de tu usuario, en cambio, queda con tu UID."

PASO_TIPO[5]=respuesta
PASO_TXT[5]="¿Qué opción de exports deja que el root del cliente sea root también en el servidor?"
PASO_RESP[5]='no_root_squash'
PASO_AYUDA[5]="Es la que desactiva lo del paso 4."
PASO_AYUDA2[5]="man exports → /root_squash"
PASO_SOL[5]="echo no_root_squash"
PASO_OK[5]="no_root_squash: cualquier root de un cliente sería dueño de todo lo exportado. Se usa poco y a
propósito (por ejemplo, un servidor de copias que tiene que conservar los dueños). Lo que
dejaste en tu VM (export, montaje y fstab) lo limpia el desafío nfs al empezar cada sala."

cierre() {
    cat <<'EOF'
  1. ¿Qué pasa si escribís 127.0.0.1 (rw), con un espacio?
  2. ¿Para qué sirve _netdev en fstab?
  3. ¿Por qué root del cliente no es root en el servidor? ¿Qué hay que hacer para poder escribir?
  4. ¿Qué muestra showmount -e, y por qué es lo primero que se prueba?
EOF
}
