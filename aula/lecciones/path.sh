# Lección del Aula · el entorno, parte 2 de 3: PATH y type (sin desafío propio: lo desbloquea
# alias-bashrc). Versión 4 (cápsula). Parte 1: variables (variables). Parte 3: alias-bashrc.
LECCION_ID=path
LECCION_VERSION=4
LECCION_TITULO="El entorno 2/3: las variables que importan, PATH y type"
LECCION_ATOMO=
LECCION_MINUTOS=20
LECCION_COMANDOS="type command"
# el for y el alias de la demo 2 se explican ahí; sus lecciones son la de bucles y la de alias
LECCION_ADELANTA="for done alias"
LECCION_APRENDES='HOME, USER, PS1, LANG, EDITOR; PATH: la lista de carpetas donde bash busca, en orden; agregar sin pisar: export PATH="$HOME/bin:$PATH"; ./ porque la carpeta actual no está en PATH; type, type -a y type -t'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="Las variables que importan, y cómo encuentra los comandos (PATH)"
teoria_1() {
    cat <<'EOF'
   HOME     tu carpeta personal (cd sin nada, y ~, van ahí)
   USER     tu usuario            SHELL   tu shell de inicio      PWD   la carpeta actual
   PATH     dónde buscar los comandos (abajo)
   PS1      cómo se ve el prompt  (\u usuario, \h máquina, \w carpeta)
   LANG     el idioma de los mensajes (LANG=C: en inglés, como en el examen)
   EDITOR   el editor que abren otros programas (lecciones de cron y git)
   ?        el código de salida del último comando (lección de scripts)

PATH es una lista de carpetas separadas por ':'. Cuando escribís ls, bash la recorre en
orden y corre el PRIMER ls que encuentra:

   $ echo $PATH
   /usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
     └── primero acá ──┘                    └── último ──┘

   type ls          qué es ls y de dónde sale (ls is /usr/bin/ls, o is aliased to…)
   type -a ls       TODOS los ls que encontraría, en orden
   command -v ls    solo la ruta (para scripts)

   Agregar una carpeta, SIN perder las de antes:
      export PATH="$HOME/bin:$PATH"       adelante: lo tuyo gana
      export PATH="$PATH:$HOME/bin"       al final: lo del sistema gana
   ⚠ PATH=$HOME/bin  (sin :$PATH) te deja sin ls, sin cat, sin nada: bash no encuentra
     ningún comando. (Se arregla con PATH=/usr/bin:/bin, o abriendo otra terminal.)

   ¿Por qué ./script.sh y no script.sh? Porque la carpeta actual NO está en PATH (a
   propósito: si lo estuviera, un 'ls' trucho en /tmp se correría en vez del verdadero).

Demos 1 y 2: PATH por dentro, y type para cada clase de comando.
EOF
}

TEORIA_TIT[2]="Errores típicos, machete y dónde leerlo"
teoria_2() {
    cat <<'EOF'
  ✘ PATH=$HOME/bin   y ya no anda ningún comando
    Pisaste la lista entera.   → export PATH="$HOME/bin:$PATH"
  ✘ comando: command not found, y el archivo está en la carpeta actual
    La carpeta actual no está en PATH.   → ./comando
  ✘ un comando 'hace algo raro'
    Otro con el mismo nombre antes en el PATH, o un alias (lección siguiente).  → type -a X

Machete:

  echo $PATH · export PATH="$HOME/bin:$PATH" · type X · type -a X · type -t X
  command -v X        solo la ruta (para scripts)

Dónde leerlo:

  man bash  →  /^ +PATH     (en la lista de variables)
  help type

Con esto ya podés ir a los pasos: aula paso
EOF
}
_primera() { printf '%s\n' "${PATH%%:*}"; }   # en PASO_RESP, | separa respuestas: el cálculo va en una función

preparar() {
    mkdir -p bin
    printf '#!/bin/sh\necho "hola desde tu bin"\n' > bin/hola; chmod +x bin/hola
    printf '#!/bin/sh\necho "el color es: [$COLOR]"\n' > hijo.sh; chmod +x hijo.sh
    printf '# perfil.sh: tu .bashrc de práctica\n' > perfil.sh
}

# carga perfil.sh en una shell nueva (sin tus archivos de arranque) y corre algo
_con_perfil() { env -i HOME="$HOME" PATH=/usr/bin:/bin bash --norc --noprofile -c "source ./perfil.sh >/dev/null 2>&1; $1" 2>/dev/null; }

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="por dentro: PATH, carpeta por carpeta"
DEMO_CMD[1]='echo "$PATH" | tr ":" "\n"
type -a ls
command -v ls'
DEMO_TXT[1]="PATH es una lista: bash la recorre en orden y corre el primer ls que encuentra. type -a
muestra todos (en Ubuntu, /usr/bin/ls y /bin/ls son el mismo, por usrmerge). command -v da
solo la ruta, cómodo para scripts."

