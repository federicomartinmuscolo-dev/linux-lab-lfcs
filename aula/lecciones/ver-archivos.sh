# Lección del Aula · ver archivos: cat, less, head, tail, wc y la tubería (desbloquea "ver-archivos")
# Versión 3: la lección corta (~30 min). Solo usa lo de primeros pasos y lo que explica ella misma.
LECCION_ID=ver-archivos
LECCION_VERSION=3
LECCION_TITULO="Ver archivos: entero, por páginas, los bordes y contar"
LECCION_ATOMO=ver-archivos
LECCION_MINUTOS=30
LECCION_COMANDOS="cat less head tail wc printf reset nano"

# ── teoría ──────────────────────────────────────────────────────────────────
TEORIA_TIT[1]="El modelo: un archivo de texto es una fila de líneas"
teoria_1() {
    cat <<'EOF'
Un archivo de texto es una fila de LÍNEAS. Cada línea termina con un carácter invisible,
el salto de línea (se escribe \n). Casi todos los comandos de esta lección trabajan de a
líneas:

   línea 1   2026-11-29 08:00:01 INFO arranca el servicio\n
   línea 2   2026-11-29 08:00:02 INFO conexión aceptada\n
   …
   línea 120 2026-11-29 08:02:00 ERROR se cortó la base\n

Según qué quieras ver, hay una herramienta:

   ¿todo, y es corto?            cat       lo tira entero en la pantalla
   ¿todo, pero es largo?         less      de a una pantalla, con búsqueda
   ¿el principio o el final?     head / tail
   ¿cuánto tiene?                wc        cuenta líneas, palabras y bytes

Y una pieza que las conecta: la TUBERÍA |. comando1 | comando2 le pasa a comando2 lo que
comando1 imprime, en vez de mostrarlo:

   head -n 42 registro.log | tail -n 1
   └ las primeras 42 líneas ┘   └ de esas, la última = la línea 42

Demo 1: cat y cat -n.
EOF
}

TEORIA_TIT[2]="cat y less: entero o por páginas"
teoria_2() {
    cat <<'EOF'
cat ARCHIVO… muestra el archivo entero (con varios, uno detrás del otro: de ahí el nombre,
conCATenar).

   cat poema.txt
   cat -n poema.txt     con el número de cada línea adelante
   cat -A sin-final.txt muestra lo invisible: $ al final de cada línea (el \n). Si la
                        última línea no tiene $, el archivo no termina con salto de línea

less ARCHIVO lo abre de a una pantalla, sin cambiar nada. Adentro (las mismas teclas que
man, porque man usa less para mostrarte las páginas; man lo ves en la lección de buscar ayuda):

   espacio / b      bajar / subir una pantalla      flechas: de a una línea
   /texto  Enter    buscar hacia abajo              n / N: la siguiente / la anterior
   g / G            al principio / al final         q: salir

   comando | less   para leer con calma lo que imprime otro comando

El error típico: cat de un archivo de miles de líneas. Pasa todo de golpe y te quedás con
el final en la pantalla. Para eso está less. (Y cat de un archivo que no es texto, como
una imagen, ensucia la terminal: si pasa, escribí reset y Enter: reset deja la terminal como nueva.)

Demo 5: lo invisible con cat -A.
EOF
}

TEORIA_TIT[3]="head, tail y wc: los bordes y contar"
teoria_3() {
    cat <<'EOF'
   head ARCHIVO           las primeras 10 líneas
   head -n 5 ARCHIVO      las primeras 5
   tail ARCHIVO           las últimas 10
   tail -n 3 ARCHIVO      las últimas 3
   tail -n +100 ARCHIVO   desde la línea 100 hasta el final (con el +: "empezá en")
   tail -f ARCHIVO        se queda mirando y muestra lo que se va agregando (para logs
                          que están creciendo; Ctrl+C para salir)

wc (word count) cuenta:

   $ wc registro.log
    120  812 5728 registro.log
    │    │   │
    │    │   └ bytes (-c)
    │    └ palabras (-w): pedazos separados por espacios
    └ líneas (-l)

   wc -l ARCHIVO          solo las líneas: 120 registro.log
   wc -l A B              cada uno, y el total

Por dentro, wc -l no cuenta "líneas que ves": cuenta SALTOS DE LÍNEA. Si la última línea
no termina con \n (pasa con archivos hechos en algunos editores o en Windows), wc -l da
UNA MENOS de lo que ves con cat. cat -A te muestra si está el $ al final.

La línea N de un archivo: head -n N ARCHIVO | tail -n 1

Demos 2, 3 y 4: head y tail, wc, y la tubería.
EOF
}

