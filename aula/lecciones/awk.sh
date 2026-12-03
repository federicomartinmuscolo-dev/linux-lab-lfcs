# Lección del Aula · awk, parte 1 de 3: el programa y los campos (sin desafío propio: lo desbloquea
# awk-filtros). Versión 4 (cápsula). Parte 2: condiciones y la trampa del texto (awk-filtros).
# Parte 3: arrays, promedio y máximo (awk-cuentas).
LECCION_ID=awk
LECCION_VERSION=4
LECCION_TITULO="awk 1/3: un programa por línea, y los campos"
LECCION_ATOMO=
LECCION_MINUTOS=25
LECCION_COMANDOS="awk"
LECCION_APRENDES='awk es un lenguaje: CONDICIÓN { ACCIÓN }, una vez por línea; BEGIN y END; los campos $1 $NF, NF y NR; -F para el separador; sumar: s += $4 y END { print s }'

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

TEORIA_TIT[2]="Campos: cómo corta awk cada línea"
teoria_2() {
    cat <<'EOF'
Antes de correr tu programa, awk corta cada línea en campos. El separador decide cómo:

Por defecto (sin -F): los ESPACIOS, pero con una regla inteligente

   una racha de espacios o tabs cuenta como UN separador, y los espacios del
   principio y del final no cuentan.

   "  1   ana     cordoba"     $1 = 1   $2 = ana   $3 = cordoba    NF = 3

   Es justo lo que cut NO hace (lección de cut y tr): daba campos vacíos con varios
   espacios seguidos. Para columnas alineadas con espacios (como la de ls -l), awk es la
   herramienta natural:   ls -l | awk '{ print $5, $9 }'   tamaño y nombre

Con -F: el separador que vos digas

   awk -F, '…'        coma (CSV)          awk -F: '…'     dos puntos (/etc/passwd)
   awk -F'\t' '…'     tabulación

Las variables de los campos:

   $0         la línea entera
   $1 $2 …    cada campo                 $NF        el ÚLTIMO campo
   NF         CUÁNTOS campos tiene       $(NF-1)    el anteúltimo
   NR         el número de línea (cuenta desde 1, la cabecera es la 1)

   Ojo con la diferencia:  NF es un número (4) · $NF es el CONTENIDO del campo 4.

print y cómo se juntan los campos:

   print $3, $4      con coma: los separa con un espacio
   print $3 $4       sin coma: los PEGA (supermercado25000)
   print $3 " $" $4  texto entre comillas dobles para agregar lo que quieras

Y algo que cut no puede: REORDENAR columnas.

   awk -F: '{ print $6, $1 }' /etc/passwd       home primero, después el usuario

Demos 1 a 4: los campos, el ciclo, las comillas y el reordenamiento.
EOF
}

