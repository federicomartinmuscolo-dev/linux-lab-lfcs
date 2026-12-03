# Lección del Aula · diff, parte 3 de 3: ¿son iguales? (desbloquea el átomo "diff-parche")
# Versión 4 (cápsula). Cierra la serie diff → patch → cmp.
LECCION_ID=cmp
LECCION_VERSION=4
LECCION_TITULO="diff 3/3: ¿son iguales? Códigos de salida, cmp y los invisibles"
LECCION_ATOMO=diff-parche
LECCION_MINUTOS=20
LECCION_COMANDOS="cmp"
LECCION_APRENDES="el código de salida de diff: 0, 1 y 2; cmp compara byte por byte, y cmp -s solo responde; cat -A muestra lo invisible; diff -w y --strip-trailing-cr"

ORIG='# configuración de la app
host=localhost
puerto=8080
modo=desarrollo
log=/var/log/app.log
usuarios_max=50'
NUEVO='# configuración de la app
host=localhost
puerto=443
modo=produccion
log=/var/log/app.log
usuarios_max=50
tls=activado'
SERV='ServerName ejemplo.local
Listen 80
DocumentRoot /var/www/html
Timeout 300
KeepAlive Off'
SERV_OK='ServerName ejemplo.local
Listen 8080
DocumentRoot /var/www/html
Timeout 300
KeepAlive On'
BASE='[red]
ip=10.0.0.5
mascara=255.255.255.0
puerta=10.0.0.1'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: a veces no querés leer, querés un sí o un no"
teoria_1() {
    cat <<'EOF'
Repaso: diff te escribe las diferencias (parte 1) y patch las aplica (parte 2).
A veces no querés LEER un diff: querés una respuesta, sí o no. Para eso está el
código de salida: lo mirás con echo $? justo después (y los scripts, con if: lección
de scripts).

cmp: la pregunta más directa

   cmp compara BYTE por byte, sin pensar en líneas.
   $ cmp base.conf versiones/v1.conf
   base.conf versiones/v1.conf differ: byte 15, line 2     ← dónde está la primera
   $ cmp -s base.conf versiones/v2.conf; echo $?
   0                                                       ← -s: callado, solo el código

   Para "¿son idénticos?", cmp -s es lo más rápido: corta en la primera diferencia.

Los invisibles: cuando "parece igual" pero no lo es

   Espacios al final de una línea, tabulaciones en vez de espacios, o el fin de línea
   de Windows (\r\n en vez de \n). En pantalla no se ven, pero diff y cmp sí los ven.
   Para verlos, cat -A:

   $ cat -A versiones/v3.conf
   ip=10.0.0.5   $          ← los espacios antes del $ (el $ marca el fin de línea)
   $ printf 'hola\r\n' | cat -A
   hola^M$                  ← ^M es el \r de Windows

   Si querés que diff los ignore:
   diff -w a b                     ignora TODOS los espacios y tabulaciones
   diff --strip-trailing-cr a b    ignora el \r de Windows

Muchos archivos contra uno: cmp -s con cada uno, y && para anotar solo los iguales:
   cmp -s versiones/v1.conf base.conf && echo v1.conf >> iguales.txt
   (con un bucle for lo hacés de una para todos: lección de bucles)

Demos 1 y 2: los códigos de salida y los invisibles.
EOF
}

