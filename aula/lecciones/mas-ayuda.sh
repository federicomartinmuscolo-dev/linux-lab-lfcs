# Lección del Aula · más ayuda, parte 1 de 2: type y help (sin desafío propio: lo desbloquea
# info-doc). Versión 4 (cápsula). Parte 2: info y /usr/share/doc (info-doc).
LECCION_ID=mas-ayuda
LECCION_VERSION=4
LECCION_TITULO="Más ayuda 1/2: no todo es un programa (type y help)"
LECCION_ATOMO=
LECCION_MINUTOS=20
LECCION_COMANDOS="type help which"
# bash -c (demo 2) se explica ahí; su lección es la de scripts
LECCION_ADELANTA="bash"
LECCION_APRENDES='lo que tipeás puede ser de cinco clases, y una es el builtin: vive adentro de bash; type te dice qué es cada cosa (-t una palabra, -a todos); help es el man de los builtins; which busca solo programas en el disco'

# ── teoría ──────────────────────────────────────────────────────────────────
TEORIA_TIT[1]="El modelo: no todo lo que tipeás es un programa"
teoria_1() {
    cat <<'EOF'
Probá  man cd : "No manual entry for cd". ¿Cómo puede ser, si cd es lo que más usás?

Porque cd no es un programa. Cuando escribís una palabra en la terminal, bash decide
QUÉ ES antes de ejecutarla, y hay cinco posibilidades:

   alias       un atajo que definís vos (los alias, en la lección de alias)
   keyword     una palabra del lenguaje de bash: if, for, while (lección de scripts)
   function    una función definida en tu shell (lección de funciones)
   builtin     un comando que vive ADENTRO de bash: cd, echo, type, help
   file        un programa que está en el disco: ls, cat, grep (/usr/bin/cat…)

   bash prueba en ese orden y usa el primero que encuentra.

¿Por qué existen los builtins? Porque hay cosas que un programa aparte NO puede
hacer. cd tiene que cambiar la carpeta de TU shell. Un programa aparte es otro
proceso: si cambiara de carpeta, cambiaría la SUYA, y al terminar tu shell seguiría
donde estaba (demo 2). Lo mismo pasa con los que cambian las variables de tu shell (lo
ves en la lección de variables).

   El comando que te dice qué es cada cosa:  type

   $ type cd cat if
   cd is a shell builtin
   cat is /usr/bin/cat
   if is a shell keyword

Y cada tipo tiene su ayuda en un lugar distinto:

   file        man cmd · cmd --help · info cmd
   builtin     help cmd      (y en man bash, la sección SHELL BUILTIN COMMANDS)
   keyword     help if, help for…  (también en man bash)
   alias       type te muestra a qué equivale: ls is aliased to `ls --color=auto'

Por eso, cuando man no encuentra algo, la primera pregunta es "¿qué es esto?": type.

En esta lección: type y help. En la parte 2 (info-doc): info, el manual largo de GNU,
y /usr/share/doc con lo que trae cada paquete.
EOF
}

TEORIA_TIT[2]="type y help: la ayuda de lo que vive adentro de bash"
teoria_2() {
    cat <<'EOF'
type, a fondo:

   type cmd          qué es, en una frase
   type -t cmd       una sola palabra: alias, keyword, function, builtin o file
                     (ideal para un script:  [ "$(type -t x)" = file ] )
   type -a cmd       TODOS los lugares donde hay algo con ese nombre, en orden

   $ type -a echo
   echo is a shell builtin          ← el que usa bash
   echo is /usr/bin/echo            ← también hay un programa, que no se usa

   which cmd busca SOLO programas en el PATH: no ve builtins, keywords ni alias.
   type ve todo, porque es bash mismo el que responde.

help: el --help de los builtins

   help              la lista de todos los builtins y keywords
   help cd           la ayuda completa de cd
   help -d cd read   una línea de cada uno, como whatis (read: lección de bucles)
   help -s read      solo la sinopsis
   help 'c*'         los que empiezan con c

   Se lee igual que --help: la sinopsis arriba y las opciones abajo. Y se filtra
   igual:   help read | grep -- -s

   $ help read | grep -- -t
      -t timeout   time out and return failure if a complete line of input is not
                   read within TIMEOUT seconds…

   help está en inglés (es de bash, no de uutils).

man bash: el manual de bash entero (miles de líneas, en inglés)

   Adentro están todos los builtins con más detalle, y todo lo de bash: comodines,
   redirecciones, comillas, variables. Lo citamos un montón en las lecciones:

   man bash   →  /^SHELL BUILTIN COMMANDS     los builtins
              →  /^REDIRECTION                 la lección de redirecciones, y la de tee
              →  /Pathname Expansion           lección de comodines

Demos 1 a 4: type, por qué cd es un builtin, help, y which contra type.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ man cd   y "No manual entry for cd": es un builtin    → help cd
  ✘ which cd   y no sale nada: which busca programas      → type cd
  ✘ creer que ls es /usr/bin/ls: puede ser un alias        → type ls

Machete:

  type cmd · type -t cmd · type -a cmd
  help cmd · help -d cmd · help (la lista de todos los builtins)

Dónde leerlo:

  help help · help type · man bash  →  /^SHELL BUILTIN COMMANDS

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() { : ; }

# ── demos ───────────────────────────────────────────────────────────────────
DEMO_TIT[1]="type: ¿qué es cada cosa?"
DEMO_CMD[1]='type cd cat if
type -t cd cat if "[["
type -a echo'
DEMO_TXT[1]="cd es un builtin, cat un archivo en /usr/bin, if una keyword. Con -t, una palabra
por cada uno. Con -a, todo lo que hay con ese nombre: echo existe como builtin Y como
programa (/usr/bin/echo), y bash usa el builtin porque lo encuentra primero."

DEMO_TIT[2]="por dentro: por qué cd tiene que ser un builtin"
DEMO_CMD[2]='pwd
bash -c "cd /tmp; pwd"
pwd
cd /tmp; pwd'
DEMO_TXT[2]="El bash -c es OTRO proceso: hizo cd a /tmp y mostró /tmp… pero al terminar, la
carpeta de este shell seguía igual (el segundo pwd). Un programa aparte solo puede
cambiar su propia carpeta. Por eso cd tiene que correr adentro del shell: el último
renglón, en el mismo shell, sí cambia."

DEMO_TIT[3]="help: la ayuda de los builtins"
DEMO_CMD[3]='man cd
help -d cd read type
help read | grep -- " -t"'
DEMO_TXT[3]="man cd no existe. help -d da la descripción de una línea de cada builtin (como
whatis). Y help se filtra igual que --help: con grep -- buscás una opción que empieza
con guion."

DEMO_TIT[4]="which contra type"
DEMO_CMD[4]='which cat
which cd; echo "código de which: $?"
type cd'
DEMO_TXT[4]="which encontró cat (es un programa en el PATH), pero para cd no dijo nada y terminó
con error: no sabe de builtins. type, que es bash respondiendo, sabe de todo."

# ── pasos ───────────────────────────────────────────────────────────────────
PASO_TIPO[1]=respuesta
PASO_TXT[1]="Preguntale a bash qué es cd, con type. ¿Qué tipo de cosa es? (una palabra)"
PASO_RESP[1]='builtin|shell builtin|cd is a shell builtin|un builtin|interno|orden interna|comando interno|cd es una orden interna del shell'
PASO_AYUDA[1]="type cd te responde con una frase. La palabra clave es la última."
PASO_AYUDA2[1]="bash clasifica cada palabra que tipeás en cinco tipos: alias, keyword, function,
builtin o file. type te dice cuál es, porque es bash mismo el que responde. Para cd,
pensá: ¿es un programa en /usr/bin, o vive adentro de bash?"
PASO_SOL[1]='type -t cd'
PASO_OK[1]="builtin: cd vive adentro de bash. No es un programa aparte.
Tiene que ser así: un programa aparte es otro proceso, y solo podría cambiar SU carpeta,
no la de tu shell (demo 2).
Por eso man cd no encuentra nada. La ayuda de los builtins está en otro lado: el paso
siguiente."

PASO_TIPO[2]=uso
PASO_TXT[2]="Mirá la ayuda de cd con el comando que sirve para los builtins."
PASO_USO[2]='help +(-[a-z] +)?cd'
PASO_AYUDA[2]="El comando se llama justo así: ayuda, en inglés."
PASO_AYUDA2[2]="Los builtins no tienen página de man porque no son programas: son parte de bash.
bash trae su propio comando de ayuda para ellos, que funciona como un --help.
La forma:  ____ cd"
PASO_SOL[2]='help cd > /dev/null'
PASO_OK[2]="help cd: la sinopsis, la explicación y las opciones de cd. Fijate -P y -L: dicen
qué hacer con los enlaces simbólicos (lección de enlaces).
help sin nada lista todos los builtins y keywords. help -d te da la línea de
descripción de cada uno, como whatis.
help está en inglés: es de bash, no de uutils."

PASO_TXT[3]="read es el builtin que lee lo que el usuario tipea. Con help, encontrá la opción
de read que NO muestra en pantalla lo que se tipea (para pedir una contraseña) y
escribila en opcion.txt (por ejemplo: -x)."
PASO_AYUDA[3]="help read, y filtrá con grep. La palabra en inglés es echo: 'do not echo input'."
PASO_AYUDA2[3]="'Hacer eco' es mostrar en pantalla lo que se tipea. help read | grep -i echo te
deja la línea de la opción: la letra está a la izquierda. Y el grep no necesita --
porque echo no empieza con guion."
PASO_SOL[3]='echo -s > opcion.txt'
PASO_OK[3]="-s: 'do not echo input coming from a terminal'. Así se pide una contraseña en un
script:  read -s -p 'Clave: ' clave
-p muestra un mensaje antes de esperar, y -t pone un límite de segundos.
Lo encontraste con la misma técnica que --help: filtrar con grep por la palabra de lo
que querés."
verificar_3() {
    [ -f opcion.txt ] || { fail "existe opcion.txt" "un archivo" "no existe"; return; }
    check_eq "opcion.txt tiene la opción de read que no muestra lo tipeado" "-s" "$(tr -d ' \t\r\n' < opcion.txt)"
}

PASO_TIPO[4]=respuesta
PASO_TXT[4]="Para cerrar: ¿qué tipo de cosa es if para bash? (la palabra que da type -t)"
PASO_RESP[4]='keyword'
PASO_AYUDA[4]="type -t if. No es un programa ni un builtin común: es parte del idioma de bash."
PASO_AYUDA2[4]="Las palabras del lenguaje (if, for, while…: las ves en la lección de scripts) son keywords:
bash las reconoce
al leer la línea, antes de correr nada."
PASO_SOL[4]='type -t if'
PASO_OK[4]="keyword: una palabra del lenguaje de bash, como for, while o [[. No se 'corre': arma la
estructura de lo que sigue.
Su ayuda también está en help: help if. Las cinco clases, de la que gana a la que pierde:
alias, keyword, function, builtin y file."

cierre() {
    cat <<'EOF'
  1. ¿Qué clases de 'comandos' hay para bash? ¿Cómo sabés de qué clase es uno?
  2. ¿Por qué cd tiene que ser un builtin y no un programa?
  3. ¿Por qué man cd no encuentra nada? ¿Dónde está su ayuda?
EOF
}
