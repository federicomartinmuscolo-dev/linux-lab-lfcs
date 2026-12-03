# Lección del Aula · dueños y grupos, parte 2 de 2: con qué nace lo que creás (desbloquea el átomo
# "umask-grupos"). Versión 4 (cápsula). Cierra la serie identidad → umask.
LECCION_ID=umask
LECCION_VERSION=4
LECCION_TITULO="Dueños y grupos 2/2: con qué nace lo que creás (umask y sg)"
LECCION_ATOMO=umask-grupos
LECCION_MINUTOS=25
LECCION_COMANDOS="umask sg newgrp stat"
LECCION_REQUIERE="sg"
LECCION_INSTALAR="sudo apt install util-linux-extra"
LECCION_APRENDES='un archivo nace 666 y una carpeta 777, menos lo que APAGA la umask; umask 022 da 644 y 755, umask 027 da 640 y 750; la umask es del proceso: ( umask 077; cmd ) solo para un comando; sg GRUPO -c: crear con otro grupo'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="umask: los permisos con los que nace todo"
teoria_1() {
    cat <<'EOF'
¿Por qué un archivo nuevo nace con 664 o 644, y no con 777? Hay dos piezas:

   1. el PROGRAMA pide unos permisos al crear:
      archivos → 666 (rw-rw-rw-)     carpetas → 777 (rwxrwxrwx)
      (los programas nunca piden x para un archivo de datos: por eso un archivo
      nuevo nunca nace ejecutable)
   2. el kernel le SACA los bits que estén en tu umask, y eso queda.

   La umask es una máscara de "lo que NO querés dar". No es una resta: es un
   "apagá estos bits".

      pedido       666  rw-rw-rw-          777  rwxrwxrwx
      umask        022  ----w--w-          022  ----w--w-
      resultado    644  rw-r--r--          755  rwxr-xr-x

   Los valores típicos:

      umask    archivos   carpetas   para qué
      022      644        755        cada uno lo suyo, todos leen
      002      664        775        el grupo también escribe (Ubuntu con grupo
                                     privado por usuario: tu VM)
      027      640        750        el grupo lee, otros nada
      077      600        700        todo privado

   Como es un "apagar" y no una resta: con umask 000 un archivo nace 666 (no 777),
   porque nadie pidió la x. Y con umask 111, una CARPETA nace 666: sin x, ¡no se
   puede entrar! (demo 2)

Ver y cambiar:

   umask              la actual, en octal (0002: el 0 de adelante es el de los bits
                      especiales)
   umask -S           la misma, en letras: lo que SÍ se da (u=rwx,g=rwx,o=rx)
   umask 027          la cambia, para este shell y todo lo que lances desde él

   ⚠ La umask es del PROCESO (parte 1 de la serie): si la cambiás en tu terminal, queda así hasta
   que la cierres. Para crear UNA cosa con otra umask sin cambiar tu shell, usá una
   subshell entre paréntesis:

      ( umask 077; mkdir secreto )      →  secreto nace 700, y tu shell sigue igual

   Para que sea permanente, va en ~/.bashrc (o en /etc/login.defs, para todos).

La umask actúa solo al CREAR. No cambia archivos que ya existen, y touch sobre un
archivo existente no toca sus permisos. cp crea un archivo nuevo: los permisos del
original, pasados por tu umask (salvo cp -p, que los conserva).

Demos 1 a 4: la umask en acción, el "apagar", la herencia y cp.
EOF
}