TEORIA_TIT[2]="Errores típicos, machete y dónde leerlo"
teoria_2() {
    cat <<'EOF'
Los errores que más aparecen, y POR QUÉ pasan:

  ✘ diff dice que son distintos y a la vista son iguales
    Espacios al final, tabulaciones o \r de Windows.   → cat -A para verlos
  ✘ echo $? dos comandos después
    $? es el código del ÚLTIMO comando: miralo justo después del diff o del cmp.
  ✘ decidir 'son iguales' mirando con cat
    Lo invisible no se ve. Para 'idénticos', cmp -s y el código.

Machete:

  diff a b; echo $?        0 iguales · 1 distintos · 2 error
  cmp a b                  dónde está la primera diferencia (byte y línea)
  cmp -s a b               callado: solo el código
  cat -A f                 ver espacios, tabs (^I) y \r (^M) · el $ es el fin de línea
  diff -w · diff --strip-trailing-cr   ignorar espacios · ignorar el \r

Dónde leerlo:

  man diff    →  /-w   /EXIT STATUS
  man cmp     →  /-s

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    mkdir -p versiones
    printf '%s\n' "$ORIG" > app.conf.orig
    printf '%s\n' "$NUEVO" > app.conf.nuevo
    printf '%s\n' "$SERV" > servidor.conf
    printf '%s\n' "$SERV_OK" > .arreglado
    diff -u --label a/servidor.conf --label b/servidor.conf servidor.conf .arreglado > arreglo.patch
    rm .arreglado
    printf '%s\n' "$BASE" > base.conf
    sed 's/10.0.0.5/10.0.0.9/' base.conf > versiones/v1.conf
    cp base.conf versiones/v2.conf
    sed 's/^ip=10.0.0.5$/ip=10.0.0.5   /' base.conf > versiones/v3.conf
    cp base.conf versiones/v4.conf
    printf '%s\n' "${SERV/Listen 80/Listen 9090}" > tocado.conf   # para la demo 5: alguien ya tocó Listen
}

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="el código de salida: la respuesta para los scripts"
DEMO_CMD[1]='diff -q base.conf versiones/v1.conf; echo "código de diff: $?"
cmp -s base.conf versiones/v2.conf; echo "código de cmp: $?"
cmp base.conf versiones/v1.conf
diff base.conf no-existe.conf; echo "código: $?"'
DEMO_TXT[1]="1 = distintos, 0 = idénticos, 2 = error (el archivo no existe). cmp -s no imprime
nada: solo el código. Sin -s, cmp te dice en qué byte y línea está la primera
diferencia."

DEMO_TIT[2]="los invisibles: cuando parece igual y no lo es"
DEMO_CMD[2]="cat versiones/v3.conf
cat -A versiones/v3.conf
diff base.conf versiones/v3.conf
diff -w base.conf versiones/v3.conf && echo 'con -w: iguales'
printf 'ip=10.0.0.5\r\n' | cat -A"
DEMO_TXT[2]="A simple vista v3.conf es igual a base.conf. cat -A muestra los 3 espacios antes del
\$ (fin de línea). diff los ve y marca la línea; con -w los ignora. La última línea
muestra un fin de línea de Windows: el ^M es el \\r que vas a encontrar en archivos
editados en Windows."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TIPO[1]=respuesta
PASO_TXT[1]="¿Qué código de salida (\$?) da diff al comparar base.conf con versiones/v2.conf?"
PASO_RESP[1]='0'
PASO_AYUDA[1]="Corré el diff y, en el comando siguiente, echo \$? ."
PASO_AYUDA2[1]="\$? guarda el código de salida del ÚLTIMO comando. diff responde con él: 0 si
son iguales, 1 si son distintos, 2 si hubo un error. Ojo: si entre el diff y el echo
corrés otro comando, \$? ya es el de ese otro."
PASO_SOL[1]='diff -q base.conf versiones/v2.conf > /dev/null; echo $?'
PASO_OK[1]="0 = idénticos. diff no imprimió nada porque no había nada que convertir.
Por eso  if diff -q a b > /dev/null; then …  funciona en un script: if solo mira el
código, y 0 es 'sí'.
Con v1.conf te habría dado 1, y con un archivo que no existe, 2."

PASO_TIPO[2]=respuesta
PASO_TXT[2]="¿Y qué código da diff si uno de los dos archivos no existe? Probalo con base.conf y
no-existe.conf."
PASO_RESP[2]='2'
PASO_AYUDA[2]="El mismo truco: el diff, y en el comando siguiente echo \$? ."
PASO_AYUDA2[2]="diff base.conf no-existe.conf avisa el error por stderr ('No such file or directory'), y
su código lo dice también. echo \$? justo después."
PASO_SOL[2]='diff base.conf no-existe.conf 2>/dev/null; echo $?'
PASO_OK[2]="2: hubo un error, diff no pudo comparar. Es distinto de 1 (comparó, y son distintos).
En un script importa: if diff -q a b trata el 2 igual que el 1 ('no'), y quizás querías
enterarte de que el archivo no estaba. Ahí se mira el número: [ \$? = 2 ] (lo ves en la lección de scripts)."

