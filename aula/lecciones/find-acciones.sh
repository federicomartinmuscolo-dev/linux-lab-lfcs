# Lección del Aula · find, parte 2 de 2: combinar preguntas y actuar (desbloquea "find-tamano")
# Versión 4 (cápsula). Cierra la serie find-tamano → find-acciones.
LECCION_ID=find-acciones
LECCION_VERSION=4
LECCION_TITULO="find 2/2: combinar preguntas, y actuar (-exec, -delete, xargs)"
LECCION_ATOMO=find-tamano
LECCION_MINUTOS=25
LECCION_COMANDOS="xargs mv cp"
LECCION_APRENDES='preguntas juntas son y; -o es o, y el y pesa más: paréntesis; -exec cmd {}: uno por vez, o todos de una con +; -delete al FINAL, y probado antes; -print0 | xargs -0 para los nombres con espacios'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: combinar preguntas (y, o, no, y los paréntesis)"
teoria_1() {
    cat <<'EOF'
Varias preguntas una al lado de la otra se unen con "Y" (todas tienen que dar sí):

   find almacen -type f -name '*.log' -size +1k     archivo Y .log Y más de 1k

Para negar, ! (o -not). Para "O", -o:

   find almacen -type f ! -name '*.log'              archivos que NO son .log
   find almacen -name '*.log' -o -name '*.tmp'       .log O .tmp

⚠ La trampa del -o: el "y" pesa más que el "o", como la multiplicación en matemática.

   find al -name '*.log' -o -name '*.tmp' -print

   find lo lee así:   (-name '*.log')   O   (-name '*.tmp' Y -print)

   El -print quedó pegado solo a la segunda pregunta: los .log coinciden, pero nadie
   los imprime. Sale solo el .tmp.

   La solución, como en matemática: paréntesis. En la terminal llevan barra (para que
   bash no los interprete), y espacios alrededor:

   find al \( -name '*.log' -o -name '*.tmp' \) -print       ✔ salen todos

   Sin ninguna acción explícita no pasa, porque find agrega el -print a TODA la
   expresión. El problema aparece en cuanto ponés una acción: -print, -exec, -delete.

El orden es parte de la lógica (cortocircuito):

   Como find corta en el primer "no", poner primero la pregunta más barata hace todo
   más rápido:  -type f -name '*.log'  primero descarta las carpetas sin mirar el
   nombre. Pero en las acciones el orden es mucho más que velocidad (parte 2).

Demo 1: el -o sin y con paréntesis.
EOF
}

TEORIA_TIT[2]="Actuar sobre lo encontrado: -exec, -delete, -print0 y xargs"
teoria_2() {
    cat <<'EOF'
-exec CMD {} \;      corre CMD UNA VEZ POR CADA resultado. {} se reemplaza por la ruta,
                     y \; marca dónde termina el comando (la barra, para que bash no se
                     quede con el ;)

-exec CMD {} +       junta MUCHOS resultados en UNA sola ejecución de CMD:
                     cmd a.log b.log c.log… Mucho más rápido con miles de archivos.
                     Regla: con +, el {} tiene que ir AL FINAL del comando.

   Y ahí aparece un problema con mv y cp, que quieren el destino al final:
      -exec mv {} cuarentena/ +       ✘ no se puede: {} no está al final
      -exec mv -t cuarentena/ {} +    ✔ -t pone el destino PRIMERO y deja los
                                        archivos al final

   find le pasa cada ruta como UN argumento entero, sin pasar por bash. Por eso con
   -exec los espacios en los nombres no rompen nada.

-delete              borra lo encontrado. ⚠ Es una acción, y las acciones se ejecutan
                     en su lugar de la expresión:

   find t -name 'x*' -delete       ✔ pregunta por el nombre, y borra solo los que dan sí
   find t -delete -name 'x*'       ✘ -delete va PRIMERO: borra TODO lo que recorre, la
                                     carpeta t incluida, y después pregunta el nombre.

   La regla de oro: corré el find SIN -delete, mirá la lista, y recién después agregá
   -delete AL FINAL. Lo mismo con -exec rm.

-print0 | xargs -0   otra forma de pasarle los resultados a un comando:

   find almacen -name '*.tmp' | xargs ls -l          ✘ xargs corta en cualquier
                                                      espacio: 'viejo backup.tmp' se
                                                      vuelve 'viejo' y 'backup.tmp'
   find almacen -name '*.tmp' -print0 | xargs -0 ls -l      ✔

   -print0 termina cada ruta con el byte nulo (\0) en vez de un salto de línea, y
   xargs -0 corta solo ahí. El \0 es el único carácter (junto con /) que NO puede
   aparecer en un nombre de archivo: nunca se confunde.

   xargs también usa -t para mv y cp:   … -print0 | xargs -0 mv -t cuarentena/

Demos 2, 3 y 4: \; contra +, los espacios con xargs, y el -delete mal ubicado.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ find . -name *.log   (sin comillas): bash lo expande antes      → '*.log'
  ✘ find -size -1k   y no encuentra uno de 500 bytes: redondea a 1k  → -size -1024c
  ✘ find . -name '*.log' -o -name '*.tmp' -print   y faltan los .log
    El "y" pesa más que el "o".    → find . \( -name '*.log' -o -name '*.tmp' \) -print
  ✘ find dir -delete -name 'x*'   y se borró todo: -delete va AL FINAL (y probado antes)
  ✘ -exec mv {} destino/ +   y find se queja: con +, el {} al final  → mv -t destino/ {} +
  ✘ find … | xargs rm   y falla con espacios            → find … -print0 | xargs -0 rm

Machete:
  find d -maxdepth 1 · -type f / -type d · -name '*.log' · -iname · ! -name 'x'
  -size +10M · -size -1024c · -mtime +30 · -empty · \( -name a -o -name b \)
  -exec cmd {} \;  (uno por vez) · -exec cmd {} +  (todos de una) · -print0 | xargs -0 cmd

Dónde leerlo:

  man find   →  /-size  (el redondeo)  /-exec  /-print0  /-mtime  /OPERATORS
  man xargs  →  /-0     ·     man mv  →  /-t

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    mkdir -p almacen/sub/profundo almacen/vacio almacen/vacio2/interno cuarentena
    head -c 500   /dev/zero > almacen/a.log
    head -c 2048  /dev/zero > almacen/b.log
    head -c 3000  /dev/zero > almacen/c.log
    head -c 5000  /dev/zero > "almacen/informe final.pdf"
    head -c 10000 /dev/zero > almacen/.cache.bin
    head -c 1500  /dev/zero > almacen/sub/d.log
    : > almacen/sub/e.tmp
    head -c 4096  /dev/zero > almacen/sub/profundo/f.dat
    head -c 100   /dev/zero > "almacen/viejo backup.tmp"
    local viejo=$(( $(date +%s) - 90 * 86400 ))
    touch -d "@$viejo" almacen/a.log almacen/c.log
}

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[2]="por dentro: -exec con \\; contra +"
DEMO_CMD[2]=$(cat <<'EOF'
find almacen -name "*.log" -exec bash -c 'echo "una ejecución con $# archivo(s)"' _ {} \;
find almacen -name "*.log" -exec bash -c 'echo "una ejecución con $# archivo(s)"' _ {} +
EOF
)
DEMO_TXT[2]="El programita cuenta cuántos archivos le llegaron. Con \\; corrió cuatro veces, con
uno cada vez. Con + corrió una sola vez, con los cuatro juntos. Con miles de archivos,
esa diferencia son miles de procesos de menos."

