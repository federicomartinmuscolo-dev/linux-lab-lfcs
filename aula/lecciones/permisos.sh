# Lección del Aula · permisos, parte 1 de 3: leer los permisos, y el octal (sin desafío propio: lo
# desbloquea chmod-letras). Versión 4 (cápsula). Parte 2: rwx en carpetas (permisos-carpetas).
# Parte 3: chmod con letras (chmod-letras).
LECCION_ID=permisos
LECCION_VERSION=4
LECCION_TITULO="Permisos 1/3: dueño, grupo y otros, y chmod con números (el octal)"
LECCION_ATOMO=
LECCION_MINUTOS=25
LECCION_COMANDOS="chmod stat ls"
LECCION_APRENDES='ls -l: el tipo y rwx para dueño, grupo y otros; UNA sola clase decide: si sos el dueño, solo cuenta el dueño; r=4 w=2 x=1, sumados por clase; 644 600 755 700 750; chmod 640 f y stat -c %a f'

# ── teoría ──────────────────────────────────────────────────────────────────
TEORIA_TIT[1]="El modelo: dueño, grupo, otros, y UNA sola clase decide"
teoria_1() {
    cat <<'EOF'
Cada archivo y cada carpeta tiene, en su inodo (lección de enlaces), tres datos de
seguridad: un DUEÑO (un usuario), un GRUPO, y nueve permisos: tres para cada "clase".

   $ ls -l notas.txt
   -rw-r--r-- 1 alumno alumno 120 nov 27 10:00 notas.txt
   │└┬┘└┬┘└┬┘   └─┬──┘ └─┬──┘
   │ │  │  │      dueño   grupo
   │ │  │  └── o  otros (other): todos los demás
   │ │  └───── g  el grupo del archivo
   │ └──────── u  el dueño (user)
   └────────── el tipo: - archivo · d carpeta · l enlace simbólico

   Cada clase tiene tres letras, siempre en el mismo orden: r w x. Un - en su lugar
   es "ese permiso no está".

¿Cómo decide el sistema si podés hacer algo? Cuando un proceso tuyo quiere abrir un
archivo, el kernel hace esta pregunta, EN ORDEN, y se queda con la PRIMERA que
responde sí:

   1. ¿sos el dueño?               → valen SOLO los permisos del dueño
   2. ¿estás en el grupo?          → valen SOLO los del grupo
   3. si no                        → valen los de otros

   No se suman. Si sos el dueño, los permisos del grupo y de otros no te importan,
   aunque sean más generosos. Un archivo tuyo con ---rwxrwx: todo el mundo lo puede
   leer… menos vos (demo 2). Raro, pero es la regla.

   (root es la excepción: el kernel no le revisa r ni w. Por eso los permisos
   protegen a los usuarios entre sí, no del administrador.)

Para ver los permisos:

   ls -l archivo           la forma de siempre
   ls -ld carpeta          los de la carpeta misma (sin -d, ls muestra su contenido)
   stat -c '%A %a %U %G %n' archivo
                           letras, número, dueño, grupo y nombre

Quién cambia los permisos: el DUEÑO del archivo (o root), con chmod. No hace falta
tener permiso de escritura: alcanza con ser el dueño.

Demos 1 y 2: la anatomía de ls -l, y la regla de "una sola clase".
EOF
}

