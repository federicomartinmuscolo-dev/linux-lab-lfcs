# Lección del Aula · usuarios y grupos, parte 2 de 2: contraseñas que vencen y crear cuentas
# (desbloquea "usuarios-grupos"). Versión 4 (cápsula). Cierra la serie usuarios → usuarios-cambios.
LECCION_ID=usuarios-cambios
LECCION_VERSION=4
LECCION_TITULO="Usuarios y grupos 2/2: contraseñas que vencen, y crear y cambiar cuentas"
LECCION_ATOMO=usuarios-grupos
LECCION_MINUTOS=25
LECCION_COMANDOS="chage useradd usermod gpasswd groupadd groupdel groupmod userdel adduser"
# passwd -S (el estado de la contraseña) se explica en la parte 1; passwd tiene su lección con root
LECCION_ADELANTA="passwd"
LECCION_APRENDES='los vencimientos de /etc/shadow: chage -l y el estado de la contraseña; useradd -m -s: crear una cuenta con su home y su shell; usermod -G REEMPLAZA los grupos, -aG suma; gpasswd -a y -d; todo esto necesita root'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: contraseñas que vencen (chage, y passwd -S: lección de cuentas)"
teoria_1() {
    cat <<'EOF'
Los campos 3 a 8 de shadow se leen y se cambian con chage (change age). Tu propia cuenta
la podés MIRAR sin root:

   $ chage -l alumno
   Last password change                     : Sep 26, 2026
   Password expires                         : never
   Minimum number of days between password change : 0
   Maximum number of days between password change : 99999
   Number of days of warning before password expires : 7

   $ passwd -S alumno
   alumno P 2026-09-26 0 99999 7 -1
          │     │      │   │   │  └─ días de gracia (-1: sin límite)
          │     │      └───┴───┴──── mínimo, máximo, aviso
          │     └─────────────────── último cambio
          └───────────────────────── P: con contraseña · L: bloqueada · NP: sin

Cambiarlos sí es de root (y es materia de la LFCS):

   chage -M 90 ana        la contraseña dura 90 días como máximo (campo 5)
   chage -m 1 ana         hay que esperar 1 día entre cambios (campo 4)
   chage -W 14 ana        avisar 14 días antes (campo 6)
   chage -E 2027-03-31 ana   la CUENTA vence ese día (campo 8: ni con contraseña entra)
   chage -d 0 ana         fuerza a cambiarla en el próximo ingreso

Los valores con los que nacen las cuentas nuevas salen de /etc/login.defs (PASS_MAX_DAYS,
PASS_MIN_DAYS, PASS_WARN_AGE, UID_MIN…): cambiarlo ahí no toca a las que ya existen.

Demo 1: chage -l y passwd -S de tu cuenta.
EOF
}