DEMO_TIT[3]="espacios en los nombres: -print0 y xargs -0"
DEMO_CMD[3]='find almacen -name "*.tmp" | xargs ls -l
find almacen -name "*.tmp" -print0 | xargs -0 ls -l'
DEMO_TXT[3]="xargs corta por espacios: 'viejo backup.tmp' se convirtió en dos nombres que no
existen ('almacen/viejo' y 'backup.tmp'). Con -print0 y -0 el separador es el byte
nulo, que no puede aparecer en un nombre."

DEMO_TIT[1]="por dentro: el -o sin y con paréntesis"
DEMO_CMD[1]='find almacen -name "*.log" -o -name "*.tmp" -print
find almacen \( -name "*.log" -o -name "*.tmp" \) -print'
DEMO_TXT[1]="El primero solo imprimió los .tmp: find leyó (.log) O (.tmp Y -print), porque el
'y' pesa más que el 'o'. Los .log coincidieron, pero nadie los imprimió. Con
paréntesis (escapados con \\), el -print se aplica a todo el 'o'."

DEMO_TIT[4]="por dentro: el -delete mal ubicado"
DEMO_CMD[4]='mkdir prueba && touch prueba/a prueba/b prueba/x1
find prueba -name "x*"
find prueba -delete -name "x*"
ls prueba'
DEMO_TXT[4]="Primero, sin -delete: la lista muestra solo prueba/x1. Después, con -delete ANTES del
-name: find borró cada cosa que recorrió (a, b, x1 y la carpeta prueba) y recién
después preguntó por el nombre. No quedó nada. Por eso: probar sin -delete, y ponerlo
al final."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TXT[1]="Mové a cuarentena/ todos los archivos .tmp de almacen/ (están en distintas carpetas
y uno tiene un espacio en el nombre), usando find."
PASO_AYUDA[1]="find encuentra los .tmp y -exec ejecuta mv por cada uno: {} es la ruta encontrada
y el comando termina con \\; . find pasa la ruta entera como UN argumento, así que el
espacio no rompe nada."
PASO_AYUDA2[1]="Por cada .tmp que encuentra, find arma el comando mv reemplazando {} por la ruta,
y lo ejecuta directamente, sin pasar por bash: la ruta 'almacen/viejo backup.tmp'
llega a mv como un solo argumento, con el espacio adentro. El \\; marca el final del
comando. (Con +, mv -t: es el paso que sigue.)"
PASO_SOL[1]='find almacen -name "*.tmp" -exec mv {} cuarentena/ \;'
PASO_OK[1]="Los dos .tmp están en cuarentena/, el del espacio incluido.
Con -exec no hay problema de espacios: find no pasa por el shell para armar los
argumentos, así que cada ruta llega entera.
Con  find … | xargs mv  se rompía: xargs corta en los espacios (demo 3)."
verificar_1() {
    check_conjunto_txt "cuarentena/ tiene los .tmp" "$(ls -A cuarentena 2>/dev/null | grep -v '^grandes$')" $'e.tmp\nviejo backup.tmp'
    check_eq "no quedan .tmp en almacen/" 0 "$(find almacen -name '*.tmp' | wc -l)"
}

