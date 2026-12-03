#!/usr/bin/env bash
# con-disco.sh COMANDO… → corre una prueba del Acto VII con un disco de práctica DE MENTIRA: una imagen
# de 6 GB en /tmp, como dispositivo loop (con sus particiones). Necesita sudo. Al terminar, limpia el
# disco (lo desmonta y saca sus líneas de /etc/fstab) y lo suelta. No toca tu disco de práctica real.
#   bash pruebas/con-disco.sh bash pruebas/aula.sh montar
#   bash pruebas/con-disco.sh bash pruebas/autojuego.sh almacenamiento 2
set -uo pipefail
RAIZ=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
[ $# -gt 0 ] || { echo "uso: bash pruebas/con-disco.sh COMANDO…" >&2; exit 2; }
sudo true || exit 1

IMG=$(mktemp /tmp/disco-qa.XXXXXX)
truncate -s 6G "$IMG"
DEV=$(sudo losetup -fP --show "$IMG") || { rm -f "$IMG"; exit 1; }
export LAB_DISCO=$DEV
echo "disco de práctica de mentira: $DEV ($IMG)"

limpiar() {
    ( ROGUE_HOME=$(mktemp -d); source "$RAIZ/motor/lib.sh"; disco_limpiar ) >/dev/null 2>&1
    sudo losetup -d "$DEV" 2>/dev/null
    rm -f "$IMG"
}
trap limpiar EXIT
"$@"
