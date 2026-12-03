# Lección del Aula · cut y tr, parte 3 de 3: los finales de línea de Windows (desbloquea "cut-tr")
# Versión 4 (cápsula). Cierra la serie cut → tr → finales-linea.
LECCION_ID=finales-linea
LECCION_VERSION=4
LECCION_TITULO="Cortar y traducir 3/3: los finales de línea de Windows, el famoso ^M"
LECCION_ATOMO=cut-tr
LECCION_MINUTOS=20
LECCION_COMANDOS="od file"
# chmod +x en el demo 2 (para correr un script): se explica ahí; su lección es la de permisos
LECCION_ADELANTA="chmod"
LECCION_APRENDES="Linux termina las líneas con \n y Windows con \r\n; verlo: cat -A (^M), od -c y file (CRLF); por qué un script de Windows da 'bad interpreter'; arreglarlo: tr -d '\r'"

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

TEORIA_TIT[1]="Los finales de línea: \\n, \\r\\n y el famoso ^M"
teoria_1() {
    cat <<'EOF'
Cada línea de un archivo de texto termina con un carácter invisible. Y no todos los
sistemas usan el mismo:

   Linux, macOS     \n         (LF, "salto de línea")
   Windows          \r\n       (CR LF: "retorno de carro" + salto de línea)

Cuando un archivo hecho en Windows llega a Linux, cada línea trae un \r de más, justo
antes del \n. No se ve, pero está. Tres formas de verlo:

   $ cat -A windows.txt              $ od -c windows.txt | head -n 1
   linea uno^M$                      0000000   l   i   n   e   a       u   n   o  \r  \n
                                     (od muestra cada byte: ahí está el \r)
   $ file windows.txt
   windows.txt: ASCII text, with CRLF line terminators

   En cat -A, el ^M es el \r y el $ marca dónde termina la línea.

¿Por qué importa? Porque para Linux ese \r es parte del texto.

   Un script escrito en Windows:   #!/bin/bash\r\n
                                   echo hola\r\n
   $ ./script.sh
   bash: ./script.sh: /bin/bash^M: bad interpreter: No such file or directory

   Lo que pasa por dentro: el sistema lee la primera línea (#!) para saber con qué
   programa correr el script, y el nombre que encuentra es "/bin/bash\r", con el \r
   pegado. Ese programa no existe. El error parece absurdo ("¡/bin/bash existe!"),
   pero está diciendo la verdad: el ^M es parte del nombre.

La solución: borrar el \r.
   tr -d '\r' < windows.txt > unix.txt       con tr (a un archivo NUEVO)
   dos2unix archivo                          si está instalado

Demos 1 y 2: los ^M vistos de tres formas, y un script que se rompe por eso.
EOF
}

TEORIA_TIT[2]="Errores típicos, machete y dónde leerlo"
teoria_2() {
    cat <<'EOF'
  ✘ /bin/bash^M: bad interpreter
    Finales de línea de Windows.              → tr -d '\r' < s.sh > s2.sh
  ✘ tr -d '\r' < f > f
    > vacía el archivo antes de que tr lo lea.   → a un archivo NUEVO, y después mv
  ✘ 'el archivo se ve bien'
    El \r no se ve en pantalla.               → cat -A, od -c o file

Machete:

  cat -A f      ^M es el \r · $ es el fin de línea
  od -c f       cada byte: \r \n
  file f        'with CRLF line terminators'
  tr -d '\r' < f > g      de Windows a Unix (dos2unix, si está instalado)

Dónde leerlo:

  man ascii →  la tabla de caracteres, con el \r (CR, 13) y el \n (LF, 10)
  man od    →  /-c

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    printf '%s\n' "$PASSWD" > usuarios.passwd
    printf '%s\n' "$CODIGOS" > codigos.txt
    printf '%s\n' ana beto carla > nombres.txt
    printf '%s\n' "$ESPACIOS" > espacios.txt
    printf 'linea uno\r\nlinea dos\r\nlinea tres\r\n' > windows.txt
    printf 'echo hola\r\necho chau\r\n' > roto.sh   # un script hecho en Windows (paso 4)
}

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="los finales de línea de Windows, de tres formas"
DEMO_CMD[1]="cat -A windows.txt
od -c windows.txt | head -n 2
file windows.txt
tr -d '\\r' < windows.txt | cat -A"
DEMO_TXT[1]="cat -A muestra ^M (el \\r) antes de cada \$ (fin de línea). od -c muestra los bytes
uno por uno: ahí está el \\r antes del \\n. file lo dice con palabras: CRLF. Después de
tr -d '\\r', los ^M desaparecen."

DEMO_TIT[2]="por dentro: el ^M que rompe un script (chmod da permiso: lección de permisos)"
DEMO_CMD[2]="printf '#!/bin/bash\\r\\necho hola\\r\\n' > script.sh
chmod +x script.sh
cat -A script.sh
./script.sh
tr -d '\\r' < script.sh > arreglado.sh
chmod +x arreglado.sh
./arreglado.sh"
DEMO_TXT[2]="El sistema lee la primera línea para saber con qué programa correr el script, y
encuentra '/bin/bash' con un \\r pegado: ese programa no existe. Por eso el error dice
'/bin/bash^M: bad interpreter'. Sin los \\r, el mismo script funciona. (chmod +x le da
permiso de ejecución al archivo, para poder correrlo con ./: lo ves en la lección de
permisos.)"

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TXT[3]="windows.txt viene de Windows (cada línea termina en \\r\\n). Guardá en unix.txt el
mismo texto con finales de línea de Unix."
PASO_AYUDA[3]="Hay que borrar el carácter \\r. tr -d lo entiende escrito así, entre comillas."
PASO_AYUDA2[3]="Cada línea de windows.txt termina con dos caracteres invisibles: \\r y después
\\n. Unix usa solo el \\n. Si borrás todos los \\r, queda cada línea con su \\n y nada
más. tr entiende la secuencia '\\r' (barra y r, entre comillas simples) como ese
carácter."
PASO_SOL[3]="tr -d '\\r' < windows.txt > unix.txt"
PASO_OK[3]="tr -d '\\r' borró el retorno de carro de cada línea, y quedaron los finales de Unix.
Comprobalo con cat -A unix.txt: ya no hay ^M antes del \$. Y file unix.txt ya no dice
CRLF.
Es exactamente lo que arregla el 'bad interpreter: /bin/bash^M' de un script hecho
en Windows (demo 2). dos2unix hace lo mismo, si está instalado."
verificar_3() {
    check_contenido "unix.txt tiene el texto con finales de Unix" unix.txt $'linea uno\nlinea dos\nlinea tres\n'
}

PASO_TIPO[1]=respuesta
PASO_TXT[1]="Mirá windows.txt con cat -A. ¿Qué aparece al final de cada línea, justo antes del \$?"
PASO_RESP[1]='^M|^m|m'
PASO_AYUDA[1]="cat -A muestra los caracteres invisibles. El \$ marca el fin de la línea."
PASO_AYUDA2[1]="cat -A windows.txt: cada línea termina en dos caracteres, el que ves antes del \$ y el \$.
El primero es la forma que tiene cat -A de mostrar el \\r: un circunflejo y una letra."
PASO_SOL[1]='echo ^M'
PASO_OK[1]="^M: así muestra cat -A el \\r (el 'retorno de carro', el carácter 13). Es la M porque es
la letra 13 del abecedario inglés, y el ^ quiere decir 'con Control'.
El \$ es el \\n: cat -A lo muestra al final de cada línea, sea de Windows o de Linux."

PASO_TIPO[2]=respuesta
PASO_TXT[2]="Según file, ¿con qué terminadores de línea está escrito windows.txt? (las 4 letras)"
PASO_RESP[2]='CRLF|crlf'
PASO_AYUDA[2]="file mira el contenido de un archivo y te dice qué es, con palabras."
PASO_AYUDA2[2]="file windows.txt dice 'ASCII text, with … line terminators'. Las 4 letras son las de
los dos caracteres: Carriage Return y Line Feed."
PASO_SOL[2]='file windows.txt | grep -o CRLF'
PASO_OK[2]="CRLF: Carriage Return (\\r) + Line Feed (\\n), el final de línea de Windows.
Un archivo de Linux diría solo 'ASCII text' (o 'UTF-8 text'), sin nada de terminadores.
file es lo más rápido para preguntar '¿esto viene de Windows?'."

PASO_TXT[4]="roto.sh es un script escrito en Windows. Guardá en arreglado.sh el mismo script, con
finales de línea de Unix."
PASO_AYUDA[4]="Lo mismo que el paso anterior, con otro archivo."
PASO_AYUDA2[4]="tr -d '\\r' < roto.sh > arreglado.sh. Comprobalo con cat -A arreglado.sh: ya no hay ^M.
Y bash arreglado.sh lo corre sin errores raros."
PASO_SOL[4]="tr -d '\\r' < roto.sh > arreglado.sh"
PASO_OK[4]="Listo: bash arreglado.sh dice hola y chau. Con roto.sh, cada comando llevaba un \\r
pegado: 'echo hola\\r' imprime hola y un retorno invisible, y en la primera línea de un
script (#!/bin/bash\\r) rompe todo con 'bad interpreter' (demo 2)."
verificar_4() { check_contenido "arreglado.sh es el script sin los \\r" arreglado.sh $'echo hola\necho chau\n'; }

cierre() {
    cat <<'EOF'
  1. ¿Qué diferencia hay entre el final de línea de Linux y el de Windows?
  2. ¿Qué es el ^M que muestra cat -A? ¿Con qué otros dos comandos lo ves?
  3. ¿Por qué un script hecho en Windows da "bad interpreter"? ¿Cómo lo arreglás?
EOF
}
