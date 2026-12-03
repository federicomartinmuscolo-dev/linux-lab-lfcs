# Lección del Aula · bits especiales, parte 1 de 2: el cuarto dígito y setuid (sin desafío propio: lo
# desbloquea setgid-sticky). Versión 4 (cápsula). Parte 2: setgid en carpetas y sticky bit.
LECCION_ID=setuid
LECCION_VERSION=4
LECCION_TITULO="Bits especiales 1/2: el cuarto dígito, y setuid: correr como otro"
LECCION_ATOMO=
LECCION_MINUTOS=20
LECCION_COMANDOS="chmod stat ls"
LECCION_APRENDES='el cuarto dígito: setuid 4, setgid 2, sticky 1; setuid: el programa corre con los permisos de su DUEÑO; por eso el programa que cambia tu contraseña puede escribir /etc/shadow; la s en el lugar de la x; Linux ignora el setuid en los scripts'

# ── teoría ──────────────────────────────────────────────────────────────────
TEORIA_TIT[1]="El modelo: el cuarto dígito, y qué hace cada bit"
teoria_1() {
    cat <<'EOF'
Además de los nueve permisos rwx, cada archivo tiene tres bits más. Son el dígito que
va ADELANTE en el octal (el que la umask mostraba como 0):

   chmod 2775 carpeta          2   775
                               └── bits especiales · después los rwx de siempre

   4   setuid    (set user ID)
   2   setgid    (set group ID)
   1   sticky

   Se suman como los demás: 6 = setuid + setgid, 3 = setgid + sticky.

No tienen columna propia en ls -l: se muestran EN EL LUGAR DE LA x de una clase.

   setuid → en la x del dueño     -rwsr-xr-x      s  (con x)    S  (sin x)
   setgid → en la x del grupo     drwxrwsr-x      s  (con x)    S  (sin x)
   sticky → en la x de otros      drwxrwxrwt      t  (con x)    T  (sin x)

   La minúscula dice "el bit está Y también la x". La MAYÚSCULA dice "el bit está,
   pero la x no": casi siempre es un error, porque el bit no sirve sin la x.

Qué hace cada uno depende de si está en un programa o en una carpeta:

               en un PROGRAMA                        en una CARPETA
   setuid      corre con la identidad del DUEÑO      (Linux lo ignora)
               del programa, no la tuya
   setgid      corre con el GRUPO del programa       lo que se crea adentro
                                                     hereda el GRUPO de la carpeta
   sticky      (ya no se usa en archivos)            cada uno solo puede borrar
                                                     SUS archivos (como /tmp)

Los tres resuelven el mismo tipo de problema: los permisos rwx no alcanzan para
expresar algo que hace falta en la vida real.

   · "Cualquiera tiene que poder cambiar SU contraseña, que está en un archivo que
     solo root puede escribir" → setuid en passwd (hoy; passwd lo usás en la lección de cuentas)
   · "Todo lo que el equipo cree en esta carpeta tiene que ser del grupo del equipo"
     → setgid en la carpeta (parte 2)
   · "Todos pueden escribir en /tmp, pero nadie puede borrar lo de otro"
     → sticky en /tmp (parte 2)

Demo 1: los tres, en archivos reales del sistema.
EOF
}