TEORIA_TIT[2]="Trabajar con un grupo: sg y newgrp"
teoria_2() {
    cat <<'EOF'
Los archivos que creás reciben tu grupo PRIMARIO. ¿Y si querés crearlos para un grupo
secundario, sin hacer chgrp después de cada uno?

   sg GRUPO -c 'comando'     ejecuta UN comando con ese grupo como primario
   sg users -c 'touch equipo.txt'      →  equipo.txt nace con el grupo users

   newgrp GRUPO              abre un shell NUEVO con ese grupo como primario
                             (exit para volver al anterior)

   Las dos funcionan sin contraseña si ya sos miembro del grupo. Son la forma de
   "ponerte la camiseta" de un grupo por un rato.

Por qué existen (y la trampa de los grupos nuevos):

   Tu lista de grupos se arma cuando iniciás sesión. Si el administrador te agrega a
   un grupo (lo ves en la lección de usuarios), tu terminal abierta no se entera:

      $ id                  ← sin el grupo nuevo
      $ newgrp equipo       ← un shell que sí lo tiene
      (o cerrar la sesión y volver a entrar)

   Es el "me agregaron al grupo docker (lección de docker) y sigue diciendo permiso denegado".

La forma prolija de compartir una carpeta con un grupo no es sg cada vez, sino una
carpeta con el bit setgid: todo lo que se crea adentro hereda el grupo de la carpeta.
Es la lección siguiente.

Resumen de las tres herramientas de grupo:

   chgrp    cambia el grupo de algo que YA existe
   sg       crea cosas con otro grupo, un comando a la vez
   setgid   hace que una carpeta "contagie" su grupo (lección siguiente)

Demo 5: sg, y lo que pasa con el grupo de lo que creás.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ umask 077   en la terminal, y después nada se puede compartir
    Quedó cambiada para todo ese shell.        → ( umask 077; comando )
  ✘ "pongo umask 000 y los archivos no salen ejecutables"
    La umask solo apaga bits.                  → chmod +x
  ✘ restar en vez de apagar: 666 - 027 = 639
    La umask apaga bits: 666 con 027 apagado da 640.

Machete:

  umask · umask -S · ( umask 077; mkdir d )   ver · en letras · solo para un comando
  sg GRUPO -c 'cmd' · newgrp GRUPO            un comando · un shell, con otro grupo

Dónde leerlo:

  help umask (es un builtin) · man sg · man newgrp

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    printf 'informe del proyecto\n' > proyecto.txt; chmod 644 proyecto.txt
}

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="la umask en acción"
DEMO_CMD[1]='( umask 022; touch a022; mkdir d022 )
( umask 027; touch a027; mkdir d027 )
( umask 077; touch a077; mkdir d077 )
stat -c "%a %A %n" a022 d022 a027 d027 a077 d077'
DEMO_TXT[1]="Los mismos touch y mkdir, con tres umasks: los archivos nacen 644, 640 y 600; las
carpetas 755, 750 y 700. Cada comando fue en una subshell (entre paréntesis), así que la
umask de este shell no cambió."

DEMO_TIT[2]="por dentro: la umask apaga, no resta"
DEMO_CMD[2]='( umask 000; touch f000 ); stat -c "%a %n" f000
( umask 111; mkdir d111 ); stat -c "%a %A %n" d111
cd d111'
DEMO_TXT[2]="Con umask 000 el archivo nace 666, no 777: touch pidió 666 y la umask no apagó nada.
Nadie pidió la x. Con umask 111 (apagar todas las x), la carpeta nace 666: sin x, y no
se puede entrar. La umask es 'apagar estos bits', no una resta."

DEMO_TIT[3]="por dentro: la umask es del proceso, y se hereda"
DEMO_CMD[3]='umask
( umask 077; echo "adentro de la subshell: $(umask)" )
umask
bash -c "umask 027; bash -c umask"'
DEMO_TXT[3]="La subshell cambió SU umask; al terminar, la de este shell seguía igual. El último:
un bash puso 027, y el bash que lanzó adentro la heredó. Por eso cambiar la umask en tu
terminal afecta a todo lo que corras desde ahí."

DEMO_TIT[5]="sg: crear con otro grupo"
DEMO_CMD[5]='touch normal.txt
sg users -c "touch con-sg.txt"
stat -c "%G %n" normal.txt con-sg.txt'
DEMO_TXT[5]="normal.txt nació con tu grupo primario; con-sg.txt, con users: sg ejecutó el touch
con users como grupo primario. No pidió contraseña porque ya sos miembro de users."

DEMO_TIT[4]="cp, la umask y cp -p"
DEMO_CMD[4]='ls -l /etc/hostname
( umask 077; cp /etc/hostname copia1 )
cp -p /etc/hostname copia2
stat -c "%a %U %n" copia1 copia2'
DEMO_TXT[4]="/etc/hostname es 644 y de root. La copia con umask 077 nació 600 (los permisos del
original, pasados por la umask) y es TUYA: la copia es de quien la hace. Con -p se
conservaron los permisos (644), pero el dueño igual sos vos: cp -p no puede regalar
archivos (eso es chown, solo root)."

# ── pasos ───────────────────────────────────────────────────────────────────
PASO_TIPO[1]=respuesta
PASO_TXT[1]="¿Cuál es tu umask ahora? (como la muestra el comando)"
PASO_RESP[1]='@umask|@printf %03o $((8#$(umask)))|@printf %o $((8#$(umask)))'
PASO_AYUDA[1]="umask, sin nada, la muestra. Es un builtin: su ayuda está en help umask."
PASO_AYUDA2[1]="La umask es un número en octal que dice qué bits se APAGAN al crear archivos.
Cada proceso tiene la suya, y tu shell la muestra con el comando umask (sin
argumentos). El 0 de adelante es el de los bits especiales."
PASO_SOL[1]='umask'
PASO_OK[1]="Esa es tu umask. En tu VM suele ser 0002 (Ubuntu le da a cada usuario su propio grupo,
así que dejar escribir al grupo no expone nada); en otros sistemas, 0022.
umask -S te la muestra en letras, pero al revés: lo que SÍ se da.
Con 0002 tus archivos nacen 664 y tus carpetas 775."

