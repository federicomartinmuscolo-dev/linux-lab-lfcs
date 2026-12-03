# Lección del Aula · buscar ayuda, parte 2 de 2: las secciones, whatis y apropos (desbloquea
# "buscar-ayuda"). Versión 4 (cápsula). Cierra la serie buscar-ayuda → secciones.
LECCION_ID=secciones
LECCION_VERSION=4
LECCION_TITULO="Buscar ayuda 2/2: las secciones del manual, whatis y apropos"
LECCION_ATOMO=buscar-ayuda
LECCION_MINUTOS=20
LECCION_COMANDOS="whatis apropos tac nl"
LECCION_APRENDES='el manual tiene secciones: 1 comandos, 5 formatos de archivo, 8 administración; man 5 passwd abre la de la sección 5; whatis: qué es algo, en una línea; apropos palabra: buscar el comando por lo que hace (en inglés)'

POEMA='Caminante, son tus huellas
el camino y nada más;
caminante, no hay camino,
se hace camino al andar.'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: el manual tiene secciones, y whatis y apropos lo recorren"
teoria_1() {
    cat <<'EOF'
El manual está dividido en SECCIONES numeradas. La misma palabra puede tener una
página en varias. Por ejemplo, passwd es un comando (cambia tu contraseña: lo ves en la
lección de cuentas) y también un archivo, /etc/passwd. Cada uno tiene su página:

   1   comandos del usuario             ls, cat, passwd (el comando)
   5   formatos de archivo              passwd (el archivo /etc/passwd), hosts, fstab
   8   comandos de administración       los que suelen pedir root (Acto III en adelante)
   7   conceptos                        glob (comodines), regex, signal

   man passwd        abre la PRIMERA que encuentra: la 1, el comando
   man 5 passwd      la de la sección 5: el FORMATO del archivo /etc/passwd
   passwd(5)         así nombran las páginas a otra: el número es la sección

whatis cmd: ¿qué es esto?   (= man -f)
   $ whatis passwd
   passwd (1)    - change user password
   passwd (5)    - the password file

apropos palabra: ¿qué comando hace esto?   (= man -k)
   $ apropos reverse
   tac (1)       - Write each file to standard output, last line first.

   ⚠ apropos NO busca en el texto de las páginas: solo en la descripción de una línea.
     · las palabras van en INGLÉS: reverse, number, compress, user, disk…
     · si no encuentra nada, probá sinónimos o una palabra más corta
   apropos -s 1 palabra   solo la sección 1 · apropos -a number line  las dos palabras

Demos 1, 2 y 3: las secciones, apropos, y lo que apropos no ve.
EOF
}

TEORIA_TIT[2]="Errores típicos, machete y dónde leerlo"
teoria_2() {
    cat <<'EOF'
  ✘ abrir man y leer de arriba abajo            → /palabra, n, leés el párrafo, q
  ✘ man passwd   para los campos de /etc/passwd: abre la 1   → man 5 passwd
  ✘ apropos "cómo comprimir"   y "nada apropiado": va en inglés  → apropos compress
  ✘ ls --help | grep size   con el --help en español  → grep -i tamaño
  ✘ ls --help | grep -C   y grep se queja        → grep -- -C
  ✘ man cd   y "No manual entry": cd es parte de bash   → help cd (lección de más ayuda)

Machete:
  cmd --help | grep -i palabra · cmd --help | less · LANG=C cmd --help
  man cmd · man 5 archivo · whatis cmd · apropos palabra (-s 8 · -a p1 p2)
  en man:  /palabra  n  N  g  G  espacio  b  q

Dónde leerlo (sí, con lo que aprendiste hoy):

  man man      →  /^ *1 +Executable   la tabla de secciones   ·   /-k  /-f
  man apropos  →  /-a  /-s            ·   man less  →  /^ *\/pattern

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    printf '%s\n' "$POEMA" > poema.txt
}

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="las secciones: el mismo nombre, varias páginas"
DEMO_CMD[1]='whatis passwd
man -w passwd
man -w 5 passwd
whatis hosts glob'
DEMO_TXT[1]="passwd tiene página en la sección 1 (el comando), en la 1ssl (de OpenSSL) y en la 5
(el formato del archivo). man sin número elige la primera; man 5 passwd, la del
archivo. hosts (los nombres de máquinas escritos a mano) está en la 5; glob, en la 7, la
de los conceptos."

