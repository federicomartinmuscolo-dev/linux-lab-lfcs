# Lección del Aula · bucles, parte 1 de 2: for y while read (sin desafío propio: lo desbloquea
# funciones). Versión 4 (cápsula). Como en la lección de scripts, el Aula corre tus scripts con
# varios casos y mira la salida y el código de salida. Parte 2: case, funciones y set -euo pipefail.
LECCION_ID=bucles
LECCION_VERSION=4
LECCION_TITULO="Bucles 1/2: repetir con for y con while read"
LECCION_ATOMO=
LECCION_MINUTOS=25
LECCION_COMANDOS="for while until do done read break continue seq sleep"
# set -- en la demo 1 (cargar argumentos) se explica ahí; set tiene su lugar en la lección de funciones
LECCION_ADELANTA="set"
LECCION_APRENDES='for x in LISTA: repetir para cada uno; for f in *: los archivos, aunque tengan espacios; while CMD: repetir mientras CMD dé 0; while IFS= read -r línea, con < archivo: línea por línea; la trampa del pipe: el while corre en un hijo'

# ── teoría ──────────────────────────────────────────────────────────────────
TEORIA_TIT[1]="Repetir: for"
teoria_1() {
    cat <<'EOF'
for repite un bloque una vez por cada palabra de una lista:

   for nombre in ana bruno carla; do
       echo "hola, $nombre"
   done

   La lista puede ser:
      ana bruno carla        palabras escritas
      "$@"                   los argumentos del script, cada uno entero (¡con comillas!)
      *.txt                  los archivos que coinciden (lección de comodines)
      $(seq 1 5) · {1..5}    números (seq o llaves)
      $(cat lista.txt)       ⚠ las PALABRAS de un archivo, no sus líneas (parte 2)

   El patrón de siempre para procesar archivos:

   for f in fotos/*.jpeg; do
       [ -e "$f" ] || continue           si no había ninguno, *.jpeg queda literal: saltear
       mv "$f" "${f%.jpeg}.jpg"          ${f%.jpeg}: el nombre sin la extensión
   done

   ${f%.jpeg}  saca '.jpeg' del FINAL       ${f#fotos/}  saca 'fotos/' del PRINCIPIO
   ${f%.*}     sin la última extensión      ${f##*/}     solo el nombre, sin las carpetas

   El for 'de C', para contar:
   for (( i = 1; i <= 5; i++ )); do echo "$i"; done

   break sale del bucle; continue pasa a la siguiente vuelta. Y sleep N espera N segundos:
   for i in $(seq 3); do date; sleep 1; done  muestra la hora tres veces, una por segundo.

   ⚠ for f in $(ls) parte los nombres con espacios en pedazos. Usá el comodín (*), que
     respeta cada nombre entero.

Demo 1: for con argumentos, con un comodín y con números.
EOF
}