PASO_TIPO[2]=respuesta
PASO_TXT[2]="Pensalo: con umask 027, ¿con qué permisos nace un ARCHIVO nuevo creado con touch?
(octal)"
PASO_RESP[2]='640'
PASO_AYUDA[2]="touch pide 666. La umask 027 apaga: nada al dueño, w al grupo, todo a otros."
PASO_AYUDA2[2]="Hacelo por clase. Dueño: pide 6 (rw), umask 0 → queda 6. Grupo: pide 6 (rw),
umask 2 (apaga w) → queda 4 (r). Otros: pide 6 (rw), umask 7 (apaga todo) → queda 0.
Probalo en una subshell:  ( umask 027; touch prueba ); stat -c %a prueba"
PASO_SOL[2]='echo 640'
PASO_OK[2]="640: rw-r-----. touch pidió 666 y la umask 027 apagó la w del grupo y todo lo de otros.
Una carpeta con la misma umask nace 750 (mkdir pide 777).
027 es una umask típica de servidores: lo tuyo lo lee tu grupo y nadie más."

PASO_TXT[3]="Creá informe.txt de modo que NAZCA con permisos 640, usando umask (sin chmod) y SIN
cambiar la umask de tu terminal."
PASO_AYUDA[3]="Una subshell entre paréntesis: lo que cambies adentro no sale afuera."
PASO_AYUDA2[3]="La umask es del proceso: si la cambiás en tu terminal, queda cambiada. Entre
paréntesis, bash corre los comandos en una subshell, que tiene su propia umask y
desaparece al terminar. Adentro: la umask del paso 2 y el touch.
La forma:  ( umask ___; touch informe.txt )"
PASO_SOL[3]='( umask 027; touch informe.txt )'
PASO_OK[3]="informe.txt nació 640, sin chmod. Y tu terminal sigue con su umask de siempre:
fijate con umask.
Si hacías  umask 027  suelto, todo lo que crearas después en esa terminal nacía 640/750,
hasta cerrarla.
La subshell es el truco para 'un comando con otra configuración'."
verificar_3() {
    check_eq "informe.txt nació con 640" 640 "$(stat -c %a informe.txt 2>/dev/null)"
    if usado 'umask +0?27'; then pass "usaste umask para crearlo"; else fail "usaste umask para crearlo" "un umask 027 en tu historial" "no lo veo"; fi
}

PASO_TXT[4]="Creá la carpeta secreta/ para que nazca 700 (solo vos), otra vez con una umask en
una subshell y sin chmod."
PASO_AYUDA[4]="mkdir pide 777. ¿Qué umask apaga todo lo del grupo y todo lo de otros?"
PASO_AYUDA2[4]="Para que de 777 quede 700, hay que apagar los 7 del grupo y los 7 de otros, y
nada del dueño: la umask es 077. Igual que el paso 3: entre paréntesis, la umask y el
mkdir."
PASO_SOL[4]='( umask 077; mkdir secreta )'
PASO_OK[4]="secreta/ nació 700: rwx------.
umask 077 es la de 'todo privado': archivos 600 y carpetas 700. Conviene en una
terminal donde vas a manejar claves.
Ojo: lo que copies ADENTRO con cp sigue su propia regla (los permisos del original,
pasados por tu umask del momento)."
verificar_4() { check_eq "secreta/ nació con 700" 700 "$(stat -c %a secreta 2>/dev/null)"; }

PASO_TXT[5]="Creá equipo.txt de modo que NAZCA con el grupo users, sin usar chgrp ni chown
después."
PASO_AYUDA[5]="Hay un comando que ejecuta otro comando con un grupo distinto como primario."
PASO_AYUDA2[5]="Los archivos nacen con el grupo primario del proceso que los crea. sg GRUPO -c
'comando' corre ese comando con GRUPO como primario (si sos miembro, no pide
contraseña). El comando va entre comillas, como un solo argumento.
La forma:  sg ___ -c 'touch equipo.txt'"
PASO_SOL[5]="sg users -c 'touch equipo.txt'"
PASO_OK[5]="equipo.txt nació con el grupo users: sg corrió el touch con users como grupo primario.
Con newgrp users abrías un shell entero con ese grupo (y exit para volver).
Para una carpeta de equipo, lo prolijo no es sg cada vez: es el bit setgid, que hace que
todo lo de adentro herede el grupo. La lección siguiente."
verificar_5() {
    check_eq "equipo.txt nació con el grupo users" users "$(stat -c %G equipo.txt 2>/dev/null)"
    if usado '(^| )(sg|newgrp) '; then pass "usaste sg (o newgrp)"; else fail "usaste sg (o newgrp)" "un sg o newgrp en tu historial" "no lo veo (¿chgrp?)"; fi
}

cierre() {
    cat <<'EOF'
  1. ¿Por qué la umask 'apaga' y no 'resta'? ¿Con qué nace un archivo con umask 027?
  2. ¿Por qué conviene cambiar la umask entre paréntesis?
  3. ¿Para qué sirve sg?
EOF
}
