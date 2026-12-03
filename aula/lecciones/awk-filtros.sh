# Lección del Aula · awk, parte 2 de 3: condiciones, -v y texto contra número (desbloquea el átomo
# "awk-campos"). Versión 4 (cápsula). Parte 1: los campos (awk). Parte 3: awk-cuentas.
LECCION_ID=awk-filtros
LECCION_VERSION=4
LECCION_TITULO="awk 2/3: condiciones, -v y la trampa del texto contra número"
LECCION_ATOMO=awk-campos
LECCION_MINUTOS=25
LECCION_COMANDOS="awk gawk"
LECCION_APRENDES='condiciones: == != > ~ y && ||; NR > 1 saltea la cabecera; -v pasa una variable desde el shell; lo que no parece número se compara como texto: N/A > 12000; $4+0 fuerza número'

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

TEORIA_TIT[1]="El modelo: la CONDICIÓN decide en qué líneas corre la ACCIÓN"
teoria_1() {
    cat <<'EOF'
Repaso de la parte 1: un programa de awk es CONDICIÓN { ACCIÓN }. Hoy, las condiciones.

   comparar         $4 > 12000     $2 == "comida"     $2 != "ocio"     NR == 5
                    (== es comparar; un solo = es asignar: cuidado)
   por regex        $0 ~ /ERROR/   (o solo /ERROR/: como grep)
                    $2 ~ /^tra/    el campo 2 empieza con "tra"
                    $3 !~ /x/      el campo 3 NO tiene x
   combinar         &&  (y)        ||  (o)        !  (no)
                    NR > 1 && $2 == "comida"
   rangos           NR >= 2 && NR <= 4             de la línea 2 a la 4

   La condición más usada con CSV:  NR > 1  ("todas menos la cabecera").

ACCIONES (lo que va entre llaves; varias, separadas con ;)

   print $1, $3               imprimir
   s += $4                    acumular (s = s + $4)
   n++                        contar (n = n + 1)

Pasar valores desde el shell: -v

   awk -v umbral=10000 '$4 > umbral' f
   Adentro del programa, umbral es una variable de awk (SIN $: $umbral sería "el campo
   número umbral"). Con una variable del shell:  awk -v u="$LIMITE" …
   ¿Por qué no meter $LIMITE adentro del programa? Porque el programa va entre
   comillas simples, y ahí bash no reemplaza nada. -v es el puente limpio.

Demos 1 y 2: condiciones, y sumar con END.
EOF
}

TEORIA_TIT[2]="Texto contra número: cómo decide awk (y la trampa del N/A)"
teoria_2() {
    cat <<'EOF'
Esta es la trampa principal de awk, y del desafío. Mirá:

   $ awk -F, '$4 > 12000 { print $3, $4 }' gastos.csv
   descripcion monto          ← ¿la cabecera?
   supermercado 25000
   internet 18000
   luz N/A                    ← ¿N/A es mayor que 12000?
   restaurante 15000

¿Por qué se colaron dos líneas que no son montos? Porque awk tiene DOS formas de
comparar, y elige una según cómo se vean los dos valores:

   · si los dos "parecen números" → compara como NÚMEROS       9 < 10
   · si alguno NO parece número   → compara como TEXTO, carácter por carácter,
                                    como sort sin -n (lección de sort)

   "N/A" no parece un número, así que awk compara "N/A" con "12000" como texto: el
   primer carácter de cada uno, 'N' contra '1'. En la tabla de caracteres las letras
   van después de los dígitos: 'N' > '1', y la comparación da VERDADERO.
   Lo mismo con la cabecera: "monto" > "12000" porque 'm' > '1'.

   $ echo "N/A 12000" | awk '{ print ($1 > $2) }'      →  1   (verdadero, como texto)
   $ echo "9 10"      | awk '{ print ($1 > $2) }'      →  0   (falso, como números)
   $ awk 'BEGIN { print ("9" > "10") }'                →  1   ("9" y "10" escritos
                                                               entre comillas en el
                                                               programa son TEXTO)

Las tres soluciones, de la más rápida a la más correcta:

   1. saltear la cabecera:     NR > 1 && …
   2. forzar número:           $4+0 > 12000
      Sumarle 0 obliga a awk a convertirlo en número. Lo que no es número vale 0:
      "N/A"+0 es 0, y 0 > 12000 es falso. ✔ para filtrar.
   3. excluir lo que no es dato:   $4 != "N/A"   o   $4 ~ /^[0-9]+$/

   (Para SUMAR, que N/A valga 0 no molesta. Para promediar, sí: lección de awk con
   cuentas.)

Demos 3 y 4: la trampa con este archivo y la regla de comparación, por dentro.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ awk -F, '$4 > 12000'   y se cuelan la cabecera y el N/A
    Compara como texto lo que no parece número.    → NR > 1 && $4+0 > 12000
  ✘ awk '$2 = "comida"'   y todas pasan a ser "comida"
    Un solo = es ASIGNAR.                          → ==
  ✘ awk -v u=10 '$4 > $u'
    $u es "el campo número u".                     → la variable es u, sin $

Machete:

  awk 'NR > 1' f        sin cabecera          awk '$3 > 100' f         filtrar
  awk '$2 == "x"' f     igual a un texto      awk '/ERROR/' f          como grep
  awk '$2 ~ /^tra/' f   el campo 2 empieza con tra
  awk -v x=5 '$2 > x' f   una variable desde el shell      $4+0   forzar número

Dónde leerlo:

  man awk      →  /-v
  info gawk    →  el manual completo (gawk es el awk de GNU, el que corre en Ubuntu).
                  Buscá "Comparison Operators": texto contra número.

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() { printf '%s\n' "$GASTOS" > gastos.csv; }

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="condiciones"
DEMO_CMD[1]=$(cat <<'EOF'
awk -F, 'NR == 1' gastos.csv
awk -F, 'NR > 1 && $2 == "comida"' gastos.csv
awk -F, '$2 ~ /^s/ { print $2, $3 }' gastos.csv
EOF
)
DEMO_TXT[1]="Una condición sola imprime las líneas que la cumplen. && combina dos condiciones. ~
compara un campo con una regex: categorías que empiezan con s."

DEMO_TIT[2]="sumar con END"
DEMO_CMD[2]=$(cat <<'EOF'
awk -F, 'NR > 1 { s += $4 } END { print "total:", s }' gastos.csv
awk -F, 'NR > 1 { s += $4; print $4, "→ acumulado", s }' gastos.csv
EOF
)
DEMO_TXT[2]="El bloque del medio corre en cada línea; END, una vez al final, con la suma lista. El
segundo muestra cómo crece s línea por línea. Fijate que N/A sumó 0."

DEMO_TIT[3]="la trampa de texto contra número"
DEMO_CMD[3]=$(cat <<'EOF'
awk -F, '$4 > 12000 { print $3, $4 }' gastos.csv
awk -F, 'NR > 1 && $4+0 > 12000 { print $3, $4 }' gastos.csv
EOF
)
DEMO_TXT[3]="El primero coló la cabecera y la línea N/A: los comparó con 12000 como TEXTO, y 'm' y
'N' van después de '1'. Con NR > 1 y \$4+0 (forzar número) queda bien."

DEMO_TIT[4]="por dentro: cuándo compara como número y cuándo como texto"
DEMO_CMD[4]=$(cat <<'EOF'
echo "N/A 12000" | awk '{ print ($1 > $2) }'
echo "9 10" | awk '{ print ($1 > $2) }'
awk 'BEGIN { print ("9" > "10") }'
echo "N/A" | awk '{ print $1 + 0 }'
EOF
)
DEMO_TXT[4]="1 es verdadero, 0 falso. 'N/A' no parece número: comparado como texto, 'N' > '1'.
'9' y '10' leídos de la entrada parecen números: 9 < 10. Pero escritos entre comillas
en el programa son texto, y como texto '9' > '1'. Sumarle 0 fuerza número: 'N/A'
vale 0."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TIPO[2]=respuesta
PASO_TXT[2]="El error típico. Corré este filtro, que busca los gastos de más de 12000:
    awk -F, '\$4 > 12000 { print \$3 }' gastos.csv
¿Cuántas líneas imprime? (Gastos de verdad de más de 12000 hay 3.)"
PASO_RESP[2]='5|cinco'
PASO_AYUDA[2]="Corrélo con | wc -l, y después mirá qué líneas son las que sobran."
PASO_AYUDA2[2]="awk compara como número solo si los dos valores parecen números. La cabecera
dice 'monto' y una línea dice 'N/A': no parecen números, así que awk los compara con
12000 como TEXTO, carácter por carácter. ¿Qué va primero en la tabla de caracteres,
'm' y 'N', o '1'?"
PASO_SOL[2]="awk -F, '\$4 > 12000 { print \$3 }' gastos.csv | wc -l"
PASO_OK[2]="5: se colaron 'descripcion' (la cabecera) y 'luz' (la del N/A).
'monto' y 'N/A' no parecen números, así que awk los comparó con 12000 como texto: 'm'
y 'N' van después de '1', y la comparación dio verdadero.
No hubo ningún error: el filtro 'funcionó'. Es la trampa principal del desafío de awk,
y se arregla en el paso que sigue."

PASO_TXT[3]="Guardá en caros.txt los gastos de MÁS de 12000 pesos, cada uno como 'descripcion
monto' (separados por un espacio), en el orden del archivo."
PASO_AYUDA[3]="Condición: no es la cabecera y el monto, como NÚMERO, es mayor a 12000 (demo 3).
Acción: print \$3, \$4 (la coma pone un espacio)."
PASO_AYUDA2[3]="Dos condiciones juntas con &&: NR > 1 deja afuera la cabecera, y \$4+0 > 12000
obliga a awk a convertir el monto en número antes de comparar (lo que no es número,
como N/A, vale 0, y 0 no es mayor que 12000). En print, la coma entre \$3 y \$4 pone
un espacio."
PASO_SOL[3]="awk -F, 'NR > 1 && \$4+0 > 12000 { print \$3, \$4 }' gastos.csv > caros.txt"
PASO_OK[3]="supermercado, internet y restaurante: los 3 de verdad.
NR > 1 sacó la cabecera y \$4+0 convirtió N/A en 0, que no pasa el filtro.
taxi y cine valen justo 12000: 'más de' (>) los deja afuera. Con >= entraban. Leé
siempre la consigna con cuidado: 'más de' y 'al menos' no son lo mismo."
verificar_3() { check_contenido "caros.txt tiene los gastos de más de 12000" caros.txt $'supermercado 25000\ninternet 18000\nrestaurante 15000\n'; }

PASO_TXT[4]="Usando -v para pasar el umbral desde la línea de comando (umbral=10000), guardá en
sobre-umbral.txt las DESCRIPCIONES de los gastos mayores a ese umbral, una por línea."
PASO_AYUDA[4]="awk -v umbral=10000 y adentro usás umbral como cualquier variable (sin \$)."
PASO_AYUDA2[4]="-v umbral=10000 crea una variable de awk ANTES de que empiece el ciclo. Adentro
del programa se usa por su nombre, sin \$: \$umbral sería 'el campo número 10000'. El
resto es el filtro del paso 3, con umbral en lugar del 12000."
PASO_SOL[4]="awk -F, -v umbral=10000 'NR > 1 && \$4+0 > umbral { print \$3 }' gastos.csv > sobre-umbral.txt"
PASO_OK[4]="Cinco descripciones: supermercado, internet, taxi, restaurante y cine.
-v metió el valor 10000 en una variable de awk, y el programa la usó por su nombre.
Es la forma limpia de pasarle variables del shell a awk:  awk -v u=\"\$LIMITE\" …
Meter \$LIMITE adentro del programa no funciona, porque va entre comillas simples y
ahí bash no reemplaza nada."
verificar_4() {
    check_conjunto "sobre-umbral.txt tiene las descripciones de más de 10000" sobre-umbral.txt $'supermercado\ninternet\ntaxi\nrestaurante\ncine'
    if usado 'awk .*-v'; then pass "usaste -v"; else fail "usaste -v" "un awk con -v umbral=…" "no lo veo en tu historial"; fi
}

PASO_TIPO[1]=respuesta
PASO_TXT[1]="¿Cuántos gastos de la categoría comida (columna 2) hay en gastos.csv?"
PASO_RESP[1]='3|tres'
PASO_AYUDA[1]="Una condición que compare el campo 2 con el texto \"comida\". Sin acción, awk imprime la
línea entera; después contás."
PASO_AYUDA2[1]="== compara; el texto va entre comillas dobles adentro del programa:
awk -F, '\$2 == \"comida\"' gastos.csv | wc -l"
PASO_SOL[1]="awk -F, '\$2 == \"comida\"' gastos.csv | wc -l"
PASO_OK[1]="3: supermercado, verdulería y restaurante.
Una condición sin acción imprime la línea entera: es el grep de awk, pero mirando UNA
columna. grep comida también contaría una descripción que diga 'comida'."

cierre() {
    cat <<'EOF'
  1. ¿Por qué  '$4 > 12000'  deja pasar la cabecera y el N/A?
  2. ¿Qué hace $4+0, y por qué arregla el filtro?
  3. ¿Para qué sirve -v? ¿Por qué adentro del programa la variable va sin $?
EOF
}
