# Lección del Aula · cut y tr, parte 2 de 3: tr (sin desafío propio: lo desbloquea finales-linea)
# Versión 4 (cápsula). Parte 1: cut. Parte 3: los finales de línea de Windows (finales-linea).
LECCION_ID=tr
LECCION_VERSION=4
LECCION_TITULO="Cortar y traducir 2/3: tr, cambiar carácter por carácter"
LECCION_ATOMO=
LECCION_MINUTOS=25
LECCION_COMANDOS="tr"
LECCION_APRENDES="tr arma una tabla de caracteres, no cambia palabras; tr solo lee de la entrada: con < o un pipe; -d borra, -s aprieta y -c invierte la lista; las clases [:lower:] [:digit:]…, y los acentos"

PASSWD='root:x:0:0:root:/root:/bin/bash
ana:x:1000:1000:Ana Pérez:/home/ana:/bin/bash
beto:x:1001:1001:Beto:/home/beto:/bin/zsh
www-data:x:33:33:www-data:/var/www:/usr/sbin/nologin'
CODIGOS='AB-1234-XY
CD-5678-ZW
EF-9012-QR'
ESPACIOS='1   ana     cordoba
2 beto  rosario
3    carla   mendoza'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[2]="tr a fondo: traducir, borrar y apretar"
teoria_2() {
    cat <<'EOF'
Las tres cosas que hace tr:

1) TRADUCIR: dos listas, posición por posición

   tr 'a-z' 'A-Z'               a-z es un RANGO: abcd…z. Pasa a mayúsculas.
   tr '[:lower:]' '[:upper:]'   lo mismo con CLASES (más claro y portable)
   tr ' ' '_'                   cambia cada espacio por un guion bajo
   tr ':' '\n'                  cada ':' por un salto de línea: un campo por renglón

2) BORRAR (-d): una sola lista, los que estén se eliminan

   tr -d '0-9'                  borra todos los dígitos
   tr -d '0-9-'                 dígitos y guiones. El guion va AL FINAL: en el medio
                                se lee como un rango ('0-9' es del 0 al 9)
   tr -d '\r'                   borra el \r de los archivos de Windows (parte 3)

   Con -c (complemento) la lista se invierte: "todos MENOS estos".
   tr -cd '0-9\n'               borra todo lo que NO sea dígito o salto de línea:
   echo 'Tel: (011) 4555-1234' | tr -cd '0-9\n'      →   01145551234

3) APRETAR (-s): una racha del mismo carácter queda en uno solo

   tr -s ' '                    'a     b'  →  'a b'
   tr -s '\n'                   saca las líneas vacías que hay entre medio
   echo hoooola | tr -s o       →   hola

Clases que podés usar:  [:lower:] [:upper:] [:digit:] [:alpha:] [:alnum:]
                        [:space:] (espacio, tab, \n, \r…)  [:punct:] (signos)
Secuencias:             \n salto de línea · \t tab · \r retorno (el de Windows)

⚠ tr trabaja con BYTES, no con letras. Una á, una é o una ñ en UTF-8 ocupan 2 bytes:
  echo 'Pérez' | tr 'a-z' 'A-Z'  da PéREZ (la é no cambia, ni con [:lower:]).

Demos 1 a 5: traducir y borrar, apretar espacios, por qué tr no conoce palabras, -c, y los
acentos.
EOF
}

