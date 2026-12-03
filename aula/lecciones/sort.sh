# Lección del Aula · sort, parte 1 de 3: ordenar (sin desafío propio: lo desbloquea uniq)
# Versión 4 (cápsula). Parte 2: por columnas (sort-columnas). Parte 3: uniq y el ranking (uniq).
LECCION_ID=sort
LECCION_VERSION=4
LECCION_TITULO="sort 1/3: ordenar, texto contra número"
LECCION_ATOMO=
LECCION_MINUTOS=20
LECCION_COMANDOS="sort"
LECCION_APRENDES="sort lee todo y compara de a dos; por defecto compara como texto: 100 antes que 9; -n números, -r al revés, -h tamaños, -u sin repetir; el idioma decide: LC_ALL=C; sort -o: ordenar en el mismo archivo"

VENTAS='fecha,vendedor,producto,cantidad,monto
2026-11-01,ana,teclado,1,15000
2026-11-01,beto,mouse,2,8000
2026-11-02,ana,monitor,1,250000
2026-11-02,carla,teclado,1,15000
2026-11-03,ana,mouse,1,4000
2026-11-03,beto,monitor,1,240000
2026-11-04,dani,cable,3,3000
2026-11-04,ana,cable,1,1000
2026-11-05,beto,teclado,1,16000
2026-11-05,carla,mouse,1,4500'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: sort lee TODO y después compara de a dos"
teoria_1() {
    cat <<'EOF'
sort no puede empezar a imprimir hasta haber leído la última línea (la más chica podría
estar al final). Entonces lee todas, las compara DE A DOS con una regla ("¿esta va antes
que esa?") y las imprime en orden.

La regla por defecto es de TEXTO, carácter por carácter, como en un diccionario. Casi
todo lo de hoy es sobre esa regla y cómo cambiarla.

Es una serie de tres partes chicas:

   1. sort: la regla de comparación                     ← esta lección
   2. sort por columnas: -t y -k                         (sort-columnas)
   3. uniq: contar, y el ranking                         (en la parte 3)
EOF
}

TEORIA_TIT[2]="Cómo compara sort: texto, números y el idioma"
teoria_2() {
    cat <<'EOF'
Por defecto, sort compara como un diccionario: el primer carácter de cada línea, y
si empatan, el segundo, y así.

   $ sort numeros.txt              $ sort -n numeros.txt
   100                             3
   1000                            9
   25                              25
   3                               42
   42                              100
   9                               1000

   ¿Por qué 100 antes que 9? Como TEXTO, "100" empieza con '1' y "9" con '9', y '1'
   va antes que '9'. Ahí se decide: el resto ni se mira, como en un diccionario.

Las opciones que cambian la regla:

   -n     numérico: lee el número del principio de la línea y compara valores
          (lo que no es número vale 0: una cabecera "monto" queda primera)
   -h     tamaños legibles: 512 < 2K < 3M < 1G (lo que imprime ls -lh)
   -r     invierte el resultado de la regla: de mayor a menor
   -f     ignora mayúsculas
   -u     después de ordenar, deja una sola copia de cada línea repetida

   Se juntan en un solo guion: -rn (numérico invertido) es de lo que más vas a tipear.

El idioma también decide (y sorprende): en español, mayúsculas y minúsculas se
intercalan; en el orden "C" (el de las computadoras, por código ASCII), todas las
mayúsculas van antes. LC_ALL=C delante de un comando le cambia el idioma solo a ese:

   $ printf 'b\nA\na\nB\n' | sort             →   a A b B
   $ printf 'b\nA\na\nB\n' | LC_ALL=C sort    →   A B a b

Demos 1 y 2: texto contra número, y el idioma.
EOF
}

TEORIA_TIT[3]="Ordenar en el mismo archivo, errores típicos y dónde leerlo"
teoria_3() {
    cat <<'EOF'
-o: guardar en un archivo, incluso en el MISMO que lee

   sort -n -o numeros.txt numeros.txt     ✔ ordena "en el lugar"
   sort -n numeros.txt > numeros.txt      ✘ lo deja VACÍO

   bash redirige ANTES de arrancar sort, y > vacía el archivo (lección de redirecciones).
   Con -o, el archivo lo abre sort, y lo escribe recién al final, después de leerlo.

  ✘ sort archivo  con números      compara como texto: 100 antes que 9   → sort -n
  ✘ sort archivo > archivo          lo vacía                → sort -o archivo archivo
  ✘ un orden que 'no tiene sentido' con mayúsculas          → puede ser el idioma: LC_ALL=C

Machete:

  sort f  texto · sort -n  números · sort -rn  mayor primero · sort -h  2K < 1G
  sort -u f  ordenado y sin repetir · sort -f f  sin mayúsculas · sort -o f f  en el lugar

Dónde leerlo:

  man sort  →  /-n     /-r     /-h     /-o     /-u

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    printf '%s\n' "$VENTAS" > ventas.csv
    printf '%s\n' 9 100 25 3 1000 42 > numeros.txt
    printf '%s\n' ana@x.com beto@x.com ana@x.com ana@x.com carla@x.com beto@x.com dani@x.com > suscriptos.txt
}

# ── demos ───────────────────────────────────────────────────────────────────
DEMO_TIT[1]="texto contra número"
DEMO_UNO[1]=1
DEMO_CMD[1]='echo como texto: $(sort numeros.txt)
echo con -n: $(sort -n numeros.txt)
echo con -rn: $(sort -rn numeros.txt)'
DEMO_TXT[1]="Como texto, '1000' va antes que '25' porque '1' < '2' y ahí se decide. Con -n se
comparan los valores. Con -rn, al revés. (El echo con \$( ) pone cada resultado en una
línea, para compararlos: lo vas a ver en la lección de scripts.)"

DEMO_TIT[3]="por dentro: sort archivo > archivo lo deja vacío"
DEMO_CMD[3]='cp numeros.txt copia.txt
sort -n copia.txt > copia.txt
wc -l copia.txt
cp numeros.txt copia.txt
sort -n -o copia.txt copia.txt
wc -l copia.txt'
DEMO_TXT[3]="Ningún error, y copia.txt quedó con 0 líneas. Bash abrió copia.txt con > (y lo
vació) ANTES de arrancar sort: cuando sort fue a leerlo, ya no había nada. Con -o el
archivo lo maneja sort, que lo lee entero y recién al final escribe el resultado."

