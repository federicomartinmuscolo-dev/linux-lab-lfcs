#!/usr/bin/env bash
# progresion.sh — control de progresión de TODO el texto de las lecciones (no lo necesitás para
# estudiar). Recorre las lecciones en el orden de aula/orden.txt y, en cada una, busca nombres de
# comandos en todo lo que ve quien estudia: título, lo nuevo, teoría, demos, pasos, pistas,
# explicaciones y cierre. Un comando puede aparecer si:
#   · ya se enseñó: está en LECCION_COMANDOS de esta lección o de una anterior, o
#   · la misma línea avisa dónde se va a ver: "(lección de …)", "lo vas a ver…", "más adelante…".
# Lo demás se informa. Uso: bash pruebas/progresion.sh [lección] [-v]
#   -v  también lista los comandos que aparecen con aviso (para revisar que el aviso sea cierto)
set -uo pipefail

RAIZ=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
LECCIONES=$RAIZ/aula/lecciones
SOLO=""; VERBOSO=0
for a in "$@"; do case $a in -v) VERBOSO=1 ;; *) SOLO=$a ;; esac; done

# los comandos que se pueden nombrar: los de esta máquina (compgen) más los del examen que pueden
# no estar instalados. Palabras que también son castellano o texto común quedan afuera (ver abajo).
EXTRA="lxc lxd docker podman netplan nmcli ufw firewall-cmd nft iptables gdisk parted pvcreate vgcreate
lvcreate lvextend pvs vgs lvs mkswap swapon swapoff exportfs showmount quota setquota repquota sysctl
timedatectl hostnamectl chronyc resolvectl ss dig nslookup traceroute tracepath ping ssh-keygen
ssh-copy-id scp sftp rsync sshd visudo sudoedit gpasswd chpasswd chage groupadd groupdel groupmod
useradd usermod userdel vipw setfacl getfacl lsattr chattr systemd-analyze systemd-run journalctl
loginctl debugfs tune2fs dumpe2fs mkfs.ext4 mkfs.xfs xfs_growfs blkid lsblk findmnt fdisk sfdisk
wipefs e2fsck fsck losetup cryptsetup apt apt-get apt-cache apt-mark dpkg dpkg-deb dpkg-query
snap flatpak dnf rpm yum zypper vimtutor"
# palabras que son comandos pero también castellano o texto de salida: se cuentan solo en contexto
# de comando (seguidas de una opción con guion, o al principio de un renglón de código)
AMBIGUAS=" su id ip info help time test file less more top free watch yes true false link split
join paste look last pr fmt dir type w ex view set read host wait nice who sync
case for while if do done then else fi local return exit "
# una sola línea con espacios simples, así " $w " encuentra también la última palabra de cada renglón
AMBIGUAS=" $(echo $AMBIGUAS) "

mapfile -t TODOS < <( { bash -c 'compgen -c'; tr ' \n' '\n\n' <<< "$EXTRA"; } | grep -E '^[a-z][a-z0-9._+-]*$' | sort -u)
declare -A ES_CMD
for c in "${TODOS[@]}"; do ES_CMD[$c]=1; done
# texto común que coincide con algún comando instalado y nunca es un comando en las lecciones
NO_CMD="pro a de el la lo los las un una es en y o que con por para del al se no si más como pero
         su sus tu tus mi te me ya hay va ver ve sale hace eso esto esta este son ser fue era muy
         bien mal todo todos nada algo cada otro otra ese esa dos tres uno cero line lines error
         word words host name names user users group groups root bin lib usr var etc tmp home dev
         proc sys run opt srv mnt media boot new old ok on off out in is it as at be by to of or
         an and the not all any com net org www http https ftp mail log logs data file files dir
         list show status start stop enable disable restart reload add del delete get update
         upgrade install remove purge search policy check copy move links path paths mode
         size remote origin main master up down next prev back end open close write print
         shell no script scripts red exec builtin keyword init restore hash coreutils editor
         nologin login js css img backup tabs pico sum col ar make expand dirs bind tree timeout complete function sh readonly who comm service
         bits sos btrfs"
for c in $NO_CMD; do unset "ES_CMD[$c]"; done

lecciones_orden() { grep -v -E '^\s*(#|$)' "$RAIZ/aula/orden.txt"; }
meta() { ( set +u; source "$LECCIONES/$1.sh" >/dev/null 2>&1; eval "printf '%s' \"\${$2:-}\"" ); }

# todo el texto visible de una lección, renglón por renglón, con una etiqueta de dónde sale
texto_de() {
    ( set +u; cd "$(mktemp -d)" || exit
      source "$LECCIONES/$1.sh" >/dev/null 2>&1
      printf 'TITULO\t%s\n' "$LECCION_TITULO"
      printf 'APRENDES\t%s\n' "${LECCION_APRENDES:-}"
      for k in "${!TEORIA_TIT[@]}"; do
          printf 'TEORIA%s\t%s\n' "$k" "${TEORIA_TIT[k]}"
          teoria_"$k" 2>/dev/null | sed "s/^/TEORIA$k\t/"
      done
      declare -F teoria >/dev/null && teoria 2>/dev/null | sed 's/^/TEORIA\t/'
      for k in "${!DEMO_TIT[@]}"; do
          printf '%s\n' "${DEMO_TIT[k]}" | sed "s/^/DEMO$k-tit\t/"
          printf '%s\n' "${DEMO_CMD[k]:-}" | sed "s/^/DEMO$k-cmd\t/"
          printf '%s\n' "${DEMO_TXT[k]:-}" | sed "s/^/DEMO$k-txt\t/"
      done
      for k in "${!PASO_TXT[@]}"; do
          printf '%s\n' "${PASO_TXT[k]}" | sed "s/^/PASO$k-txt\t/"
          printf '%s\n' "${PASO_AYUDA[k]:-}" | sed "s/^/PASO$k-ayuda\t/"
          printf '%s\n' "${PASO_AYUDA2[k]:-}" | sed "s/^/PASO$k-ayuda2\t/"
          printf '%s\n' "${PASO_SOL[k]:-}" | sed "s/^/PASO$k-sol\t/"
          printf '%s\n' "${PASO_OK[k]:-}" | sed "s/^/PASO$k-ok\t/"
      done
      declare -F cierre >/dev/null && cierre 2>/dev/null | sed 's/^/CIERRE\t/'
      rm -rf "$PWD" )
}

