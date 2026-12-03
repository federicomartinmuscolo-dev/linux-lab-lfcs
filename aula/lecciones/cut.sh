# Lección del Aula · cut y tr, parte 1 de 3: cut (sin desafío propio: lo desbloquea finales-linea)
# Versión 4 (cápsula). Parte 2: tr. Parte 3: los finales de línea de Windows (finales-linea).
LECCION_ID=cut
LECCION_VERSION=4
LECCION_TITULO="Cortar y traducir 1/3: cut, cortar columnas"
LECCION_ATOMO=
LECCION_MINUTOS=20
LECCION_COMANDOS="cut"
LECCION_APRENDES="cut corta en CADA separador: -d y -f; -f1,6 y -f2-; -c por caracteres; sin -d corta por TAB, y la línea sin TAB sale entera; --complement: todos menos esos"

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

TEORIA_TIT[2]="cut a fondo: campos, caracteres y el separador por defecto"
teoria_2() {
    cat <<'EOF'
Por CAMPOS (con un separador):

   cut -d: -f1 f           el campo 1, cortando en ':'
   cut -d: -f1,6 f         los campos 1 y 6. Salen unidos con el MISMO separador
                           (ana:/home/ana), y siempre en el orden del archivo:
                           -f6,1 da lo mismo que -f1,6
   cut -d, -f2- f          del campo 2 hasta el final (-f-3: del principio al 3)
   cut -d: -f2 --complement f      todo MENOS el campo 2

Por CARACTERES (posiciones fijas, sin separador):

   cut -c1-8 f             los caracteres 1 a 8 de cada línea
   cut -c4- f              del 4 hasta el final
   Sirve para formatos de ancho fijo: códigos, fechas (2026-11-26 → cut -c1-4 = año).

⚠ El separador por defecto es el TAB, no el espacio.

   Si no ponés -d, cut busca tabulaciones. En una línea que no tiene ninguna, no
   encuentra nada que cortar, y la devuelve ENTERA. No da error:

   $ cut -f1 usuarios.passwd
   root:x:0:0:root:/root:/bin/bash            ← la línea entera: no había TABs

   Con -s, las líneas sin separador se descartan en vez de salir enteras.

El archivo que más vas a cortar: /etc/passwd, con 7 campos separados por ':'

   1 usuario   2 x (la contraseña vive en /etc/shadow)   3 UID   4 GID
   5 descripción (el nombre completo)   6 directorio home   7 shell

   cut -d: -f1 /etc/passwd             todos los usuarios
   cut -d: -f1,7 /etc/passwd           usuario y su shell
   grep '^ana:' /etc/passwd | cut -d: -f6     el home de ana

Columnas separadas por espacios variables ('1   ana     cordoba'): cut -d' ' -f3 da
campos VACÍOS (parte 1). Se arregla apretando los espacios con tr (en la parte 2):
     tr -s ' ' < espacios.txt | cut -d' ' -f3

Demos 1, 2 y 3: campos, caracteres, y por qué cut cuenta separadores.
EOF
}

