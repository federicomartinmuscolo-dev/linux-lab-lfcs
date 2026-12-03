# Lección del Aula · scripts, parte 1 de 2: shebang, argumentos y comillas (sin desafío propio: lo
# desbloquea scripts-if). Versión 4 (cápsula). Cada paso es un script tuyo en el sandbox: el Aula lo
# corre con varias entradas y mira lo que imprime y el código con que termina. Parte 2: if y test.
LECCION_ID=scripts
LECCION_VERSION=4
LECCION_TITULO="Scripts 1/2: shebang, permiso de ejecución, argumentos y comillas"
LECCION_ATOMO=
LECCION_MINUTOS=25
LECCION_COMANDOS="bash chmod echo exit shift"
LECCION_APRENDES='un script: #!/bin/bash, chmod +x y ./script.sh; el código de salida y $?; los argumentos: $0 $1 $# "$@"; las comillas: siempre "$variable"'

# ── teoría ──────────────────────────────────────────────────────────────────
TEORIA_TIT[1]="El modelo: un script es una lista de comandos con un intérprete"
teoria_1() {
    cat <<'EOF'
Un script es un archivo de texto con los comandos que tipearías, uno por línea. Nada más:
todo lo que aprendiste (pipes, redirecciones, find, grep, awk) se usa igual adentro.

   #!/bin/bash                 ← el SHEBANG: con qué programa se corre este archivo
   # respaldo.sh: copia la carpeta del día
   destino=/tmp/respaldo-$(date +%F)
   mkdir -p "$destino"
   cp -a ~/documentos "$destino"/
   echo "listo: $destino"

Para correrlo:

   bash respaldo.sh            bash lo lee (no hace falta ni el shebang ni el permiso x)
   chmod +x respaldo.sh        darle permiso de ejecución (lección de permisos)
   ./respaldo.sh               el kernel lee el shebang y lanza /bin/bash respaldo.sh
                               (con ./, porque la carpeta actual no está en PATH)

   El shebang tiene que ser la PRIMERA línea, empezando con #!, sin espacios antes.
   #!/bin/bash para bash; #!/bin/sh para sh (más chico, sin las cosas de bash: [[ ]],
   arrays…); #!/usr/bin/env bash para buscar bash en el PATH.

Un script corre en una shell HIJA (lección de entorno): sus variables, su cd y sus export
mueren cuando termina. Si querés que cambie tu shell, se carga con source.

Y todo comando, al terminar, devuelve un CÓDIGO DE SALIDA (un número de 0 a 255):

   0          salió bien
   otro       algo falló (1 genérico, 2 mal uso, 126 sin permiso x, 127 no existe…)
   $?         el código del ÚLTIMO comando:   ls /no-existe; echo $?   → 2

   Los scripts también terminan con un código: el del último comando, o el que elijas con
   exit N. Así se enteran los demás (otro script, o cron: lección de cron) de si anduvo.

Demo 1: el mismo script con bash y con ./, con y sin permiso x, y los códigos de salida.
EOF
}

