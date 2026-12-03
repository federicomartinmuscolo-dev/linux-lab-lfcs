# Lección del Aula · tar, parte 2 de 2: las rutas internas y extraer con cuidado (desbloquea
# "tar-empaquetar"). Versión 4 (cápsula). Cierra la serie tar-empaquetar → tar-extraer. El sandbox
# trae respaldo.tar, como quedó en la parte 1.
LECCION_ID=tar-extraer
LECCION_VERSION=4
LECCION_TITULO="tar 2/2: las rutas internas, y extraer con cuidado"
LECCION_ATOMO=tar-empaquetar
LECCION_MINUTOS=25
LECCION_COMANDOS="tar"
LECCION_APRENDES='lo que escribís al crear es la ruta que queda adentro: -C CARPETA para elegirla; las rutas absolutas pierden la /; listar antes de extraer, y -C a una carpeta nueva; extraer un solo archivo por su ruta interna; --strip-components, y tar pisa sin avisar (-k)'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: las rutas internas, lo que escribís es lo que se guarda"
teoria_1() {
    cat <<'EOF'
tar guarda cada archivo con la ruta tal como se la diste al crear. Y al extraer, la
recrea a partir de la carpeta donde estás (o de la de -C). Así que la ruta que
escribís al crear decide DÓNDE van a aparecer los archivos al extraer.

   tar -czf a.tgz proyecto/src        adentro:  proyecto/src/main.c …
                                      al extraer, aparece proyecto/src/ entera

   tar -czf a.tgz -C proyecto src     adentro:  src/main.c …
                                      -C hizo que tar se parara en proyecto/ y desde
                                      ahí empaquetó src. Al extraer, aparece src/ sola

   -C afecta a lo que viene DESPUÉS en la línea, y vos no te movés de carpeta: solo
   tar, y solo para ese comando.

Las rutas absolutas pierden la / del principio:

   $ tar -cf abs.tar /home/alumno/proyecto/README.md
   tar: Removing leading `/' from member names
   adentro:  home/alumno/proyecto/README.md      ← relativa

   Es una protección: si se guardara /etc/passwd con la barra, al extraer se
   escribiría sobre TU /etc/passwd. Sin la barra, se extrae en ./etc/passwd.

Extraer solo una parte: nombrá los miembros después del archivo, con su ruta EXACTA
(la que muestra -t):

   tar -xzf entrega.tar.gz -C destino etc/db.conf     solo ese archivo, con su ruta
   tar -xzf entrega.tar.gz -C destino etc/            una carpeta entera
   Así se recupera un archivo de un respaldo de 50 GB sin extraer todo.

Sacar niveles del principio al extraer:

   tar -xzf src.tar.gz -C plano --strip-components=1
      src/main.c  →  main.c        (sacó 1 nivel: src/)
   Clásico al instalar programas que vienen empaquetados como programa-1.2/…

Dejar cosas afuera al crear, con un patrón entre comillas (para que lo use tar y no
bash):

   tar -czf x.tgz --exclude='*.log' --exclude='node_modules' proyecto

Demos 1, 2 y 3: las rutas con y sin -C, la / que se pierde, y --strip-components.
EOF
}

TEORIA_TIT[2]="Extraer con cuidado: listar antes, y lo que se pisa"
teoria_2() {
    cat <<'EOF'
Extraer un tar es escribir archivos en tu disco, con los nombres que eligió QUIEN lo
armó. Dos cosas pueden salir mal.

1) El "tarbomb": cientos de archivos sueltos en tu carpeta

   Si el tar no tiene una carpeta contenedora (adentro dice etc/, bin/, LEEME.txt y no
   entrega/etc/…), al extraerlo te llena la carpeta actual de cosas mezcladas con las
   tuyas.

   La regla de oro: antes de extraer un tar que no armaste vos, LISTALO.

      tar -tzf entrega.tar.gz | head          ¿tiene una carpeta contenedora?
      mkdir recibido && tar -xzf entrega.tar.gz -C recibido     extraelo aparte

   -C también sirve al extraer: es la carpeta de destino. Tiene que existir antes.

2) Extraer PISA sin avisar

   Si ya existe un archivo con el mismo nombre, tar lo reemplaza por el del tar, sin
   preguntar. Es lo mismo que mv y cp (lección de crear y copiar).

      $ echo "mi cambio" > proyecto/README.md
      $ tar -xf respaldo.tar
      $ cat proyecto/README.md
      # Proyecto                        ← tu cambio se perdió: volvió el del respaldo

   A veces es justo lo que querés (restaurar un respaldo). Si no:
      -k                       no pisa archivos que ya existen ("File exists")
      --keep-newer-files       no pisa los que son más nuevos que los del tar
      extraer en una carpeta aparte (-C) y comparar con diff (lección de diff)

Lo que vuelve con los archivos:

   tar conserva en las fichas los permisos y las fechas, y al extraer los restaura.
   El dueño se restaura solo si extraés como root; como usuario común, todo queda a tu
   nombre. Para respaldos de sistema, en el Acto III: sudo tar … --preserve-permissions.

Mirar adentro de un archivo del tar sin extraerlo:

   tar -xzf entrega.tar.gz -O etc/app.conf        -O manda el contenido a stdout

Demos 4 y 5: mirar antes de extraer, y el pisado (con y sin -k).
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ tar -cfz x.tar.gz proyecto   y aparece un archivo "z": lo que sigue a la f es el
    nombre                                           → tar -czf x.tar.gz proyecto
  ✘ al extraer aparece proyecto/src/ y lo querías en src/: quedó la ruta que escribiste
                                       → al crear -C proyecto src · al extraer --strip-components=1
  ✘ extraer un tar ajeno y llenar tu carpeta de sueltos   → -t primero, y -C a una carpeta nueva
  ✘ extraer un respaldo y perder cambios: tar pisa sin preguntar   → -k, o extraer aparte
  ✘ -C destino   y "Cannot open": la carpeta tiene que existir     → mkdir destino antes
  ✘ tar -xzf x.tar.gz db.conf   y "Not found": va la ruta interna exacta  → tar -tzf | grep

Machete:
  tar -cf x.tar d · -czf x.tar.gz · -cJf x.tar.xz · -tf (listar) · -tvf · -xf · -xf -C dest
  tar -czf x.tgz -C padre d   ·   --exclude='*.log'   ·   -xf x.tar ruta/interna
  --strip-components=1  sin el primer nivel  ·  -k  sin pisar

Dónde leerlo:

  man tar   →  /-C   /--exclude   /--strip-components   /-k, --keep-old-files
  info tar  →  el manual completo, con ejemplos

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    mkdir -p proyecto/src proyecto/docs proyecto/logs
    echo "# Proyecto" > proyecto/README.md
    echo 'int main(void) { return 0; }' > proyecto/src/main.c
    echo 'int suma(int a, int b) { return a + b; }' > proyecto/src/util.c
    echo "trazas de depuración" > proyecto/src/debug.log
    echo "Guía de uso" > proyecto/docs/guia.md
    echo "log de la aplicación" > proyecto/logs/app.log
    # el archivo que "llegó de otro equipo"
    mkdir -p .armado/etc .armado/bin
    echo "puerto=8080" > .armado/etc/app.conf
    echo "puerto=9090" > .armado/etc/app.conf.bak
    echo "host=db01" > .armado/etc/db.conf
    printf '#!/bin/sh\necho corriendo\n' > .armado/bin/run.sh
    echo "Instrucciones" > .armado/LEEME.txt
    tar -czf entrega.tar.gz -C .armado etc bin LEEME.txt
    rm -rf .armado
    tar -cf respaldo.tar proyecto   # el respaldo de la parte 1
}

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="las rutas internas: con y sin -C"
DEMO_CMD[1]='tar -czf b.tar.gz proyecto/src
tar -tzf b.tar.gz
tar -czf c.tar.gz -C proyecto src
tar -tzf c.tar.gz'
DEMO_TXT[1]="Lo que escribís es la ruta que queda guardada: proyecto/src/... Con -C proyecto, tar
se para adentro de proyecto y guarda src/... Al extraerlo, eso decide dónde aparecen
los archivos."

DEMO_TIT[4]="mirar antes de extraer"
DEMO_CMD[4]='tar -tzf entrega.tar.gz
mkdir destino
tar -xzf entrega.tar.gz -C destino
find destino'
DEMO_TXT[4]="Primero la lista: rutas sin carpeta contenedora (etc/, bin/, LEEME.txt). Si lo
extraías acá, te llenaba la carpeta. Después, la extracción adentro de una carpeta
nueva con -C: todo queda junto."

DEMO_TIT[2]="por dentro: las rutas absolutas pierden la /"
DEMO_CMD[2]='tar -cf abs.tar "$PWD/proyecto/README.md"
tar -tf abs.tar'
DEMO_TXT[2]="tar avisó 'Removing leading /' y guardó la ruta sin la barra inicial. Es una
protección: al extraer, el archivo va a ir a ./home/…, adentro de donde estés, y no
va a pisar el original en /home/…"

DEMO_TIT[5]="extraer pisa sin avisar (y -k)"
DEMO_CMD[5]='tar -cf r.tar proyecto
echo "mi cambio sin guardar" > proyecto/README.md
tar -xf r.tar
cat proyecto/README.md
echo "mi cambio sin guardar" > proyecto/README.md
tar -xkf r.tar
cat proyecto/README.md'
DEMO_TXT[5]="La primera extracción reemplazó tu README.md por el del tar, sin preguntar: tu cambio
se perdió. Con -k (keep), tar se negó a pisar los que ya existían ('File exists') y tu
cambio quedó."

DEMO_TIT[3]="--strip-components: sacar niveles al extraer"
DEMO_CMD[3]='tar -czf s.tar.gz proyecto/src
mkdir uno dos
tar -xzf s.tar.gz -C uno
tar -xzf s.tar.gz -C dos --strip-components=2
find uno dos -type f'
DEMO_TXT[3]="En uno/ quedó la ruta completa: uno/proyecto/src/main.c. En dos/, con
--strip-components=2, tar sacó los dos primeros niveles (proyecto/ y src/) de cada
ruta: dos/main.c."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TXT[1]="Creá src.tar.gz (gzip) con la carpeta src de proyecto, pero de modo que ADENTRO las
rutas empiecen con src/ (no con proyecto/src/)."
PASO_AYUDA[1]="La ruta que escribís es la que se guarda. Hay una opción para que tar se pare
dentro de proyecto antes de empaquetar (demo 1)."
PASO_AYUDA2[1]="tar guarda cada archivo con la ruta tal como la escribiste, contada desde donde
está parado. Si le decís 'proyecto/src', esa ruta queda adentro. Con -C proyecto, tar
se para en proyecto/ (vos no te movés) y desde ahí la ruta es solo 'src'. -C va antes
de lo que querés empaquetar."
PASO_SOL[1]='tar -czf src.tar.gz -C proyecto src'
PASO_OK[1]="Todas las rutas adentro empiezan con src/.
-C cambió de carpeta solo para tar y solo para este comando: vos seguís donde
estabas.
Con  tar -czf src.tar.gz proyecto/src  las rutas eran proyecto/src/…, y al extraer
aparecía la carpeta proyecto/ entera."
verificar_1() {
    check_existe "existe src.tar.gz" src.tar.gz f
    [ -f src.tar.gz ] || return 0
    local l; l=$(tar -tzf src.tar.gz 2>/dev/null)
    if grep -qx 'src/main.c' <<< "$l"; then pass "tiene src/main.c"; else fail "tiene src/main.c" "la ruta src/main.c" "$(head -n1 <<< "$l")…"; fi
    check_eq "todas las rutas empiezan con src/" 0 "$(grep -vc '^src/' <<< "$l")"
}

PASO_TXT[2]="Creá la carpeta recibido y extraé ahí adentro todo entrega.tar.gz (nada tiene que
quedar suelto en la raíz del sandbox)."
PASO_AYUDA[2]="Modo extraer + -f, y la opción que le dice a tar en qué carpeta pararse. La
carpeta tiene que existir antes."
PASO_AYUDA2[2]="Al extraer, tar recrea cada ruta de las fichas a partir de la carpeta donde está
parado. Con -C recibido, se para en recibido/ antes de escribir, y etc/, bin/ y
LEEME.txt aparecen adentro. -C no crea la carpeta: mkdir primero."
PASO_SOL[2]='mkdir recibido
tar -xzf entrega.tar.gz -C recibido'
PASO_OK[2]="Todo quedó adentro de recibido/, y nada suelto en el sandbox.
-C también sirve al extraer: es el destino. Sin él, todo caía en tu carpeta actual,
mezclado con tus archivos.
Si recibido/ no existía, tar daba 'Cannot open: No such file or directory'."
verificar_2() {
    check_existe "recibido/etc/app.conf" recibido/etc/app.conf f
    check_existe "recibido/bin/run.sh" recibido/bin/run.sh f
    check_existe "recibido/LEEME.txt" recibido/LEEME.txt f
    check_falta "no quedó etc/ suelto en la raíz" etc
    check_falta "no quedó LEEME.txt suelto en la raíz" LEEME.txt
}

PASO_TXT[3]="Creá la carpeta solo-db y extraé ahí SOLO el archivo etc/db.conf de entrega.tar.gz
(conservando su ruta interna). Nada más."
PASO_AYUDA[3]="Después del nombre del tar podés poner los miembros que querés sacar, con la ruta
EXACTA que muestra el listado."
PASO_AYUDA2[3]="Lo que va después de las opciones son los 'miembros': las rutas internas que
querés extraer. tar recorre las fichas y solo escribe las que coinciden exactamente.
La ruta es la que viste con -t: etc/db.conf (no db.conf solo). Y -C, como en el paso
8, para el destino."
PASO_SOL[3]='mkdir solo-db
tar -xzf entrega.tar.gz -C solo-db etc/db.conf'
PASO_OK[3]="solo-db/etc/db.conf, y nada más.
tar recorrió las fichas y escribió solo la que coincidía con el miembro que pediste,
con su ruta interna.
Así se recupera un solo archivo de un respaldo de 50 GB sin extraer todo. Con db.conf
solo, sin el etc/, tar respondía 'Not found in archive'."
verificar_3() {
    check_existe "existe solo-db/etc/db.conf" solo-db/etc/db.conf f
    check_eq "en solo-db hay un solo archivo" 1 "$(find solo-db -type f 2>/dev/null | wc -l)"
}

PASO_TXT[4]="Creá la carpeta plano y extraé ahí src.tar.gz de modo que main.c quede en
plano/main.c (sin la carpeta src/ en el medio)."
PASO_AYUDA[4]="Hay una opción de extracción que saca N niveles del principio de cada ruta
interna. Acá sobra un nivel: src/."
PASO_AYUDA2[4]="Las rutas guardadas en src.tar.gz empiezan con src/ (paso 1). Al extraer, tar
puede recortar los primeros N pedazos de cada ruta antes de escribirla: con N=1,
src/main.c pasa a ser main.c. La opción es larga: --strip-components=N."
PASO_SOL[4]='mkdir plano
tar -xzf src.tar.gz -C plano --strip-components=1'
PASO_OK[4]="plano/main.c y plano/util.c, sin src/ en el medio.
--strip-components=1 recortó el primer nivel de cada ruta: src/main.c pasó a ser
main.c.
Clásico al instalar programas que vienen empaquetados como programa-1.2/bin/…: con
--strip-components=1, lo de adentro va directo a tu carpeta."
verificar_4() {
    check_existe "existe plano/main.c" plano/main.c f
    check_existe "existe plano/util.c" plano/util.c f
    check_falta "no hay plano/src" plano/src
}

PASO_TIPO[5]=respuesta
PASO_TXT[5]="El error típico. Corré estos dos comandos:
    echo 'mi cambio' > proyecto/README.md
    tar -xf respaldo.tar
(respaldo.tar ya está en el sandbox: es el de la parte 1). ¿Qué dice ahora proyecto/README.md? (copiá el
texto)"
PASO_RESP[5]='# Proyecto|proyecto'
PASO_AYUDA[5]="Corrélos y mirá con  cat proyecto/README.md . ¿tar te preguntó algo?"
PASO_AYUDA2[5]="respaldo.tar tiene una ficha de proyecto/README.md, con el contenido de cuando
lo creaste. Al extraer, tar escribe cada archivo de la caja en su ruta. Si ya hay un
archivo ahí, por defecto lo reemplaza, sin preguntar."
PASO_SOL[5]="echo 'mi cambio' > proyecto/README.md; tar -xf respaldo.tar; cat proyecto/README.md"
PASO_OK[5]="'# Proyecto': tu cambio se perdió, y tar no preguntó nada.
Al extraer, tar reemplazó el README.md que existía por el del respaldo. Es lo que
querés cuando restaurás, y lo que NO querés cuando tenías cambios.
Para que no pase: -k (no pisa nada que exista), o extraer en una carpeta aparte con -C
y comparar con diff (lección de diff)."

cierre() {
    cat <<'EOF'
  1. ¿Por qué la ruta que escribís al crear importa al extraer?
  2. ¿Por qué conviene listar con -t antes de extraer algo que te mandaron?
  3. ¿Qué hace --strip-components=1? ¿Y -k?
EOF
}
