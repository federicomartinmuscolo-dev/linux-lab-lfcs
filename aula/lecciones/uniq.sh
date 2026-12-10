# Lección del Aula · sort, parte 3 de 3: uniq y el ranking (desbloquea el átomo "sort-uniq")
# Versión 4 (cápsula). Cierra la serie sort → sort-columnas → uniq.
LECCION_ID=uniq
LECCION_VERSION=4
LECCION_TITULO="sort 3/3: uniq, contar y el ranking"
LECCION_ATOMO=sort-uniq
LECCION_MINUTOS=25
LECCION_COMANDOS="uniq"
LECCION_APRENDES="uniq solo compara con la línea anterior; por eso va después de sort; uniq -c cuenta, -d repetidas, -u únicas; el ranking: sort | uniq -c | sort -rn | head"

# quien MÁS vende (dani) va último en el abecedario: así un ranking sin el segundo sort no aprueba de casualidad
VENTAS='fecha,vendedor,producto,cantidad,monto
2026-11-01,dani,teclado,1,15000
2026-11-01,beto,mouse,2,8000
2026-11-02,dani,monitor,1,250000
2026-11-02,carla,teclado,1,15000
2026-11-03,dani,mouse,1,4000
2026-11-03,beto,monitor,1,240000
2026-11-04,ana,cable,3,3000
2026-11-04,dani,cable,1,1000
2026-11-05,beto,teclado,1,16000
2026-11-05,carla,mouse,1,4500'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[2]="uniq y el ranking: la receta más usada de la terminal"
teoria_2() {
    cat <<'EOF'
Las opciones de uniq (siempre sobre una entrada YA ordenada):

   uniq           una copia de cada línea (lo mismo que sort -u)
   uniq -c        antepone CUÁNTAS veces aparecía:      3 ana
   uniq -d        solo las que estaban repetidas (una copia de cada una)
   uniq -u        solo las que aparecían UNA vez
   uniq -i        ignora mayúsculas al comparar

El ranking: "¿quién aparece más?" (tail -n +2 saltea la cabecera: lección de ver
archivos; cut -d, -f2 se queda con la columna 2, cortando en las comas)

   cut -d, -f2 ventas.csv | tail -n +2 | sort | uniq -c | sort -rn | head -n 3

Leelo como una cadena de montaje, mirando qué pasa en cada estación:

   cut -d, -f2        vendedor dani beto dani carla dani beto ana dani beto carla
   tail -n +2         dani beto dani carla dani beto ana dani beto carla
                      (sin la cabecera)
   sort               ana beto beto beto carla carla dani dani dani dani
                      (las iguales, juntas: ahora uniq puede trabajar)
   uniq -c            1 ana · 3 beto · 2 carla · 4 dani
                      (cada cantidad con su nombre, pero en orden ALFABÉTICO)
   sort -rn           igual, ordenado por esa cantidad, de mayor a menor
                      (-n lee el número del principio: el que puso uniq -c)
   head -n 3          4 dani · 3 beto · 2 carla

   Cambiá la columna y la pregunta cambia: -f3 son los productos más vendidos, la
   columna 1 de un log de acceso son las IPs que más pidieron. La receta es la misma.

Si te trabás armando un ranking, construilo de a una estación: agregá un comando,
mirá la salida, agregá el siguiente. Así ves dónde se rompe. Demo 4.
EOF
}

