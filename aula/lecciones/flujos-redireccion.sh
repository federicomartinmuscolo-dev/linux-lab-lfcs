# Lección del Aula · redirecciones, parte 1 de 2: tres mangueras, > >> 2> y /dev/null (sin desafío
# propio: lo desbloquea pipes). Versión 4 (cápsula). Parte 2: 2>&1, pipes y here-documents.
LECCION_ID=flujos-redireccion
LECCION_VERSION=4
LECCION_TITULO="Redirecciones 1/2: tres mangueras, y > >> 2> /dev/null"
LECCION_ATOMO=
LECCION_MINUTOS=20
LECCION_COMANDOS="> >> 2> wc"
LECCION_APRENDES='cada programa tiene tres mangueras: 0 entrada, 1 salida, 2 errores; > manda la 1 a un archivo, y lo VACÍA antes; >> agrega al final; 2> manda los errores; /dev/null: el agujero negro'

SONDA_OK='OK conexión a la base
OK servicio web
OK cola de mensajes
OK copia de seguridad
OK fin del chequeo'
SONDA_ERR='ERROR disco casi lleno
ERROR certificado vencido
ERROR usuario sin permisos'
REGISTRO='== registro anterior ==
OK chequeo del lunes'

# ── teoría ──────────────────────────────────────────────────────────────────
TEORIA_TIT[1]="El modelo: cada programa tiene tres mangueras"
teoria_1() {
    cat <<'EOF'
Todo programa que corre nace con TRES canales abiertos, numerados. Se llaman
"descriptores de archivo", pero pensalos como tres mangueras enchufadas al programa:

                     ┌────────────┐
   0  stdin   ─────► │            │ ─────►  1  stdout   la salida normal: los DATOS
   la entrada        │  programa  │
                     │            │ ─────►  2  stderr   los errores y avisos
                     └────────────┘

Si no tocás nada, la 0 viene del teclado, y la 1 y la 2 van a la pantalla. Por eso en
pantalla ves los datos y los errores mezclados, como si fueran una sola cosa. No lo
son: llegan por mangueras distintas, y se pueden separar.

¿Por qué dos salidas? Para que los errores no ensucien los datos. Si guardás la lista
de usuarios en un archivo, no querés que adentro quede "error: no tengo permiso".

Redirigir es cambiar adónde está enchufada cada manguera. Y lo más importante de toda
la lección: QUIÉN la cambia y CUÁNDO.

   Cuando apretás Enter, bash:
      1. lee la línea entera y arma los pipes ( | )
      2. aplica las redirecciones ( > >> 2> 2>&1 < ), de IZQUIERDA A DERECHA
      3. recién ahí arranca el programa, con las mangueras ya conectadas

   ► Las redirecciones las hace bash, ANTES de que arranque el comando,
     y con TUS permisos.

El programa no se entera: escribe en "su 1" y en "su 2", sin saber si del otro lado
hay una pantalla, un archivo o un caño hacia otro programa.

Esta frase explica las tres sorpresas de la lección:
   · por qué  >  vacía un archivo aunque el comando falle (parte 2)
   · por qué el orden de  > f 2>&1  importa (parte 2 de la serie)
   · por qué  sudo echo x > /etc/f  no funciona (lección de tee)

Para verlo con tus ojos, en la parte 2:  aula demo 2  le pregunta a un programa adónde
apunta cada una de sus mangueras.
EOF
}