TEORIA_TIT[2]="Crear y cambiar cuentas: useradd, usermod, groupadd (con root)"
teoria_2() {
    cat <<'EOF'
Estos comandos escriben en /etc/passwd, shadow y group, así que piden root. Hoy los vas a
ESCRIBIR en un script y el Aula los revisa simulados; en el acto de root los corrés.

   useradd -m -s /bin/bash -G devs,proyecto -c "Eva Gómez" eva
      -m           crea el home (/home/eva) copiando /etc/skel. ¡Sin -m, no hay home!
      -s SHELL     la shell (sin -s, la de /etc/default/useradd: en Ubuntu, /bin/sh)
      -G a,b       grupos SECUNDARIOS, separados por coma y sin espacios
      -g GRUPO     el grupo PRIMARIO (sin -g, se crea uno con el mismo nombre)
      -u UID · -c "comentario" · -d HOME · -e FECHA (vencimiento de la cuenta)
   passwd eva      después, la contraseña (sin ella, la cuenta no puede entrar)

   adduser eva    la versión 'amable' de Debian y Ubuntu: pregunta todo y crea el home.
                  Cómodo a mano; en scripts y en el examen se usa useradd.

usermod cambia una cuenta que ya existe, con casi las mismas opciones:

   usermod -s /bin/zsh eva          otra shell
   usermod -L eva · usermod -U eva  bloquear y desbloquear (el ! del campo 2)
   usermod -aG proyecto eva           SUMAR a eva al grupo proyecto

   ⚠ La trampa más famosa: -G solo REEMPLAZA la lista entera de grupos secundarios.
     usermod -G proyecto eva   deja a eva SOLO en proyecto: fuera de devs (y de sudo).
     Con -a (append) se suma. Siempre -aG.

   Otras formas de sumar a alguien a un grupo:
     gpasswd -a eva proyecto    ·   adduser eva proyecto   (Debian)
   Y de sacarlo:  gpasswd -d eva proyecto

Grupos y bajas:

   groupadd -g 1600 web     crear un grupo (con GID elegido)
   groupdel web · groupmod -n nuevo viejo
   userdel eva              borra la cuenta, pero deja su home y sus archivos
   userdel -r eva           y también el home y la casilla de correo

Los cambios de grupo valen en la PRÓXIMA sesión: eva tiene que volver a entrar (o usar
newgrp o sg) para que su proceso lleve el grupo nuevo (lección de umask y grupos).

Demo 2: lo que diría el simulador con useradd y con usermod -G sin -a.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ usermod -G proyecto eva   y eva perdió sudo
    -G reemplaza la lista de secundarios.     → usermod -aG proyecto eva
  ✘ useradd eva   y eva no tiene home, y su shell es /bin/sh
    useradd hace lo mínimo.                   → useradd -m -s /bin/bash eva
  ✘ useradd -G devs, proyecto eva   y error     → la lista con coma y SIN espacios
  ✘ sumaste a eva a un grupo y 'id' (en su sesión) no lo muestra
    El grupo se carga al entrar.              → que vuelva a entrar, o newgrp
  ✘ grep ana /etc/passwd   y aparece mariana  → getent passwd ana   (o grep '^ana:')
  ✘ userdel eva   y quedó /home/eva           → userdel -r eva

Machete:

  getent passwd USR · getent group GRP · id USR · groups USR
  awk -F: '$3 >= 1000' /etc/passwd          cuentas de personas
  chage -l USR · passwd -S USR              vencimiento y estado de la contraseña
  useradd -m -s /bin/bash -G a,b USR        alta (+ passwd USR)
  usermod -aG GRP USR · gpasswd -d USR GRP  sumar a un grupo, sacar de un grupo

Dónde leerlo:

  man 5 passwd · man 5 shadow · man 5 group      el formato de cada campo
  man useradd  →  /-m   /-G      man usermod  →  /-a   (la advertencia sobre -G)
  man chage    →  /-l   /-M      man login.defs →  /UID_MIN

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    cat > passwd.txt <<'EOF'
root:x:0:0:root:/root:/bin/bash
daemon:x:1:1:daemon:/usr/sbin:/usr/sbin/nologin
bin:x:2:2:bin:/bin:/usr/sbin/nologin
www-data:x:33:33:www-data:/var/www:/usr/sbin/nologin
backup:x:34:34:backup:/var/backups:/usr/sbin/nologin
sshd:x:105:65534::/run/sshd:/usr/sbin/nologin
nobody:x:65534:65534:nobody:/nonexistent:/usr/sbin/nologin
ana:x:1000:1000:Ana Pérez:/home/ana:/bin/bash
bruno:x:1001:1001:Bruno Díaz:/home/bruno:/bin/zsh
carla:x:1002:1002:Carla Ruiz:/home/carla:/usr/sbin/nologin
dario:x:1003:100::/srv/dario:/bin/bash
EOF
    cat > shadow.txt <<'EOF'
root:*:20400:0:99999:7:::
daemon:*:20400:0:99999:7:::
ana:$6$Xy3kQ$9fQhB2lW0c1v8yQ4eT7uNw:20410:0:90:7:::
bruno:!$6$Ab9pZ$0kLm2Rt5Vw8xYz1cD4fGh:20390:0:99999:7:::
carla:!:20400:0:99999:7:::
dario:$6$Qw7eR$5tYu8iOp1aSd4fGh7jKl:20415:1:30:14::20800:
EOF
    cat > group.txt <<'EOF'
root:x:0:
adm:x:4:ana
sudo:x:27:ana,dario
users:x:100:
ana:x:1000:
bruno:x:1001:
carla:x:1002:
devs:x:1500:ana,bruno
proyecto:x:1501:bruno
EOF
}

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="chage -l y passwd -S de tu cuenta"
DEMO_CMD[1]='chage -l "$USER"
passwd -S "$USER"'
DEMO_TXT[1]="Son los campos 3 a 8 de tu línea de shadow, leídos sin ser root (chage y passwd
tienen permiso especial para mostrar TU cuenta). 99999 de máximo quiere decir 'no vence'.
La P de passwd -S: tiene contraseña. Una L sería bloqueada."

