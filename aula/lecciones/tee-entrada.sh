# Lección del Aula · tee y la entrada, parte 1 de 2: tee y sudo tee (sin desafío propio: lo
# desbloquea entrada). Versión 4 (cápsula). Parte 2: llenar la entrada estándar (< <<< <<).
LECCION_ID=tee-entrada
LECCION_VERSION=4
LECCION_TITULO="tee 1/2: la T de la cañería, y quién abre el archivo (sudo tee)"
LECCION_ATOMO=
LECCION_MINUTOS=25
LECCION_COMANDOS="tee grep sudo date"
# chmod (demo 4) se explica ahí; su lección es la de permisos
LECCION_ADELANTA="chmod"
LECCION_APRENDES='tee copia su entrada a la pantalla Y a archivos; tee -a agrega en vez de pisar; cmd >> log | grep no anda: la salida se fue al archivo; la redirección la hace bash, no sudo; echo x | sudo tee -a /etc/f'

SONDA_OUT='OK disco
WARN memoria al 85%
OK red
OK usuarios'
PALABRAS='servidor
base de datos
copia de seguridad'
BITACORA='lunes: instalé nginx
martes: renové el certificado'
HISTORICO='== chequeos anteriores =='

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[2]="tee: la T de la cañería"
teoria_2() {
    cat <<'EOF'
El problema: querés GUARDAR la salida de un comando y, a la vez, VERLA o seguir
procesándola. Con > no se puede: la manguera va al archivo y ahí termina el viaje.

   cmd > log          cmd ══════►  🪣 log           (no ves nada, no sigue nada)

tee es una pieza de plomería con forma de T (de ahí el nombre): lo que le entra por
stdin lo copia a uno o más archivos Y lo deja salir por stdout, igualito, para que
siga su camino.

   cmd | tee log      cmd ══► tee ══════►  pantalla
                               ║
                               ╚═══════►  🪣 log

   cmd | tee log | grep OK
                      cmd ══► tee ══► grep OK ══►  pantalla  (solo los OK)
                               ║
                               ╚═══════►  🪣 log  (TODO, sin filtrar)

Las opciones que vas a usar:

   cmd | tee f.txt                vacía f.txt y escribe            (como >)
   cmd | tee -a f.txt             agrega al final, sin vaciar      (como >>)
   cmd | tee a.txt b.txt          la misma copia en dos archivos
   cmd | tee f.txt > /dev/null    guarda sin mostrar (tirás la salida de tee)

El error clásico, el que vas a ver en el paso 6:

   ./sonda >> historico.log | grep OK > ultima.txt       ✘ ultima.txt queda VACÍO

   bash arma el pipe y después aplica el >>, que DESCONECTA stdout del pipe y lo
   enchufa al archivo. Todo va a historico.log y a grep le llega un caño vacío.
   La manguera es una sola: si querés las dos cosas, la T la pone tee.

   ./sonda | tee -a historico.log | grep OK > ultima.txt  ✔

Ojo: tee solo ve lo que le llega por el pipe, y el pipe lleva solo la manguera 1.
Los errores (la 2) siguen yendo a la pantalla sin pasar por tee: no quedan en el log.
Si los querés guardar, mandalos al mismo caño:

   ./sonda 2>&1 | tee log.txt

(El 2>&1 va ANTES del |: bash conecta el pipe primero, y la 1 ya apunta al pipe.)

Los demos 1, 2 y 3 muestran todo esto funcionando, el error clásico incluido.
EOF
}

