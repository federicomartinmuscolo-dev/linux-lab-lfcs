# Lección del Aula · bucles, parte 2 de 2: case, funciones y scripts robustos (desbloquea "bucles")
# Versión 4 (cápsula). Cierra la serie bucles → funciones.
LECCION_ID=funciones
LECCION_VERSION=4
LECCION_TITULO="Bucles 2/2: case, funciones y scripts robustos (set -euo pipefail)"
LECCION_ATOMO=bucles
LECCION_MINUTOS=25
LECCION_COMANDOS="case esac local return set trap mktemp"
LECCION_APRENDES='case elige entre casos, con alternativas y comodines, y siempre un *) al final; una función: f() { local v=$1 … return N }; set -euo pipefail: parar ante el primer error; trap y los here-docs'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="Elegir entre casos (case) y ordenar el código (funciones)"
teoria_1() {
    cat <<'EOF'
case compara un valor con varios PATRONES (comodines, no regex):

   case "$1" in
       start)        echo "arrancando" ;;
       stop|parar)   echo "parando" ;;          | separa alternativas
       *.txt)        echo "es un texto" ;;
       *)            echo "uso: $0 start|stop" >&2; exit 2 ;;     * es 'cualquier otro'
   esac

   Cada caso termina con ;; . Es lo que usan los scripts de servicios clásicos.

Las FUNCIONES (lección de entorno) ordenan un script: cada tarea con su nombre.

   es_numero() {
       [[ $1 =~ ^-?[0-9]+$ ]]            el código de la función es el del último comando
   }
   saludar() {
       local nombre=$1                   local: la variable vive solo adentro de la función
       echo "hola, $nombre"
       return 0                          return: el código de salida de la FUNCIÓN (exit
   }                                     terminaría todo el script)

   if es_numero "$x"; then …             una función se usa como cualquier comando
   saludar Ana

   Adentro de una función, $1 $2 $# son SUS argumentos (no los del script).

Demo 1: case con alternativas y comodines, y una función que devuelve verdadero o falso.
EOF
}

TEORIA_TIT[2]="Scripts robustos: set -euo pipefail, here-docs y trap"
teoria_2() {
    cat <<'EOF'
Por defecto, bash SIGUE aunque un comando falle. En un script de respaldo, eso es peligroso:

   cd /no-existe                 falla…
   rm -rf *                      …y borra todo en la carpeta en la que ESTABAS

Las tres opciones que se ponen al principio de casi todo script serio:

   set -e            terminar apenas un comando falle (salvo en if, &&, ||)
   set -u            error si usás una variable que no existe (atrapa los errores de tipeo:
                     rm -rf "$DIR_TEMPORAL/" con la variable mal escrita sería rm -rf /)
   set -o pipefail   un pipe falla si falla CUALQUIERA de sus partes (no solo la última)

   #!/bin/bash
   set -euo pipefail

Here-docs: escribir un bloque de texto (un archivo de configuración, un mensaje) sin un
echo por línea:

   cat > config.ini <<EOF
   [servidor]
   nombre=$1
   puerto=${2:-8080}
   EOF
      las variables SE EXPANDEN; con <<'EOF' (entre comillas), quedan literales

trap: hacer algo al salir, pase lo que pase (limpiar temporales):

   tmp=$(mktemp -d)                    mktemp -d crea una carpeta temporal y da su nombre
   trap 'rm -rf "$tmp"' EXIT          al terminar (bien, mal o con Ctrl+C), se borra

Para encontrar errores antes de que pasen: bash -n script.sh (solo revisa la sintaxis),
bash -x script.sh (muestra cada línea al correr) y shellcheck (si lo instalás: señala
comillas que faltan y trampas clásicas).

Demo 2: el mismo script con y sin set -euo pipefail.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ case "$1" in start) … ;;   sin el *) del final   y con un error de tipeo no hace nada
    → siempre un *) con el uso y exit 2
  ✘ exit adentro de una función   y se cierra todo el script
    → return, para salir de la función
  ✘ un script de limpieza sigue después de un cd que falló
    → set -e, o cd "$d" || exit 1
  ✘ set -u   y 'unbound variable' con $1 cuando no hay argumentos
    → "${1:-}" (vacío si no está) o revisá $# antes