TEORIA_TIT[2]="chmod con números: el octal"
teoria_2() {
    cat <<'EOF'
Cada permiso vale un número, y por clase se SUMAN:

   r = 4      w = 2      x = 1         (una de cada, en ese orden)

   rwx = 4+2+1 = 7     rw- = 4+2 = 6     r-x = 4+1 = 5     r-- = 4     --- = 0

Tres clases, tres dígitos: dueño, grupo, otros.

   chmod 640 informe.txt      →   rw-  r--  ---
                                   6    4    0

Leer un permiso es la misma cuenta al revés, de a tres letras:

   -rwxr-x---      rwx = 7 · r-x = 5 · --- = 0      →   750

Los que vas a ver todo el tiempo:

   644   rw-r--r--    archivos comunes: vos escribís, todos leen
   600   rw-------    privados: claves, configuraciones con contraseñas (~/.ssh)
   755   rwxr-xr-x    carpetas y programas: todos entran o ejecutan, vos modificás
   700   rwx------    carpetas privadas (tu home suele ser así, o 750)
   750   rwxr-x---    carpeta para vos y tu grupo
   640   rw-r-----    archivo para vos y tu grupo
   666 / 777          todo para todos: casi nunca es buena idea

   El octal pone LOS TRES de una vez: lo que no nombrás queda en 0. Es la forma
   rápida y exacta cuando sabés el resultado que querés.

   stat -c %a archivo   te da el número directamente.

   ¿Y un cuarto dígito adelante, como 2775 o 1777? Es el de los bits especiales,
   en la lección de bits especiales.

Demo 3: el mismo resultado con números y con letras (las letras, en la parte 3).
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ chmod 777 archivo   "para que funcione"
    Le das todo a todos, incluido escribir.   → 755 (programas y carpetas) o 644
  ✘ ls -l carpeta   para ver los permisos de la carpeta    → ls -ld carpeta
  ✘ creer que el permiso del grupo te sirve si sos el dueño
    Si sos el dueño, valen SOLO los del dueño.

Machete:

  ls -l f · ls -ld d · stat -c '%A %a' f     ver permisos
  r=4 w=2 x=1 · 644 600 755 700 750 640       sumar por clase: u g o
  chmod 640 f                                 los tres de una vez

Dónde leerlo:

  man chmod   →  /OCTAL   (en la versión GNU: man gnuchmod, más completa)
  man stat    →  /%a

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    printf 'ideas para el proyecto\n' > notas.txt; chmod 644 notas.txt
    mkdir -p privado compartida bloqueada solo-lectura
    printf 'clave=secreta\n' > privado/clave.txt; chmod 664 privado/clave.txt
    printf '#!/bin/bash\necho "el script corrió"\n' > script.sh; chmod 644 script.sh
    printf 'informe del equipo\n' > compartida/informe.txt; chmod 644 compartida/informe.txt
    printf 'dato importante\n' > bloqueada/dato.txt; chmod 644 bloqueada/dato.txt; chmod 755 bloqueada
    printf 'no me borres\n' > solo-lectura/archivo.txt; chmod 644 solo-lectura/archivo.txt; chmod 755 solo-lectura
    mkdir -p web/css web/img/fondos
    printf '<h1>hola</h1>\n' > web/index.html; chmod 600 web/index.html
    printf 'body{}\n' > web/css/estilo.css; chmod 666 web/css/estilo.css
    printf 'png\n' > web/img/logo.png; chmod 640 web/img/logo.png
    printf 'jpg\n' > web/img/fondos/mar.jpg; chmod 600 web/img/fondos/mar.jpg
    chmod 700 web/css; chmod 777 web/img; chmod 700 web/img/fondos; chmod 750 web
}

# ── demos ───────────────────────────────────────────────────────────────────
DEMO_TIT[1]="la anatomía de ls -l y stat"
DEMO_CMD[1]='ls -l notas.txt script.sh
ls -ld privado
ls -l privado
stat -c "%A %a %U %G %n" notas.txt privado'
DEMO_TXT[1]="El primer carácter es el tipo (- archivo, d carpeta) y después tres grupos de rwx:
dueño, grupo, otros. Fijate la diferencia entre ls -ld privado (los permisos de la
carpeta) y ls -l privado (los de lo que tiene adentro). stat te da letras, número,
dueño y grupo juntos."

DEMO_TIT[2]="por dentro: si sos el dueño, solo cuenta el dueño"
DEMO_CMD[2]='echo "secreto" > raro.txt
chmod 077 raro.txt
ls -l raro.txt
cat raro.txt
chmod 600 raro.txt; cat raro.txt'
DEMO_TXT[2]="Con 077, el grupo y otros tienen rwx, y el dueño nada. Vos sos el dueño: el kernel
mira SOLO los permisos del dueño y te niega la lectura, aunque 'todo el mundo' pueda
leerlo. No se suman: gana la primera clase que te corresponde."

DEMO_TIT[3]="octal y letras: el mismo resultado"
DEMO_CMD[3]='cp notas.txt a.txt; cp notas.txt b.txt
chmod 640 a.txt
chmod u=rw,g=r,o= b.txt
stat -c "%A %a %n" a.txt b.txt
chmod g+w a.txt
stat -c "%A %a %n" a.txt'
DEMO_TXT[3]="640 y u=rw,g=r,o= dan exactamente lo mismo: rw-r-----. Después, g+w cambió SOLO
el grupo (640 → 660) sin tocar lo demás. El octal pone todo de una; las letras cambian
una parte."