TEORIA_TIT[1]="El modelo: un programa chiquito que corre una vez por línea"
teoria_1() {
    cat <<'EOF'
awk no es un comando con opciones: es un LENGUAJE chiquito, hecho para texto en
columnas. Lo que escribís entre las comillas es un programa, con esta forma:

      CONDICIÓN { ACCIÓN }

y awk lo corre con un ciclo fijo, parecido al de sed (lección de sed):

      BEGIN { … }          ← una vez, ANTES de leer nada
   ┌─► lee la línea siguiente, la corta en campos ($1, $2…) y suma 1 a NR
   │   si la CONDICIÓN se cumple, corre la ACCIÓN
   └── (y vuelve, hasta que no haya más líneas)
      END { … }            ← una vez, DESPUÉS de la última línea

   awk '{ print $1 }' f        sin condición: la acción corre en TODAS las líneas
   awk 'END { print NR }' f    solo al final: NR quedó en el número de la última
                               línea, o sea, cuántas líneas hay (como wc -l)

Las variables "viven" a lo largo de todo el ciclo. Eso es lo que permite sumar:

   awk -F, 'NR > 1 { s += $4 } END { print s }' gastos.csv
           └─ en cada línea menos la 1, agregá el monto a s ─┘ └ al final, mostrala ┘

   s no hace falta crearla: en awk toda variable nace valiendo 0 (o texto vacío).

Es una serie de tres partes chicas: los campos (hoy), las condiciones (parte 2) y las
cuentas con arrays (parte 3).
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ awk "{print $1}" f   y salen las líneas enteras
    Con comillas dobles, BASH reemplaza el $1 antes de que awk lo vea (el $1 de bash,
    casi siempre vacío): awk recibe {print } e imprime todo.   → comillas SIMPLES (demo 3)
  ✘ awk '{print $1}' datos.csv   y sale la línea entera
    Sin -F, awk corta por espacios.                → awk -F, '{print $1}' datos.csv
  ✘ print $3 $4   y salen pegados                  → print $3, $4
  ✘ confundir NF con $NF                           → NF cuántos · $NF el último

Machete:

  awk '{print $1}' f    campo 1 (espacios)    awk -F, '{print $2}' f   campo 2 de un CSV
  awk '{print $NF}' f   el último campo       awk '{print NF}' f       cuántos
  awk 'NR == 5' f       la línea 5            awk '{print $2, $1}' f   reordenar
  awk '{s += $2} END {print s}' f             sumar una columna

Dónde leerlo:

  man awk      →  /-F      /NR      /NF      /BEGIN

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() { printf '%s\n' "$GASTOS" > gastos.csv; }

# ── demos ───────────────────────────────────────────────────────────────────
DEMO_TIT[1]="campos"
DEMO_CMD[1]=$(cat <<'EOF'
echo "  uno   dos tres" | awk '{print $2}'
awk -F, '{print $3}' gastos.csv | head -n 3
awk -F, '{print NF, $NF}' gastos.csv | head -n 3
EOF
)
DEMO_TXT[1]="Sin -F, los espacios repetidos (y los del principio) cuentan como un solo
separador: \$2 es 'dos'. Con -F, cada coma corta. NF es cuántos campos hay (4) y \$NF
el contenido del último."

DEMO_TIT[2]="por dentro: el ciclo de awk"
DEMO_CMD[2]=$(cat <<'EOF'
awk -F, 'BEGIN { print "antes de leer" } NR <= 3 { print NR ": " $3 } END { print "después; líneas:", NR }' gastos.csv
EOF
)
DEMO_TXT[2]="BEGIN corrió una vez antes de leer nada. El bloque del medio, en cada línea donde su
condición se cumplía (las 3 primeras). END, una vez al final: ahí NR quedó en el
número de la última línea, o sea, cuántas hay."

DEMO_TIT[3]="por dentro: comillas dobles y el \$1 de bash"
DEMO_CMD[3]=$(cat <<'EOF'
echo awk "{print $1}" gastos.csv
awk "{print $1}" gastos.csv | head -n 2
awk -F, '{print $1}' gastos.csv | head -n 2
EOF
)
DEMO_TXT[3]="El echo muestra lo que awk RECIBE: bash reemplazó \$1 por nada (no hay un primer
argumento), y el programa quedó '{print }': imprime las líneas enteras, sin ningún
error. Con comillas simples, el \$1 le llega intacto a awk."

DEMO_TIT[4]="reordenar columnas (lo que cut no puede)"
DEMO_CMD[4]=$(cat <<'EOF'
awk -F, 'NR > 1 { print $4, $3 }' gastos.csv | head -n 3
awk -F, -v OFS=' | ' 'NR > 1 { print $2, $3 }' gastos.csv | head -n 3
awk -F, 'NR > 1 { print $3 $4 }' gastos.csv | head -n 2
EOF
)
DEMO_TXT[4]="awk imprime los campos en el orden que le pidas: monto antes que descripción. OFS
cambia lo que pone la coma del print. Sin coma, los campos salen pegados."