# ¿la línea avisa dónde se ve ese tema? (eso permite nombrar algo que todavía no se enseñó)
AVISO='lecci[oó]n(es)? de|lecci[oó]n siguiente|lo (vas a ver|ves|verás)|vas a ver|se ve en|más adelante|parte [0-9]+ de la serie|Acto (II½|III|IV|V)|en la parte [0-9]'

declare -A ENSENA ENSENA_ID
pos=0
while read -r id; do
    pos=$((pos + 1))
    [ -f "$LECCIONES/$id.sh" ] || continue
    for c in $(meta "$id" LECCION_COMANDOS); do
        [[ $c =~ ^[a-z] ]] && [ -z "${ENSENA[$c]:-}" ] && { ENSENA[$c]=$pos; ENSENA_ID[$c]=$id; }
    done
done < <(lecciones_orden)

total=0; pos=0
while read -r id <&3; do
    pos=$((pos + 1))
    [ -n "$SOLO" ] && [ "$id" != "$SOLO" ] && continue
    [ -f "$LECCIONES/$id.sh" ] || continue
    salida=""; avisados=" "
    while IFS=$'\t' read -r donde linea; do
        # el código de las soluciones y demos ya lo controla pruebas/aula.sh; acá se mira igual,
        # porque quien estudia lo lee
        # sin URLs, y sin la página de man de la sección 5 (man 5 passwd es el formato de un archivo)
        # (y sin las bases de getent: getent passwd X no nombra al comando passwd)
        sin_comillas=$(sed -E "s/command not found//g; s/(getent +)(passwd|group|shadow|hosts|ahostsv4)/\\1/g; s/https?:[^ ]*//g; s/man +(5|-s *5) +[a-z.]+//g; s/(docker|podman) +[a-z]+/\\1/g" <<< "$linea")
        # palabras enteras: una letra con tilde también es letra (así "típico" no da "pico")
        palabras=$(perl -CSD -ne 'print "$1\n" while /(?<![\p{L}\p{N}_.\/\-@])([a-z][a-z0-9._+\-]*)(?![\p{L}\p{N}])/g' <<< "$sin_comillas" | sort -u)
        for w in $palabras; do
            w=${w%.}
            # gnuX es la versión GNU de X (lo explica la lección de buscar ayuda): cuenta como X
            [[ $w == gnu?* && -n "${ES_CMD[${w#gnu}]:-}" ]] && w=${w#gnu}
            [ -n "${ES_CMD[$w]:-}" ] || continue
            # dd y w son también teclas de vim: dd cuenta solo como "dd if=…", w nunca
            [ "$w" = w ] && continue
            if [ "$w" = dd ]; then grep -qE '(^|[ (|;])dd +(if|of|bs)=' <<< "$sin_comillas" || continue; fi
            # las ambiguas cuentan solo en contexto de comando
            if [[ $AMBIGUAS == *" $w "* ]]; then
                grep -qE "(^|[|;&\`\$( ]{1,3})$w( +-[-a-zA-Z]| +[^ ]+ *(\||>|<|$))|^ *\\\$ +$w\b|^ *$w( |$)" <<< "$sin_comillas" || continue
                [[ $donde == *-cmd || $donde == *-sol ]] || grep -qE "(^|[ (])$w +-|^ *\\\$ +$w\b|^ {2,}$w( |$)" <<< "$sin_comillas" || continue
            fi
            e=${ENSENA[$w]:-}
            [ -n "$e" ] && [ "$e" -le "$pos" ] && continue
            # una vez avisado dónde se ve, se puede volver a nombrar en el resto de la lección
            [[ $avisados == *" $w "* ]] && continue
            if grep -qiE "$AVISO" <<< "$linea"; then
                avisados+=" $w "
                [ "$VERBOSO" = 1 ] && salida+="  · $w con aviso [$donde]: ${linea:0:110}"$'\n'
                continue
            fi
            if [ -n "$e" ]; then que="se enseña después (${ENSENA_ID[$w]})"; else que="no se enseña en ninguna lección"; fi
            salida+="  ✘ $w — $que [$donde]: ${linea:0:110}"$'\n'
            total=$((total + 1))
        done
        # un renglón con aviso ("lo ves en la lección de…") deja nombrar, de ahí en adelante, todo
        # lo que nombra (también las palabras dudosas, como if o read)
        if grep -qiE "$AVISO" <<< "$linea"; then
            for w in $palabras; do w=${w%.}; [ -n "${ES_CMD[$w]:-}" ] && avisados+=" $w "; done
        fi
    done < <(texto_de "$id")
    if [ -n "$salida" ]; then printf '══ %s (%d)\n%s' "$id" "$pos" "$salida"; fi
done 3< <(lecciones_orden)
echo
echo "Nombres de comandos antes de tiempo: $total"
[ "$total" -eq 0 ]