TEORIA_TIT[3]="¿Quién abre el archivo? sudo y tee"
teoria_3() {
    cat <<'EOF'
Ahora, lo que hace famoso a tee entre los sysadmins.

Querés agregar una línea a un archivo de /etc, que solo root puede escribir:

   sudo echo "nueva línea" >> /etc/archivo          ✘ Permission denied

¿Por qué, si pusiste sudo? Seguí lo que hace bash (lección de redirecciones):

   1. ve ">> /etc/archivo" y trata de abrirlo para escribir  ← lo hace bash, COMO VOS
   2. no tenés permiso: Permission denied
   3. el comando (sudo) nunca arranca

   ► sudo eleva al COMANDO. La redirección no es parte del comando: es de bash.

La salida es que el archivo lo abra un programa que corre como root. Ese es tee:

   echo "nueva línea" | sudo tee -a /etc/archivo     ✔

   1. bash arma el pipe entre echo y sudo (para eso no hace falta ningún permiso)
   2. sudo arranca a tee como root
   3. tee recibe /etc/archivo como ARGUMENTO y lo abre él mismo, siendo root

La regla, para siempre:

   cmd > /etc/f    redirección   lo abre BASH, antes del comando   con TUS permisos
   cmd /etc/f      argumento     lo abre EL COMANDO                con los suyos

Detalles útiles:
   - tee igual muestra la línea en pantalla. Si molesta:
         echo "x" | sudo tee -a /etc/f > /dev/null
   - La otra forma: darle la redirección a un shell que ya sea root.
         sudo bash -c 'echo "x" >> /etc/f'

Sin sudo también se ve quién abre el archivo:  aula demo 4 . El error de la
redirección lo firma bash ("bash: …"), y el de tee no. Y vas a ver algo más: un
archivo creado por una redirección aunque el comando haya fallado.
EOF
}

TEORIA_TIT[1]="El modelo: tee es una T en la cañería"
teoria_1() {
    cat <<'EOF'
Repaso de la lección de redirecciones: cada programa tiene tres mangueras, 0 (entrada),
1 (salida) y 2 (errores), y bash las conecta ANTES de arrancarlo: > a un archivo,
| a otro programa.

El problema de hoy: con > la salida va al archivo y deja de verse; con | va al otro
programa. ¿Y si la querés en los dos lados a la vez?

Para eso está tee: lee su entrada y la copia a SU salida (la pantalla, o el próximo |)
Y a uno o más archivos. Como una T de plomería:

        cmd ──► tee ──► pantalla (o el próximo |)
                 │
                 └──► archivo
EOF
}

TEORIA_TIT[4]="Errores típicos, machete y dónde leerlo"
teoria_4() {
    cat <<'EOF'
  ✘ cmd >> log | grep X > r.txt   y r.txt vacío: la 1 se fue al archivo, al pipe no llega
                                                   → cmd | tee -a log | grep X > r.txt
  ✘ cmd | tee log   y no están los errores: el pipe lleva solo stdout  → cmd 2>&1 | tee log
  ✘ cmd | tee log   todos los días: tee sin -a vacía, como >           → tee -a
  ✘ sudo echo x >> /etc/f   y Permission denied: la redirección la hace bash, como vos
                                                   → echo x | sudo tee -a /etc/f

Machete:

  cmd | tee f · tee -a f · tee a b · tee f > /dev/null · cmd 2>&1 | tee f

Dónde leerlo:

  man tee  →  /-a

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    {
        echo '#!/usr/bin/env bash'
        echo 'echo "OK disco"'
        echo 'echo "WARN memoria al 85%"'
        echo 'echo "OK red"'
        echo 'echo "ERROR servicio de correo caído" >&2'
        echo 'echo "OK usuarios"'
    } > sonda
    {
        echo '#!/usr/bin/env bash'
        echo '# mayus: pasa a mayúsculas lo que le llega por la ENTRADA ESTÁNDAR. No acepta archivos.'
        echo 'if [ $# -gt 0 ]; then echo "mayus: no acepto archivos; solo leo de la entrada estándar" >&2; exit 1; fi'
        echo "tr '[:lower:]' '[:upper:]'"
    } > mayus
    chmod +x sonda mayus
    printf '%s\n' "$PALABRAS" > palabras.txt
    printf '%s\n' "$BITACORA" > bitacora.txt
    printf '%s\n' "$HISTORICO" > historico.log
}

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="tee: ver y guardar a la vez"
DEMO_CMD[1]='ls | tee copia.txt
cat copia.txt'
DEMO_TXT[1]="La lista salió en pantalla (la salida de tee) y además quedó en copia.txt (la
copia). Con  ls > copia.txt  el archivo sería el mismo, pero la pantalla quedaría vacía."

