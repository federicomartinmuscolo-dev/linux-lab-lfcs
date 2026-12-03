# Lección del Aula · comodines, parte 2 de 2: las reglas que muerden, y las llaves (desbloquea
# "comodines"). Versión 4 (cápsula). Cierra la serie comodines → comodines-reglas.
LECCION_ID=comodines-reglas
LECCION_VERSION=4
LECCION_TITULO="Comodines 2/2: ocultos, sin coincidencias, comillas, y las llaves"
LECCION_ATOMO=comodines
LECCION_MINUTOS=20
LECCION_COMANDOS="touch shopt"
# bash -c en las demos de nullglob se explica ahí; su lección es la de scripts
LECCION_ADELANTA="bash"
LECCION_APRENDES='* no agarra los ocultos: .* sí; un patrón sin coincidencias queda LITERAL; entre comillas no se expande; distingue mayúsculas: *.[pP][nN][gG]; las llaves {1..5} generan nombres aunque no existan'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: las reglas que muerden (ocultos, sin coincidencias, comillas y barras)"
teoria_1() {
    cat <<'EOF'
1) Los OCULTOS quedan afuera

   Un archivo cuyo nombre empieza con punto es "oculto" (.bashrc, .config). Ni * ni ?
   coinciden con ese punto inicial: tenés que escribirlo.

      *.jpg        img1.jpg img2.jpg            (no .oculta.jpg)
      .*.jpg       .oculta.jpg
      *.jpg .*.jpg los dos

   "Oculto" no es una protección: es solo una convención de bash y de ls. mv y cp sí los
   ven, y find también (lección de find).
   La trampa clásica:  cp -r carpeta/* respaldo/  deja afuera los
   ocultos del primer nivel. Lo seguro:  cp -r carpeta/. respaldo/
   (lección de crear y copiar).

2) Si NADA coincide, bash deja el patrón tal cual

   $ ls fotos/*.gif
   ls: cannot access 'fotos/*.gif': No such file or directory
                      └── con el asterisco: bash no encontró nada y le pasó el texto

   Con ls solo da un error raro. Con otros comandos puede ser peor:
      touch dia[1-3].txt      sin archivos que coincidan, crea UN archivo llamado
                              literalmente  dia[1-3].txt  (paso 4)

   (shopt prende -s o apaga -u opciones de bash: shopt -s nullglob hace que desaparezca;
   por defecto está apagado.)

3) Las COMILLAS apagan la expansión

      echo *        la lista de archivos
      echo '*'      un asterisco
      echo "*"      un asterisco (las dobles también la apagan)

   Esto es lo que hace funcionar  find -name '*.log'  y  grep 'a*' : las comillas
   evitan que bash toque el patrón: lo usa el comando (lecciones de find y de grep).

4) Los comodines NO cruzan la barra /

      fotos/*.jpg       solo los .jpg que están directo en fotos/
      fotos/*/*.jpg     los .jpg de las subcarpetas de fotos/ (un nivel)
      fotos/**/*.jpg    todos los niveles, con  shopt -s globstar  (no está por
                        defecto). Para buscar en profundidad, find (lección de find).

Demos 1, 2 y 3: los ocultos, el patrón sin coincidencias, y nullglob y failglob.
EOF
}

