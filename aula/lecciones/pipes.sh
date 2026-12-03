# Lección del Aula · redirecciones, parte 2 de 2: 2>&1, el orden, pipes y here-documents (desbloquea
# "flujos-redireccion"). Versión 4 (cápsula). Cierra la serie flujos-redireccion → pipes.
LECCION_ID=pipes
LECCION_VERSION=4
LECCION_TITULO="Redirecciones 2/2: 2>&1 y el orden, pipes y here-documents"
LECCION_ATOMO=flujos-redireccion
LECCION_MINUTOS=25
LECCION_COMANDOS="| << 2>&1 wc"
LECCION_APRENDES='2>&1 copia adónde apunta la 1, en ese momento: el orden importa; > f 2>&1 todo al archivo; el pipe | lleva SOLO la 1; 2>&1 | para pasar también los errores; cat > f << EOF: varias líneas de una'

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

TEORIA_TIT[1]="El modelo: 2>&1 copia adónde apunta una manguera, y el orden"
teoria_1() {
    cat <<'EOF'
   cmd > f 2>&1     las dos mangueras al archivo f
   cmd &> f         atajo de bash para lo mismo

¿Qué significa 2>&1? "Enchufá la manguera 2 donde AHORA está enchufada la 1". El &
dice que el 1 es una manguera, no un archivo llamado "1".

La palabra clave es AHORA. 2>&1 no ata la 2 a la 1 para siempre: COPIA el destino que
la 1 tiene en ese momento. Y bash aplica las redirecciones de izquierda a derecha.
Seguilo paso a paso:

   cmd > f 2>&1
      paso 1:  > f     la 1 pasa a f                    1 → f     2 → pantalla
      paso 2:  2>&1    la 2 va adonde está la 1: f      1 → f     2 → f        ✔

   cmd 2>&1 > f
      paso 1:  2>&1    la 2 va adonde está la 1: ¡la pantalla!
                                                        1 → pant.  2 → pantalla
      paso 2:  > f     la 1 pasa a f                    1 → f     2 → pantalla ✘

   En el segundo, cuando se copió el destino, la 1 todavía apuntaba a la pantalla.
   Que después la 1 se vaya a f no cambia la copia: los errores siguen en pantalla.

   Regla para recordarlo: primero mandá la 1 adonde quieras, y DESPUÉS 2>&1.

¿Y el orden "al revés" sirve para algo? Sí, con un pipe (parte 2):

   cmd 2>&1 > /dev/null | grep ERROR
      la 2 va adonde está la 1 (el pipe) y después la 1 va a la basura:
      por el caño pasan SOLO los errores. Es el paso 4.

Si alguna vez dudás de qué quedó dónde, no adivines: preguntale al sistema. Con
/proc/self/fd/N ves adónde apunta la manguera N de un programa (demo 2).

Demos 1 y 2: el orden, y las mangueras vistas por dentro.
EOF
}