TEORIA_TIT[1]="El modelo: tr es una tabla de traducción, carácter por carácter"
teoria_1() {
    cat <<'EOF'
tr recibe DOS listas de caracteres y arma una tabla: el primero de la lista 1 se
cambia por el primero de la lista 2, el segundo por el segundo, y así.

   tr 'abc' 'xyz'        a → x      b → y      c → z

Nunca cambia palabras: cambia CARACTERES sueltos. 'tr gato perro' no reemplaza la
palabra gato: arma la tabla g→p, a→e, t→r, o→r (demo 3). Para palabras está sed (lección de sed).

Y tr tiene una particularidad: NO acepta nombres de archivo. Lee solo de la entrada
estándar. Le pasás un archivo con < (lección de tee) o con un pipe:

   tr 'a-z' 'A-Z' < nombres.txt          ✔
   tr 'a-z' 'A-Z' nombres.txt            ✘ "operando adicional"
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ tr 'a-z' 'A-Z' archivo.txt   "operando adicional"
    tr no acepta archivos.                    → tr 'a-z' 'A-Z' < archivo.txt
  ✘ tr 'error' 'aviso'   para reemplazar una palabra
    tr cambia caracteres, no palabras.        → sed (lección de sed)
  ✘ tr -d '0-9-a'   borra de más
    Un guion en el medio arma un rango.       → el guion al final: '0-9a-'

Machete:

  tr 'a-z' 'A-Z' < f   mayúsculas · tr -d '0-9' borrar · tr -s ' ' apretar
  tr ':' '\n' < f   un campo por línea  ·  tr -cd '0-9\n' < f   solo los dígitos
  tr -s ' ' < f | cut -d' ' -f3     columnas con espacios variables

Dónde leerlo:

  man tr    →  /-d     /-s     /-c     y la lista de clases: /\[:alnum:\]

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    printf '%s\n' "$PASSWD" > usuarios.passwd
    printf '%s\n' "$CODIGOS" > codigos.txt
    printf '%s\n' ana beto carla > nombres.txt
    printf '%s\n' "$ESPACIOS" > espacios.txt
    printf 'linea uno\r\nlinea dos\r\nlinea tres\r\n' > windows.txt
}

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="traducir y borrar con tr"
DEMO_CMD[1]="tr 'a-z' 'A-Z' < nombres.txt
tr -d 'aeiou' < nombres.txt
tr ':' '\n' < usuarios.passwd | head -n 7"
DEMO_TXT[1]="tr reemplaza carácter por carácter: cada minúscula por su mayúscula, o borra las
vocales. El último cambia cada ':' por un salto de línea: los 7 campos de root, uno
por renglón. Fijate que siempre con <: tr no acepta archivos."

DEMO_TIT[2]="la trampa de los espacios repetidos"
DEMO_CMD[2]="cut -d' ' -f3 espacios.txt
tr -s ' ' < espacios.txt
tr -s ' ' < espacios.txt | cut -d' ' -f3"
DEMO_TXT[2]="Con varios espacios seguidos, el campo 3 a veces es un campo vacío (líneas en
blanco en la salida). tr -s deja un solo espacio en cada racha, y ahí cut funciona."

DEMO_TIT[3]="por dentro: tr no conoce palabras"
DEMO_CMD[3]="echo gato | tr 'gato' 'perro'
echo 'cabeza' | tr 'abc' 'xyz'
echo abcabc | tr 'abc' 'x'"
DEMO_TXT[3]="'tr gato perro' no cambió la palabra: armó la tabla g→p, a→e, t→r, o→r, y gato quedó
'perr'. En cabeza, cada a, b y c cambió por su par. Con la segunda lista más corta,
tr repite su último carácter: todo pasó a x."

DEMO_TIT[4]="tr -c: quedarse solo con lo que querés"
DEMO_CMD[4]="echo 'Tel: (011) 4555-1234' | tr -cd '0-9\\n'
echo 'Tel: (011) 4555-1234' | tr -cs '0-9' '\\n'"
DEMO_TXT[4]="-c invierte la lista: 'todo lo que NO sea dígito o salto de línea' se borra, y
quedan los números pegados. En el segundo, todo lo que no es dígito se cambia por un
salto de línea y -s aprieta las rachas: cada número en su renglón."

DEMO_TIT[5]="tr y los acentos"
DEMO_CMD[5]="echo 'Pérez ñandú' | tr 'a-z' 'A-Z'
echo 'Pérez ñandú' | tr '[:lower:]' '[:upper:]'"
DEMO_TXT[5]="La é, la ñ y la ú quedaron en minúscula, aun con las clases. En UTF-8 esas letras
ocupan 2 bytes, y tr trabaja byte por byte: no las reconoce como una letra."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TXT[1]="Guardá en mayus.txt los nombres de nombres.txt en MAYÚSCULAS."
PASO_AYUDA[1]="tr con dos listas (o dos clases). Ojo: tr no acepta un nombre de archivo, solo
lee de stdin."
PASO_AYUDA2[1]="tr arma una tabla: el primer carácter de la lista 1 por el primero de la lista
2, y así. [:lower:] son las minúsculas y [:upper:] las mayúsculas, en el mismo orden:
a→A, b→B… El archivo entra por la manguera 0 con <, y el resultado sale por la 1,
que mandás a mayus.txt con >."
PASO_SOL[1]="tr '[:lower:]' '[:upper:]' < nombres.txt > mayus.txt"
PASO_OK[1]="ANA, BETO y CARLA. tr tradujo cada minúscula por su mayúscula, letra por letra.
tr … < archivo > otro: entra por un lado y sale por el otro, como ./mayus en la
lección de tee.
Si le pasabas el archivo como argumento (tr a-z A-Z nombres.txt), tr se quejaba con
'operando adicional': solo lee de stdin."
verificar_1() { check_contenido "mayus.txt tiene los nombres en mayúsculas" mayus.txt $'ANA\nBETO\nCARLA\n'; }