TEORIA_TIT[2]="Las llaves no son comodines: generan nombres"
teoria_2() {
    cat <<'EOF'
Las llaves se parecen a los comodines, pero hacen lo contrario.

   COMODINES  * ? [ ]     FILTRAN: buscan en el disco y devuelven lo que existe
   LLAVES     { }         GENERAN: arman palabras de texto, exista algo o no

   {a,b,c}       una lista:      img.{jpg,png}     →  img.jpg img.png
   {1..5}        una secuencia:  dia{1..5}.txt     →  dia1.txt … dia5.txt
   {01..12}      con ceros:      app-{01..12}.log  →  app-01.log … app-12.log
   {a..e}        letras

   Se combinan: cada llave multiplica a la otra.
      d{a,b}{1,2}               →  da1 da2 db1 db2
      mkdir -p proyecto/{src,docs}/{v1,v2}       crea las 4 carpetas de una

Por qué la diferencia importa: con archivos que NO existen.

   touch dia{1..3}.txt     las llaves generan dia1.txt dia2.txt dia3.txt, y touch
                           crea los TRES archivos
   touch dia[1-3].txt      el comodín busca archivos que coincidan. No hay ninguno,
                           así que bash deja el patrón literal (parte 1), y touch
                           crea UN archivo con un nombre raro:  dia[1-3].txt

   Para borrar ese archivo raro, con comillas (para que bash no intente expandir):
      rm 'dia[1-3].txt'      (rm borra: lección de archivos)

El orden en que bash hace las cosas: primero las LLAVES y después los COMODINES.
   echo fotos/*.{jpg,png}  →  primero  fotos/*.jpg fotos/*.png , y después cada uno
                              se expande con los archivos que existen.

Un truco de sysadmin con llaves, para hacer un respaldo rápido de un archivo:
      cp config.ini{,.bak}     →  cp config.ini config.ini.bak
      (la llave tiene dos opciones: nada, y ".bak")

Demo 4: llaves contra corchetes con archivos que no existen.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ app-[10-12].log   para 10 a 12: un [ ] es UN carácter      → app-1[0-2].log
  ✘ cp -r carpeta/* respaldo/   y faltan los ocultos           → cp -r carpeta/. respaldo/
  ✘ mv *.png png/   y Retrato.PNG se queda (distingue mayúsculas) → *.[pP][nN][gG]
  ✘ touch dia[1-3].txt   y aparece UN archivo con ese nombre: sin coincidencias, el
    patrón queda literal                                       → touch dia{1..3}.txt
  ✘ rm -r temp*   y se fue también temp-guardar/               → echo temp* antes. Siempre
  ✘ find -name *.log   sin comillas: bash expande antes        → find -name '*.log'

Machete:
  *  cualquier cosa · ?  un carácter · [abc] [a-z] [!0-9] [[:upper:]]  uno de esos
  .*  los ocultos · */*.txt  un nivel abajo · echo PATRÓN  ver en qué se convierte
  '*' "*"  sin expansión · {a,b} {1..5} {01..12}  llaves: generan nombres (no buscan)

Dónde leerlo:

  man bash  →  /Pathname Expansion   /Pattern Matching   /Brace Expansion   /nullglob
  man 7 glob   →  la referencia completa (si está instalada)

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    mkdir -p fotos logs docs
    touch fotos/img1.jpg fotos/img2.jpg fotos/img10.jpg fotos/img3.png fotos/img11.png \
          fotos/Retrato.PNG fotos/.oculta.jpg fotos/notas.txt
    local m
    for m in 01 02 03 04 05 06 07 08 09 10 11 12; do echo "log del mes $m" > "logs/app-$m.log"; done
    echo "log del sistema" > logs/sistema.log
    for m in a b Z 1 2; do echo "doc $m" > "docs/$m.txt"; done
    echo "# notas" > docs/notas.md
}

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="ocultos y el punto explícito"
DEMO_CMD[1]='echo fotos/*.jpg
echo fotos/.*.jpg
echo fotos/*.jpg fotos/.*.jpg'
DEMO_TXT[1]="Para incluir ocultos hay que escribir el punto inicial. Podés combinar varios
patrones en el mismo comando: bash expande cada uno por separado."

DEMO_TIT[2]="por dentro: el patrón sin coincidencias queda literal"
DEMO_CMD[2]='echo fotos/*.gif
ls fotos/*.gif
touch sin-coincidencias[1-3].txt
ls'
DEMO_TXT[2]="No hay ningún .gif: bash le pasó el texto 'fotos/*.gif' tal cual, y ls se quejó con
el asterisco en el mensaje. Con touch es peor: no había archivos 'sin-coincidencias1'
a '3', así que touch recibió el patrón literal y creó UN archivo con corchetes en el
nombre. Sin ningún error."

DEMO_TIT[3]="nullglob y failglob: cambiar la regla"
DEMO_CMD[3]=$(cat <<'EOF'
shopt -s nullglob; echo "con nullglob: [" fotos/*.gif "]"
shopt -s failglob; echo fotos/*.gif; echo "esto no se ejecuta"
echo "sin opciones: [" fotos/*.gif "]"
EOF
)
DEMO_TXT[3]="Con nullglob, el patrón sin coincidencias desapareció: los corchetes quedaron vacíos.
Con failglob, bash cortó la línea entera con 'no match' (ni el segundo echo corrió). La
última línea es el comportamiento por defecto, el de todos lados: el patrón literal."

DEMO_TIT[4]="llaves contra corchetes, con archivos que no existen"
DEMO_CMD[4]='echo nuevo{1..3}.txt
echo nuevo[1-3].txt
echo app-{01..12}.log
echo d{a,b}{1,2}'
DEMO_TXT[4]="Las llaves generaron tres nombres aunque no exista ningún archivo. Los corchetes
buscaron, no encontraron nada y quedaron literales. {01..12} respeta los ceros, y dos
llaves juntas se multiplican: 2 × 2 = 4 palabras."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TXT[1]="Creá la carpeta fotos/png y mové ahí TODOS los PNG de fotos/, estén en minúsculas o
en mayúsculas (.png o .PNG). El resto de los archivos no se mueve."
PASO_AYUDA[1]="Los comodines distinguen mayúsculas: *.png no encuentra Retrato.PNG. Con
corchetes podés aceptar las dos formas de cada letra: [pP] es 'p o P'. mkdir crea la
carpeta y mv ARCHIVOS… CARPETA/ mueve varios archivos de una vez."
PASO_AYUDA2[1]="bash compara cada nombre con el patrón letra por letra, y 'p' no es 'P'. Un [pP]
acepta cualquiera de las dos en ese lugar. Tres corchetes seguidos, uno por letra,
cubren png, PNG, Png y cualquier mezcla. Probá antes:  echo fotos/*.[pP][nN][gG]"
PASO_SOL[1]='mkdir fotos/png
mv fotos/*.[pP][nN][gG] fotos/png/'
PASO_OK[1]="Los tres PNG están en fotos/png, Retrato.PNG incluido.
Con [pP][nN][gG] cubriste png, PNG y cualquier mezcla. Otra opción válida: dos patrones
en el mismo comando, *.png *.PNG.
Con *.png solo, Retrato.PNG se quedaba en fotos/ sin ningún aviso: bash no 'sabe' que
querías las dos formas."
verificar_1() {
    check_existe "existe la carpeta fotos/png" fotos/png d
    check_conjunto_txt "fotos/png tiene los PNG" "$(ls -A fotos/png 2>/dev/null)" $'img3.png\nimg11.png\nRetrato.PNG'
    check_eq "no quedan PNG sueltos en fotos/" 0 "$(find fotos -maxdepth 1 -type f -iname '*.png' | wc -l)"
    check_eq "los otros archivos siguen en fotos/" 5 "$(find fotos -maxdepth 1 -type f | wc -l)"
}

PASO_TIPO[2]=respuesta
PASO_TXT[2]="Ahora contá TODOS los .jpg de fotos/, ocultos incluidos. ¿Cuántos son?"
PASO_RESP[2]='4'
PASO_AYUDA[2]="Para que un patrón encuentre ocultos, el punto inicial tiene que estar escrito en
el patrón: .*.jpg . Podés poner dos patrones en el mismo comando."
PASO_AYUDA2[2]="bash tiene una regla fija: un punto al principio del nombre solo coincide con
un punto escrito en el patrón, nunca con * ni con ?. Entonces necesitás dos patrones:
uno para los visibles (*.jpg) y otro que empiece con punto (.*.jpg). ls -d evita que
ls entre en carpetas."
PASO_SOL[2]='ls -d fotos/*.jpg fotos/.*.jpg | wc -l'
PASO_OK[2]="Cuatro: los 3 visibles más .oculta.jpg.
El segundo patrón, con el punto escrito, encontró al oculto. bash expandió cada patrón
por separado y le pasó a ls la lista completa.
Ese punto inicial es la trampa número uno de los respaldos con *: cp -r carpeta/*
deja afuera los ocultos (lección de crear y copiar)."

PASO_TXT[3]="Creá en docs/ los archivos vacíos dia1.txt, dia2.txt, dia3.txt, dia4.txt y
dia5.txt con un solo comando corto (sin escribir los cinco nombres)."
PASO_AYUDA[3]="Un comodín no sirve: solo encuentra archivos que YA existen. Lo que genera
nombres nuevos son las llaves: {1..5} se convierte en 1 2 3 4 5. touch crea archivos
vacíos."
PASO_AYUDA2[3]="Las llaves no buscan en el disco: arman texto. dia{1..5}.txt se convierte, antes
de ejecutar nada, en cinco palabras: dia1.txt dia2.txt … dia5.txt. touch recibe esas
cinco y crea cada una. La forma:  touch docs/dia{_.._}.txt"
PASO_SOL[3]='touch docs/dia{1..5}.txt'
PASO_OK[3]="Los cinco archivos, creados con un solo comando.
Las llaves generan texto aunque no exista nada; los comodines filtran lo que existe.
Probá:  echo dia{1..5}.txt  y vas a ver las cinco palabras.
Con dia[1-5].txt no funcionaba, y el paso siguiente te muestra qué pasa en ese caso."
verificar_3() {
    local k
    for k in 1 2 3 4 5; do check_existe "existe docs/dia$k.txt" "docs/dia$k.txt" f; done
}

PASO_TIPO[4]=respuesta
PASO_TXT[4]="El error típico. Corré este comando (no hay ningún mes1.txt, mes2.txt ni mes3.txt):
    touch docs/mes[1-3].txt
y mirá qué apareció en docs/ (ls docs). ¿Cuántos archivos nuevos que empiezan con
'mes' se crearon? (si alguna vez activaste nullglob, antes:  shopt -u nullglob)"
PASO_RESP[4]='1|uno'
PASO_AYUDA[4]="Corrélo y mirá con  ls docs . Fijate el NOMBRE exacto del archivo nuevo."
PASO_AYUDA2[4]="bash ve el comodín [1-3] y busca archivos que se llamen mes1.txt, mes2.txt o
mes3.txt. No hay ninguno, así que deja el patrón tal cual: touch recibe UNA palabra,
'docs/mes[1-3].txt', y crea un archivo con ese nombre, corchetes incluidos."
PASO_SOL[4]="touch docs/mes[1-3].txt; ls docs | grep -c '^mes'"
PASO_OK[4]="Uno, y con un nombre raro: 'mes[1-3].txt', con los corchetes adentro.
bash no encontró coincidencias y le pasó el patrón literal a touch, que lo usó como
nombre. Sin ningún error.
Para borrarlo, con comillas (así bash no intenta expandirlo):  rm 'docs/mes[1-3].txt'
Para crear los tres de verdad: llaves, touch docs/mes{1..3}.txt"

cierre() {
    cat <<'EOF'
  1. ¿Por qué * no muestra los archivos ocultos?
  2. ¿Qué pasa con un patrón que no coincide con nada?
  3. ¿Qué diferencia hay entre dia[1-3].txt y dia{1..3}.txt?
EOF
}