TEORIA_TIT[2]="Redirigir la salida: > >> 2> y /dev/null"
teoria_2() {
    cat <<'EOF'
   cmd > f         la manguera 1 (stdout) al archivo f.  Es lo mismo que  1> f
   cmd >> f        la 1 al FINAL de f: agrega, no borra
   cmd 2> f        la manguera 2 (stderr) al archivo f
   cmd 2>> f       la 2, agregando
   cmd > /dev/null 2> errores.txt     cada una a su lugar

⚠ > VACÍA el archivo, y lo vacía ANTES de que el programa arranque

   Bash abre f "para escribir desde cero" (lo trunca) en el paso 2, antes de arrancar
   el comando. Consecuencias:

   · Aunque el comando falle, el archivo queda vacío:
        $ ls no-existe > registro.txt      → registro.txt: 0 líneas. Lo de antes, perdido
   · Aunque el comando no escriba nada, el archivo se crea (o se vacía).
        > vacio.txt   (sin comando) es una forma de crear o vaciar un archivo
   · Si el comando lee el MISMO archivo, lo encuentra vacío:
        sort f > f   deja f vacío (lección de sort)

   Con >> no pasa: abre el archivo para agregar al final, sin truncar. Para un log que
   va creciendo, siempre >>.

   Red de seguridad (set: lección de funciones):  set -o noclobber  hace que > se niegue
   a pisar un archivo que ya
   existe ("cannot overwrite existing file"). Para pisarlo a propósito:  >|

/dev/null, el agujero negro

   Es un "archivo" especial: todo lo que se le escribe desaparece, y leerlo da vacío.
   cmd 2> /dev/null      tira los errores (útil con find /: ver solo lo que encontró)
   cmd > /dev/null       tira la salida normal: ves solo los errores

Dos detalles de escritura que muerden:

   · Sin espacio entre el número y el >:   2> f   ✔        2 > f   ✘
     Con espacio, el 2 deja de ser "la manguera 2" y pasa a ser un ARGUMENTO más:
        echo hola 2 > x.txt     →   x.txt dice "hola 2"
   · El espacio después del > da igual:   > f   y   >f   son lo mismo.

Demos 1, 2 y 3: los dos canales, > que vacía antes, y /dev/null.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ ./sonda > f   y los errores siguen en pantalla: > es solo la 1   → 2> para los errores
  ✘ cmd > registro.txt   todos los días, y solo queda lo de hoy      → cmd >> registro.txt
  ✘ cmd 2 > errores.txt   y hay un "2" en el archivo: con espacio es un argumento → 2>
  ✘ cmd > f   falló, y f quedó vacío: bash lo vació ANTES de arrancar cmd

Machete:

  cmd > f  (vacía antes) · >> f  al final · 2> f  errores · 2> /dev/null  tirarlos
  set -o noclobber   que > no pise un archivo que ya existe

Dónde leerlo:

  man bash  →  /^REDIRECTION   ·   /noclobber

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    {
        echo '#!/usr/bin/env bash'
        echo '# sonda: un chequeo de salud que escribe por stdout y por stderr'
        echo 'echo "OK conexión a la base"'
        echo 'echo "ERROR disco casi lleno" >&2'
        echo 'echo "OK servicio web"'
        echo 'echo "OK cola de mensajes"'
        echo 'echo "ERROR certificado vencido" >&2'
        echo 'echo "OK copia de seguridad"'
        echo 'echo "ERROR usuario sin permisos" >&2'
        echo 'echo "OK fin del chequeo"'
    } > sonda
    chmod +x sonda
    printf '%s\n' "$REGISTRO" > registro.txt
}

# ── demos ───────────────────────────────────────────────────────────────────
DEMO_TIT[1]="dos canales que se ven iguales"
DEMO_CMD[1]='./sonda
./sonda > /dev/null
./sonda 2> /dev/null'
DEMO_TXT[1]="En pantalla, todo mezclado. Al mandar la manguera 1 a /dev/null quedan a la vista solo
los errores: venían por la 2. Al tirar la 2, quedan solo los datos. Siempre fueron dos
canales."

DEMO_TIT[2]="por dentro: > vacía el archivo antes de que el comando corra"
DEMO_CMD[2]='wc -l registro.txt
ls no-existe > registro.txt
wc -l registro.txt
> nuevo.txt
ls -l nuevo.txt'
DEMO_TXT[2]="registro.txt tenía 2 líneas. ls falló (el archivo no existe) y no escribió nada… pero
registro.txt quedó con 0: bash lo vació al aplicar el >, ANTES de arrancar ls. Y un >
solo, sin comando, crea un archivo vacío: bash abre el archivo aunque después no corra
nada."

DEMO_TIT[3]="/dev/null y el espacio que cambia todo"
DEMO_CMD[3]='echo "esto desaparece" > /dev/null
cat /dev/null | wc -c
echo hola 2 > x.txt
cat x.txt'
DEMO_TXT[3]="Lo que se escribe en /dev/null desaparece, y leerlo da 0 bytes. En el segundo par,
el espacio entre el 2 y el > convirtió al 2 en un argumento de echo: x.txt dice 'hola
2'. Para la manguera 2, el número va PEGADO al >."