Machete:

  case "$x" in pat1|pat2) …;; *.txt) …;; *) …;; esac
  f() { local v=$1; …; return N; } · ${f%.ext} ${f#pref} ${f##*/} ${f%.*}
  set -euo pipefail · trap 'CMD' EXIT · cat > archivo <<EOF … EOF · bash -n / -x

Dónde leerlo:

  man bash  →  /^ +case word   /^FUNCTIONS   /^ +Here Documents   /^ +Parameter Expansion
  help case · help set · help trap

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    mkdir -p fotos
    for f in playa montaña "cumple de ana" ciudad; do echo "foto $f" > "fotos/$f.jpeg"; done
    echo "no es foto" > fotos/notas.txt
    cat > usuarios.txt <<'EOF'
root:x:0:0:root:/root:/bin/bash
daemon:x:1:1:daemon:/usr/sbin:/usr/sbin/nologin
ana:x:1000:1000:Ana:/home/ana:/bin/bash
bruno:x:1001:1001:Bruno:/home/bruno:/bin/zsh
carla:x:1002:1002:Carla:/home/carla:/bin/bash
www-data:x:33:33:www-data:/var/www:/usr/sbin/nologin
EOF
    cat > fragil.sh <<'EOF'
#!/bin/bash
# un script frágil: si el cd falla, igual sigue
cd /carpeta/que/no/existe
echo "este paso no tendría que correr" > paso-peligroso.txt
EOF
    chmod +x fragil.sh
}

_c() { local s=$1; shift; local o r; o=$(bash "$s" "$@" 2>/dev/null); r=$?; printf '%s|%s' "$o" "$r"; }

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="case con alternativas y comodines, y una función verdadero/falso"
DEMO_UNO[1]=1
DEMO_CMD[1]='tipo() { case "$1" in *.jpeg|*.jpg) echo foto ;; *.txt) echo texto ;; *) echo otra ;; esac; }
for f in a.jpg b.txt c.mp3; do echo "$f: $(tipo "$f")"; done
es_numero() { [[ $1 =~ ^-?[0-9]+$ ]]; }
for x in 42 -7 hola; do es_numero "$x" && echo "$x: número" || echo "$x: no"; done'
DEMO_TXT[1]="case usa COMODINES (*.jpg), no regex, y | separa alternativas. es_numero no imprime nada: su
'respuesta' es su código de salida (el del [[ ]]), por eso se usa con && y ||, o con if."

DEMO_TIT[2]="el mismo script, con y sin set -euo pipefail"
DEMO_UNO[2]=1
DEMO_CMD[2]='printf "cd /no-existe 2>/dev/null\necho \"sigo, en: \$(pwd)\"\n" > sin.sh
printf "set -euo pipefail\ncd /no-existe 2>/dev/null\necho \"sigo, en: \$(pwd)\"\n" > con.sh
bash sin.sh; echo "código: $?"
bash con.sh; echo "código: $?"
bash -c "set -u; echo \$NO_EXISTE" 2>&1 | head -1'
DEMO_TXT[2]="Sin set -e, el script siguió después del cd fallido (y en la carpeta equivocada). Con set -e,
se cortó ahí, con un código de error. set -u convierte una variable inexistente en un error
en vez de un texto vacío."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TXT[1]="Creá servicio.sh con case: start → arrancando, stop → parando, status → corriendo. Cualquier otra
cosa (o nada): 'uso: servicio.sh start|stop|status' a stderr y código 2."
PASO_AYUDA[1]="case \"\$1\" in start) …;; stop) …;; status) …;; *) …;; esac"
PASO_AYUDA2[1]="El *) del final atrapa todo lo demás (también el argumento vacío): ahí va el echo … >&2 y
el exit 2. Con \"\${1:-}\" en vez de \"\$1\", anda también con set -u."
PASO_SOL[1]="printf '#!/bin/bash\ncase \"\${1:-}\" in\n    start)  echo arrancando ;;\n    stop)   echo parando ;;\n    status) echo corriendo ;;\n    *)      echo \"uso: servicio.sh start|stop|status\" >&2; exit 2 ;;\nesac\n' > servicio.sh; chmod +x servicio.sh"
PASO_OK[1]="Tres casos y un 'todo lo demás'. Así eran los scripts de /etc/init.d antes de systemd.
Sin el *), ./servicio.sh strat (mal tipeado) no hacía nada y salía con 0: nadie se enteraba.
case usa comodines: start|begin) acepta las dos palabras."
verificar_1() {
    check_eq "start" "arrancando|0" "$(_c servicio.sh start)"
    check_eq "stop" "parando|0" "$(_c servicio.sh stop)"
    check_eq "status" "corriendo|0" "$(_c servicio.sh status)"
    check_eq "otra cosa termina con 2" "|2" "$(_c servicio.sh reiniciame)"
    check_eq "sin argumento termina con 2" "|2" "$(_c servicio.sh)"
}

