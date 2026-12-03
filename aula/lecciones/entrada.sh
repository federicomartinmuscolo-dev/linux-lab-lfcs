# Lección del Aula · tee y la entrada, parte 2 de 2: llenar la entrada estándar (desbloquea
# "tee-entrada"). Versión 4 (cápsula). Cierra la serie tee-entrada → entrada.
LECCION_ID=entrada
LECCION_VERSION=4
LECCION_TITULO="tee 2/2: la entrada estándar, tres formas de llenarla (< <<< <<)"
LECCION_ATOMO=tee-entrada
LECCION_MINUTOS=20
LECCION_COMANDOS="< <<< <<"
# tr (el programa que solo lee stdin) y od -c (demo 3) se explican ahí; sus lecciones vienen después
LECCION_ADELANTA="tr od"
LECCION_APRENDES='hay programas que solo leen la entrada estándar (la manguera 0); cmd < archivo: el archivo entra por la 0; cmd <<< "texto": una línea, sin archivo; cmd << EOF … EOF: varias líneas; con <, el programa no sabe el nombre del archivo'

SONDA_OUT='OK disco
WARN memoria al 85%
OK red
OK usuarios'
PALABRAS='servidor
base de datos
copia de seguridad'
BITACORA='lunes: instalé nginx
martes: renové el certificado'
HISTORICO='== chequeos anteriores =='

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: la entrada estándar, y tres formas de llenarla"
teoria_1() {
    cat <<'EOF'
Hasta acá todo fue sobre la SALIDA. Ahora la manguera 0, stdin: lo que le entra.

Muchos programas, si no les das un archivo, leen de stdin: cat, grep, wc. Y algunos SOLO
leen de stdin y no aceptan nombres de archivo. El clásico es tr (cambia letras: lo ves en
la lección de tr):

   $ tr a-z A-Z palabras.txt
   tr: operando adicional 'palabras.txt'           ← no acepta archivos

Tres formas de llenar stdin sin el teclado:

1) cmd < archivo          el archivo entra por stdin

   bash abre el archivo y lo enchufa en la manguera 0. El programa no sabe cómo se
   llama: solo ve datos que llegan. Se nota con wc:

   $ wc -l palabras.txt              $ wc -l < palabras.txt
   3 palabras.txt                    3                  ← no sabe el nombre

2) cmd <<< "texto"        here-string: UNA línea de texto, sin archivo

   $ tr a-z A-Z <<< "hola mundo"
   HOLA MUNDO

   Dos cosas que muerden:
   - Las comillas valen como siempre: "…" reemplaza $variables y $(comandos), y
     '…' no toca nada.        tr a-z A-Z <<< "$USER"   →  ALUMNO
   - Bash le agrega un salto de línea al final:
         $ wc -c <<< "hola"          →  5      (h o l a \n)
         $ printf 'hola' | wc -c     →  4
     Casi nunca importa. Con un hash o un base64, sí (lección de binarios).

3) cmd << EOF … EOF       here-document: VARIAS líneas, hasta la palabra de cierre

   $ tr a-z A-Z << EOF
   > primera línea                    ← el > es bash pidiendo la línea siguiente
   > segunda línea
   > EOF
   PRIMERA LÍNEA
   SEGUNDA LÍNEA

   - EOF no es mágica: es la palabra que elegís (FIN, END…). La de cierre tiene que
     estar SOLA en su línea y pegada al margen. Con un espacio adelante, bash no la
     reconoce y sigue leyendo hasta el final.
   - << EOF reemplaza variables y comandos adentro; << 'EOF' (con comillas) deja
     todo literal. Es la misma regla de las comillas simples.
Demos 1 a 4: un programa que solo lee stdin, el nombre que wc no ve, el salto de
línea extra del here-string y un here-document con y sin comillas.
EOF
}