DEMO_TIT[2]="por dentro: el simulador del Aula, con useradd y con usermod"
DEMO_CMD[2]='printf "%s\n" "useradd -m -s /bin/bash -G devs,proyecto eva" "usermod -G proyecto bruno" > prueba.sh
cat prueba.sh
useradd() { echo "  useradd recibió: $*"; }; usermod() { echo "  usermod recibió: $*"; }; source prueba.sh'
DEMO_TXT[2]="Ahí useradd y usermod fueron reemplazados por 'grabadoras' (funciones que solo
anotan qué opciones recibieron): no se creó ninguna cuenta. Así revisa el Aula tus pasos
11 y 12, con PATH vacío para que nada real se ejecute. En una máquina de verdad,
ese usermod -G sin -a dejaría a bruno SOLO en proyecto:
lo sacaría de devs."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TIPO[1]=respuesta
PASO_TXT[1]="En shadow.txt: ¿cada cuántos días, como MÁXIMO, tiene que cambiar su contraseña dario?"
PASO_RESP[1]='30'
PASO_AYUDA[1]="Contá los campos de shadow: el máximo es el quinto."
PASO_AYUDA2[1]="Los campos 3 a 6 son: último cambio, mínimo, máximo y aviso (man 5 shadow). Para
dario: 20415 (último cambio), 1 (mínimo), ___ (máximo), 14 (aviso)."
PASO_SOL[1]="grep '^dario:' shadow.txt | cut -d: -f5"
PASO_OK[1]="30: la contraseña de dario dura un mes; 14 días antes empieza a avisar.
Se pone con chage -M 30 dario, y el mínimo de 1 día con chage -m 1 (para que no la
cambie y la vuelva a poner al instante).
Su campo 8 (20800) es otra cosa: el día en que vence la CUENTA entera (chage -E)."

PASO_TIPO[2]=respuesta
PASO_TXT[2]="Pensalo con group.txt: bruno está en devs y proyecto. Alguien corre  usermod -G web bruno
¿En cuántos grupos SECUNDARIOS queda bruno?"
PASO_RESP[2]='1|uno|uno solo|en 1'
PASO_AYUDA[2]="¿-G suma o reemplaza?"
PASO_AYUDA2[2]="man usermod, en -G: la lista nueva REEMPLAZA a la anterior; si el usuario estaba en
un grupo que no está en la lista, lo sacan. Para sumar hace falta -a (append)."
PASO_SOL[2]='echo 1'
PASO_OK[2]="Uno: web. -G reemplazó la lista entera, y bruno salió de devs y de proyecto.
Es el error más caro: con usermod -G proyecto vos, te sacás de sudo y te quedás sin root.
Siempre usermod -aG GRUPO USUARIO (o gpasswd -a USUARIO GRUPO)."