TEORIA_TIT[4]="Agregar con >>, errores típicos y dónde leerlo"
teoria_4() {
    cat <<'EOF'
En primeros pasos viste que > guarda en un archivo, borrando lo que tenía. Su pariente:

   echo fin >> notas.txt      AGREGA "fin" al final, sin borrar lo que había
   head -n 5 log > a.txt      a.txt tiene solo esas 5 líneas (lo de antes se perdió)

printf es el pariente exacto de echo: escribe lo que le das y nada más (echo suma un salto
de línea al final). Adentro, \n es un salto de línea. Vas a verlo en muchas demos, armando
archivos de práctica de un renglón:  printf 'uno\ndos\n' > f.txt  (dos líneas)

Y para escribir un archivo a mano, un editor: nano ARCHIVO abre uno simple adentro de la
terminal. Escribís normal; Ctrl+O y Enter guarda, Ctrl+X sale.
(vim, el editor completo, lo ves en la lección de vim.)

Los errores que más aparecen:

  ✘ cat de un archivo largo → no ves el principio.            → less, o head
  ✘ head -5 contra head -n 5: las dos funcionan, pero -n 5 es la forma que está en man y
    la que entienden todas las versiones.
  ✘ tail -n 100 cuando querías "desde la 100": sin + son las ÚLTIMAS 100.  → tail -n +100
  ✘ wc -l da una menos de lo que ves → la última línea no tiene \n.        → cat -A
  ✘ > cuando querías agregar: el archivo quedó con una sola cosa.          → >>

Machete:

   cat ARCH · cat -n (números) · cat -A (lo invisible)
   less ARCH: espacio b /buscar n N g G q · comando | less
   head -n N · tail -n N · tail -n +N (desde N) · tail -f (seguir)
   wc -l líneas · -w palabras · -c bytes
   línea N:  head -n N ARCH | tail -n 1
   > guarda (borra antes) · >> agrega al final · | pasa la salida a otro comando

Dónde leerlo:

   man head  →  /-n          man tail  →  /-n   /-f
   man wc    →  /-l          man cat   →  /-A   /-n
   man less  →  /^ *\/pattern   (cómo buscar adentro de less)

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    local i h m s nivel msg
    for (( i = 1; i <= 120; i++ )); do
        if (( i % 17 == 0 )); then nivel=ERROR; msg="se cortó la conexión con la base"
        elif (( i % 7 == 0 )); then nivel=WARN; msg="la respuesta tardó más de 2 segundos"
        else nivel=INFO; msg="pedido $i atendido"; fi
        s=$(( i % 60 )); m=$(( i / 60 ))
        printf '2026-11-29 08:%02d:%02d %s %s\n' "$m" "$s" "$nivel" "$msg"
    done > registro.log
    cat > poema.txt <<'EOF'
Caminante, son tus huellas
el camino y nada más;
caminante, no hay camino,
se hace camino al andar.
EOF
    printf 'primera\nsegunda\ntercera' > sin-final.txt
}

# ── demos ───────────────────────────────────────────────────────────────────
DEMO_TIT[1]="cat y cat -n"
DEMO_CMD[1]='cat poema.txt
cat -n poema.txt'
DEMO_TXT[1]="cat muestra el archivo tal cual. Con -n, cada línea con su número adelante: sirve para
decir 'el error está en la línea 3'."

DEMO_TIT[2]="head y tail: los bordes, y tail -n +N"
DEMO_CMD[2]='head -n 3 registro.log
tail -n 2 registro.log
tail -n +118 registro.log'
DEMO_TXT[2]="head -n 3: las primeras tres. tail -n 2: las últimas dos. tail -n +118: desde la 118
hasta el final (118, 119 y 120). El + cambia todo: sin él serían las últimas 118."

DEMO_TIT[3]="wc: líneas, palabras y bytes"
DEMO_CMD[3]='wc registro.log
wc -l registro.log
wc -l poema.txt registro.log'
DEMO_TXT[3]="wc solo muestra las tres cuentas: líneas, palabras, bytes. Con -l, solo líneas. Con dos
archivos, una línea por archivo y el total."