PASO_TXT[2]="Creá cuarentena/grandes y COPIÁ ahí todos los archivos de almacen/ de más de 4000
bytes, usando -exec con + (una sola ejecución de cp)."
PASO_AYUDA[2]="Con + el {} tiene que ir al final, pero cp quiere el destino al final… cp tiene
una opción que pone el destino PRIMERO: -t DESTINO. Entonces: -exec cp -t DESTINO {} +"
PASO_AYUDA2[2]="Con +, find junta todas las rutas y las pone en el lugar del {}, que tiene que
ser lo último. cp normalmente es 'cp ORIGENES… DESTINO', con el destino al final, y eso
choca. Con -t DESTINO el destino va primero y los orígenes pueden ir al final, donde
find los quiere."
PASO_SOL[2]='mkdir cuarentena/grandes
find almacen -type f -size +4000c -exec cp -t cuarentena/grandes {} +'
PASO_OK[2]="Los tres archivos de más de 4000 bytes, copiados con UNA sola ejecución de cp.
-t puso el destino primero, y el {} quedó al final, donde + lo necesita.
-t es la llave para combinar mv o cp con {} + y con xargs (es lo que usaste en la
kata). Sin -type f, una carpeta que pesara más de 4000 también se copiaba."
verificar_2() {
    check_existe "existe cuarentena/grandes" cuarentena/grandes d
    check_conjunto_txt "cuarentena/grandes tiene los archivos de más de 4000 bytes" "$(ls -A cuarentena/grandes 2>/dev/null)" $'informe final.pdf\n.cache.bin\nf.dat'
    check_eq "los originales siguen en almacen/ (era copiar)" 3 "$(find almacen -type f -size +4000c | wc -l)"
}

PASO_TIPO[3]=uso
PASO_TXT[3]="Contá las líneas de todos los .log de almacen/ pasándole los nombres a wc -l con
-print0 y xargs -0."
PASO_USO[3]='-print0.*\|.*xargs +-0'
PASO_AYUDA[3]="find … -print0 | xargs -0 COMANDO : xargs arma la línea de comando con los nombres
que le llegan por el pipe."
PASO_AYUDA2[3]="-print0 hace que find escriba cada ruta terminada en el byte nulo (\\0) en vez
de un salto de línea. xargs lee lo que le llega por el pipe, lo corta (con -0, solo en
los \\0) y arma UN comando con todas las rutas al final: wc -l ruta1 ruta2…"
PASO_SOL[3]='find almacen -name "*.log" -print0 | xargs -0 wc -l'
PASO_OK[3]="wc -l recibió las cuatro rutas de una vez, armadas por xargs.
Son archivos de ceros sin saltos de línea, por eso wc dice 0: lo importante es el
mecanismo, que no se rompe con espacios ni con saltos de línea en los nombres.
-print0 | xargs -0 y -exec … + hacen casi lo mismo. xargs es más flexible (por ejemplo,
-P corre varios en paralelo)."

PASO_TXT[4]="Borrá con find todas las carpetas VACÍAS que haya dentro de almacen/ (hay una
vacía adentro de otra)."
PASO_AYUDA[4]="Combiná el tipo carpeta con el test de vacío, y la acción de borrar. Probá
primero sin la acción para ver qué encuentra."
PASO_AYUDA2[4]="Tres piezas, en este orden: -type d (solo carpetas), -empty (vacías) y -delete
al FINAL, para que solo borre las que pasaron las dos preguntas. Con -delete, find
recorre de abajo hacia arriba: primero lo de adentro. Corrélo primero sin -delete."
PASO_SOL[4]='find almacen -type d -empty -delete'
PASO_OK[4]="No quedan carpetas vacías, y las que tenían algo siguen.
-delete trabaja de abajo hacia arriba: borró interno, entonces vacio2 quedó vacía, y
cuando find llegó a ella también la borró.
Con -delete ANTES de las preguntas, find borraba todo lo que recorría (demo 4). Por eso
va al final, y siempre se prueba antes sin él."
verificar_4() {
    check_eq "no quedan carpetas vacías en almacen/" 0 "$(find almacen -type d -empty | wc -l)"
    check_existe "las carpetas con contenido siguen (almacen/sub)" almacen/sub/d.log f
}

cierre() {
    cat <<'EOF'
  1. ¿Por qué  -name '*.log' -o -name '*.tmp' -print  no imprime los .log?
  2. ¿Qué diferencia hay entre -exec … \; y -exec … +?
  3. ¿Por qué -delete tiene que ir al final?
EOF
}