PASO_TXT[3]="Para el día que tengas root: escribí en alta.sh el comando que crea la cuenta eva, CON su
home, con /bin/bash como shell y en los grupos secundarios devs y proyecto. (El Aula lo
revisa con comandos simulados: no se crea nada.)"
PASO_AYUDA[3]="useradd, con una opción para cada cosa: el home, la shell y los grupos."
PASO_AYUDA2[3]="useradd por defecto no crea el home y usa /bin/sh. -m crea el home, -s pone la shell,
-G la lista de grupos secundarios (con coma y sin espacios). La forma:
echo 'useradd -m -s ___ -G ___,___ eva' > alta.sh"
PASO_SOL[3]="echo 'useradd -m -s /bin/bash -G devs,proyecto eva' > alta.sh"
PASO_OK[3]="Con root, eso crearía eva con /home/eva (copiado de /etc/skel), bash, y en devs y
proyecto. Su grupo primario sería uno nuevo llamado eva (USERGROUPS_ENAB en login.defs).
Faltaría passwd eva: sin contraseña, no puede entrar.
adduser eva hace casi lo mismo preguntando; en el examen y en scripts, useradd."
verificar_3() {
    [ -f alta.sh ] || { fail "alta.sh tiene el comando" "un archivo alta.sh" "no existe"; return; }
    local c r
    IFS=$'\t' read -r c r < <(simular alta.sh useradd | grep '^useradd')
    [ "${c:-}" = useradd ] || { fail "alta.sh usa useradd" "una llamada a useradd" "ninguna"; return; }
    leer_opciones "$r" "sGgucdekKpb" "shell groups gid uid comment home-dir expiredate skel key password base-dir"
    if [ -n "${OPT[m]-}${OPT[create-home]-}" ]; then pass "crea el home"; else fail "crea el home" "una opción para crear el home" "no está"; fi
    check_eq "la shell es /bin/bash" /bin/bash "${OPT[s]-${OPT[shell]-}}"
    check_eq "los grupos secundarios son devs y proyecto" "$(printf 'devs\nproyecto')" "$(conjunto_lista "${OPT[G]-${OPT[groups]-}}")"
    check_eq "la cuenta se llama eva" eva "${POS[-1]-}"
}

PASO_TXT[4]="Y en sumar.sh: el comando que SUMA a dario al grupo proyecto, sin sacarlo de los grupos
en los que ya está."
PASO_AYUDA[4]="usermod, con -G y la opción que hace que sume en vez de reemplazar."
PASO_AYUDA2[4]="usermod -G solo reemplaza la lista (paso 2). Con -a (append) se agrega a la lista que
ya tiene. Van juntas: -aG GRUPO. También sirve gpasswd -a USUARIO GRUPO."
PASO_SOL[4]="echo 'usermod -aG proyecto dario' > sumar.sh"
PASO_OK[4]="usermod -aG proyecto dario lo suma a proyecto y lo deja en sudo.
gpasswd -a dario proyecto y adduser dario proyecto (en Debian) hacen lo mismo.
Y recordá: el grupo nuevo le vale a dario recién cuando vuelva a entrar (o con newgrp)."
verificar_4() {
    [ -f sumar.sh ] || { fail "sumar.sh tiene el comando" "un archivo sumar.sh" "no existe"; return; }
    local c r ok=0 motivo="ninguna llamada a usermod, gpasswd ni adduser"
    while IFS=$'\t' read -r c r; do
        case $c in
            usermod) leer_opciones "$r" "GgsdlLcueUfp" "groups gid shell home login comment uid expiredate inactive password"
                     if [ -z "${OPT[a]-}${OPT[append]-}" ]; then motivo="usermod sin -a: así REEMPLAZA los grupos"
                     elif ! conjunto_lista "${OPT[G]-${OPT[groups]-}}" | grep -qx proyecto; then motivo="usermod no recibe el grupo proyecto"
                     elif [ "${POS[-1]-}" != dario ]; then motivo="usermod no es para dario"
                     else ok=1; fi ;;
            gpasswd) leer_opciones "$r" "adMArg" "add delete members administrators"
                     [ "${OPT[a]-${OPT[add]-}}" = dario ] && [ "${POS[-1]-}" = proyecto ] && ok=1 || motivo="gpasswd sin -a dario proyecto" ;;
            adduser) [ "$r" = $'dario\tproyecto' ] && ok=1 || motivo="adduser con otros argumentos" ;;
        esac
    done < <(simular sumar.sh usermod gpasswd adduser)
    if [ "$ok" = 1 ]; then pass "sumar.sh suma a dario a proyecto sin sacarlo de sus grupos"; else fail "sumar.sh suma a dario a proyecto sin sacarlo de sus grupos" "sumar, no reemplazar" "$motivo"; fi
}

cierre() {
    cat <<'EOF'
  1. ¿Qué te dice chage -l? ¿Dónde están guardados esos datos?
  2. ¿Por qué  usermod -G web bruno  es peligroso? ¿Qué agrega la -a?
  3. ¿Qué hace useradd sin -m?
EOF
}