TEORIA_TIT[1]="El modelo: uniq lee de a una y solo se acuerda de la ANTERIOR"
teoria_1() {
    cat <<'EOF'
Repaso: sort lee todo y ordena (parte 1), también por columnas (parte 2). uniq trabaja
muy distinto: no ordena nada ni guarda una lista. Para cada línea se pregunta una sola
cosa: "¿es igual a la que acabo de ver?". Si sí, no la imprime (o la cuenta).

        entrada        uniq piensa                      salida
        ana            (primera)                        ana
        beto           ¿igual a ana? no                 beto
        ana            ¿igual a beto? no                ana     ← ¡otra vez!
        ana            ¿igual a ana? sí → la salteo

   ana salió DOS veces, porque sus repeticiones no estaban juntas. uniq no "sabe"
   que ya la vio antes: solo compara con la vecina de arriba.

Por eso uniq casi siempre va DESPUÉS de sort: sort deja las iguales una al lado de
la otra, y recién ahí uniq las puede juntar.

        sort  →  ana ana ana beto   →  uniq  →  ana beto

sort -u hace las dos cosas de una. uniq vale la pena cuando querés lo que sort -u no
hace: CONTAR (-c) o separar las repetidas de las únicas (-d, -u).

Demos 1 y 2: uniq solo ve vecinos, y sus opciones.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ uniq archivo  sin ordenar
    uniq solo compara con la línea anterior: las repetidas separadas no las ve.
    → sort archivo | uniq   (o sort -u)
  ✘ uniq -c sin sort
    No cuenta cuántas veces aparece cada una: cuenta RACHAS de iguales seguidas (demo 3).
  ✘ el ranking sin el segundo sort
    uniq -c deja los conteos en el orden de los nombres: head te da los primeros del
    abecedario, no los que más aparecen, y sin error.    → … | uniq -c | sort -rn

Machete:

  sort | uniq          una copia de cada una (= sort -u)
  sort | uniq -c       contar cada valor
  uniq -d · uniq -u    solo las repetidas · solo las únicas
  … | sort | uniq -c | sort -rn | head    EL RANKING

Dónde leerlo:

  man uniq  →  /-c     /-d     /-u     (y el aviso: compara líneas ADYACENTES)

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    printf '%s\n' "$VENTAS" > ventas.csv
    printf '%s\n' 9 100 25 3 1000 42 > numeros.txt
    printf '%s\n' ana@x.com beto@x.com ana@x.com ana@x.com carla@x.com beto@x.com dani@x.com > suscriptos.txt
}

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="uniq solo ve vecinos"
DEMO_CMD[1]='uniq suscriptos.txt
sort suscriptos.txt | uniq
sort -u suscriptos.txt'
DEMO_TXT[1]="Sin sort, ana y beto aparecen dos veces: sus repeticiones no estaban juntas y uniq
solo compara con la línea anterior. Con sort antes, quedan juntas y uniq las colapsa.
sort -u hace lo mismo en un solo comando."

DEMO_TIT[2]="contar y quedarse con los repetidos"
DEMO_CMD[2]='sort suscriptos.txt | uniq -c
sort suscriptos.txt | uniq -d
sort suscriptos.txt | uniq -u'
DEMO_TXT[2]="-c antepone la cantidad; -d muestra cada repetida una sola vez; -u solo las que
aparecían una vez. Las tres necesitan el sort antes."

DEMO_TIT[4]="el ranking, estación por estación"
DEMO_CMD[4]='cut -d, -f2 ventas.csv | head -n 4
cut -d, -f2 ventas.csv | tail -n +2 | sort | head -n 5
cut -d, -f2 ventas.csv | tail -n +2 | sort | uniq -c
cut -d, -f2 ventas.csv | tail -n +2 | sort | uniq -c | sort -rn | head -n 3'
DEMO_TXT[4]="Cada línea agrega una estación a la cadena. Primero la columna sola (con la
cabecera). Después sin cabecera y ordenada: las iguales quedan juntas. Después uniq -c
las cuenta. Al final sort -rn ordena por ese número y head se queda con el top 3. Así
se arma (y se depura) cualquier ranking."

DEMO_TIT[3]="por dentro: uniq -c sin sort cuenta rachas"
DEMO_CMD[3]="printf 'ana\nbeto\nana\nana\n' | uniq -c
printf 'ana\nbeto\nana\nana\n' | sort | uniq -c"
DEMO_TXT[3]="Sin sort, uniq -c no cuenta cuántas veces aparece ana: cuenta cada RACHA de líneas
iguales seguidas (1 ana, después 1 beto, después 2 ana). Con sort, todas las ana
forman una sola racha: 3."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TXT[2]="Guardá en productos.txt los productos DISTINTOS de ventas.csv (columna 3), uno por
línea, sin repetir y sin la palabra de la cabecera."
PASO_AYUDA[2]="cut -d, -f3 saca la columna; tail -n +2, la cabecera; sort -u ordena y saca
repetidos."
PASO_AYUDA2[2]="Es una cadena de tres estaciones: cut se queda con la columna 3 de cada línea
(cortando en las comas), tail le saca la primera ('producto'), y sort -u las ordena
para que las iguales queden juntas y deja una copia de cada una."
PASO_SOL[2]='cut -d, -f3 ventas.csv | tail -n +2 | sort -u > productos.txt'
PASO_OK[2]="cable, monitor, mouse y teclado: cuatro productos distintos.
sort -u es lo mismo que sort | uniq: ordena, y después deja una copia de cada línea.
Funciona porque al ordenar las repetidas quedan juntas.
El orden de las estaciones importa poco acá, pero el tail tiene que ir antes del sort:
si no, 'producto' se mezcla con los demás y ya no es la primera línea."
verificar_2() {
    check_conjunto "productos.txt tiene los 4 productos" productos.txt $'teclado\nmouse\nmonitor\ncable'
    check_eq "sin repetir" 4 "$(grep -c . productos.txt 2>/dev/null)"
}