# ── pasos ───────────────────────────────────────────────────────────────────
PASO_TIPO[1]=respuesta
PASO_TXT[1]="¿Qué permisos tiene notas.txt, en número octal? (tres dígitos)"
PASO_RESP[1]='@stat -c %a notas.txt'
PASO_AYUDA[1]="ls -l te los muestra en letras, y stat tiene un formato que te da el número
directamente."
PASO_AYUDA2[1]="En ls -l, después del tipo vienen tres grupos de tres letras: dueño, grupo y
otros. Cada grupo se convierte en un dígito sumando r=4, w=2, x=1. O pedíselo a stat
con el formato %a:  stat -c %a notas.txt"
PASO_SOL[1]='stat -c %a notas.txt'
PASO_OK[1]="644: rw- (6) para vos, r-- (4) para el grupo, r-- (4) para otros. El permiso típico
de un archivo común: vos escribís, todos leen.
stat -c %a da el número; %A da las letras, como ls -l.
Fijate que tu umask (lección de umask) hace que los archivos nuevos nazcan con 664 o 644 según el
sistema: es la lección siguiente."

PASO_TXT[3]="privado/clave.txt tiene una contraseña. Dejalo para que SOLO vos lo puedas leer y
escribir: el grupo y otros, nada."
PASO_AYUDA[3]="Con octal: el dígito del dueño es rw (4+2) y los otros dos, 0."
PASO_AYUDA2[3]="Pensá cada clase por separado. Dueño: leer y escribir, sin ejecutar = 4+2 = 6.
Grupo: nada = 0. Otros: nada = 0. El octal pone las tres de una vez:
chmod ___ privado/clave.txt"
PASO_SOL[3]='chmod 600 privado/clave.txt'
PASO_OK[3]="600: rw------- . Es el permiso de las claves privadas: ssh (lección de ssh) se NIEGA a usar una clave
privada si otros la pueden leer.
Con chmod go= privado/clave.txt (letras) llegabas a lo mismo: dejarle 'nada' al grupo y
a otros, sin tocar al dueño.
Ojo: la carpeta privado/ sigue siendo listable por otros. Para esconder también los
nombres, habría que cerrar la carpeta."
verificar_3() { check_eq "privado/clave.txt tiene 600" 600 "$(stat -c %a privado/clave.txt 2>/dev/null)"; }

PASO_TIPO[2]=respuesta
PASO_TXT[2]="Leé este permiso:  -rwxr-x---   ¿Qué número octal es?"
PASO_RESP[2]='750'
PASO_AYUDA[2]="De a tres letras, después del primer carácter: rwx, r-x, ---. Sumá r=4, w=2,
x=1 en cada grupo."
PASO_AYUDA2[2]="El primer carácter (-) es el tipo: no entra en la cuenta. Después: rwx = 4+2+1,
r-x = 4+0+1, --- = 0. Escribí los tres dígitos en orden: dueño, grupo, otros."
PASO_SOL[2]='echo 750'
PASO_OK[2]="750: rwx (7) para el dueño, r-x (5) para el grupo, --- (0) para otros.
En una carpeta, 750 es 'yo hago todo, mi grupo entra y lista, el resto no ve nada'.
Leerlo rápido es práctica: de a tres, sumando 4, 2 y 1."

PASO_TIPO[4]=respuesta
PASO_TXT[4]="Tenés un script: vos podés todo, y el grupo y los otros pueden leerlo y ejecutarlo (no
escribirlo). ¿Qué número octal le das?"
PASO_RESP[4]='755'
PASO_AYUDA[4]="Sumá por clase: r=4, w=2, x=1."
PASO_AYUDA2[4]="Dueño: rwx = 4+2+1. Grupo: r-x = 4+1. Otros: r-x = 4+1."
PASO_SOL[4]='echo 755'
PASO_OK[4]="755: rwxr-xr-x, el de casi todos los programas de /usr/bin y de las carpetas comunes.
Fijate que un script necesita r además de x: para correrlo, bash tiene que LEERLO.
Su pariente para archivos que no se ejecutan es 644."

cierre() {
    cat <<'EOF'
  1. Si sos el dueño de un archivo, ¿te sirven los permisos del grupo? ¿Por qué?
  2. ¿Cómo se calcula el número octal de un permiso? ¿Qué es 640?
  3. ¿Por qué  ls -l carpeta  no te muestra los permisos de la carpeta?
EOF
}