DEMO_TIT[2]="el idioma cambia el orden"
DEMO_CMD[2]="printf 'b\nA\na\nB\n' | sort
printf 'b\nA\na\nB\n' | LC_ALL=C sort"
DEMO_TXT[2]="Con el idioma del sistema, mayúsculas y minúsculas se intercalan. Con LC_ALL=C (el
orden de la tabla ASCII) todas las mayúsculas van primero. Si un orden te parece
'raro', puede ser esto. En scripts, LC_ALL=C da el mismo orden en cualquier máquina."

# ── pasos ───────────────────────────────────────────────────────────────────
PASO_TIPO[1]=respuesta
PASO_TXT[1]="Si ordenás numeros.txt con sort SIN opciones, ¿qué número queda primero?"
PASO_RESP[1]='100'
PASO_AYUDA[1]="Probalo: sort numeros.txt. Pensá en cómo se ordenan las palabras en un
diccionario."
PASO_AYUDA2[1]="Sin opciones, sort compara como TEXTO: el primer carácter de cada línea, y solo
si empatan mira el segundo. Los números de numeros.txt empiezan con 9, 1, 2, 3, 1 y 4.
Entre los que empiezan con 1 (100 y 1000), decide el carácter siguiente... o que uno
se termine antes."
PASO_SOL[1]='sort numeros.txt | head -n 1'
PASO_OK[1]="100. Como texto, '100' empieza con '1', y eso ya le gana a '25', '3', '42' y '9'.
Contra '1000' empatan '1', '0' y '0', y '100' se termina antes: el más corto va
primero, como 'casa' antes que 'casas'.
sort no 'lee números' a menos que se lo pidas. Ese es el paso siguiente."