PASO_TXT[2]="Guardá en letras.txt los códigos de codigos.txt SIN dígitos ni guiones (solo las
letras)."
PASO_AYUDA[2]="tr -d con un conjunto que tenga los dígitos y el guion. Poné el guion al final
para que no se interprete como un rango."
PASO_AYUDA2[2]="Con -d, tr recibe una sola lista y borra cada carácter que esté en ella. Los
dígitos son el rango 0-9. El guion también tiene que estar en la lista, pero un guion
entre dos caracteres arma un rango: por eso va al final, donde no tiene nada a la
derecha y se lee como un guion común."
PASO_SOL[2]="tr -d '0-9-' < codigos.txt > letras.txt"
PASO_OK[2]="ABXY, CDZW y EFQR: tr borró cada dígito y cada guion.
Fijate que el salto de línea no estaba en la lista: por eso sigue habiendo una línea
por código. Si lo agregabas (tr -d '0-9\\n-'), te quedaba todo pegado en una sola
línea.
Con el guion en el medio, como '0-9-A', tr leía el rango '9-A' y borraba más cosas
de las que querías."
verificar_2() { check_contenido "letras.txt tiene solo las letras" letras.txt $'ABXY\nCDZW\nEFQR\n'; }

PASO_TXT[3]="espacios.txt tiene columnas separadas por una cantidad VARIABLE de espacios.
Guardá en ciudades.txt solo la tercera columna."
PASO_AYUDA[3]="Mirá el demo 2: primero aplastá los espacios repetidos con tr -s, y recién
después cortá."
PASO_AYUDA2[3]="cut corta en CADA espacio: en '1   ana' hay tres espacios, así que entre el 1 y
ana hay dos campos vacíos, y el 'campo 3' no es la ciudad (lo viste en la parte 1). Si antes cada
racha de espacios queda en uno solo (tr -s ' '), cada columna queda separada por un
único espacio, y ahí el campo 3 sí es la ciudad."
PASO_SOL[3]="tr -s ' ' < espacios.txt | cut -d' ' -f3 > ciudades.txt"
PASO_OK[3]="cordoba, rosario y mendoza. tr -s ' ' dejó un solo espacio entre columna y columna,
y recién ahí cut -d' ' -f3 dio la tercera.
Sin el tr, cut te daba campos vacíos en algunas líneas (las que tenían varios espacios
seguidos), sin ningún error.
En la lección de awk vas a ver que  awk '{print \$3}'  ya trata solos los espacios
variables: para columnas así, awk es la herramienta natural."
verificar_3() { check_contenido "ciudades.txt tiene la tercera columna" ciudades.txt $'cordoba\nrosario\nmendoza\n'; }

PASO_TXT[4]="Guardá en campos.txt los 7 campos de la línea de root de usuarios.passwd, uno por renglón."
PASO_AYUDA[4]="Primero quedate con la línea de root. Después, cada ':' tiene que pasar a ser un salto
de línea."
PASO_AYUDA2[4]="grep '^root:' deja solo esa línea, y tr ':' '\\n' cambia cada dos puntos por un salto de
línea (\\n entre comillas simples): grep '^root:' usuarios.passwd | tr ':' '\\n' > campos.txt"
PASO_SOL[4]="grep '^root:' usuarios.passwd | tr ':' '\\n' > campos.txt"
PASO_OK[4]="root, x, 0, 0, root, /root y /bin/bash: los 7 campos, uno por renglón.
Es la forma más rápida de 'mirar' un formato con separadores: contás los renglones y sabés
qué número tiene cada campo, para usarlo después con cut -f."
verificar_4() { check_contenido "campos.txt tiene los 7 campos de root, uno por renglón" campos.txt $'root\nx\n0\n0\nroot\n/root\n/bin/bash\n'; }

cierre() {
    cat <<'EOF'
  1. tr no acepta un nombre de archivo: ¿cómo le pasás uno?
  2. ¿Por qué  tr gato perro  no cambia la palabra? ¿Qué hace en cambio?
  3. ¿Qué hacen -d, -s y -c? ¿Por qué el guion va al final de la lista?
EOF
}
