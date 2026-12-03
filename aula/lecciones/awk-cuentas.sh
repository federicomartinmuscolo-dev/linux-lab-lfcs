# Lección del Aula · awk con cuentas: agrupar, promediar y el máximo (desbloquea "awk-cuentas")
# Versión 3: la lección corta (~30 min). Sigue a la lección de awk (campos, condiciones y sumas).
LECCION_ID=awk-cuentas
LECCION_VERSION=3
LECCION_TITULO="awk 3/3: arrays, contar por clave, promedio y máximo"
LECCION_ATOMO=awk-cuentas
LECCION_MINUTOS=30
LECCION_COMANDOS="awk"

GASTOS='fecha,categoria,descripcion,monto
2026-11-01,comida,supermercado,25000
2026-11-02,transporte,sube,5000
2026-11-03,comida,verduleria,8000
2026-11-04,servicios,internet,18000
2026-11-05,transporte,taxi,12000
2026-11-06,servicios,luz,N/A
2026-11-07,comida,restaurante,15000
2026-11-08,ocio,cine,12000'

# ── teoría ──────────────────────────────────────────────────────────────────
TEORIA_TIT[1]="El modelo: un array es una fila de cajitas con nombre"
teoria_1() {
    cat <<'EOF'
En la lección de awk sumaste una columna entera con una variable: s += $4. Pero muchas
preguntas son POR GRUPO: "¿cuánto gasté en cada categoría?", "¿cuántos pedidos hizo
cada IP?". Para eso, awk tiene ARRAYS: una fila de cajitas, cada una con un nombre (la
"clave"), que puede ser cualquier texto:

   t["comida"] += 25000       crea la cajita "comida" (nace en 0) y le suma 25000

Con una clave que sale de cada línea, awk agrupa solo:

   awk -F, 'NR > 1 { t[$2] += $4 } END { for (k in t) print k, t[k] }' gastos.csv

   línea                              qué pasa
   …,comida,supermercado,25000        t["comida"]     = 25000
   …,transporte,sube,5000             t["transporte"] = 5000
   …,comida,verduleria,8000           t["comida"]     = 33000
   …                                  …
   END: for (k in t)                  recorre las cajitas: k es cada clave

   Es el GROUP BY de SQL ("total por categoría") en una línea.

⚠ for (k in t) recorre las claves en un orden NO garantizado (depende de cómo awk las
  guarda por dentro). Si te importa el orden, pasá la salida por sort.

Demo 1: sumar y contar por clave.
EOF
}

TEORIA_TIT[2]="Contar, sumar y rankear por clave"
teoria_2() {
    cat <<'EOF'
Las tres variantes que más vas a usar:

   c[$2]++                       CONTAR cuántas líneas hay de cada clave (n++ = n+1)
   t[$2] += $4                   SUMAR por clave
   if ($4 > m[$2]) m[$2] = $4    el MÁXIMO de cada clave (if de awk: el de bash, lección de scripts)

   El ranking de la lección de sort, hecho con awk:

   awk -F, 'NR > 1 { c[$2]++ } END { for (k in c) print c[k], k }' gastos.csv | sort -rn
   3 comida
   2 transporte
   …

   awk cuenta (como sort | uniq -c) y sort -rn ordena por ese número. Cambiá la clave y
   cambia la pregunta: con $1 de un log de acceso, las IPs que más pidieron.

printf: imprimir con FORMATO (sin salto de línea automático: va el \n)

   printf "%.2f\n", 10/3         →  3.33        %.2f = número con 2 decimales
   printf "%d\n", 42             →  42          %d   = entero
   printf "%-12s %8d\n", k, t[k] →  columnas alineadas: texto a la izquierda en 12
                                    lugares, número a la derecha en 8

Demo 2: printf, y el ranking.
EOF
}