DEMO_TIT[2]="tee pisa, tee -a agrega"
DEMO_CMD[2]='echo uno | tee f.txt
echo dos | tee f.txt
cat f.txt
echo tres | tee -a f.txt
cat f.txt'
DEMO_TXT[2]="El segundo tee borró el 'uno': sin -a, tee vacía el archivo antes de escribir, como >.
Con -a agregó 'tres' abajo, como >>. Si usás tee para juntar un historial, -a siempre."

DEMO_TIT[3]="el error clásico: >> y | en la misma manguera"
DEMO_CMD[3]='./sonda 2> /dev/null >> todo.log | grep OK > ultima.txt
wc -l todo.log ultima.txt
./sonda 2> /dev/null | tee -a todo2.log | grep OK > ultima2.txt
wc -l todo2.log ultima2.txt'
DEMO_TXT[3]="Primer intento: todo.log tiene las 4 líneas y ultima.txt tiene 0. El >> le sacó la
manguera al pipe, y grep recibió un caño vacío. Fijate que no hubo NINGÚN error: el
comando 'funcionó', solo que no hizo lo que querías. Por eso este error engaña.
Segundo intento, con tee: el log tiene las 4 y el resumen las 3 OK. La T repartió."

DEMO_TIT[4]="por dentro: ¿quién abre el archivo? (chmod cambia permisos: lección de permisos)"
DEMO_CMD[4]='mkdir cerrado && chmod 555 cerrado
echo hola > cerrado/f
echo hola | tee cerrado/f
ls no-existe > creado.txt
ls -l creado.txt'
DEMO_TXT[4]="cerrado/ no deja crear archivos (chmod 555 le sacó la escritura: lección de permisos), como
/etc para tu usuario.
 - echo hola > cerrado/f : el error empieza con 'bash: …'. Lo firma bash porque fue bash
   el que intentó abrir el archivo, y echo ni llegó a correr.
 - echo hola | tee cerrado/f : bash no se queja. El error es de tee, que abrió el
   archivo él mismo (en GNU dice 'tee: …'; acá Ubuntu usa uutils y lo escribe distinto).
   Y tee igual mostró 'hola' en pantalla: echo sí corrió.
 - ls no-existe > creado.txt : ls falló, pero creado.txt EXISTE (vacío). Bash lo creó
   antes de arrancar ls. La redirección siempre va primero."

# ── pasos ───────────────────────────────────────────────────────────────────
PASO_TXT[1]="Mostrá en pantalla la lista larga de archivos del sandbox (ls -l) y, A LA VEZ,
guardala en listado.txt"
PASO_AYUDA[1]="Con > la verías solo en el archivo, y la pantalla quedaría vacía. Necesitás un
programa en el medio que haga de T: que reciba la salida de ls -l y la copie a un
archivo y a la pantalla."
PASO_AYUDA2[1]="ls -l escribe en su manguera 1. Con | bash la conecta a la manguera 0 del
programa siguiente. Ese programa (tee) lee todo lo que le llega y lo escribe dos
veces: en el archivo que le pasás como argumento y en su propia manguera 1, que va a
la pantalla. La forma:  ls -l | ___ listado.txt"
PASO_SOL[1]='ls -l | tee listado.txt'
PASO_OK[1]="ls -l escribió en su stdout, el pipe se lo pasó a tee, y tee hizo dos copias: una
en listado.txt y otra en su propio stdout, que fue a la pantalla.
Con  ls -l > listado.txt  el archivo quedaba igual, pero la pantalla vacía: la
manguera iba al archivo y ahí terminaba el viaje.
tee no cambia los datos, solo los copia. Por eso podés ponerlo en el medio de
cualquier cadena sin romperla."
verificar_1() {
    if grep -q 'palabras.txt' listado.txt 2>/dev/null; then pass "listado.txt tiene el listado"; else fail "listado.txt tiene el listado" "la salida de ls -l" "$( [ -f listado.txt ] && echo 'otro contenido' || echo 'no existe')"; fi
    if usado '\|[[:space:]]*tee([[:space:]]+-[a-z]+)*[[:space:]]+listado'; then pass "usaste tee para verlo y guardarlo a la vez"; else fail "usaste tee para verlo y guardarlo a la vez" "un comando con | tee" "no lo veo en tu historial"; fi
}