TEORIA_TIT[2]="Pipes y here-documents"
teoria_2() {
    cat <<'EOF'
El pipe: la salida de un programa, a la entrada de otro

   cmd1 | cmd2       la manguera 1 de cmd1 se conecta a la manguera 0 de cmd2

        cmd1  ══ 1 ══►  │  ══ 0 ══►  cmd2 ══ 1 ══►  pantalla
          └══ 2 ═══════════════════════════════════►  pantalla  (¡no entra al caño!)

   ⚠ El pipe lleva SOLO la manguera 1. Los errores (la 2) siguen yendo a la pantalla,
     sin pasar por cmd2.

        ./sonda | wc -l        cuenta 5: solo las líneas normales
        ./sonda 2>&1 | wc -l   cuenta 8: ahora la 2 va al mismo caño

   ¿Por qué 2>&1 funciona ANTES del |? Porque bash arma el pipe primero (paso 1 del
   modelo). Cuando aplica 2>&1, la manguera 1 ya apunta al caño, y la 2 se copia ahí.
   Atajo de bash:   cmd |& cmd2   es lo mismo que   cmd 2>&1 | cmd2

   Los pipes se encadenan: cada programa hace una cosa y le pasa el resultado al
   siguiente. Es la base de lo que vas a ver en las lecciones que siguen (grep, sort, awk…).

      ./sonda 2> /dev/null | grep OK | wc -l > cuenta.txt
      tira errores ─┘       filtra ─┘  cuenta ─┘  guarda ─┘

El here-document: varias líneas a la entrada de un comando

   cat > notas.txt << EOF
   primera línea
   segunda línea
   EOF

   bash junta las líneas que siguen hasta una que diga exactamente EOF (sola, pegada
   al margen), y las enchufa en la manguera 0 del comando. EOF es la palabra que vos
   elijas: FIN, END…

   << EOF       reemplaza $VARIABLES y $(comandos) adentro
   << 'EOF'     con comillas: todo literal (la misma regla de las comillas simples)

   Para escribir un script o una configuración que tiene $ adentro: siempre 'EOF'.
   La lección siguiente (tee y stdin) cuenta esto a fondo.

Demos 3 y 4: el pipe que no lleva errores, y el here-document con y sin comillas.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ ./sonda > f   y los errores siguen en pantalla: > es solo la 1   → > f 2>&1  (o &> f)
  ✘ ./sonda 2>&1 > f   y los errores siguen en pantalla
    2>&1 copió el destino de la 1 cuando todavía era la pantalla.  → primero > f
  ✘ cmd > registro.txt   todos los días, y solo queda lo de hoy      → cmd >> registro.txt
  ✘ ./sonda | grep ERROR   no encuentra nada: el pipe lleva la 1    → ./sonda 2>&1 | grep
  ✘ cmd 2 > errores.txt   y hay un "2" en el archivo: con espacio es un argumento → 2>
  ✘ un here-document que reemplazó las variables                     → << 'EOF'
  ✘ wc -l archivo   y sale el nombre al lado                         → wc -l < archivo

Machete:
  cmd > f  (vacía antes) · >> f  al final · 2> f  errores · 2> /dev/null  tirarlos
  cmd > f 2>&1  todo a f (o &> f) · cmd1 | cmd2 · cmd 2>&1 | cmd2  datos y errores
  cmd 2>&1 > /dev/null | cmd2   solo los errores al otro
  cat > f << 'EOF' … EOF        escribir varias líneas literales

Dónde leerlo:

  man bash  →  /^REDIRECTION  (adentro: /Here Documents)  ·  /^ *Pipelines  ·  /noclobber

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

DEMO_TIT[1]="el orden de 2>&1"
DEMO_CMD[1]='./sonda > a.txt 2>&1
wc -l a.txt
./sonda 2>&1 > b.txt
wc -l b.txt'
DEMO_TXT[1]="La primera forma juntó las 8 líneas en a.txt. La segunda mandó los errores a la
pantalla (ahí los ves, entre los dos wc) y solo las 5 normales a b.txt: cuando se
copió el destino de la 1, todavía era la pantalla."

DEMO_TIT[3]="el pipe solo lleva stdout"
DEMO_CMD[3]='./sonda | wc -l
./sonda 2>&1 | wc -l
./sonda 2>&1 > /dev/null | wc -l'
DEMO_TXT[3]="wc contó 5: los errores no entraron al caño (salieron por pantalla). Con 2>&1 antes
del pipe, entraron las 8. Con 2>&1 > /dev/null, al caño fueron solo los errores: 3."

DEMO_TIT[4]="here-document: con y sin comillas"
DEMO_UNO[4]=1
DEMO_CMD[4]='cat <<EOF
expandido: mi carpeta es $HOME
EOF
cat <<'"'"'EOF'"'"'
literal:   mi carpeta es $HOME
EOF'
DEMO_TXT[4]="Sin comillas, bash reemplazó \$HOME por su valor. Con 'EOF' entre comillas, todo quedó
literal."

DEMO_TIT[2]="por dentro: adónde apunta cada manguera"
DEMO_CMD[2]='readlink /proc/self/fd/1 /proc/self/fd/2
readlink /proc/self/fd/1 /proc/self/fd/2 > c.txt 2>&1
cat c.txt
readlink /proc/self/fd/1 /proc/self/fd/2 2>&1 > d.txt
cat d.txt'
DEMO_TXT[2]="/proc/self/fd/N es la manguera N del programa que corre, y readlink dice adónde está
enchufada. Primera: las dos van al caño que usa el motor para mostrártelo. Con
> c.txt 2>&1, las dos dicen c.txt. Con 2>&1 > d.txt, la 1 dice d.txt pero la 2 sigue
en el caño: se copió el destino de la 1 ANTES de que cambiara. El orden, a la vista."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TXT[1]="Guardá TODO lo que imprime ./sonda (normal y errores) en todo.txt"
PASO_AYUDA[1]="Mandá stdout al archivo y después decí que el canal 2 vaya adonde va el 1. El
orden importa (teoría parte 1 y demo 1). Bash también tiene un atajo de dos
caracteres."
PASO_AYUDA2[1]="Bash procesa las redirecciones de izquierda a derecha. Primero enchufá la 1 en
todo.txt. Después, 2>&1 copia el destino ACTUAL de la 1 (que ya es todo.txt) a la 2.
Si lo escribís al revés, la copia se hace cuando la 1 todavía es la pantalla."
PASO_SOL[1]='./sonda > todo.txt 2>&1'
PASO_OK[1]="todo.txt tiene las 8 líneas, normales y errores.
> todo.txt mandó la 1 al archivo, y después 2>&1 copió ese destino a la 2. Las dos
mangueras, al mismo archivo.
&> todo.txt hace lo mismo en bash. Las dos formas son correctas; la primera funciona
en cualquier shell."
verificar_1() { check_conjunto "todo.txt tiene las 8 líneas (normales y errores)" todo.txt "$SONDA_OK"$'\n'"$SONDA_ERR"; }

PASO_TIPO[2]=respuesta
PASO_TXT[2]="Pensalo antes de probarlo: con  ./sonda 2>&1 > solo.txt , ¿qué termina en
solo.txt: la salida normal, los errores o las dos? Después comprobalo."
PASO_RESP[2]='normal|la normal|salida normal|la salida normal|stdout|solo la normal|solo la salida normal'
PASO_AYUDA[2]="Leé las redirecciones de izquierda a derecha: cuando bash procesa 2>&1, ¿adónde
apunta el canal 1 en ese momento?"
PASO_AYUDA2[2]="Seguí los dos pasos con un dibujo: al principio, 1 → pantalla y 2 → pantalla.
Paso 1, 2>&1: la 2 va adonde está la 1, o sea, la pantalla (no cambió nada). Paso 2,
> solo.txt: la 1 va al archivo. ¿Y la 2? Se quedó con lo que copió en el paso 1."
PASO_SOL[2]='{ ./sonda 2>&1 > solo.txt; } > /dev/null 2>&1; grep -q ERROR solo.txt && echo las dos || echo normal'
PASO_OK[2]="Solo la normal. 2>&1 copió el destino ACTUAL de la 1, que era la pantalla. Que
después la 1 se fuera a un archivo no cambió esa copia.
No es un 'atado': es una copia del momento. Por eso el orden de las redirecciones es
parte del comando, no un detalle.
Si dudás, preguntale al sistema: demo 2, con /proc/self/fd."

PASO_TXT[3]="Descartá los errores y contá cuántas líneas de salida normal produce ./sonda.
Guardá SOLO el número en cuenta.txt"
PASO_AYUDA[3]="Los errores van a /dev/null, la salida normal entra por un pipe a wc -l, y la
salida de wc va al archivo."
PASO_AYUDA2[3]="Tres mangueras para conectar, en una línea: la 2 de ./sonda al agujero negro
(2> /dev/null), la 1 de ./sonda al caño (|) que la lleva a la 0 de wc -l, y la 1 de
wc al archivo (> cuenta.txt). Cada redirección va pegada al comando cuya manguera
cambia."
PASO_SOL[3]='./sonda 2> /dev/null | wc -l > cuenta.txt'
PASO_OK[3]="cuenta.txt dice 5.
Tres redirecciones en una línea: 2> para descartar los errores de sonda, | para
encadenar, y > para guardar lo que imprimió wc.
Sin el 2> /dev/null los errores igual no se contaban (no entran al caño), pero te
ensuciaban la pantalla."
verificar_3() { check_numero "cuenta.txt tiene la cantidad de líneas normales" cuenta.txt 5; }

PASO_TXT[4]="Ahora al revés: contá cuántas líneas de ERROR produce ./sonda pasándolas por un
pipe, y guardá solo el número en cuenta-errores.txt"
PASO_AYUDA[4]="El pipe solo lleva stdout: para que los errores entren, tenés que mandar el canal
2 adonde va el 1 ANTES del |. Después, o descartás la salida normal, o te quedás solo
con las líneas que dicen ERROR (grep -c cuenta líneas que coinciden)."
PASO_AYUDA2[4]="bash arma el caño primero: la 1 de ./sonda ya apunta al pipe. Entonces 2>&1
copia ese destino a la 2 (los errores entran al caño), y DESPUÉS > /dev/null saca a
la 1 del caño. Al caño quedan solo los errores. Es el orden 'al revés' del paso 2,
usado a propósito."
PASO_SOL[4]='./sonda 2>&1 > /dev/null | wc -l > cuenta-errores.txt'
PASO_OK[4]="cuenta-errores.txt dice 3.
Acá el orden 2>&1 > /dev/null juega a favor: la 2 copió el destino de la 1 (el caño)
y después la 1 se fue a la basura. Por el caño viajaron solo los errores.
Otra solución, más simple de leer:  ./sonda 2>&1 | grep -c ERROR > cuenta-errores.txt"
verificar_4() { check_numero "cuenta-errores.txt tiene la cantidad de errores" cuenta-errores.txt 3; }

PASO_TXT[5]="Creá config.txt con un solo comando (un here-document), con estas tres líneas
EXACTAS:
    servidor=web01
    puerto=8080
    ruta=\$HOME
La tercera línea tiene que decir literalmente \$HOME (el texto, no tu carpeta)."
PASO_AYUDA[5]="cat > config.txt << PALABRA … PALABRA. Si la palabra de cierre va entre comillas,
bash no expande nada adentro (demo 4)."
PASO_AYUDA2[5]="bash junta las líneas hasta la palabra de cierre y se las da a cat por la manguera
0; cat las copia a su 1, que va a config.txt. Sin comillas en la palabra, bash
reemplazaría \$HOME por tu carpeta ANTES de dárselas a cat. Con la palabra entre
comillas simples ('EOF'), las deja literales."
PASO_SOL[5]="cat > config.txt <<'EOF'
servidor=web01
puerto=8080
ruta=\$HOME
EOF"
PASO_OK[5]="config.txt tiene las tres líneas, con \$HOME escrito tal cual.
Con <<'EOF' todo es literal. Sin las comillas, la tercera línea habría dicho
ruta=/home/alumno: bash la reemplazaba antes de que cat la viera.
Es la forma de escribir scripts o configuraciones que tienen \$ adentro."
verificar_5() { check_contenido "config.txt tiene las tres líneas exactas" config.txt $'servidor=web01\npuerto=8080\nruta=$HOME\n'; }

cierre() {
    cat <<'EOF'
  1. ¿Por qué  ./sonda 2>&1 > f  no guarda los errores en f?
  2. ¿Qué lleva un pipe? ¿Cómo hacés pasar también los errores?
  3. ¿Para qué sirven las comillas en << 'EOF'?
EOF
}