TEORIA_TIT[2]="Argumentos y comillas"
teoria_2() {
    cat <<'EOF'
Lo que le pasás al script en la línea de comandos llega en variables especiales:

   ./saludo.sh Ana "María José" 30
   $0   el nombre del script (./saludo.sh)
   $1   el primer argumento (Ana)        $2  el segundo (María José)   $3 …
   $#   cuántos argumentos hay (3)
   "$@" todos, cada uno como palabra separada (respetando los espacios de cada uno)

LAS COMILLAS (la lección de comillas, ahora en serio). Sin comillas, bash parte el valor de
una variable en palabras por los espacios, y expande los comodines:

   archivo="mi informe.txt"
   wc -l $archivo         → wc recibe DOS argumentos: 'mi' y 'informe.txt'  ✘
   wc -l "$archivo"       → uno solo: 'mi informe.txt'                       ✔

   La regla de oro: SIEMPRE "$variable" y "$@", con comillas dobles. Las simples no
   sirven acá: '$archivo' es el texto literal $archivo.

   ${var}        lo mismo que $var, cuando sigue una letra: "${nombre}s"
   ${var:-x}     el valor, o x si está vacía (un valor por defecto)

Asignar el resultado de un comando a una variable:

   hoy=$(date +%F)              la salida del comando (sustitución de comandos)
   lineas=$(wc -l < "$1")       (con < , wc no imprime el nombre del archivo)

Cuentas con números enteros (bash no sabe de decimales):

   total=$(( $1 + $2 ))         $(( )) hace la cuenta     $(( 7 / 2 )) → 3
   (( i++ ))                    sumar 1                   $(( 7 % 2 )) → 1 (el resto)

Demos 2 y 3: los argumentos, y por qué las comillas importan.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ ./script.sh   →  Permission denied
    Falta el permiso de ejecución.   → chmod +x script.sh  (o bash script.sh)
  ✘ script.sh   →  command not found
    La carpeta actual no está en PATH.   → ./script.sh
  ✘ wc -l $1   con un archivo con espacios
    Se partió en dos argumentos.   → wc -l "$1"
  ✘ ^M: bad interpreter
    Finales de línea de Windows (lección de finales de línea).   → tr -d '\r'

Machete:

  #!/bin/bash · chmod +x s.sh · ./s.sh · bash -x s.sh (ver cada línea al correr)
  $0 $1 $2 … $# "$@" · $? · exit N
  "$var" · "${var}s" · ${var:-defecto} · $(comando) · $(( a + b ))

Dónde leerlo:

  man bash  →  /^ +Special Parameters   ($# $@ $?)
  help exit      (es un builtin)

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    printf 'una\ndos\ntres\n' > 'mi archivo.txt'
    printf 'uno\ndos\n' > corto.txt
    mkdir -p existe-ya
}

# corre un script del sandbox con argumentos; imprime "salida|código"
_correr() { local s=$1; shift; local out rc; out=$(bash "$s" "$@" 2>/dev/null); rc=$?; printf '%s|%s' "$out" "$rc"; }
_err() { local s=$1; shift; bash "$s" "$@" 2>&1 >/dev/null; }
_shebang() { [ -f "$1" ] && head -n1 "$1" | grep -qE '^#! ?(/usr)?/bin/(env +)?bash'; }

# ── demos ───────────────────────────────────────────────────────────────────
DEMO_TIT[1]="con bash y con ./, con y sin x, y los códigos de salida"
DEMO_UNO[1]=1
DEMO_CMD[1]='printf "#!/bin/bash\necho hola desde el script\n" > d.sh
bash d.sh
./d.sh; echo "código: $?"
chmod +x d.sh; ./d.sh; echo "código: $?"
ls /no-existe 2>/dev/null; echo "ls de algo que no existe: $?"
noexiste 2>/dev/null; echo "un comando que no existe: $?"'
DEMO_TXT[1]="bash d.sh anda aunque no tenga permiso x (bash lo LEE). ./d.sh sin x da Permission denied
(código 126); con x, anda (0). ls de algo que no existe: 2. Un comando que no existe: 127.
Cada número le dice al que llamó qué pasó."

DEMO_TIT[2]="los argumentos: \$0, \$1, \$# y \"\$@\""
DEMO_UNO[2]=1
DEMO_CMD[2]='printf "#!/bin/bash\necho \"script: \$0  primero: \$1  cuántos: \$#\"\nfor a in \"\$@\"; do echo \"  [\$a]\"; done\n" > args.sh
bash args.sh Ana "María José" 30'
DEMO_TXT[2]="\$0 es el script, \$1 el primero, \$# cuántos. \"\$@\" los recorre respetando que 'María José'
es UN argumento (venía entre comillas)."

DEMO_TIT[3]="por dentro: por qué las comillas importan"
DEMO_UNO[3]=1
DEMO_CMD[3]='archivo="mi archivo.txt"
wc -l $archivo
wc -l "$archivo"
vacio=""; [ $vacio = x ] && echo igual; [ "$vacio" = x ] || echo "con comillas: distinto"'
DEMO_TXT[3]="Sin comillas, wc recibió 'mi' y 'archivo.txt' (y se quejó de los dos). Con comillas, un solo
archivo. Y con una variable vacía sin comillas, [ ] queda mal armado ('unary operator
expected'); con comillas, compara bien."

# ── pasos ───────────────────────────────────────────────────────────────────
PASO_TXT[1]="Creá hola.sh: con el shebang de bash, ejecutable, y que imprima: hola, mundo"
PASO_AYUDA[1]="Dos líneas (el #! y el echo) y después darle permiso de ejecución."
PASO_AYUDA2[1]="La primera línea es #!/bin/bash; la segunda, echo \"hola, mundo\". Después chmod +x hola.sh.
Probalo con ./hola.sh. (printf '#!/bin/bash\\necho \"hola, mundo\"\\n' > hola.sh, o con un editor.)"
PASO_SOL[1]="printf '#!/bin/bash\necho \"hola, mundo\"\n' > hola.sh; chmod +x hola.sh"
PASO_OK[1]="./hola.sh imprime hola, mundo. El kernel leyó el #! y lanzó /bin/bash hola.sh.
Sin el permiso x, ./hola.sh daba Permission denied (pero bash hola.sh andaba igual).
Sin el shebang, ./hola.sh lo correría sh (o tu shell): para scripts de bash, siempre #!/bin/bash."
verificar_1() {
    _shebang hola.sh && pass "hola.sh tiene el shebang de bash" || fail "hola.sh tiene el shebang de bash" "#!/bin/bash en la primera línea" "$(head -n1 hola.sh 2>/dev/null)"
    [ -x hola.sh ] && pass "hola.sh es ejecutable" || fail "hola.sh es ejecutable" "permiso x" "sin x"
    check_eq "./hola.sh imprime lo pedido" "hola, mundo" "$(./hola.sh 2>/dev/null)"
}

PASO_TIPO[2]=respuesta
PASO_TXT[2]="Corré ls /no-existe y después echo \$?. ¿Qué código de salida dio?"
PASO_RESP[2]='@ls /no-existe >/dev/null 2>&1; echo $?'
PASO_AYUDA[2]="\$? guarda el código del último comando."
PASO_AYUDA2[2]="Tiene que ser justo después: cualquier comando en el medio (aunque sea un echo) cambia \$?.
ls /no-existe; echo \$?"
PASO_SOL[2]='ls /no-existe >/dev/null 2>&1; echo $?'
PASO_OK[2]="Distinto de 0: falló. (GNU ls usa 2 para 'no existe'; cada programa documenta los suyos
en man, al final, en EXIT STATUS.)
if, && y || miran justamente ese número: 0 es verdadero, todo lo demás es falso."

PASO_TXT[3]="Creá saludo.sh: que reciba un nombre como primer argumento e imprima: hola, NOMBRE
(probalo con ./saludo.sh Ana, y con un nombre con espacios: ./saludo.sh \"Ana María\")."
PASO_AYUDA[3]="El primer argumento es \$1. Y las comillas, para que los espacios no lo rompan."
PASO_AYUDA2[3]="echo \"hola, \$1\" (con comillas dobles: el \$1 se expande y los espacios se respetan).
Con shebang y chmod +x, como en el paso 1."
PASO_SOL[3]="printf '#!/bin/bash\necho \"hola, \$1\"\n' > saludo.sh; chmod +x saludo.sh"
PASO_OK[3]="./saludo.sh \"Ana María\" imprime hola, Ana María. Las comillas al LLAMAR hacen que 'Ana María'
llegue como UN argumento; las de adentro, que se use entero.
\$# te diría cuántos argumentos recibió (1)."
verificar_3() {
    check_eq "./saludo.sh Ana" "hola, Ana" "$(bash saludo.sh Ana 2>/dev/null)"
    check_eq "./saludo.sh 'Ana María'" "hola, Ana María" "$(bash saludo.sh 'Ana María' 2>/dev/null)"
}

PASO_TXT[4]="Creá lineas.sh: que reciba un archivo e imprima SOLO cuántas líneas tiene (el número).
Tiene que andar con 'mi archivo.txt' (que tiene un espacio en el nombre)."
PASO_AYUDA[4]="wc -l, con el argumento entre comillas. Y para que no imprima el nombre, la entrada con <."
PASO_AYUDA2[4]="wc -l archivo imprime 'N archivo'; wc -l < archivo, solo N (wc no sabe el nombre: lee de la
entrada). Con comillas: wc -l < \"\$1\""
PASO_SOL[4]="printf '#!/bin/bash\nwc -l < \"\$1\"\n' > lineas.sh; chmod +x lineas.sh"
PASO_OK[4]="./lineas.sh 'mi archivo.txt' → 3. Sin las comillas en \"\$1\", bash le pasaba a wc dos nombres
('mi' y 'archivo.txt') y fallaba.
Es el error más común de los scripts: SIEMPRE \"\$variable\"."
verificar_4() {
    check_eq "con 'mi archivo.txt'" "3|0" "$(_correr lineas.sh 'mi archivo.txt' | tr -d ' ')"
    check_eq "con corto.txt" "2|0" "$(_correr lineas.sh corto.txt | tr -d ' ')"
}

PASO_TIPO[5]=respuesta
PASO_TXT[5]="¿Qué variable tiene la CANTIDAD de argumentos que recibió un script?"
PASO_RESP[5]='$#|#'
PASO_AYUDA[5]="Está en la tabla de la teoría, con \$0, \$1 y \"\$@\"."
PASO_AYUDA2[5]="man bash, en Special Parameters: \$0, \$1…, \$#, \$@, \$?, \$\$."
PASO_SOL[5]="echo '\$#'"
PASO_OK[5]="\$#. Y \"\$@\" son todos los argumentos (cada uno entero), \$0 el nombre del script,
\$\$ su PID (lección de procesos), \$? el código del último comando.
shift corre los argumentos uno a la izquierda (el \$2 pasa a ser \$1)."

cierre() {
    cat <<'EOF'
  1. ¿Para qué sirve la primera línea #!/bin/bash? ¿Y chmod +x?
  2. ¿Qué tienen $0, $1, $# y "$@"?
  3. ¿Por qué  wc -l $1  falla con un archivo que tiene espacios en el nombre?
EOF
}
