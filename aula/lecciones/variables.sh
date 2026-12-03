# Lección del Aula · el entorno, parte 1 de 3: variables y export (sin desafío propio: lo desbloquea
# alias-bashrc). Versión 4 (cápsula). Se practica en perfil.sh, tu .bashrc de práctica del sandbox:
# el Aula lo prueba cargándolo en una shell nueva. Parte 2: PATH y type. Parte 3: alias y .bashrc.
LECCION_ID=variables
LECCION_VERSION=4
LECCION_TITULO="El entorno 1/3: variables de shell, variables de entorno y export"
LECCION_ATOMO=
LECCION_MINUTOS=20
LECCION_COMANDOS="export env printenv unset"
# bash -c (una shell hija, pasos 1 y 2) se explica ahí; su lección es la de scripts
LECCION_ADELANTA="bash"
LECCION_APRENDES='VAR=valor, sin espacios; una variable de shell no viaja, una de entorno (export) sí; el entorno va de padre a hijo, nunca al revés; env y printenv; VAR=valor comando: solo para ese comando'

# ── teoría ──────────────────────────────────────────────────────────────────
TEORIA_TIT[1]="El modelo: variables de la shell y variables de entorno"
teoria_1() {
    cat <<'EOF'
Tu shell (bash) guarda VARIABLES: nombres con un valor. Hay dos clases, y casi todos los
problemas de 'mi variable no anda' vienen de confundirlas:

   VARIABLE DE SHELL    solo la ve ESTA shell           SALUDO=hola
   VARIABLE DE ENTORNO  la ven también los programas    export SALUDO=hola
                        que esta shell lance (sus hijos)

   Cada programa que lanzás recibe una COPIA del entorno de su padre (lección de
   procesos: cada proceso tiene su /proc/PID/environ). Las variables de shell sin export
   no viajan.

   tu bash ── SALUDO=hola (sin export) ──┐
      │                                  │   el hijo NO la ve
      └─ bash -c 'echo $SALUDO' ─────────┘   (imprime vacío)

   tu bash ── export SALUDO=hola ────────┐
      │                                  │   el hijo recibe una copia
      └─ bash -c 'echo $SALUDO' ─────────┘   (imprime hola)

Dos reglas que salen de esto:

   1. El entorno va de padre a hijo, NUNCA al revés. Un script que hace export X=1 no
      cambia tu shell: cuando termina, su entorno muere con él.
   2. Por eso, para que un archivo cambie TU shell (sus variables, por ejemplo), no se
      ejecuta: se CARGA con source (lo ves en la lección de alias). source lo lee y lo corre
      en tu shell actual, no en una hija.

   Sintaxis: VAR=valor, SIN espacios alrededor del =. 'VAR = valor' es correr un comando
   llamado VAR con los argumentos = y valor.

   echo $VAR · echo "${VAR}"     usar el valor ($ adelante)
   unset VAR                     borrarla
   env · printenv                las de ENTORNO      set   todas (también las de shell)
   VAR=valor comando             una variable solo para ese comando (env LANG=C sort …)

Demos 1 y 2: la misma variable, con y sin export, mirada por un hijo; y env.
EOF
}