PASO_TIPO[1]=respuesta
PASO_TXT[1]="¿Cuántas líneas devuelve  uniq suscriptos.txt  (sin sort)?"
PASO_RESP[1]='6'
PASO_AYUDA[1]="Corrélo y contá, o pasalo por wc -l. Después compará con  sort suscriptos.txt |
uniq ."
PASO_AYUDA2[1]="uniq lee de a una línea y la compara SOLO con la anterior. Mirá el orden de
suscriptos.txt: ana, beto, ana, ana, carla, beto, dani. ¿Cuántas veces cambia la
línea respecto de la de arriba? Cada cambio es una línea en la salida."
PASO_SOL[1]='uniq suscriptos.txt | wc -l'
PASO_OK[1]="6 en vez de 4 direcciones distintas. uniq solo juntó las dos ana que estaban
seguidas; la ana del principio y las dos beto quedaron separadas.
uniq no recuerda lo que vio antes: compara con la vecina de arriba y nada más.
Sin sort antes, uniq 'miente' sin dar ningún error. Es la trampa del desafío."

PASO_TXT[3]="Guardá en repetidos.txt las direcciones de suscriptos.txt que aparecen MÁS DE UNA
VEZ (cada una, una sola vez)."
PASO_AYUDA[3]="sort para juntarlas y una opción de uniq que deja solo las repetidas."
PASO_AYUDA2[3]="Después de sort, todas las copias de una dirección quedan seguidas. uniq tiene
una opción que, de cada grupo de líneas iguales seguidas, imprime una sola copia, y
SOLO si el grupo tenía más de una línea (las 'duplicadas'). Buscala en man uniq."
PASO_SOL[3]='sort suscriptos.txt | uniq -d > repetidos.txt'
PASO_OK[3]="ana y beto, una vez cada una. uniq -d imprime una copia de cada grupo que tenía
repetidas.
Su opuesto es uniq -u: solo las que aparecían una sola vez (carla y dani).
Sin el sort, uniq -d no habría encontrado a beto (sus dos copias estaban separadas)."
verificar_3() {
    check_conjunto "repetidos.txt tiene las direcciones repetidas" repetidos.txt $'ana@x.com\nbeto@x.com'
    check_eq "cada una una sola vez" 2 "$(grep -c . repetidos.txt 2>/dev/null)"
}

PASO_TXT[4]="Guardá en top.txt los 3 vendedores con MÁS ventas (cantidad de líneas), de mayor a
menor, cada línea con la cantidad y el nombre (por ejemplo: 12 pedro)."
PASO_AYUDA[4]="Es el ranking de la teoría con la columna del vendedor (2): cut, saltear
cabecera, sort, uniq -c, sort -rn y head -n 3."
PASO_AYUDA2[4]="Armalo de a una estación, mirando la salida cada vez (demo 4): la columna 2, sin
cabecera, ordenada (para que uniq pueda contar), contada con uniq -c (queda 'N
nombre'), ordenada otra vez pero por ese número y de mayor a menor (-rn), y las 3
primeras."
PASO_SOL[4]='cut -d, -f2 ventas.csv | tail -n +2 | sort | uniq -c | sort -rn | head -n 3 > top.txt'
PASO_OK[4]="4 dani, 3 beto y 2 carla: seis comandos chicos, una respuesta.
Hay DOS sort con trabajos distintos: el primero junta los nombres iguales para que
uniq -c los pueda contar; el segundo ordena por la cantidad que puso uniq -c.
Sin el segundo, head se quedaba con los tres primeros del abecedario (1 ana, 3 beto y
2 carla), y dani, que es quien más vendió, no aparecía.
Este patrón sirve para IPs de un log, usuarios, errores, lo que sea: cambia la columna
y la receta es la misma."
verificar_4() {
    [ -f top.txt ] || { fail "existe top.txt" "un archivo" "no existe"; return; }
    check_eq "top.txt tiene el top 3 con cantidad y nombre" "4 dani|3 beto|2 carla" "$(sed -e 's/^[[:space:]]*//' -e 's/[[:space:]][[:space:]]*/ /g' top.txt | paste -sd'|')"
}

cierre() {
    cat <<'EOF'
  1. ¿Por qué uniq casi siempre va después de sort? ¿Qué compara uniq exactamente?
  2. ¿Qué hacen uniq -c, -d y -u?
  3. Escribí de memoria el ranking: las 5 IPs que más aparecen en la columna 1 de un
     log. ¿Para qué sirve cada uno de los dos sort?
EOF
}