DEMO_TIT[4]="por dentro: la tubería pasa la salida de uno a la entrada del otro"
DEMO_CMD[4]='head -n 42 registro.log | tail -n 1
head -n 42 registro.log | wc -l
cat registro.log | wc -l'
DEMO_TXT[4]="head imprime 42 líneas, pero no a la pantalla: se las da a tail, que se queda con la
última. La segunda línea lo prueba: wc recibió exactamente 42. Nada se guarda en un
archivo en el medio."

DEMO_TIT[5]="por dentro: la última línea sin salto, y wc -l que da una menos"
DEMO_CMD[5]='cat -n sin-final.txt
wc -l sin-final.txt
cat -A sin-final.txt'
DEMO_TXT[5]="cat -n muestra tres líneas (y el prompt queda pegado a la última). wc -l dice 2: cuenta
los \\n, y la tercera no tiene. cat -A pone \$ donde hay un salto: la última no lo tiene."

# ── pasos ───────────────────────────────────────────────────────────────────
PASO_TIPO[1]=respuesta
PASO_TXT[1]="¿Cuántas líneas tiene registro.log? (un número)"
PASO_RESP[1]='120|120 registro.log'
PASO_AYUDA[1]="Hay un comando que cuenta líneas, palabras y bytes. Tiene una opción para contar solo líneas."
PASO_AYUDA2[1]="wc (word count) con -l cuenta solo las líneas: wc -l registro.log. Te dice el número y el
nombre del archivo."
PASO_SOL[1]='wc -l registro.log'
PASO_OK[1]="120. wc -l cuenta los saltos de línea del archivo.
Sin -l, wc muestra tres números: líneas, palabras y bytes, en ese orden.
Sirve para lo que sea: cuántos usuarios, cuántos errores, cuántos archivos (lo vas a usar mucho)."

PASO_TXT[2]="Guardá en primeras.txt las primeras 5 líneas de registro.log."
PASO_AYUDA[2]="Hay un comando para el principio de un archivo (head = cabeza) y > para guardar."
PASO_AYUDA2[2]="head muestra 10 líneas si no le decís nada; -n N cambia cuántas. Con > lo mandás a un
archivo: head -n 5 registro.log > primeras.txt. Después, cat primeras.txt para mirarlo."
PASO_SOL[2]='head -n 5 registro.log > primeras.txt'
PASO_OK[2]="primeras.txt tiene las 5 primeras líneas, en el mismo orden.
head no toca registro.log: lee y muestra; > es el que crea primeras.txt.
Sin -n 5 hubieran sido 10: es lo que head muestra por defecto."
verificar_2() { check_contenido "primeras.txt tiene las primeras 5 líneas" primeras.txt "$(head -n 5 registro.log)"$'\n'; }

PASO_TXT[3]="Guardá en ultimas.txt las últimas 3 líneas de registro.log."
PASO_AYUDA[3]="El opuesto de head, con la misma opción para decir cuántas."
PASO_AYUDA2[3]="tail (cola) muestra el final: tail -n 3 registro.log > ultimas.txt."
PASO_SOL[3]='tail -n 3 registro.log > ultimas.txt'
PASO_OK[3]="Las tres últimas: 118, 119 y 120. tail es lo que se usa para mirar un log: lo nuevo
siempre está al final.
Con tail -f se queda mirando y te muestra cada línea nueva que se agrega (Ctrl+C sale)."
verificar_3() { check_contenido "ultimas.txt tiene las últimas 3 líneas" ultimas.txt "$(tail -n 3 registro.log)"$'\n'; }

PASO_TIPO[4]=respuesta
PASO_TXT[4]="¿Qué dice la línea 42 de registro.log? (copiala entera)"
_linea42() { head -n 42 registro.log | tail -n 1; }
PASO_RESP[4]='@_linea42'
PASO_AYUDA[4]="Combiná los dos de antes: de las primeras 42, quedate con la última."
PASO_AYUDA2[4]="La tubería | le pasa lo que imprime uno al siguiente: head -n 42 registro.log | tail -n 1.
(Otra forma: cat -n registro.log | less, y buscar el 42.)"
PASO_SOL[4]='head -n 42 registro.log | tail -n 1'
PASO_OK[4]="Es un WARN. head sacó 42 líneas y, en vez de mostrarlas, se las pasó a tail, que dejó la
última: la 42.
La tubería es la idea más importante de la terminal: comandos chicos, enchufados en fila."