DEMO_TIT[2]="apropos: buscar el comando por lo que hace"
DEMO_CMD[2]='apropos reverse
apropos -s 1 reverse
apropos -a number line
apropos "^tac"'
DEMO_TXT[2]="apropos reverse trae todo lo que tenga 'reverse' en la descripción, de todas las
secciones (las de la 3 son para programadores). -s 1 deja solo los comandos. -a pide
que estén las DOS palabras. Y como es una regex, ^tac son las que empiezan con tac:
ahí aparece también gnutac, la versión GNU."

DEMO_TIT[3]="por dentro: apropos solo ve la descripción de una línea (con la página de find: lo ves en la lección de find)"
DEMO_CMD[3]='apropos "last line first"
apropos "newer than"
man -P cat find | grep -c -- "-newer"'
DEMO_TXT[3]="'last line first' está en la descripción de tac: la encuentra. 'newer than' no está
en NINGUNA descripción, aunque la página de find la nombra muchas veces (el grep lo
cuenta). apropos busca en una base con las líneas de NAME, no adentro de las
páginas. Por eso, palabras cortas y en inglés."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TIPO[1]=respuesta
PASO_TXT[1]="¿En qué sección está la página que describe el FORMATO del archivo /etc/passwd?
(un número)"
PASO_RESP[1]='5|cinco'
PASO_AYUDA[1]="Corré whatis passwd: ¿cuál de las líneas dice 'the password file'?"
PASO_AYUDA2[1]="Cada sección del manual tiene un tema: la 1 son los comandos del usuario, la 5
los formatos de archivo, la 8 la administración. Un archivo como /etc/passwd tiene
su formato descrito en la sección de los formatos."
PASO_SOL[1]='echo 5'
PASO_OK[1]="Sección 5: los formatos de archivo. Ahí también están hosts(5),
fstab(5) y shadow(5): los archivos de configuración de /etc.
man passwd, sin número, abre la PRIMERA sección que encuentra: la 1, el comando. Por
eso, para el archivo, hay que pedir la 5.
La tabla de secciones completa está en  man man  →  /^ *1 +Executable"

PASO_TIPO[2]=uso
PASO_TXT[2]="Abrí la página de la sección 5 de passwd. Adentro, probá: espacio (bajar), b
(subir), /fields y Enter (buscar), n (siguiente), q (salir)."
PASO_USO[2]='man( .*)? (-s *)?5 +passwd|man .*passwd\.5|man .*passwd\(5\)'
PASO_AYUDA[2]="man SECCIÓN NOMBRE. La sección va ANTES del nombre."
PASO_AYUDA2[2]="Sin número, man abre la primera página que encuentra con ese nombre (la del
comando). Con el número delante, abre la de esa sección. Adentro estás en less: las
teclas de movimiento y búsqueda son las de la parte 1 de la serie (buscar-ayuda). La forma:
man _ passwd"
PASO_SOL[2]='man -P cat 5 passwd > /dev/null'
PASO_OK[2]="Ahí estaba el formato de /etc/passwd: qué es cada campo, separado por dos puntos.
Si buscaste /fields, caíste directo en la frase que dice cuántos son. Eso es buscar:
no hace falta leer lo de arriba.
q sale; si te perdiste, h te muestra todas las teclas de less."