TEORIA_TIT[3]="El promedio, el dato faltante y el máximo"
teoria_3() {
    cat <<'EOF'
El promedio es la suma dividida por la CANTIDAD. awk no tiene una función para eso:
sumás y contás, y dividís en END.

   awk -F, 'NR > 1 && $4 != "N/A" { s += $4; n++ } END { printf "%.2f\n", s/n }'

Dos trampas:

   1. NR NO es la cantidad de datos: también cuenta la cabecera. s/NR divide por una
      línea de más.
   2. Un dato FALTANTE no es un CERO. Para SUMAR, que N/A valga 0 no molesta (sumar 0
      no cambia nada). Para el PROMEDIO, sí: si contás la línea N/A como un gasto más,
      dividís por 8 en vez de 7, y el promedio da más bajo de lo real (11875 en vez de
      13571.43). Sin ningún error.

   Regla para cualquier cuenta: primero decidí qué hacés con los datos que faltan, y
   recién después sumá, contá o promediá.

El máximo, sin array: el patrón "guardar el mejor hasta ahora"

   awk -F, 'NR > 1 && $4+0 > max { max = $4+0; d = $3 } END { print d, max }' f

   max nace en 0. En cada línea, si este monto supera al mejor que viste, lo guardás
   (y su descripción). Al final, el que quedó es el máximo. El +0 fuerza número (la
   trampa de texto contra número de la lección de awk).

Demo 3: el promedio bien y mal, y el máximo.
EOF
}