TEORIA_TIT[2]="Errores típicos, machete y dónde leerlo"
teoria_2() {
    cat <<'EOF'
  ✘ cmd >> log | grep X > r.txt   y r.txt vacío: la 1 se fue al archivo, al pipe no llega
                                                   → cmd | tee -a log | grep X > r.txt
  ✘ cmd | tee log   y no están los errores: el pipe lleva solo stdout  → cmd 2>&1 | tee log
  ✘ cmd | tee log   todos los días: tee sin -a vacía, como >           → tee -a
  ✘ sudo echo x >> /etc/f   y Permission denied: la redirección la hace bash, como vos
                                                   → echo x | sudo tee -a /etc/f
  ✘ tee notas.txt  solo, y parece colgado: espera el teclado (Ctrl+D termina)
  ✘ un here-document que no termina nunca: la palabra de cierre tiene que estar sola

Machete:
  cmd | tee f · tee -a f · tee a b · tee f > /dev/null · cmd 2>&1 | tee f
  cmd < f   el archivo entra por stdin · cmd <<< "$var"  una línea · cmd << 'EOF' … EOF

Dónde leerlo:

  man tee  →  /-a   ·   man bash  →  /^REDIRECTION   /Here Strings   /Here Documents

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    {
        echo '#!/usr/bin/env bash'
        echo 'echo "OK disco"'
        echo 'echo "WARN memoria al 85%"'
        echo 'echo "OK red"'
        echo 'echo "ERROR servicio de correo caído" >&2'
        echo 'echo "OK usuarios"'
    } > sonda
    {
        echo '#!/usr/bin/env bash'
        echo '# mayus: pasa a mayúsculas lo que le llega por la ENTRADA ESTÁNDAR. No acepta archivos.'
        echo 'if [ $# -gt 0 ]; then echo "mayus: no acepto archivos; solo leo de la entrada estándar" >&2; exit 1; fi'
        echo "tr '[:lower:]' '[:upper:]'"
    } > mayus
    chmod +x sonda mayus
    printf '%s\n' "$PALABRAS" > palabras.txt
    printf '%s\n' "$BITACORA" > bitacora.txt
    printf '%s\n' "$HISTORICO" > historico.log
}

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="un programa que solo lee de stdin"
DEMO_CMD[1]='./mayus palabras.txt
./mayus < palabras.txt
tr a-z A-Z palabras.txt
tr a-z A-Z < palabras.txt'
DEMO_TXT[1]="mayus y tr rechazan el nombre del archivo. Con < les llega el CONTENIDO por la
manguera 0, y funcionan. Ellos nunca abrieron el archivo: lo abrió bash."

DEMO_TIT[2]="con < el programa no sabe cómo se llama el archivo"
DEMO_CMD[2]='wc -l palabras.txt
wc -l < palabras.txt
cat palabras.txt | wc -l'
DEMO_TXT[2]="Con el nombre como argumento, wc abre el archivo y lo nombra en la salida. Con <,
wc solo recibe datos: muestra el número y nada más. El cat con pipe da lo mismo que <,
pero con un proceso de más."

DEMO_TIT[3]="here-string: comillas y el salto de línea extra (od muestra cada byte: lección de finales de línea)"
DEMO_CMD[3]="./mayus <<< \"mi carpeta es \$HOME\"
./mayus <<< 'mi carpeta es \$HOME'
wc -c <<< \"hola\"
printf 'hola' | wc -c
od -c <<< \"hola\""
DEMO_TXT[3]="Con comillas dobles, bash reemplazó \$HOME; con simples, lo dejó literal.
'hola' tiene 4 letras, pero por <<< llegaron 5 bytes: od -c (muestra cada byte) muestra el \\n que agregó
bash al final. printf no lo agrega."

DEMO_TIT[4]="here-document con y sin comillas"
DEMO_UNO[4]=1
DEMO_CMD[4]="./mayus <<EOF
usuario: \$USER
EOF
./mayus <<'EOF'
usuario: \$USER
EOF"
DEMO_TXT[4]="Las líneas hasta la palabra de cierre entraron por stdin. Con <<EOF bash reemplazó
\$USER por tu usuario; con <<'EOF' quedó literal. La palabra de cierre está sola en su
línea y pegada al margen: si no, el here-document no termina."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TXT[1]="./mayus pasa texto a mayúsculas, pero NO acepta archivos como argumento (probalo).
Pasale palabras.txt con una redirección de ENTRADA y guardá el resultado en MAYUS.txt"
PASO_AYUDA[1]="./mayus solo lee de la entrada estándar. Con < archivo, bash enchufa el archivo en
su manguera 0. La salida la guardás con >, como siempre: las dos redirecciones van en
el mismo comando."
PASO_AYUDA2[1]="Antes de arrancar ./mayus, bash hace dos cosas: abre palabras.txt para LEER y
lo enchufa en la manguera 0, y crea MAYUS.txt para ESCRIBIR y lo enchufa en la 1.
Recién ahí arranca mayus, que lee de su 0 y escribe en su 1 sin saber que del otro
lado hay archivos. Acá el orden de las dos redirecciones no importa: tocan mangueras
distintas."
PASO_SOL[1]='./mayus < palabras.txt > MAYUS.txt'
PASO_OK[1]="Entró por un lado y salió por el otro: bash enchufó palabras.txt en la manguera 0
de mayus y MAYUS.txt en la 1.
mayus nunca supo cómo se llamaban los archivos: para él solo había datos entrando y
saliendo. Por eso un programa que 'no acepta archivos' igual los puede procesar.
tr funciona solo así:  tr a-z A-Z < palabras.txt"
verificar_1() { check_contenido "MAYUS.txt tiene palabras.txt en mayúsculas" MAYUS.txt "$(tr '[:lower:]' '[:upper:]' <<< "$PALABRAS")"$'\n'; }