PASO_TIPO[3]=respuesta
PASO_TXT[3]="Según man 5 passwd, ¿cuántos campos separados por ':' tiene cada línea de
/etc/passwd? (un número)"
PASO_RESP[3]='7|siete'
PASO_AYUDA[3]="Buscá adentro de la página: /fields  (o /colon). La frase lo dice con palabras,
en inglés."
PASO_AYUDA2[3]="No leas desde arriba: abrí man 5 passwd, escribí /fields y Enter. La primera
coincidencia está en la frase que describe el archivo: 'one line for each user
account, with … fields delimited by colons'. El número está escrito en letras, en
inglés."
PASO_SOL[3]='echo 7'
PASO_OK[3]="Siete: 'with seven fields delimited by colons'. Abajo de esa frase, la página
describe cada uno: usuario, contraseña (x), UID, GID, descripción, home y shell.
Es el mismo /etc/passwd que cortaste con cut -d: en la lección de cut y tr: ahí lo
usaste, acá está la fuente.
Lo encontraste con una búsqueda de una palabra, sin leer la página."

PASO_TXT[4]="Hay un comando que escribe las líneas de un archivo AL REVÉS: la última primero.
Encontralo con apropos (no vale adivinar: las palabras van en inglés, como reverse
o last) y escribí su nombre en comando.txt"
PASO_AYUDA[4]="apropos PALABRA busca comandos por su descripción de una línea. Probá con
reverse, o con 'last line'."
PASO_AYUDA2[4]="apropos no busca adentro de las páginas: busca en la descripción corta de cada
una, en inglés. 'reverse' trae varias cosas (también de la sección 3, para
programadores): -s 1 deja solo los comandos. La descripción que buscás habla de
escribir cada archivo con la última línea primero."
PASO_SOL[4]='apropos -s 1 reverse > /dev/null 2>&1; echo tac > comando.txt'
PASO_OK[4]="tac: 'cat' al revés. Su descripción dice 'last line first'.
apropos lo encontró por una palabra de su descripción, aunque no sabías cómo se
llamaba. Esa es la forma de descubrir comandos que nunca viste.
Si apropos dice 'nada apropiado', probá un sinónimo o una palabra más corta, siempre
en inglés."
verificar_4() {
    [ -f comando.txt ] || { fail "existe comando.txt" "un archivo" "no existe"; return; }
    local r; r=$(tr -d ' \t\r\n' < comando.txt)
    case $r in
        tac|gnutac|rust-tac) pass "comando.txt tiene el comando que escribe al revés" ;;
        *) fail "comando.txt tiene el comando que escribe al revés" "el nombre de un comando" "${r:-vacío}" ;;
    esac
    if usado 'apropos|man +-k|whatis'; then pass "lo buscaste con apropos (o man -k)"; else fail "lo buscaste con apropos (o man -k)" "un apropos en tu historial" "no lo veo"; fi
}

PASO_TXT[5]="Con apropos, encontrá el comando que NUMERA las líneas de un archivo, y usalo
para guardar en numerado.txt el contenido de poema.txt con sus líneas numeradas."
PASO_AYUDA[5]="apropos con una palabra en inglés: number. Y después, el comando que encuentres
con poema.txt y > numerado.txt."
PASO_AYUDA2[5]="apropos number trae muchísimo (number es una palabra común). Afiná: -s 1 para
solo comandos, o -a number line para que estén las dos palabras. Va a aparecer uno de
dos letras cuya descripción es 'Number lines of files'. Usalo como cualquier
filtro: COMANDO poema.txt > numerado.txt"
PASO_SOL[5]='nl poema.txt > numerado.txt'
PASO_OK[5]="nl ('number lines') numeró las cuatro líneas del poema.
apropos -a number line te lo daba entre muy pocos resultados: dos palabras afinan
mucho más que una.
cat -n hace algo parecido, pero nl tiene opciones propias (por ejemplo, qué líneas
numerar): man nl, y buscá /-b."
verificar_5() {
    check_contenido "numerado.txt tiene el poema con las líneas numeradas" numerado.txt "$(nl <<< "$POEMA")"$'\n'
}

cierre() {
    cat <<'EOF'
  1. ¿Por qué hay dos páginas passwd? ¿Cómo abrís la que describe el archivo?
  2. ¿Qué diferencia hay entre whatis y apropos?
  3. ¿Por qué apropos 'cómo comprimir' no encuentra nada?
EOF
}