TEORIA_TIT[4]="Errores típicos, machete y dónde leerlo"
teoria_4() {
    cat <<'EOF'
  ✘ el promedio da más bajo de lo esperado
    Contaste los N/A como si fueran 0.        → NR > 1 && $4 != "N/A" { s += $4; n++ }
  ✘ s/NR  para el promedio
    NR también cuenta la cabecera.            → contá con n++ solo los datos
  ✘ el resultado de for (k in t) sale desordenado
    El orden de un array no está garantizado. → … | sort
  ✘ c[$2] += 1  donde querías sumar el monto  → t[$2] += $4  (++ cuenta, += $4 suma)

Machete:

  awk '{t[$1] += $2} END {for (k in t) print k, t[k]}' f    total por clave
  awk '{c[$1]++} END {for (k in c) print c[k], k}' f | sort -rn   ranking
  awk '{s += $2; n++} END {printf "%.2f\n", s/n}' f        promedio con 2 decimales
  awk '$2+0 > max {max = $2+0; d = $1} END {print d}' f    el del máximo

Dónde leerlo:

  man awk      →  /Arrays     /printf     /for
  info gawk    →  "Arrays" y "Printf": el manual completo, con ejemplos

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() { printf '%s\n' "$GASTOS" > gastos.csv; }

# ── demos ───────────────────────────────────────────────────────────────────
DEMO_TIT[1]="sumar y contar por clave"
DEMO_CMD[1]=$(cat <<'EOF'
awk -F, 'NR > 1 { t[$2] += $4 } END { for (k in t) print k, t[k] }' gastos.csv
awk -F, 'NR > 1 { c[$2]++ } END { for (k in c) print k, c[k] }' gastos.csv
EOF
)
DEMO_TXT[1]="t[\$2] crea una cajita por categoría y le suma cada monto; c[\$2]++ cuenta cuántas líneas
hay de cada una. El orden de salida no está garantizado: si importa, | sort."

DEMO_TIT[2]="printf y el ranking"
DEMO_CMD[2]=$(cat <<'EOF'
awk -F, 'NR > 1 { c[$2]++ } END { for (k in c) printf "%-12s %d gastos\n", k, c[k] }' gastos.csv
awk -F, 'NR > 1 { c[$2]++ } END { for (k in c) print c[k], k }' gastos.csv | sort -rn
awk 'BEGIN { printf "%.2f\n", 10 / 3 }'
EOF
)
DEMO_TXT[2]="printf alinea: %-12s es texto a la izquierda en 12 lugares. El segundo es el ranking:
la cantidad primero, para que sort -rn ordene por ella. %.2f deja 2 decimales."

DEMO_TIT[3]="por dentro: el promedio bien y mal, y el máximo"
DEMO_CMD[3]=$(cat <<'EOF'
awk -F, '{ s += $4 } END { print "s/NR:", s / NR }' gastos.csv
awk -F, 'NR > 1 { s += $4; n++ } END { print "contando el N/A:", s / n }' gastos.csv
awk -F, 'NR > 1 && $4 != "N/A" { s += $4; n++ } END { printf "bien: %.2f\n", s / n }' gastos.csv
awk -F, 'NR > 1 && $4+0 > max { max = $4+0; d = $3 } END { print "el más caro:", d, max }' gastos.csv
EOF
)
DEMO_TXT[3]="Tres promedios del mismo archivo: dividir por NR cuenta la cabecera; contar el N/A
divide por 8; el bueno divide por los 7 datos de verdad. El último guarda el mayor que
vio: al final, max tiene el monto más alto y d su descripción."

# ── pasos ───────────────────────────────────────────────────────────────────
PASO_TXT[1]="Guardá en por-categoria.txt el total de cada categoría, una por línea: 'categoria
total'."
PASO_AYUDA[1]="Un array indexado por la categoría (\$2) que acumula \$4, y en END un for (k in t)
que imprime k y t[k]."
PASO_AYUDA2[1]="t[\$2] += \$4 usa la categoría de la línea como nombre de la cajita y le suma el
monto: si la cajita no existía, nace en 0. Al final, for (k in t) recorre todas las
cajitas; k es cada nombre y t[k] su total. Acordate de NR > 1."
PASO_SOL[1]="awk -F, 'NR > 1 { t[\$2] += \$4 } END { for (k in t) print k, t[k] }' gastos.csv > por-categoria.txt"
PASO_OK[1]="Una línea por categoría con su total: comida 48000, transporte 17000, servicios
18000 y ocio 12000.
Cada línea le sumó su monto a la cajita de su categoría. Es un GROUP BY en una línea.
El orden en que salen no está garantizado: si lo querés ordenado, agregá | sort."
verificar_1() { check_conjunto "por-categoria.txt tiene el total de cada categoría" por-categoria.txt $'comida 48000\ntransporte 17000\nservicios 18000\nocio 12000'; }

PASO_TXT[2]="Guardá en cuantos.txt cuántos gastos hay de cada categoría, una por línea: 'categoria
cantidad'."
PASO_AYUDA[2]="Igual que el paso anterior, pero la cajita no suma el monto: cuenta (++)."
PASO_AYUDA2[2]="c[\$2]++ le suma 1 a la cajita de la categoría en cada línea: al final, cada
cajita tiene cuántas líneas hubo de esa categoría. La línea N/A también cuenta: es un
gasto, aunque no tenga monto."
PASO_SOL[2]="awk -F, 'NR > 1 { c[\$2]++ } END { for (k in c) print k, c[k] }' gastos.csv > cuantos.txt"
PASO_OK[2]="comida 3, transporte 2, servicios 2 y ocio 1.
++ cuenta líneas; += \$4 suma montos. Es la misma estructura con otra operación.
Es lo que hace sort | uniq -c, pero sin ordenar antes."
verificar_2() { check_conjunto "cuantos.txt tiene la cantidad de cada categoría" cuantos.txt $'comida 3\ntransporte 2\nservicios 2\nocio 1'; }

_top() { awk -F, 'NR > 1 { c[$2]++ } END { for (k in c) print c[k], k }' gastos.csv | sort -rn | head -n 1; }
PASO_TIPO[3]=respuesta
PASO_TXT[3]="¿Qué categoría tiene MÁS gastos? Armalo como un ranking (awk para contar, sort para
ordenar)."
PASO_RESP[3]='comida|@_top'
PASO_AYUDA[3]="Imprimí primero la cantidad y después la clave, así sort -rn ordena por el número."
PASO_AYUDA2[3]="print c[k], k pone el número adelante: '3 comida'. sort -rn ordena por ese número de
mayor a menor (lección de sort), y head -n 1 se queda con el primero."
PASO_SOL[3]="awk -F, 'NR > 1 { c[\$2]++ } END { for (k in c) print c[k], k }' gastos.csv | sort -rn | head -n 1"
PASO_OK[3]="comida, con 3. awk contó y sort -rn ordenó por la cantidad.
Con la clave al revés (print k, c[k]) sort -rn no habría servido: ordena por lo que
está al PRINCIPIO de la línea."