TEORIA_TIT[2]="setuid y setgid en programas: correr como otro"
teoria_2() {
    cat <<'EOF'
El problema: tu contraseña está guardada en /etc/shadow, y /etc/shadow es de root con
permisos 640 (lo lee el grupo shadow, lo escribe solo root). Si los permisos
mandaran siempre, nunca podrías cambiarla.

   $ ls -l /usr/bin/passwd /etc/shadow
   -rwsr-xr-x 1 root root   … /usr/bin/passwd     ← s en la x del dueño: setuid
   -rw-r----- 1 root shadow … /etc/shadow

La solución: passwd tiene setuid y es de root. Cuando lo ejecutás, el proceso NO corre
con tu identidad sino con la del DUEÑO del programa: root. Ese proceso sí puede
escribir /etc/shadow. Y el programa mismo se encarga de dejarte cambiar solo TU
contraseña.

   Por dentro, un proceso tiene dos identidades:
      real        quién lo lanzó (vos)
      efectiva    con quién se revisan los permisos (con setuid: el dueño del archivo)

setgid en un programa es lo mismo, con el grupo: el proceso corre con el grupo del
programa. Por ejemplo, chage (lección de usuarios).

Dos cosas que hay que saber:

   1. Linux IGNORA el setuid en los scripts (#!/bin/bash…). Sería demasiado fácil de
      abusar: alguien podría cambiar variables de entorno y hacer que el script haga
      otra cosa como root. Solo funciona en programas compilados (demo 3).

   2. Un programa setuid de root es un PELIGRO si tiene un error: cualquier usuario
      que lo engañe ejecuta código como root. Por eso es de lo primero que se revisa
      en una auditoría de seguridad (y lo primero que busca un atacante):

         find / -perm -4000 -type f 2>/dev/null      todos los setuid del sistema

      Si aparece uno que no debería estar (en /home, en /tmp, un bash con setuid),
      es una alarma. En ciberseguridad se llama escalada de privilegios.

   Poner setuid a un programa tuyo no te da nada: correría con TU identidad, que es la
   del dueño. El peligro es el setuid de root.

Demos 1, 2 y 3: los setuid del sistema, passwd por dentro, y el script que lo ignora.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ chmod u+s mi-script.sh   esperando que corra como otro
    Linux lo ignora en los scripts: solo funciona en programas compilados.
  ✘ creer que un setuid de root es inofensivo
    Si el programa tiene un error, quien lo use puede hacer cosas como root: por eso se
    auditan (parte 2: find -perm).

Machete:

  -rwsr-xr-x   la s del dueño: setuid        chmod u+s · chmod 4755 programa
  4 setuid · 2 setgid · 1 sticky              el cuarto dígito, adelante: 4755 2775 1777
  stat -c %a f   da los cuatro dígitos cuando hay bits

Dónde leerlo:

  man gnuchmod  →  /SETUID AND SETGID

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    printf '#!/bin/bash\necho "corro como el UID $(id -u)"\n' > script.sh; chmod 755 script.sh
    printf 'apuntes\n' > traido.txt; chmod 664 traido.txt
}

# ── demos ───────────────────────────────────────────────────────────────────
DEMO_TIT[1]="los tres bits, en el sistema"
DEMO_CMD[1]='ls -l /usr/bin/passwd
ls -ld /tmp
stat -c "%a %A %n" /usr/bin/passwd /tmp
find /usr/bin -perm -2000 -type f 2>/dev/null'
DEMO_TXT[1]="passwd tiene la s en la x del dueño (setuid): 4755. /tmp tiene la t en la x de otros
(sticky): 1777. Y el find lista los programas con setgid: corren con el grupo del
programa (chage, por ejemplo, con el grupo shadow)."

DEMO_TIT[2]="por dentro: por qué passwd necesita setuid"
DEMO_CMD[2]='stat -c "%U %G %a %n" /usr/bin/passwd /etc/shadow
cat /etc/shadow
find /usr/bin -perm -4000 -type f 2>/dev/null'
DEMO_TXT[2]="/etc/shadow es de root, 640: vos no lo podés ni leer (cat falla). passwd es de root y
tiene setuid: cuando lo ejecutás, el proceso corre como root y puede escribir
/etc/shadow. La lista del final son todos los setuid de /usr/bin: cada uno es un
programa que corre como su dueño. Por eso se auditan."

DEMO_TIT[3]="por dentro: el setuid en un script se ignora"
DEMO_CMD[3]='chmod u+s script.sh; ls -l script.sh
./script.sh
id -u'
DEMO_TXT[3]="script.sh tiene la s, pero corre con TU UID: Linux ignora el setuid en los scripts,
por seguridad. Y aunque no lo ignorara, el dueño sos vos: correría como vos. El
setuid peligroso es el de un programa de ROOT."

# ── pasos ───────────────────────────────────────────────────────────────────
PASO_TIPO[1]=respuesta
PASO_TXT[1]="Mirá ls -l /usr/bin/passwd. ¿Qué letra aparece en el lugar de la x del DUEÑO?"
PASO_RESP[1]='s'
PASO_AYUDA[1]="Las tres primeras letras de los permisos son las del dueño. La tercera, donde
suele estar la x, es otra cosa."
PASO_AYUDA2[1]="Los bits especiales no tienen columna propia: el setuid se muestra en el lugar
de la x del dueño. Si está con x, en minúscula; sin x, en mayúscula."
PASO_SOL[1]='echo s'
PASO_OK[1]="s: el setuid, con la x (minúscula). passwd corre con la identidad de su dueño, root,
no con la tuya.
Si fuera S mayúscula, tendría el setuid pero no la x: no se podría ejecutar.
En octal es 4755: el 4 de adelante es el setuid."

PASO_TIPO[2]=respuesta
PASO_TXT[2]="¿Qué archivo tiene que modificar passwd, que solo root puede escribir, y por el que
necesita el setuid? (la ruta completa)"
PASO_RESP[2]='/etc/shadow|etc/shadow|shadow'
PASO_AYUDA[2]="Es donde están las contraseñas (cifradas). Probá ls -l en /etc y buscá uno de root
que vos no puedas ni leer."
PASO_AYUDA2[2]="En la lección del Acto 0 viste que /etc/passwd tiene una x en el campo de la
contraseña: la contraseña de verdad está en otro archivo, que solo root lee y
escribe. man 5 passwd lo nombra. Es el que passwd tiene que cambiar."
PASO_SOL[2]='echo /etc/shadow'
PASO_OK[2]="/etc/shadow: es de root, con 640. Vos no lo podés ni leer.
passwd es de root y tiene setuid: cuando lo corrés, el proceso corre como root y puede
escribir /etc/shadow, y el programa se encarga de que solo cambies TU contraseña.
Un programa setuid de root con un error es una puerta a root: por eso se auditan."

PASO_TIPO[3]=respuesta
PASO_TXT[3]="¿Qué número va en el cuarto dígito (el de adelante) para poner el setuid? (ejemplo: chmod ?755)"
PASO_RESP[3]='4'
PASO_AYUDA[3]="Como r, w y x: cada bit especial vale un número, y el setuid es el más grande."
PASO_AYUDA2[3]="setuid = 4, setgid = 2, sticky = 1. Van en un dígito más, adelante de los tres de siempre."
PASO_SOL[3]='echo 4'
PASO_OK[3]="4: chmod 4755 programa es rwsr-xr-x. stat -c %a /usr/bin/passwd lo confirma: 4755.
Igual que con rwx, se suman: 6 sería setuid y setgid juntos.
Con letras es chmod u+s (y u-s para sacarlo)."

PASO_TIPO[4]=respuesta
PASO_TXT[4]="Pensalo (o mirá el demo 3): si le ponés setuid a un SCRIPT de root, ¿corre como root? (si o no)"
PASO_RESP[4]='no'
PASO_AYUDA[4]="¿Quién corre de verdad un script? ¿El script, o el intérprete que lo lee?"
PASO_AYUDA2[4]="Un script lo corre bash (o python…), que lo LEE. Linux ignora el setuid en los scripts a
propósito: sería muy fácil engañar al intérprete."
PASO_SOL[4]='echo no'
PASO_OK[4]="No: Linux ignora el setuid en los scripts. Solo funciona en programas compilados.
Para que un script corra como otro usuario existe sudo, con una regla que diga exactamente
qué se permite (lección de sudoers)."

cierre() {
    cat <<'EOF'
  1. ¿Qué hace el setuid en un programa? ¿Por qué passwd lo necesita?
  2. ¿Cuánto vale cada bit especial en el cuarto dígito?
  3. ¿Por qué un setuid de root es peligroso si el programa tiene un error?
EOF
}