TEORIA_TIT[2]="Repetir mientras: while, y leer un archivo línea por línea"
teoria_2() {
    cat <<'EOF'
while repite MIENTRAS un comando salga bien (código 0); until, mientras salga mal:

   n=3
   while [ "$n" -gt 0 ]; do
       echo "$n"
       n=$(( n - 1 ))
   done

El uso más importante: leer un archivo LÍNEA POR LÍNEA.

   while IFS= read -r linea; do
       echo "leí: $linea"
   done < archivo.txt

   read -r linea     lee una línea (-r: no interpretar las barras \)
   IFS=              no recortar los espacios del principio y del final
   done < archivo    el archivo entra por la entrada del while (lección de redirecciones)

   Y partirla en campos, todo de una:

   while IFS=: read -r usuario _ uid _ _ home shell; do
       [ "$shell" = /bin/bash ] && echo "$usuario"
   done < /etc/passwd
      IFS=:   el separador es ':'      _   un campo que no te interesa (una variable 'basura')
      la última variable se queda con el resto de la línea

   ⚠ comando | while read …  funciona, pero el while corre en una shell HIJA (es parte del
     pipe): las variables que cambies adentro no existen después del done. Si necesitás un
     contador afuera, usá done < archivo, o done < <(comando).

Demo 2: while read con IFS=:, y la trampa del pipe con un contador.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ for f in $(ls)   y los nombres con espacios se parten
    → for f in *   (y "$f" adentro)
  ✘ for linea in $(cat archivo)   y recorre PALABRAS, no líneas
    → while IFS= read -r linea; do …; done < archivo
  ✘ un contador adentro de  cmd | while read …  vale 0 después del done
    El while corrió en un hijo (es parte del pipe).   → done < <(cmd)

Machete:

  for x in a b c; do …; done · for f in *.txt · for (( i=1; i<=n; i++ )) · break · continue
  while CMD; do …; done · until CMD · while IFS= read -r l; do …; done < archivo
  while IFS=: read -r a b resto; do …; done < archivo · done < <(comando)

Dónde leerlo:

  man bash  →  /^ +for name   /^ +while list   (en Compound Commands)
  help for · help while · help read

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
DEMO_TIT[1]="for con argumentos, con un comodín y con números (set -- carga argumentos: lección de funciones)"
DEMO_UNO[1]=1
DEMO_CMD[1]='set -- uno "dos tres" cuatro
for a in "$@"; do echo "arg: [$a]"; done
for f in fotos/*.jpeg; do echo "archivo: $f → ${f%.jpeg}.jpg"; done
for (( i = 3; i >= 1; i-- )); do printf "%s " "$i"; done; echo'
DEMO_TXT[1]="\"\$@\" respetó que 'dos tres' era un solo argumento. El comodín trajo cada archivo entero (también
'cumple de ana.jpeg', con espacios), y \${f%.jpeg} sacó la extensión del final. El for de C
cuenta hacia atrás."

DEMO_TIT[2]="por dentro: while read con IFS=:, y la trampa del pipe"
DEMO_UNO[2]=1
DEMO_CMD[2]='while IFS=: read -r u _ uid _ _ _ shell; do echo "$u ($uid) usa $shell"; done < usuarios.txt
n=0; cat usuarios.txt | while read -r l; do n=$((n+1)); done; echo "con pipe, n quedó en: $n"
n=0; while read -r l; do n=$((n+1)); done < usuarios.txt; echo "con done < archivo, n quedó en: $n"'
DEMO_TXT[2]="IFS=: partió cada línea en sus campos, y _ se tragó los que no interesaban. Con cat | while, el
contador quedó en 0: el while corrió en un hijo, y su n murió con él. Con done < archivo, el
while corre en tu shell: n vale 6."

# ── pasos ───────────────────────────────────────────────────────────────────
PASO_TXT[1]="Creá lista.sh: que imprima cada argumento que recibe en su propia línea, con un guion
adelante (- ARG). Un argumento con espacios va entero en una línea."
PASO_AYUDA[1]="for sobre \"\$@\", con comillas."
PASO_AYUDA2[1]="for a in \"\$@\"; do echo \"- \$a\"; done. \"\$@\" son todos los argumentos, cada uno entero; sin
comillas (\$@ o \$*), 'Ana María' se partiría en dos vueltas."
PASO_SOL[1]="printf '#!/bin/bash\nfor a in \"\$@\"; do\n    echo \"- \$a\"\ndone\n' > lista.sh; chmod +x lista.sh"
PASO_OK[1]="./lista.sh uno 'dos tres' imprime '- uno' y '- dos tres': dos vueltas, una por argumento.
Con for a in \$@ (sin comillas), habrían sido tres vueltas: el espacio partía 'dos tres'.
\"\$@\" es la forma correcta de pasar los argumentos a otro comando, también: otro \"\$@\"."
verificar_1() { check_eq "lista los argumentos (respetando espacios)" "$(printf -- '- uno\n- dos tres\n- 3')|0" "$(_c lista.sh uno 'dos tres' 3)"; }

PASO_TXT[2]="Creá renombrar.sh: que reciba una carpeta y le cambie la extensión .jpeg por .jpg a cada
archivo .jpeg que tenga adentro (sin tocar los demás). Probalo con fotos/."
PASO_AYUDA[2]="for sobre CARPETA/*.jpeg, y \${f%.jpeg} para sacar la extensión vieja."
PASO_AYUDA2[2]="for f in \"\$1\"/*.jpeg; do mv \"\$f\" \"\${f%.jpeg}.jpg\"; done. Las comillas en \"\$f\" importan:
hay una foto con espacios ('cumple de ana'). Un [ -e \"\$f\" ] || continue evita el caso de que no
haya ninguna."
PASO_SOL[2]="printf '#!/bin/bash\nfor f in \"\$1\"/*.jpeg; do\n    [ -e \"\$f\" ] || continue\n    mv \"\$f\" \"\${f%%.jpeg}.jpg\"\ndone\n' > renombrar.sh; chmod +x renombrar.sh; ./renombrar.sh fotos"
PASO_OK[2]="fotos/ tiene playa.jpg, montaña.jpg, 'cumple de ana.jpg' y ciudad.jpg; notas.txt quedó igual.
Sin comillas en el mv, 'cumple de ana.jpeg' se partía en tres palabras y mv fallaba.
Es el patrón de cualquier tarea en lote: for sobre un comodín + \${…} para armar el nombre nuevo."
verificar_2() {
    local d; d=$(mktemp -d); mkdir -p "$d/f"; for x in a "b c" d; do echo "$x" > "$d/f/$x.jpeg"; done; echo t > "$d/f/t.txt"
    bash renombrar.sh "$d/f" >/dev/null 2>&1
    check_eq "renombra los .jpeg (también con espacios) y no toca lo demás" "a.jpg|b c.jpg|d.jpg|t.txt" "$(ls "$d/f" | sort | paste -sd'|')"
    rm -rf "$d"
}

PASO_TXT[3]="Creá con-bash.sh: que lea usuarios.txt (formato de /etc/passwd) línea por línea e imprima el
nombre de los usuarios cuya shell es /bin/bash."
PASO_AYUDA[3]="while IFS=: read -r … ; do …; done < usuarios.txt, con una variable por campo."
PASO_AYUDA2[3]="while IFS=: read -r usuario _ _ _ _ _ shell; do [ \"\$shell\" = /bin/bash ] && echo \"\$usuario\"; done
< usuarios.txt. Los _ son campos que no te interesan (son 7 en total)."
PASO_SOL[3]="printf '#!/bin/bash\nwhile IFS=: read -r usuario _ _ _ _ _ shell; do\n    [ \"\$shell\" = /bin/bash ] && echo \"\$usuario\"\ndone < usuarios.txt\nexit 0\n' > con-bash.sh; chmod +x con-bash.sh"
PASO_OK[3]="root, ana y carla. Cada vuelta del while leyó UNA línea y la partió por ':' en las variables.
Con awk -F: '\$7 == \"/bin/bash\"' era lo mismo (lección de awk); el while sirve cuando por cada
línea tenés que hacer algo más que imprimir (crear una carpeta, mandar un mail…)."
verificar_3() { check_eq "imprime los que usan /bin/bash" "$(printf 'root\nana\ncarla')" "$(bash con-bash.sh 2>/dev/null)"; }

PASO_TXT[4]="Creá regresiva.sh: que reciba un número N y cuente para atrás de N a 1, uno por línea, y al
final imprima ¡ya! (con un while)."
PASO_AYUDA[4]="while [ \"\$n\" -gt 0 ]; do …; n=\$(( n - 1 )); done"
PASO_AYUDA2[4]="n=\$1; while [ \"\$n\" -gt 0 ]; do echo \"\$n\"; n=\$(( n - 1 )); done; echo '¡ya!'
Ojo con olvidarte de restar: el while no termina nunca (Ctrl+C)."
PASO_SOL[4]="printf '#!/bin/bash\nn=\$1\nwhile [ \"\$n\" -gt 0 ]; do\n    echo \"\$n\"\n    n=\$(( n - 1 ))\ndone\necho \"¡ya!\"\n' > regresiva.sh; chmod +x regresiva.sh"
PASO_OK[4]="./regresiva.sh 3 → 3, 2, 1, ¡ya!. El while repite mientras [ \"\$n\" -gt 0 ] salga bien.
Con for (( i = \$1; i >= 1; i-- )) era lo mismo; while sirve mejor cuando no sabés cuántas
vueltas van a ser (esperar a que aparezca un archivo, reintentar una conexión)."
verificar_4() {
    check_eq "regresiva.sh 3" "$(printf '3\n2\n1\n¡ya!')|0" "$(_c regresiva.sh 3)"
    check_eq "regresiva.sh 1" "$(printf '1\n¡ya!')|0" "$(_c regresiva.sh 1)"
}

PASO_TIPO[5]=respuesta
PASO_TXT[5]="Pensalo: ¿qué imprime  for x in \"a b\" c; do echo \"[\$x]\"; done ?  (las dos líneas, en una,
separadas por un espacio)"
PASO_RESP[5]='[a b] [c]'
PASO_AYUDA[5]="¿Cuántas palabras tiene la lista, contando que una está entre comillas?"
PASO_AYUDA2[5]="Las comillas hacen que \"a b\" sea UNA palabra de la lista. Son dos vueltas: una con 'a b' y
otra con 'c'."
PASO_SOL[5]="for x in \"a b\" c; do echo \"[\$x]\"; done | tr '\n' ' '"
PASO_OK[5]="[a b] y [c]: dos vueltas. Sin las comillas (for x in a b c), serían tres: [a] [b] [c].
Es la misma regla de \"\$@\" y de \"\$f\": las comillas deciden qué es UNA palabra.
Cuando dudes, bash -x script.sh te muestra cada vuelta con sus valores."

cierre() {
    cat <<'EOF'
  1. ¿Por qué  for f in $(ls)  se rompe con nombres con espacios? ¿Qué usás en cambio?
  2. ¿Cómo leés un archivo línea por línea? ¿Para qué sirven IFS= y -r?
  3. ¿Por qué un contador adentro de  cmd | while read  vale 0 después del done?
EOF
}