PASO_TIPO[4]=respuesta
PASO_TXT[4]="El error típico. ¿Qué número da  awk -F, '{ s += \$4 } END { print s / NR }' gastos.csv ?"
PASO_RESP[4]='10555.6'
PASO_AYUDA[4]="Corrélo. Después pensá cuántas líneas cuenta NR."
PASO_AYUDA2[4]="NR, en END, es el número de la última línea: 9, porque cuenta también la cabecera.
Y la suma incluye 0 por la cabecera y 0 por el N/A. 95000 dividido 9."
PASO_SOL[4]="awk -F, '{ s += \$4 } END { print s / NR }' gastos.csv"
PASO_OK[4]="10555.6: 95000 dividido 9, porque NR contó la cabecera y la línea N/A.
El promedio de verdad es 13571.43 (95000 entre 7 gastos con monto). Ningún error: el
número 'parece' razonable. El paso siguiente lo hace bien."

PASO_TXT[5]="Escribí en promedio.txt solo el monto PROMEDIO, con 2 decimales (ej.: 1234.50). Los
N/A no cuentan: ni suman ni cuentan como gasto."
PASO_AYUDA[5]="Además de sumar, contá cuántos gastos válidos hay (n++), saltando la cabecera y
los N/A. En END: printf \"%.2f\\n\", s / n."
PASO_AYUDA2[5]="Si la línea N/A entra en la cuenta, dividís por un gasto que no existe. Por eso la
condición tiene que dejarla afuera: \$4 != \"N/A\". En cada línea válida, s += \$4 y n++.
En END, printf con %.2f para los dos decimales (printf no agrega el salto: va \\n)."
PASO_SOL[5]="awk -F, 'NR > 1 && \$4 != \"N/A\" { s += \$4; n++ } END { printf \"%.2f\\n\", s / n }' gastos.csv > promedio.txt"
PASO_OK[5]="13571.43: 95000 dividido 7 gastos válidos.
Si contabas la línea N/A, dividías por 8 y daba 11875.00: más bajo de lo real.
Un dato FALTANTE no es un CERO. Para sumar da igual; para contar y promediar, no."
verificar_5() { check_numero "promedio.txt tiene el promedio con 2 decimales" promedio.txt 13571.43; }

PASO_TIPO[6]=respuesta
PASO_TXT[6]="¿Cuál es la descripción del gasto más caro?"
PASO_RESP[6]='supermercado'
PASO_AYUDA[6]="El patrón 'guardar el mejor hasta ahora':  \$4+0 > max { max = \$4+0; d = \$3 }  y en
END imprimir d."
PASO_AYUDA2[6]="max nace en 0. En cada línea, si el monto supera a max, lo guardás en max y su
descripción en d. Cuando termina el archivo, d tiene la del más grande. El +0 evita que
la cabecera o el N/A ganen comparando como texto."
PASO_SOL[6]="awk -F, 'NR > 1 && \$4+0 > max { max = \$4+0; d = \$3 } END { print d }' gastos.csv"
PASO_OK[6]="supermercado, con 25000. awk fue guardando el mayor que había visto.
El patrón sirve para el proceso que más memoria usa, el archivo más grande, el usuario
con más accesos… Sin el +0, la cabecera 'monto' ganaba como texto."

cierre() {
    cat <<'EOF'
  1. ¿Cómo funciona t[$2] += $4? ¿Qué guarda t al final?
  2. ¿Por qué s/NR da mal el promedio en un archivo con cabecera?
  3. ¿Por qué un dato faltante no es un cero? ¿Cuándo importa y cuándo no?
  4. ¿Por qué el ranking imprime la cantidad ANTES de la clave?
EOF
}