PASO_TXT[2]="Pasale a ./mayus el texto  hola mundo  SIN crear archivos y sin echo ni pipe, y guardá
el resultado en saludo.txt"
PASO_AYUDA[2]="Hay una redirección de entrada que recibe un texto directamente, sin archivo: el
here-string, con tres signos <. El texto va entre comillas."
PASO_AYUDA2[2]="Con  <<< \"texto\"  bash arma él mismo una entrada con ese texto (más un salto de
línea al final) y la enchufa en la manguera 0 de mayus. Es como un archivo de una
línea que nunca existió en el disco. Después,  > saludo.txt  enchufa la manguera 1
en el archivo."
PASO_SOL[2]='./mayus <<< "hola mundo" > saludo.txt'
PASO_OK[2]="<<< le pasó \"hola mundo\" a mayus por stdin, sin echo, sin pipe y sin archivo
intermedio.
Bash le agregó un salto de línea al final: por eso saludo.txt termina en una línea
completa. Casi siempre es lo que querés, pero acordate cuando calcules un hash o un
base64 (lección de binarios).
Brilla con variables:  ./mayus <<< \"\$nombre\"  le pasa el valor de la variable directo."
verificar_2() {
    check_contenido "saludo.txt dice HOLA MUNDO" saludo.txt $'HOLA MUNDO\n'
    if usado '<<<'; then pass "usaste un here-string"; else fail "usaste un here-string" "un comando con <<<" "no lo veo en tu historial"; fi
}

PASO_TXT[3]="Pasale a ./mayus tres líneas (uno, dos y tres, una por línea) con un HERE-DOCUMENT y
guardá el resultado en lista.txt"
PASO_AYUDA[3]="Para varias líneas, el here-document: << y una palabra de cierre que elegís vos.
Escribís las líneas y terminás con esa palabra sola en una línea (mirá el demo 4). La
redirección de salida puede ir antes del <<."
PASO_AYUDA2[3]="Cuando bash ve  << FIN , se pone a leer las líneas que siguen (te muestra el >
de continuación) y las junta hasta una línea que diga exactamente FIN, sola y sin
espacios. Todo eso lo enchufa en la manguera 0 de mayus. La forma:
./mayus > lista.txt << FIN   y en las líneas siguientes: uno, dos, tres, FIN."
PASO_SOL[3]="./mayus > lista.txt <<'EOF'
uno
dos
tres
EOF"
PASO_OK[3]="Bash juntó las tres líneas hasta la palabra de cierre y se las dio a mayus por
stdin, de una.
Here-string para una línea, here-document para varias: los dos llenan la manguera 0.
El uso más común en la vida real es escribir un archivo desde un script:
cat > config.txt << 'EOF' … EOF . Con las comillas en 'EOF', lo de adentro queda literal."
verificar_3() {
    check_contenido "lista.txt tiene UNO, DOS y TRES" lista.txt $'UNO\nDOS\nTRES\n'
    if usado "(^|[^<])<<-?[[:space:]]*['\"]?[A-Za-z_]"; then pass "usaste un here-document"; else fail "usaste un here-document" "un comando con << PALABRA" "no lo veo en tu historial"; fi
}

PASO_TIPO[4]=respuesta
PASO_TXT[4]="Para cerrar: corré  wc -l < palabras.txt . ¿Aparece el nombre del archivo en la salida? (si o no)"
PASO_RESP[4]='no'
PASO_AYUDA[4]="Comparalo con wc -l palabras.txt (sin el <)."
PASO_AYUDA2[4]="Con <, el que abre el archivo es bash, y wc solo ve datos llegando por su manguera 0: no
tiene idea de cómo se llama el archivo."
PASO_SOL[4]='wc -l < palabras.txt | grep -q palabras && echo si || echo no'
PASO_OK[4]="No: solo el número. Por eso, en un script, wc -l < archivo es la forma de quedarte con
el número limpio, sin tener que cortar el nombre.
Mismo dato, distinta forma de llegar: por argumento (el programa lo abre) o por la 0 (lo
abre bash)."

cierre() {
    cat <<'EOF'
  1. ¿Qué diferencia hay entre  wc -l f  y  wc -l < f ?
  2. ¿Cuándo usás <<< y cuándo << ?
  3. ¿Por qué hay programas, como tr, que no aceptan un nombre de archivo?
EOF
}