PASO_TXT[2]="Agregá la fecha y hora de ahora (el comando date) al FINAL de bitacora.txt, viéndola
también en pantalla, sin perder lo que bitacora.txt ya tiene."
PASO_AYUDA[2]="tee, igual que >, vacía el archivo antes de escribir: perderías las 2 líneas que
ya tiene. tee tiene una opción para agregar al final (mirá el demo 2)."
PASO_AYUDA2[2]="Cuando un programa abre un archivo para escribir, lo abre en un modo. El modo
normal es 'truncar': vaciarlo y escribir desde cero, el mismo que usa bash con >.
La opción de agregar de tee lo abre en modo 'append': cada escritura va al final,
como hace bash con >>. Buscala en  man tee  →  /append"
PASO_SOL[2]='date | tee -a bitacora.txt'
PASO_OK[2]="tee -a es el >> de tee: abrió bitacora.txt en modo 'agregar' y escribió la fecha
debajo de lo que ya había.
Sin -a la habría abierto en modo 'vaciar', y te quedabas con una sola línea: la fecha.
Es la forma típica de ir sumando a un log mientras mirás: cada corrida agrega y
ninguna pisa a la anterior."
verificar_2() {
    local n; n=$(grep -c '' bitacora.txt 2>/dev/null)
    check_eq "bitacora.txt conserva sus 2 líneas y tiene 1 más" 3 "${n:-0}"
    check_eq "las líneas viejas siguen arriba" "$BITACORA" "$(head -n 2 bitacora.txt 2>/dev/null)"
    if usado 'tee +(-[a-z]*a[a-z]* +)*bitacora|tee +--append'; then pass "lo agregaste con tee"; else fail "lo agregaste con tee" "un comando con | tee y la opción de agregar" "no lo veo en tu historial"; fi
}

PASO_TXT[3]="Guardá la salida NORMAL de ./sonda en a.txt y en b.txt a la vez, con un solo comando."
PASO_AYUDA[3]="tee acepta varios archivos como argumentos y escribe la misma copia en cada uno.
Los errores de ./sonda no los quiere el enunciado: mandá la manguera 2 a /dev/null."
PASO_AYUDA2[3]="./sonda escribe las líneas OK y WARN en su manguera 1, y el ERROR en la 2. El
pipe solo lleva la 1, pero la 2 seguiría saliendo por pantalla: con  2> /dev/null  la
tirás. A tee le pasás dos nombres y abre los dos: cada línea que le llega la escribe
en los dos archivos y en la pantalla."
PASO_SOL[3]='./sonda 2> /dev/null | tee a.txt b.txt'
PASO_OK[3]="Un tee, dos copias: tee abrió a.txt y b.txt, y escribió cada línea en los dos y
además en la pantalla.
El 2> /dev/null tiró el ERROR antes de que llegara a ningún lado: por eso no está en
los archivos y tampoco lo viste.
Si además no querés ver nada:  ./sonda 2> /dev/null | tee a.txt b.txt > /dev/null
(ahí tirás la salida de tee, no la de sonda: los archivos se llenan igual)."
verificar_3() {
    check_contenido "a.txt tiene la salida normal" a.txt "$SONDA_OUT"$'\n'
    check_contenido "b.txt tiene la salida normal" b.txt "$SONDA_OUT"$'\n'
}