PASO_TXT[2]="Creá numeros.sh: con una función es_numero (que diga, con su código de salida, si su argumento
es un entero), imprimí para cada argumento del script: 'X: número' o 'X: no'."
PASO_AYUDA[2]="La función puede ser solo un [[ \$1 =~ regex ]]: su código es el del [[ ]]."
PASO_AYUDA2[2]="es_numero() { [[ \$1 =~ ^-?[0-9]+\$ ]]; }   y después:
for x in \"\$@\"; do if es_numero \"\$x\"; then echo \"\$x: número\"; else echo \"\$x: no\"; fi; done"
PASO_SOL[2]="printf '#!/bin/bash\nes_numero() { [[ \$1 =~ ^-?[0-9]+\$ ]]; }\nfor x in \"\$@\"; do\n    if es_numero \"\$x\"; then echo \"\$x: número\"; else echo \"\$x: no\"; fi\ndone\n' > numeros.sh; chmod +x numeros.sh"
PASO_OK[2]="./numeros.sh 42 -7 hola 3.5 → 42 y -7 son números; hola y 3.5, no (3.5 no es entero).
Una función que 'responde' con su código de salida se usa en if como cualquier comando.
Adentro de es_numero, \$1 es SU argumento, no el del script."
verificar_2() { check_eq "dice cuáles son enteros" "$(printf '42: número\n-7: número\nhola: no\n3.5: no')|0" "$(_c numeros.sh 42 -7 hola 3.5)"; }

PASO_TXT[3]="fragil.sh hace un cd a una carpeta que no existe, y SIGUE: crea paso-peligroso.txt donde esté.
Arreglalo sin cambiar sus comandos: que se corte apenas algo falle (y que tampoco acepte variables
que no existen ni pipes a medias)."
PASO_AYUDA[3]="Una línea al principio, después del shebang."
PASO_AYUDA2[3]="set -euo pipefail en la segunda línea. -e corta al primer error; -u, con variables
inexistentes; -o pipefail, si falla cualquier parte de un pipe."
PASO_SOL[3]="sed -i '1a set -euo pipefail' fragil.sh; rm -f paso-peligroso.txt"
PASO_OK[3]="Ahora fragil.sh termina con error en el cd, y paso-peligroso.txt nunca se crea.
Sin set -e, un script de limpieza con cd fallido sigue borrando… en la carpeta equivocada.
La regla: todo script que toca cosas importantes empieza con set -euo pipefail."
verificar_3() {
    grep -q 'set -euo pipefail\|set -eu -o pipefail\|set -e -u -o pipefail' fragil.sh && pass "fragil.sh tiene set -euo pipefail" || fail "fragil.sh tiene set -euo pipefail" "la línea set" "no está"
    local d; d=$(mktemp -d); cp fragil.sh "$d/"; ( cd "$d" && bash fragil.sh >/dev/null 2>&1 ); local rc=$?
    [ "$rc" != 0 ] && pass "termina con error" || fail "termina con error" "un código distinto de 0" "0"
    [ -e "$d/paso-peligroso.txt" ] && fail "ya no crea paso-peligroso.txt" "que se corte antes" "lo creó" || pass "ya no crea paso-peligroso.txt"
    rm -rf "$d"
}

PASO_TXT[4]="Creá config.sh: que reciba un NOMBRE y un PUERTO (si no te pasan el puerto, 8080) y escriba
config.ini con un here-doc, exactamente así:
[servidor]
nombre=NOMBRE
puerto=PUERTO"
PASO_AYUDA[4]="cat > config.ini <<EOF … EOF, y \${2:-8080} para el valor por defecto."
PASO_AYUDA2[4]="Adentro de un here-doc sin comillas (<<EOF), las variables se expanden: nombre=\$1 y
puerto=\${2:-8080}. El EOF de cierre va solo en su línea, al principio."
PASO_SOL[4]="printf '#!/bin/bash\ncat > config.ini <<EOF\n[servidor]\nnombre=\$1\npuerto=\${2:-8080}\nEOF\n' > config.sh; chmod +x config.sh"
PASO_OK[4]="./config.sh web 9000 → config.ini con nombre=web y puerto=9000; sin el puerto, 8080.
Con <<'EOF' (entre comillas), habría escrito literalmente \$1 y \${2:-8080}.
Así se generan configuraciones desde un script (para nginx, para systemd, para lo que sea)."
verificar_4() {
    local d; d=$(mktemp -d); cp config.sh "$d/"
    ( cd "$d" && bash config.sh web 9000 >/dev/null 2>&1 )
    check_eq "config.sh web 9000" "$(printf '[servidor]\nnombre=web\npuerto=9000')" "$(cat "$d/config.ini" 2>/dev/null)"
    ( cd "$d" && bash config.sh api >/dev/null 2>&1 )
    check_eq "config.sh api (puerto por defecto)" "$(printf '[servidor]\nnombre=api\npuerto=8080')" "$(cat "$d/config.ini" 2>/dev/null)"
    rm -rf "$d"
}

cierre() {
    cat <<'EOF'
  1. ¿Para qué sirve el *) al final de un case?
  2. ¿Qué diferencia hay entre return y exit adentro de una función?
  3. ¿Qué hace cada letra de set -euo pipefail?
EOF
}