TEORIA_TIT[1]="El modelo: cut es una tijera que corta en CADA separador"
teoria_1() {
    cat <<'EOF'
Ya usaste cut -d, -f2 en la serie de sort. Hoy, cómo piensa.

cut toma cada línea, la corta en cada aparición del separador que le digas (-d) y
numera los pedazos desde 1. Después te devuelve los pedazos que pediste (-f).

   ana:x:1000:1000:Ana Pérez:/home/ana:/bin/bash          cut -d: -f1,7
   └1┘ 2 └─3┘ └─4┘ └───5───┘ └───6───┘ └───7───┘   →     ana:/bin/bash

Lo importante: corta en CADA separador, sin pensar. Si hay dos seguidos, entre ellos
hay un pedazo VACÍO:

   "a  b"   con -d' '  (dos espacios)    →   a | (vacío) | b
             campo 1 = a · campo 2 = nada · campo 3 = b

cut no sabe qué es una "palabra" ni una "columna" para vos. Sabe de separadores.

Es una serie de tres partes chicas: cut (hoy); tr (en la parte 2), que cambia carácter por
carácter; y los finales de línea de Windows, donde se juntan las dos.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ cut -f1 /etc/passwd   y sale la línea entera
    Sin -d, cut busca TABs y devuelve entera la línea que no tiene.  → cut -d: -f1
  ✘ cut -d' ' -f3   en columnas con varios espacios, y salen vacíos
    Corta en CADA espacio.                    → primero apretar los espacios (parte 2)
  ✘ cut -d: -f6,1   esperando el 6 primero
    cut nunca reordena: siempre en el orden de la línea.

Machete:

  cut -d: -f1,6 f   campos 1 y 6 · -f2- del 2 al final · -c1-8 caracteres 1 a 8
  cut -d: -f2 --complement f               todo menos el campo 2
  cut -s            descarta las líneas que no tienen el separador

Dónde leerlo:

  man cut   →  /-d     /-f     /-c     /--complement     /-s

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
DEMO_TIT[1]="campos con cut"
DEMO_CMD[1]='cut -d: -f1 usuarios.passwd
cut -d: -f1,7 usuarios.passwd
cut -f1 usuarios.passwd'
DEMO_TXT[1]="-d: corta en los dos puntos; -f1,7 devuelve dos campos unidos con ':'. El último no
tiene -d: busca TABs, no encuentra ninguno, y devuelve cada línea entera sin avisar."

DEMO_TIT[2]="caracteres con cut"
DEMO_CMD[2]='cut -c1-2 codigos.txt
cut -c4- codigos.txt'
DEMO_TXT[2]="-c cuenta posiciones, sin separador: -c1-2 son los dos primeros caracteres, -c4-
desde el cuarto hasta el final. Útil para formatos de ancho fijo."

DEMO_TIT[3]="por dentro: cut cuenta separadores, no palabras"
DEMO_CMD[3]="echo 'a  b' | cut -d' ' -f1
echo 'a  b' | cut -d' ' -f2 | cat -A
echo 'a  b' | cut -d' ' -f3"
DEMO_TXT[3]="'a  b' tiene DOS espacios, o sea DOS separadores. Entonces hay tres
campos: 'a', uno vacío entre los dos espacios, y 'b'. El campo 2 es una línea vacía
(cat -A muestra solo el \$) y la b es el campo 3."

# ── pasos ───────────────────────────────────────────────────────────────────
PASO_TIPO[1]=respuesta
PASO_TXT[1]="¿Qué shell (campo 7) tiene el usuario beto en usuarios.passwd?"
PASO_RESP[1]='/bin/zsh'
PASO_AYUDA[1]="cut con separador ':' y el campo 7. Para quedarte solo con beto: grep '^beto:'
antes."
PASO_AYUDA2[1]="Son dos estaciones: grep '^beto:' deja pasar solo la línea de beto (el ^ y el :
evitan que se cuele otro usuario que contenga 'beto'), y cut la corta en cada ':' y
te da el pedazo número 7. La forma:  grep '^beto:' usuarios.passwd | cut -d_ -f_"
PASO_SOL[1]="grep '^beto:' usuarios.passwd | cut -d: -f7"
PASO_OK[1]="/bin/zsh. cut cortó la línea de beto en cada ':' y te dio el pedazo 7.
/etc/passwd tiene siempre 7 campos: usuario, x, UID, GID, descripción, home y shell.
Si hubieras usado cut -d: -f7 sin el grep, te daba la shell de TODOS los usuarios, y
tendrías que adivinar cuál era la de beto."

PASO_TXT[2]="Guardá en homes.txt el usuario y el directorio home (campos 1 y 6) de
usuarios.passwd, separados por ':' como en el original (ej.: ana:/home/ana)."
PASO_AYUDA[2]="Una lista de campos separados por coma en -f. cut los une con el mismo separador."
PASO_AYUDA2[2]="cut corta cada línea en sus 7 pedazos y te devuelve los que pongas en -f, en el
orden del archivo, pegados con el mismo separador que usaste para cortar. Para los
pedazos 1 y 6, la lista es '1,6'."
PASO_SOL[2]='cut -d: -f1,6 usuarios.passwd > homes.txt'
PASO_OK[2]="Usuario y home de cada uno, pegados con ':' como en el original.
cut une los campos con el mismo separador que usó para cortar. Si quisieras otro:
--output-delimiter=' '
Y si pedías -f6,1 te daba exactamente lo mismo: cut nunca reordena, siempre respeta el
orden de la línea. Para dar vuelta columnas hace falta awk (lección de awk)."
verificar_2() { check_contenido "homes.txt tiene usuario:home" homes.txt $'root:/root\nana:/home/ana\nbeto:/home/beto\nwww-data:/var/www\n'; }