PASO_TIPO[4]=respuesta
PASO_TXT[4]="Si corrés  ./sonda | tee log.txt , ¿la línea de ERROR queda guardada en log.txt?
(si o no)"
PASO_RESP[4]='no'
PASO_AYUDA[4]="Probalo: corré el comando y después mirá log.txt (cat log.txt). Pensá qué manguera
viaja por el pipe."
PASO_AYUDA2[4]="El | conecta SOLO la manguera 1 de ./sonda con la entrada de tee. La 2, la de
los errores, no la tocó nadie: sigue yendo directo a la pantalla, sin pasar por tee.
Y tee solo puede guardar lo que le llega."
PASO_SOL[4]='{ ./sonda | tee log.txt; } > /dev/null 2>&1; grep -q ERROR log.txt && echo si || echo no'
PASO_OK[4]="No: el pipe lleva solo stdout, así que tee nunca vio la línea de ERROR. Por eso la
viste en pantalla pero no quedó en log.txt.
Para guardarla:  ./sonda 2>&1 | tee log.txt . El 2>&1 manda la manguera 2 adonde va
la 1, que ya es el pipe (bash arma el pipe antes de aplicar las redirecciones).
En bash también existe el atajo  ./sonda |& tee log.txt , que hace lo mismo."

PASO_TXT[5]="En UN solo comando: corré ./sonda (sin los errores), AGREGÁ su salida a historico.log y
guardá en ultima.txt solo las líneas que dicen OK."
PASO_AYUDA[5]="tee puede ir en el MEDIO de la cadena: guarda una copia y deja pasar todo al
comando siguiente, que puede ser un grep. Dos detalles: hay que AGREGAR al histórico
(no pisarlo) y los errores no se quieren."
PASO_AYUDA2[5]="La salida de ./sonda tiene que ir a DOS lugares: al histórico (entera) y a grep
(para filtrar). Una manguera va a un solo lugar: si le ponés  >> historico.log , al
pipe ya no le llega nada (es el paso 6). La T es tee:
./sonda (sin errores) | tee (agregando) historico.log | grep OK > ultima.txt"
PASO_SOL[5]='./sonda 2> /dev/null | tee -a historico.log | grep OK > ultima.txt'
PASO_OK[5]="Cada pieza hizo una sola cosa: 2> /dev/null tiró los errores, tee -a agregó una
copia completa al histórico y dejó pasar todo, grep se quedó con los OK y > los guardó.
Así se arma un log de todo y, a la vez, un resumen filtrado, en una sola línea.
El paso que sigue es justo el error que sale cuando se intenta sin tee."
verificar_5() {
    check_contenido "historico.log tiene lo anterior y la salida nueva" historico.log "$HISTORICO"$'\n'"$SONDA_OUT"$'\n'
    check_contenido "ultima.txt tiene solo las líneas OK" ultima.txt "$(grep OK <<< "$SONDA_OUT")"$'\n'
}

PASO_TIPO[6]=respuesta
PASO_TXT[6]="Corré este comando, que es el intento típico de hacer el paso 5 sin tee:
    ./sonda 2> /dev/null >> prueba.log | grep OK > vacio.txt
¿Cuántas líneas tiene vacio.txt? (un número)"
PASO_RESP[6]='0|cero|ninguna|ninguna linea|ninguna línea|0 lineas|0 líneas'
PASO_AYUDA[6]="Corrélo y contá las líneas de vacio.txt (wc -l). Después pensá: ¿a cuántos
lugares puede ir una manguera de salida?"
PASO_AYUDA2[6]="Bash primero conecta el stdout de ./sonda al pipe que va a grep. Después aplica
las redirecciones de ./sonda, y  >> prueba.log  DESCONECTA esa manguera del pipe y la
enchufa al archivo. Todo va a prueba.log, y grep recibe un caño vacío: no tiene nada
que filtrar."
PASO_SOL[6]='./sonda 2> /dev/null >> prueba.log | grep OK > vacio.txt; wc -l < vacio.txt'
PASO_OK[6]="Cero. Toda la salida fue a prueba.log (miralo: tiene las 4 líneas) y a grep no le
llegó nada.
La regla:  >  y  >>  TERMINAN el viaje de la manguera;  | tee archivo |  guarda una copia
y SIGUE.
Si alguna vez ves un archivo de resultados vacío sin ningún error, sospechá de esto:
una redirección que se 'comió' lo que tenía que ir al pipe."

cierre() {
    cat <<'EOF'
  1. ¿Qué hace tee que no hace >?
  2. ¿Por qué  cmd >> log | grep X  deja a grep sin nada?
  3. ¿Por qué  sudo echo x >> /etc/f  falla, y cómo se hace bien?
EOF
}
