# Lección del Aula · el entorno, parte 3 de 3: alias, funciones y .bashrc (desbloquea "entorno")
# Versión 4 (cápsula). Cierra la serie variables → path → alias-bashrc. Se practica en perfil.sh.
LECCION_ID=alias-bashrc
LECCION_VERSION=4
LECCION_TITULO="El entorno 3/3: alias, funciones y los archivos de arranque (.bashrc)"
LECCION_ATOMO=entorno
LECCION_MINUTOS=25
LECCION_COMANDOS="alias unalias source"
# bash -l / bash -c en los demos se explican ahí; su lección es la de scripts
LECCION_ADELANTA="bash"
LECCION_APRENDES='un alias reemplaza texto; una función acepta argumentos y corre en tu shell; qué gana: alias, función, builtin, PATH; ~/.bashrc y ~/.profile: cuál lee cada shell; source recarga un archivo en tu shell'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="Alias y funciones"
teoria_1() {
    cat <<'EOF'
Un ALIAS es un reemplazo de texto: cuando la primera palabra de un comando es un alias, bash
la cambia por su valor antes de correrlo.

   alias ll='ls -lh'             ahora ll = ls -lh
   alias rm='rm -i'              que rm pregunte (Ubuntu trae varios así)
   alias                         todos los alias      unalias ll   sacar uno
   \rm archivo                   saltear el alias UNA vez (la barra adelante)

   Los alias no aceptan argumentos en el medio: el resto de la línea va al final.

Una FUNCIÓN es un mini programa con nombre, adentro de la shell. Sí acepta argumentos
($1, $2… como un script):

   mkcd() { mkdir -p "$1" && cd "$1"; }      crear una carpeta y entrar
   respaldo() { cp -a "$1" "$1.$(date +%F)"; }

   ¿Por qué mkcd tiene que ser una función y no un script? Porque un script corre en una
   shell HIJA: su cd cambiaría la carpeta del hijo, no la tuya (lo viste en la parte 1).

   type mkcd     mkcd is a function (y te muestra el cuerpo)
   type -t X     una palabra: alias, function, builtin, keyword o file

Qué gana cuando hay varios con el mismo nombre: alias → función → builtin → PATH.
Por eso type es lo primero que se mira cuando 'un comando hace algo raro'.

Demo 1: un alias, una función, y por qué mkcd no anda como script.
EOF
}