# ── pasos ───────────────────────────────────────────────────────────────────
PASO_TIPO[1]=uso
PASO_TXT[1]="Mostrá con awk solo la columna descripcion (la 3) de gastos.csv."
PASO_USO[1]='awk .*\$3'
PASO_AYUDA[1]="El separador es la coma: -F, . La acción es imprimir el campo 3."
PASO_AYUDA2[1]="awk corta cada línea en campos usando el separador de -F, y los numera \$1, \$2…
Un programa sin condición corre en todas las líneas. La acción print \$3 imprime el
tercer pedazo. El programa, entre comillas simples para que bash no toque el \$3.
La forma:  awk -F_ '{print \$_}' gastos.csv"
PASO_SOL[1]="awk -F, '{print \$3}' gastos.csv"
PASO_OK[1]="La columna 3 de cada línea. awk cortó cada línea en las comas y vos imprimiste el
tercer pedazo.
Fijate que también salió 'descripcion', la palabra de la cabecera: el programa corrió
en TODAS las líneas, la 1 incluida. Eso se arregla con la condición NR > 1.
Si ponías el programa entre comillas dobles, bash se comía el \$3 y salían las líneas
enteras (demo 3)."

PASO_TIPO[2]=respuesta
PASO_TXT[2]="¿Cuántos campos tiene cada línea de gastos.csv?"
PASO_RESP[2]='4|cuatro'
PASO_AYUDA[2]="Hay una variable de awk que dice cuántos campos tiene la línea actual."
PASO_AYUDA2[2]="Cada vez que awk corta una línea, anota en NF cuántos pedazos le quedaron. NF es
un número; \$NF (con \$) sería el contenido del último pedazo. Con print NF ves el
número de cada línea."
PASO_SOL[2]="awk -F, '{print NF}' gastos.csv | head -n 1"
PASO_OK[2]="4: awk cortó cada línea en 4 pedazos.
NF es el número de campos; \$NF es el valor del último (el monto). Y \$(NF-1), el
anteúltimo.
NF sirve para detectar líneas rotas: awk -F, 'NF != 4' gastos.csv te mostraría las
que no tienen 4 campos."

PASO_TIPO[3]=respuesta
PASO_TXT[3]="¿Qué descripción tiene la línea 5 del archivo (contando la cabecera como línea
1)?"
PASO_RESP[3]='internet'
PASO_AYUDA[3]="Una condición con la variable del número de línea, y la acción de imprimir el
campo 3."
PASO_AYUDA2[3]="awk lleva la cuenta de las líneas en NR: vale 1 en la primera, 2 en la segunda…
Una condición NR == 5 se cumple en una sola línea, y ahí corre la acción. Ojo: == es
comparar; con un solo = estarías asignando."
PASO_SOL[3]="awk -F, 'NR == 5 {print \$3}' gastos.csv"
PASO_OK[3]="internet. La condición NR == 5 se cumplió solo en la quinta línea, y ahí corrió el
print.
NR == 5 es el 'dame la línea 5' de awk. Con rangos: NR >= 2 && NR <= 4.
Y NR > 1 es la condición que vas a escribir en casi todo CSV: todas menos la
cabecera."

PASO_TXT[4]="Escribí en total.txt solo la suma de todos los montos (los N/A no suman)."
PASO_AYUDA[4]="Acumulá \$4 en una variable para cada línea que no sea la cabecera, y en END
imprimila."
PASO_AYUDA2[4]="Las variables de awk viven durante todo el ciclo y nacen valiendo 0. En cada línea
(menos la cabecera) le sumás el monto a una variable: s += \$4. Cuando ya no hay más
líneas corre el bloque END, una sola vez: ahí s tiene el total, y lo imprimís."
PASO_SOL[4]="awk -F, 'NR > 1 { s += \$4 } END { print s }' gastos.csv > total.txt"
PASO_OK[4]="95000. El bloque del medio sumó cada monto en s, y END la imprimió una vez al final.
'N/A' sumado como número vale 0, así que la suma da bien de casualidad.
Sin NR > 1 también daba bien ('monto' también vale 0), pero no te acostumbres: el
promedio y los filtros no van a tener tanta suerte."
verificar_4() { check_numero "total.txt tiene la suma" total.txt 95000; }

cierre() {
    cat <<'EOF'
  1. ¿Qué forma tiene un programa de awk? ¿Cuándo corren BEGIN y END?
  2. ¿Qué diferencia hay entre NF y $NF? ¿Y entre NR y NF?
  3. ¿Por qué el programa de awk va entre comillas simples?
EOF
}