PASO_TXT[2]="Guardá en ordenados.txt los números de numeros.txt de MAYOR a MENOR."
PASO_AYUDA[2]="Dos opciones de sort: numérico e invertido. Se pueden juntar en un solo guion."
PASO_AYUDA2[2]="-n cambia la regla de comparación: en vez de carácter por carácter, lee el
número entero de cada línea y compara valores. -r invierte el resultado, así el más
grande va primero. Las dos juntas: -rn. Y > guarda la salida en el archivo NUEVO."
PASO_SOL[2]='sort -rn numeros.txt > ordenados.txt'
PASO_OK[2]="1000, 100, 42, 25, 9 y 3: -n comparó valores y -r dio vuelta el orden.
-rn es de las combinaciones que más vas a tipear: 'los más grandes primero' (archivos
más pesados, IPs con más pedidos, procesos que más memoria usan).
Fijate que guardaste en un archivo DISTINTO del que leías. Si hubieras puesto el mismo,
pasaba lo del paso siguiente."
verificar_2() { check_contenido "ordenados.txt va de mayor a menor" ordenados.txt $'1000\n100\n42\n25\n9\n3\n'; }

PASO_TIPO[3]=respuesta
PASO_TXT[3]="El error típico: ordenar un archivo 'en el mismo archivo' con una redirección.
Corré estos dos comandos:
    cp numeros.txt copia.txt
    sort -n copia.txt > copia.txt
¿Cuántas líneas tiene ahora copia.txt? (un número)"
PASO_RESP[3]='0|cero|ninguna'
PASO_AYUDA[3]="Corrélos y contá con wc -l copia.txt. Después pensá: ¿quién abre copia.txt para
escribir, y cuándo? (lección de redirecciones)"
PASO_AYUDA2[3]="Antes de arrancar sort, bash procesa  > copia.txt : abre el archivo para escribir
y lo VACÍA (es lo que hace >). Recién después arranca sort, que abre copia.txt para
leer... y lo encuentra vacío. Ordena cero líneas y escribe cero líneas."
PASO_SOL[3]='cp numeros.txt copia.txt; sort -n copia.txt > copia.txt; wc -l < copia.txt'
PASO_OK[3]="Cero. Ningún mensaje de error, y el archivo se perdió: bash lo vació con > antes de
que sort llegara a leerlo.
Pasa con cualquier comando que lea y escriba el mismo archivo (sort, grep y otros que vas a ver).
La regla de la lección de redirecciones, otra vez: la redirección va primero.
Para sort la solución es -o:  sort -n -o copia.txt copia.txt . Ahí el archivo lo
maneja sort, que lo lee entero antes de escribir (demo 3): es el paso siguiente."

PASO_TXT[4]="Ordená numeros.txt de menor a mayor y dejá el resultado en el MISMO numeros.txt, sin
perder ninguna línea."
PASO_AYUDA[4]="Con > no: lo vacía antes de que sort lo lea (el paso anterior). sort tiene una opción
para escribir él mismo el archivo de salida."
PASO_AYUDA2[4]="-o ARCHIVO le dice a sort dónde escribir. Como lo abre sort (no bash), primero lee todo
y recién al final escribe: sort -n -o numeros.txt numeros.txt"
PASO_SOL[4]='sort -n -o numeros.txt numeros.txt'
PASO_OK[4]="3, 9, 25, 42, 100 y 1000, en el mismo archivo y sin perder nada.
La diferencia con > es QUIÉN abre el archivo: con >, bash, antes de arrancar sort; con
-o, sort mismo, después de haberlo leído entero.
Otros comandos tienen su versión: sed -i (lección de sed). Los demás, a un archivo nuevo."
verificar_4() { check_contenido "numeros.txt quedó ordenado de menor a mayor" numeros.txt $'3\n9\n25\n42\n100\n1000\n'; }

cierre() {
    cat <<'EOF'
  1. ¿Por qué  sort numeros.txt  pone 100 antes que 9? ¿Qué opción lo arregla?
  2. ¿Por qué  sort f > f  deja el archivo vacío? ¿Cómo se ordena en el lugar?
  3. ¿Qué cambia LC_ALL=C delante de sort?
EOF
}