TEORIA_TIT[2]="Errores típicos, machete y dónde leerlo"
teoria_2() {
    cat <<'EOF'
En esta serie practicás en perfil.sh, en el sandbox: es tu .bashrc de mentira. El Aula lo
revisa cargándolo en una shell nueva, como haría una terminal (lo ves bien en la parte 3).

  ✘ SALUDO = hola   →   SALUDO: command not found
    Espacios alrededor del =.   → SALUDO=hola
  ✘ definiste una variable y un script no la ve
    Faltó export (el script es un hijo).   → export VAR=valor
  ✘ un script hace export y 'no hace nada' en tu shell
    Corrió en una shell hija, y su entorno murió con ella.

Machete:

  VAR=valor · export VAR=valor · unset VAR · echo "$VAR"
  env · printenv VAR · set          VAR=valor comando    (solo para ese comando)

Dónde leerlo:

  man bash  →  /^ENVIRONMENT
  help export · help unset   (son builtins: help, no man)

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
DEMO_TIT[1]="la misma variable, con y sin export"
DEMO_UNO[1]=1
DEMO_CMD[1]='SALUDO=hola
bash -c "echo hijo sin export: [\$SALUDO]"
export SALUDO
bash -c "echo hijo con export: [\$SALUDO]"
bash -c "export SALUDO=chau"; echo "después de que el hijo la cambió: $SALUDO"'
DEMO_TXT[1]="Sin export, el hijo no recibe SALUDO. Con export, recibe una copia. Y lo que el hijo hace
con su copia (export SALUDO=chau) muere con él: el padre sigue diciendo hola. El entorno va
de padre a hijo, nunca al revés."

DEMO_TIT[2]="las variables de entorno, y una variable solo para un comando"
DEMO_CMD[2]='printenv HOME SHELL
env | wc -l
LANG=C ls /no-existe'
DEMO_TXT[2]="printenv muestra las que le pidas; env, todas (son bastantes). Y VAR=valor comando le da
la variable solo a ese comando: con LANG=C, el error de ls sale en inglés, y tu shell
sigue con su idioma."

# ── pasos ───────────────────────────────────────────────────────────────────
PASO_TIPO[1]=respuesta
PASO_TXT[1]="Definí en tu shell SALUDO=hola (sin export) y corré:  bash -c 'echo [\$SALUDO]'
¿Qué imprime?"
PASO_RESP[1]='[]'
PASO_AYUDA[1]="bash -c lanza una shell HIJA. ¿Los hijos reciben las variables sin export?"
PASO_AYUDA2[1]="Una variable sin export es solo de tu shell. El hijo arranca con una COPIA del entorno, y
SALUDO no está en el entorno: está solo en tu shell. Imprime los corchetes vacíos."
PASO_SOL[1]="SALUDO=hola; bash -c 'echo [\$SALUDO]'"
PASO_OK[1]="[]: el hijo no la ve. Para tu shell, SALUDO existe (echo \$SALUDO dice hola); para los
programas que lanzás, no.
Es por qué 'definí la variable y el script no la ve': le faltó export."

PASO_TIPO[2]=respuesta
PASO_TXT[2]="Ahora hacé export SALUDO y corré lo mismo. ¿Qué imprime?"
PASO_RESP[2]='[hola]'
PASO_AYUDA[2]="export la pone en el entorno: los hijos reciben una copia."
PASO_AYUDA2[2]="export SALUDO (o export SALUDO=hola de una) la marca para el entorno. Todo lo que lances
desde ahora recibe SALUDO=hola."
PASO_SOL[2]="export SALUDO=hola; bash -c 'echo [\$SALUDO]'"
PASO_OK[2]="[hola]: ahora sí. El hijo tiene su COPIA: si la cambia, la tuya no cambia.
Las variables que usan los programas (EDITOR, LANG, PATH) son de entorno: por eso se
definen con export."

PASO_TXT[4]="En perfil.sh (tu .bashrc de práctica): hacé que EDITOR valga nano y que la vean los
programas que lances."
PASO_AYUDA[4]="Una línea de export en el archivo."
PASO_AYUDA2[4]="echo 'export EDITOR=nano' >> perfil.sh (con >>, para agregar al final). Con nano o vim (lección de vim)
también podés editarlo. El Aula lo prueba cargando perfil.sh y mirando lo que ve un hijo."
PASO_SOL[4]="echo 'export EDITOR=nano' >> perfil.sh"
PASO_OK[4]="Cargado perfil.sh, cualquier hijo que te pida escribir algo ve EDITOR=nano y abre nano
(lo vas a ver en las lecciones de cron y de git). Sin export, solo tu shell lo sabría.
En tu ~/.bashrc real iría la misma línea."
verificar_4() { check_eq "con perfil.sh cargado, un hijo ve EDITOR=nano" nano "$(_con_perfil 'bash -c "echo \$EDITOR"')"; }

PASO_TXT[3]="hijo.sh imprime la variable COLOR. Hacé que, con perfil.sh cargado, ./hijo.sh imprima
[rojo]."
PASO_AYUDA[3]="hijo.sh es un programa aparte: ¿qué necesita COLOR para llegarle?"
PASO_AYUDA2[3]="COLOR=rojo sola no le llega a hijo.sh (es un hijo). Con export, sí:
echo 'export COLOR=rojo' >> perfil.sh"
PASO_SOL[3]="echo 'export COLOR=rojo' >> perfil.sh"
PASO_OK[3]="hijo.sh imprime [rojo]. Con COLOR=rojo sin export, imprimía [].
Es el mismo mecanismo que EDITOR o LANG: los programas solo ven el entorno.
Otra forma, solo para una vez: COLOR=rojo ./hijo.sh"
verificar_3() { check_eq "hijo.sh imprime [rojo]" "el color es: [rojo]" "$(_con_perfil './hijo.sh')"; }

cierre() {
    cat <<'EOF'
  1. ¿Qué diferencia hay entre una variable de shell y una de entorno?
  2. ¿Por qué un script que hace export X=1 no cambia tu shell?
  3. ¿Por qué  SALUDO = hola  da 'command not found'?
EOF
}