TEORIA_TIT[2]="Los archivos de arranque: .profile, .bashrc y source"
teoria_2() {
    cat <<'EOF'
Todo lo que definís a mano se pierde al cerrar la terminal. Para que quede, va en un archivo
que bash lee al arrancar. Cuál lee depende de cómo arrancó:

   SHELL DE LOGIN (entraste por la consola, con su -, o por ssh: lección de ssh)
      /etc/profile → ~/.profile (o ~/.bash_profile, si existe)
   SHELL INTERACTIVA, NO de login (una pestaña nueva de la terminal, bash a secas)
      /etc/bash.bashrc → ~/.bashrc
   SCRIPT (bash script.sh): no lee ninguno (solo lo que diga BASH_ENV)

   En Ubuntu, ~/.profile carga ~/.bashrc, así que en la práctica:
      ~/.bashrc    alias, funciones, el prompt, variables tuyas      ← casi todo va acá
      ~/.profile   variables de entorno 'de la sesión' (PATH, EDITOR) y cosas de login
      ~/.bash_aliases   Ubuntu lo carga desde .bashrc, si existe: para tus alias

   Para todos los usuarios (con root): /etc/profile.d/*.sh, /etc/bash.bashrc y
   /etc/environment (solo VAR=valor, sin export: lo lee PAM, no bash).

Después de editar ~/.bashrc, la terminal abierta NO se entera sola:

   source ~/.bashrc      (o . ~/.bashrc)  recargarlo en esta shell
   o abrir una terminal nueva

   Si rompés tu .bashrc (un error de sintaxis), las terminales nuevas avisan el error y
   arrancan igual: se arregla editándolo. Antes de tocarlo: cp ~/.bashrc ~/.bashrc.bak

En esta lección practicás todo en perfil.sh, en el sandbox: es tu .bashrc de mentira.
El Aula lo prueba con bash -c 'source perfil.sh; …', igual que haría una terminal nueva.

Demo 2: qué archivos lee una shell de login y una que no.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ agregaste un alias a ~/.bashrc y no existe
    La terminal abierta no lo releyó.   → source ~/.bashrc
  ✘ un alias en un script no funciona
    Los scripts no expanden alias.   → una función, o el comando entero
  ✘ un script hace cd y 'no hace nada'
    Corrió en una shell hija.   → una función en .bashrc (como mkcd)

Machete:

  alias N='cmd' · unalias N · \N · N() { …; } · type N
  source ARCHIVO · . ARCHIVO
  ~/.bashrc (interactiva) · ~/.profile (login) · ~/.bash_aliases · /etc/profile.d/

Dónde leerlo:

  man bash  →  /^INVOCATION   (qué archivos lee y cuándo)    /^ALIASES    /^FUNCTIONS
  help alias · help source

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    mkdir -p bin
    printf '#!/bin/sh\necho "hola desde tu bin"\n' > bin/hola; chmod +x bin/hola
    printf '#!/bin/sh\necho "el color es: [$COLOR]"\n' > hijo.sh; chmod +x hijo.sh
    printf '# perfil.sh: tu .bashrc de práctica\n' > perfil.sh
}

# carga perfil.sh en una shell nueva (sin tus archivos de arranque) y corre algo
_con_perfil() { env -i HOME="$HOME" PATH=/usr/bin:/bin bash --norc --noprofile -c "source ./perfil.sh >/dev/null 2>&1; $1" 2>/dev/null; }

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="por qué mkcd tiene que ser una función"
DEMO_UNO[1]=1
DEMO_CMD[1]='cd /tmp
printf "mkdir -p \"\$1\" && cd \"\$1\"\n" > /tmp/mkcd.sh
bash /tmp/mkcd.sh prueba-script; pwd
mkcd() { mkdir -p "$1" && cd "$1"; }
mkcd prueba-funcion; pwd
cd /tmp; rm -rf prueba-script prueba-funcion /tmp/mkcd.sh'
DEMO_TXT[1]="El script creó la carpeta e hizo cd… en SU shell, que terminó: seguís en /tmp. La función
corre en tu shell: después de mkcd estás adentro de la carpeta nueva."

DEMO_TIT[2]="qué archivos lee una shell de login y una que no"
DEMO_CMD[2]='ls -la ~ | grep -E " \.(profile|bashrc|bash_profile|bash_aliases|bash_logout)$"
grep -n "bashrc" ~/.profile
bash -lc "shopt -q login_shell && echo esta es de login"; bash -c "shopt -q login_shell || echo esta no es de login"'
DEMO_TXT[2]="En tu home están .profile (login) y .bashrc (interactiva). .profile carga .bashrc (la línea
que lo nombra): por eso, en Ubuntu, casi todo va en .bashrc. shopt login_shell dice de qué
clase es la shell actual."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TXT[1]="En perfil.sh: un alias ll que sea ls -lh."
PASO_AYUDA[1]="alias NOMBRE='COMANDO', con comillas simples."
PASO_AYUDA2[1]="echo \"alias ll='ls -lh'\" >> perfil.sh. Las comillas simples adentro guardan el valor tal cual;
las dobles de afuera son para que echo las escriba."
PASO_SOL[1]="echo \"alias ll='ls -lh'\" >> perfil.sh"
PASO_OK[1]="Cargado perfil.sh, alias ll muestra alias ll='ls -lh'. Al tipear ll, bash lo reemplaza
antes de correrlo.
Los alias no se heredan a los hijos (no son entorno): por eso van en .bashrc, que lee cada
shell interactiva."
verificar_1() { check_eq "ll es un alias de ls -lh" "alias ll='ls -lh'" "$(_con_perfil 'alias ll')"; }

PASO_TXT[2]="En perfil.sh: una función mkcd que cree la carpeta que le pasás (con las de arriba, si
faltan) y entre en ella."
PASO_AYUDA[2]="NOMBRE() { …; } con mkdir -p y cd, y el argumento \$1."
PASO_AYUDA2[2]="mkcd() { mkdir -p \"\$1\" && cd \"\$1\"; }  (con && para no entrar si mkdir falló). Para
agregarla con echo, comillas simples afuera: echo 'mkcd() { mkdir -p \"\$1\" && cd \"\$1\"; }' >> perfil.sh"
PASO_SOL[2]="echo 'mkcd() { mkdir -p \"\$1\" && cd \"\$1\"; }' >> perfil.sh"
PASO_OK[2]="Cargado perfil.sh, mkcd x/y crea x/y y te deja adentro.
Como script no funcionaría: el cd sería del hijo. Una función corre en tu shell.
type mkcd te muestra el cuerpo de la función."
verificar_2() {
    check_eq "mkcd es una función" function "$(_con_perfil 'type -t mkcd')"
    check_eq "mkcd crea la carpeta y entra" /tmp/aula-mkcd-prueba/x/y "$(_con_perfil 'cd /tmp && rm -rf aula-mkcd-prueba && mkcd aula-mkcd-prueba/x/y && pwd; rm -rf /tmp/aula-mkcd-prueba')"
}

PASO_TIPO[4]=respuesta
PASO_TXT[4]="Si mañana agregás algo a tu ~/.bashrc real, ¿con qué comando hacés que la terminal que ya
tenés abierta lo lea, sin cerrarla?"
PASO_RESP[4]='source ~/.bashrc|. ~/.bashrc|source .bashrc|. .bashrc|source $HOME/.bashrc|source ~/.bashrc|source'
PASO_AYUDA[4]="El comando que carga un archivo en la shell actual (o su atajo, un punto)."
PASO_AYUDA2[4]="Ejecutar ~/.bashrc lo correría en un hijo (no te serviría). Hay que CARGARLO en tu shell:
source, o su abreviatura, el punto."
PASO_SOL[4]='echo "source ~/.bashrc"'
PASO_OK[4]="source ~/.bashrc (o . ~/.bashrc). Es lo mismo que hizo el Aula con perfil.sh en cada paso.
Las terminales nuevas lo leen solas: source es para la que ya está abierta.
Antes de editar tu .bashrc real: cp ~/.bashrc ~/.bashrc.bak"

PASO_TIPO[3]=respuesta
PASO_TXT[3]="Cargá perfil.sh en tu shell, como haría una terminal nueva, y preguntale a bash qué es mkcd.
¿Qué palabra da type -t mkcd?"
PASO_RESP[3]='function|funcion|función'
PASO_AYUDA[3]="source perfil.sh lo carga en TU shell. Después, type -t."
PASO_AYUDA2[3]="source perfil.sh; type -t mkcd. Sin el source, mkcd no existe en tu shell: la función está
escrita en el archivo, pero nadie lo leyó todavía."
PASO_SOL[3]='source perfil.sh; type -t mkcd'
PASO_OK[3]="function: el source corrió las líneas de perfil.sh en tu shell, y ahí nacieron mkcd y ll.
Si lo hubieras ejecutado (bash perfil.sh), la función nacía en una shell hija y moría con ella.
Eso mismo hace una terminal nueva con tu ~/.bashrc: lo carga con source al arrancar."

cierre() {
    cat <<'EOF'
  1. ¿Qué diferencia hay entre un alias y una función?
  2. ¿Por qué mkcd tiene que ser una función y no un script?
  3. ¿Qué archivos lee una shell de login y cuáles una pestaña nueva? ¿Para qué sirve source?
EOF
}