PASO_TIPO[3]=respuesta
PASO_TXT[3]="Si corrés  cut -f1 usuarios.passwd  (sin -d), ¿corta algo? (si o no)"
PASO_RESP[3]='no'
PASO_AYUDA[3]="Probalo y compará con el archivo original. ¿Cuál es el separador por defecto de
cut?"
PASO_AYUDA2[3]="Sin -d, cut usa como separador el TAB. En usuarios.passwd no hay ningún TAB:
cada línea es, para cut, un solo pedazo sin cortar. Y cuando una línea no tiene el
separador, cut la devuelve entera (salvo que le pongas -s)."
PASO_SOL[3]='[ "$(cut -f1 usuarios.passwd)" = "$(cat usuarios.passwd)" ] && echo no || echo si'
PASO_OK[3]="No: salió el archivo tal cual. Sin -d, cut busca TABs, y en una línea sin
separador no hay nada que cortar.
Lo peligroso es que no da error: parece que funcionó. En un script, te quedás con la
línea entera creyendo que es el campo 1.
Con -s, las líneas sin separador se descartan en vez de salir enteras: así al menos
notás que algo está mal (no sale nada)."

PASO_TXT[4]="Guardá en prefijos.txt los primeros 8 caracteres de cada línea de codigos.txt."
PASO_AYUDA[4]="cut por caracteres, con un rango."
PASO_AYUDA2[4]="Con -c, cut no busca separadores: cuenta posiciones desde 1. Un rango se escribe
inicio-fin, así que los primeros 8 son del 1 al 8. Funciona con cualquier línea, tenga
el formato que tenga."
PASO_SOL[4]='cut -c1-8 codigos.txt > prefijos.txt'
PASO_OK[4]="AB-1234-, CD-5678- y EF-9012-: los caracteres 1 a 8 de cada línea.
-c-8 también funciona: sin el inicio, el rango arranca desde el principio. Y -c4-, sin
el final, va hasta el final de la línea.
Sirve para formatos de ancho fijo. Por ejemplo, de una fecha 2026-11-26, cut -c1-4 es
el año."
verificar_4() { check_contenido "prefijos.txt tiene los primeros 8 caracteres" prefijos.txt $'AB-1234-\nCD-5678-\nEF-9012-\n'; }

PASO_TXT[5]="Guardá en sin-pass.txt el contenido de usuarios.passwd SIN el campo 2 (la x)."
PASO_AYUDA[5]="Dos caminos: pedir los campos 1 y del 3 en adelante (-f1,3-), o pedir el 2 y
agregar la opción que invierte la selección."
PASO_AYUDA2[5]="cut te deja elegir los campos que querés, pero también 'todos menos estos': con
--complement, la lista de -f pasa a ser la de los que se SACAN. Así no tenés que
saber cuántos campos hay después del que querés sacar."
PASO_SOL[5]='cut -d: -f2 --complement usuarios.passwd > sin-pass.txt'
PASO_OK[5]="Cada línea con 6 campos: el de la x desapareció y los demás quedaron unidos con ':'.
--complement invirtió la selección: -f2 pasó a ser 'todos menos el 2'.
-f1,3- da lo mismo ('el 1 y del 3 al final'). --complement es más cómodo cuando la
columna está en el medio y no sabés cuántas hay después."
verificar_5() { check_contenido "sin-pass.txt no tiene el campo 2" sin-pass.txt "$(sed 's/^\([^:]*\):[^:]*:/\1:/' <<< "$PASSWD")"$'\n'; }

cierre() {
    cat <<'EOF'
  1. ¿Por qué  cut -f1 usuarios.passwd  devuelve la línea entera, sin error?
  2. ¿Por qué cut da campos vacíos con columnas separadas por varios espacios?
  3. ¿Qué diferencia hay entre -f y -c?
EOF
}