# ── pasos ───────────────────────────────────────────────────────────────────
PASO_RC_LIBRE[1]=1
PASO_TXT[1]="Guardá la salida NORMAL de ./sonda en salida.txt"
PASO_AYUDA[1]="Redirigí stdout (el canal 1) a un archivo. Mirá qué sigue apareciendo en la
pantalla."
PASO_AYUDA2[1]="Antes de arrancar ./sonda, bash abre salida.txt y enchufa ahí la manguera 1.
La 2 no la tocás: sigue en la pantalla. ./sonda escribe sus OK en la 1 (van al
archivo) y sus ERROR en la 2 (van a la pantalla). La forma:  ./sonda _ salida.txt"
PASO_SOL[1]='./sonda > salida.txt'
PASO_OK[1]="salida.txt tiene las 5 líneas OK.
> es 1>: redirigió solo la manguera 1. Lo que siguió en pantalla eran los errores,
que van por la 2.
Si salida.txt ya hubiera existido, > lo vaciaba antes de escribir, sin preguntar."
verificar_1() { check_contenido "salida.txt tiene la salida normal" salida.txt "$SONDA_OK"$'\n'; }

PASO_TXT[2]="Guardá SOLO los errores de ./sonda en errores.txt"
PASO_AYUDA[2]="Mismo operador de redirección, pero con el número del canal de errores adelante."
PASO_AYUDA2[2]="El número delante del > dice QUÉ manguera redirigís: sin número es la 1, con 2
es la de errores. El número va pegado al >, sin espacio: con espacio, el 2 sería un
argumento más de ./sonda (demo 3)."
PASO_SOL[2]='./sonda 2> errores.txt'
PASO_OK[2]="errores.txt tiene las 3 líneas ERROR.
2> redirigió la manguera 2. Ahora la salida normal fue la que quedó en pantalla: al
revés que en el paso 1.
2> sin espacio entre el 2 y el >. Con '2 >', ./sonda recibía un '2' como argumento y
la 1 iba al archivo."
verificar_2() { check_contenido "errores.txt tiene los errores" errores.txt "$SONDA_ERR"$'\n'; }

PASO_RC_LIBRE[3]=1
PASO_TXT[3]="Agregá la salida normal de ./sonda al FINAL de registro.txt, sin perder lo que ya
tiene."
PASO_AYUDA[3]="> borra el archivo antes de escribir. Hay otro operador que agrega al final."
PASO_AYUDA2[3]="Bash abre el archivo en un 'modo' según el operador: > lo abre para escribir
desde cero (lo vacía), >> lo abre para escribir al final (lo que había, queda). Las
dos lo hacen antes de arrancar el comando. Elegí el que no vacía."
PASO_SOL[3]='./sonda >> registro.txt'
PASO_OK[3]="registro.txt tiene las 2 líneas de antes y abajo las 5 nuevas.
>> abrió el archivo para agregar al final, sin vaciarlo.
Si ponías >, el registro anterior se perdía sin aviso: bash lo vaciaba antes de que
./sonda escribiera nada. Red de seguridad para eso: set -o noclobber."
verificar_3() { check_contenido "registro.txt tiene lo anterior y después la salida nueva" registro.txt "$REGISTRO"$'\n'"$SONDA_OK"$'\n'; }

PASO_TIPO[4]=respuesta
PASO_TXT[4]="El error típico, por dentro. Corré estos dos comandos:
    cp registro.txt prueba.txt
    ls archivo-que-no-existe > prueba.txt
ls falla y no escribe nada. ¿Cuántas líneas tiene ahora prueba.txt? (un número)"
PASO_RESP[4]='0|cero|ninguna'
PASO_AYUDA[4]="Corrélos y contá con  wc -l prueba.txt . ¿Cuándo abrió bash prueba.txt: antes o
después de saber si ls iba a fallar?"
PASO_AYUDA2[4]="Bash aplica el > en el paso 2 del modelo: abre prueba.txt para escribir desde
cero (lo vacía). Recién en el paso 3 arranca ls, que falla y no escribe nada en su
manguera 1. El archivo ya estaba vacío."
PASO_SOL[4]='cp registro.txt prueba.txt; ls archivo-que-no-existe > prueba.txt 2>/dev/null; wc -l < prueba.txt'
PASO_OK[4]="Cero: prueba.txt quedó vacío aunque ls no escribió nada.
Bash lo vació al aplicar el >, ANTES de arrancar ls. Cuando ls falló, ya no había
vuelta atrás.
Por eso > con un archivo importante es peligroso: si el comando falla, perdés lo que
había. Para agregar, >>; como red de seguridad, set -o noclobber."

cierre() {
    cat <<'EOF'
  1. ¿Cuáles son las tres mangueras de un programa?
  2. ¿Por qué  > f  vacía el archivo aunque el comando falle?
  3. ¿Qué diferencia hay entre > y >>? ¿Y entre > y 2>?
EOF
}