PASO_TIPO[3]=respuesta
PASO_TXT[3]="Según cmp, ¿en qué línea está la primera diferencia entre base.conf y versiones/v1.conf?
(solo el número)"
PASO_RESP[3]='2'
PASO_AYUDA[3]="cmp sin -s te dice dónde está la primera diferencia."
PASO_AYUDA2[3]="cmp base.conf versiones/v1.conf imprime 'differ: byte N, line M'. El byte es la posición
contando desde el principio del archivo; la línea, el número de línea."
PASO_SOL[3]='echo 2   # cmp base.conf versiones/v1.conf dice: differ: byte 15, line 2'
PASO_OK[3]="Línea 2: la ip (10.0.0.5 contra 10.0.0.9). cmp corta en la PRIMERA diferencia: no te dice
si hay más. Para verlas todas, diff.
cmp sirve para cualquier archivo, también binarios (una imagen, un .tar), donde diff solo
te diría 'Binary files differ'."

PASO_TXT[4]="Escribí en iguales.txt los nombres de los archivos de versiones/ que son IDÉNTICOS
a base.conf (solo el nombre, como v2.conf, uno por línea)."
PASO_AYUDA[4]="Compará base.conf contra cada uno (diff -q o cmp -s) y anotá los iguales. Podés
escribir iguales.txt a mano. Otra vía: sha256sum de todos, y mirás qué huellas
coinciden."
PASO_AYUDA2[4]="Para 'idéntico' alcanza con el código de salida: cmp -s no imprime nada y
devuelve 0 si son iguales byte por byte, y && corre lo que sigue solo si dio 0. Uno por
archivo:  cmp -s versiones/v1.conf base.conf && echo v1.conf >> iguales.txt  (y así con
los cuatro). Ojo con uno que PARECE igual: mirá los cuatro con cat -A."
PASO_SOL[4]='cmp -s versiones/v1.conf base.conf && echo v1.conf >> iguales.txt
cmp -s versiones/v2.conf base.conf && echo v2.conf >> iguales.txt
cmp -s versiones/v3.conf base.conf && echo v3.conf >> iguales.txt
cmp -s versiones/v4.conf base.conf && echo v4.conf >> iguales.txt'
PASO_OK[4]="v2 y v4. v3 PARECE igual, pero tiene espacios al final de una línea: para cmp
(byte por byte) eso ya es otro archivo.
Si lo hubieras decidido mirando con cat, habrías puesto v3 también: los espacios al
final no se ven. cat -A versiones/v3.conf los muestra antes del \$.
Este es el error típico del desafío: confiar en lo que se ve."
verificar_4() { check_conjunto "iguales.txt tiene los archivos idénticos a base.conf" iguales.txt $'v2.conf\nv4.conf'; }

PASO_TIPO[5]=respuesta
PASO_TXT[5]="Para cerrar: ¿cuál de los archivos de versiones/ PARECE igual a base.conf cuando lo mirás con
cat, pero no lo es? (solo el nombre)"
PASO_RESP[5]='v3.conf|v3|versiones/v3.conf'
PASO_AYUDA[5]="Es el que te hizo dudar en el paso anterior: se ve igual, y cmp dice que no."
PASO_AYUDA2[5]="cat -A muestra lo invisible: los espacios al final quedan antes del \$ que marca el fin
de línea. Miralos con cat -A versiones/v1.conf, v2, v3 y v4."
PASO_SOL[5]='echo v3.conf'
PASO_OK[5]="v3.conf: tiene espacios al final de la línea de la ip. cat -A los muestra antes del \$.
Si el problema fuera el fin de línea de Windows, verías ^M antes del \$.
diff -w base.conf versiones/v3.conf los ignora: dice que son iguales."

cierre() {
    cat <<'EOF'
  1. ¿Qué significan los códigos 0, 1 y 2 de diff y de cmp?
  2. ¿Cuándo usás cmp -s en vez de diff?
  3. Dos archivos se ven iguales con cat pero cmp dice que difieren. ¿Qué puede ser
     y cómo lo comprobás?
EOF
}