DEMO_TIT[2]="type para cada clase de comando (alias y for: lecciones de alias y de bucles)"
DEMO_UNO[2]=1
DEMO_CMD[2]='alias ll="ls -lh"; saluda() { echo hola; }
for c in ll saluda cd if ls; do printf "%-7s → %s\n" "$c" "$(type -t "$c")"; done'
DEMO_TXT[2]="(El for repite el printf para cada nombre: lección de bucles.)
type -t clasifica: alias, función, builtin (viene adentro de bash: cd, echo, export),
keyword (palabra del lenguaje: if, for) y file (un programa del PATH). En ese orden gana
cuando hay dos con el mismo nombre."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TXT[1]="En bin/ hay un programa hola. En perfil.sh, agregá la ruta COMPLETA de esa carpeta bin al
PRINCIPIO del PATH, sin perder las carpetas que ya tiene."
PASO_AYUDA[1]="export PATH=\"…:\$PATH\": lo nuevo, dos puntos, y el PATH de antes."
PASO_AYUDA2[1]="La ruta completa es la de pwd más /bin. Con comillas dobles al escribirlo, \$PWD se expande
ahora (queda la ruta fija) y \\\$PATH se deja para cuando se cargue:
echo \"export PATH=\\\"\$PWD/bin:\\\$PATH\\\"\" >> perfil.sh"
PASO_SOL[1]="echo \"export PATH=\\\"\$PWD/bin:\\\$PATH\\\"\" >> perfil.sh"
PASO_OK[1]="Cargado perfil.sh, hola se encuentra (command -v hola → tu bin/hola) y ls sigue andando.
Al principio, lo tuyo gana: si hubiera otro hola en /usr/bin, corre el tuyo.
Con PATH=\"\$PWD/bin\" (sin :\$PATH) te quedabas sin ls: el paso que sigue."
verificar_1() {
    check_eq "hola se encuentra en tu bin" "$(pwd -P)/bin/hola" "$(_con_perfil 'command -v hola' | xargs -r readlink -f)"
    check_eq "ls sigue andando" /usr/bin/ls "$(_con_perfil 'command -v ls')"
}

PASO_TIPO[2]=respuesta
PASO_TXT[2]="Pensalo (o probalo en una terminal que puedas cerrar): si en vez de eso escribieras
PATH=\$PWD/bin  (sin :\$PATH), ¿bash encontraría ls? (si o no)"
PASO_RESP[2]='no'
PASO_AYUDA[2]="¿Qué carpetas quedarían en la lista?"
PASO_AYUDA2[2]="PATH sería UNA sola carpeta, tu bin. ls está en /usr/bin, que ya no está en la lista."
PASO_SOL[2]='echo no'
PASO_OK[2]="No: 'ls: command not found'. Ni ls, ni cat, ni nada de /usr/bin.
Se arregla en esa misma terminal con PATH=/usr/bin:/bin (o usando /usr/bin/ls con la ruta
completa), o abriendo otra. Por eso siempre :\$PATH."

PASO_TIPO[3]=respuesta
PASO_TXT[3]="¿Qué es cd para bash? Respondé con la palabra que da type -t."
PASO_RESP[3]='builtin'
PASO_AYUDA[3]="type -t te da una sola palabra: alias, function, builtin, keyword o file."
PASO_AYUDA2[3]="type -t cd. cd no es un programa del PATH: viene adentro de bash."
PASO_SOL[3]='type -t cd'
PASO_OK[3]="builtin: cd está adentro de bash. Tiene que ser así: un programa aparte cambiaría SU
carpeta, no la de tu shell (el entorno no vuelve del hijo al padre, parte 1).
Por eso no hay man cd: es help cd."

PASO_TIPO[4]=respuesta
PASO_TXT[4]="¿Cuál es la PRIMERA carpeta de tu PATH? (la que bash revisa antes que todas)"
PASO_RESP[4]='@_primera'
PASO_AYUDA[4]="echo \$PATH y mirá lo que va antes del primer :"
PASO_AYUDA2[4]="PATH es una lista separada por ':'. cut -d: -f1 se queda con el primer pedazo:
echo \$PATH | cut -d: -f1"
PASO_SOL[4]='echo $PATH | cut -d: -f1'
PASO_OK[4]="Esa carpeta gana sobre todas: si hay un programa con el mismo nombre ahí y en /usr/bin,
corre el de ahí. Por eso lo tuyo va ADELANTE (\$HOME/bin:\$PATH) cuando querés que gane,
y al final cuando querés que gane lo del sistema."

cierre() {
    cat <<'EOF'
  1. ¿Cómo encuentra bash un comando cuando escribís su nombre?
  2. ¿Por qué  PATH=$HOME/bin  te deja sin comandos? ¿Cómo se agrega bien?
  3. ¿Por qué hay que escribir ./script.sh y no script.sh?
EOF
}