PASO_TIPO[5]=uso
PASO_TXT[5]="Abrí registro.log con less y buscá adentro la palabra ERROR. Probá n para ir a la siguiente y q para salir."
PASO_USO[5]='(^|\| *)less( +-[^ ]+)*( +registro\.log)?'
PASO_AYUDA[5]="less abre el archivo de a una pantalla. Adentro, / busca."
PASO_AYUDA2[5]="less registro.log; adentro, /ERROR y Enter. n va a la siguiente, N a la anterior, G al final,
g al principio, q sale. Son las mismas teclas que en man."
PASO_SOL[5]='less registro.log > /dev/null'
PASO_OK[5]="less no carga ni cambia nada: te deja moverte y buscar en un archivo de cualquier tamaño.
Lo que aprendiste acá sirve igual en man, que usa less para mostrar las páginas.
Para la salida de un comando largo: comando | less."

PASO_TXT[6]="Guardá en desde-100.txt las líneas de registro.log desde la 100 hasta el final."
PASO_AYUDA[6]="tail puede empezar en una línea en vez de contar desde el final."
PASO_AYUDA2[6]="Con un + adelante, el número de tail -n es 'desde qué línea': tail -n +100 registro.log >
desde-100.txt. Sin el +, serían las últimas 100."
PASO_SOL[6]='tail -n +100 registro.log > desde-100.txt'
PASO_OK[6]="21 líneas: de la 100 a la 120, las dos incluidas.
Es la trampa del +: tail -n 100 da las ÚLTIMAS 100 (de la 21 a la 120).
Un uso típico: tail -n +2 datos.csv saca la línea de títulos."
verificar_6() { check_contenido "desde-100.txt tiene de la línea 100 al final" desde-100.txt "$(tail -n +100 registro.log)"$'\n'; }

PASO_TIPO[7]=respuesta
PASO_TXT[7]="El error típico. cat sin-final.txt muestra 3 líneas. ¿Qué número da wc -l sin-final.txt?"
PASO_RESP[7]='2|2 sin-final.txt'
PASO_AYUDA[7]="Corrélo y mirá. Después pensá qué cuenta wc -l en realidad."
PASO_AYUDA2[7]="wc -l cuenta saltos de línea (\\n), no líneas que se ven. cat -A sin-final.txt muestra un \$
donde hay un salto: fijate si la última línea lo tiene."
PASO_SOL[7]='wc -l sin-final.txt'
PASO_OK[7]="2: la tercera línea no termina con salto, y wc -l cuenta saltos.
Pasa con archivos hechos a mano o que vienen de Windows. cat -A lo muestra (falta el \$),
y para el que cuenta 'usuarios' o 'errores', significa uno de menos sin aviso."

PASO_TXT[8]="Agregá al final de primeras.txt una línea que diga fin, sin borrar lo que ya tiene."
PASO_AYUDA[8]="> borra el archivo antes de escribir. Tiene un pariente que agrega."
PASO_AYUDA2[8]=">> agrega al final: echo fin >> primeras.txt. Después, cat primeras.txt: tienen que quedar
las 5 líneas y fin abajo."
PASO_SOL[8]='echo fin >> primeras.txt'
PASO_OK[8]="primeras.txt tiene 6 líneas: las 5 de antes y fin.
Con > hubiera quedado solo fin: > vacía el archivo antes de escribir, >> no.
Todo lo demás de > y >> (los errores, 2>, el orden): lección de redirecciones."
verificar_8() { check_contenido "primeras.txt tiene las 5 líneas y fin al final" primeras.txt "$(head -n 5 registro.log)"$'\n'"fin"$'\n'; }

cierre() {
    cat <<'EOF'
  1. ¿Cuándo usás cat y cuándo less?
  2. ¿Qué diferencia hay entre tail -n 5 y tail -n +5?
  3. ¿Por qué wc -l puede dar una línea menos de las que ves?
  4. En head -n 42 ARCH | tail -n 1, ¿qué recibe tail, y de dónde?
EOF
}
