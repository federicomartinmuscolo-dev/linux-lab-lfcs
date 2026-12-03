# Lección del Aula · enlaces, parte 1 de 2: el inodo y el enlace duro (sin desafío propio: lo
# desbloquea enlaces-simbolicos). Versión 4 (cápsula). Parte 2: el enlace simbólico y su trampa.
LECCION_ID=enlaces
LECCION_VERSION=4
LECCION_TITULO="Enlaces 1/2: el nombre y el archivo son dos cosas (inodo y enlace duro)"
LECCION_ATOMO=
LECCION_MINUTOS=20
LECCION_COMANDOS="ln stat ls find"
LECCION_APRENDES='el archivo es un INODO, y el nombre solo apunta a él; ls -i y stat muestran el inodo y el contador de nombres; un enlace duro (ln a b) es otro nombre del mismo inodo; rm borra UN nombre; find -samefile encuentra los otros nombres'

# ── teoría ──────────────────────────────────────────────────────────────────
TEORIA_TIT[1]="El modelo: el nombre y el archivo son dos cosas separadas"
teoria_1() {
    cat <<'EOF'
Un archivo en Linux son DOS piezas separadas:

   · el INODO: los datos más su ficha (tamaño, dueño, permisos, fechas). Cada inodo
     tiene un NÚMERO único dentro de su partición. El inodo NO tiene nombre.
   · el NOMBRE: una línea en la lista de una carpeta que dice
     "este nombre → inodo número 1234".

        carpeta datos/                         el disco
        ┌───────────────────────────┐
        │ informe.txt   → 1234  ────┼──────►  inodo 1234
        │ config.ini    → 1240  ────┼──┐      "informe trimestral…"
        └───────────────────────────┘  │
        carpeta .respaldo/             ├───►  inodo 1240
        ┌───────────────────────────┐  │      "[app] puerto=8080"
        │ cfg.bak       → 1240  ────┼──┘
        └───────────────────────────┘

   Fijate en config.ini y cfg.bak: dos nombres, en carpetas distintas, que apuntan al
   MISMO inodo. Son el mismo archivo. No hay original ni copia.

Cada inodo lleva la cuenta de cuántos nombres apuntan a él: el CONTADOR DE ENLACES.

   $ ls -li datos/
   1234 -rw-r--r-- 1 alumno alumno 30 … informe.txt
   1240 -rw-r--r-- 2 alumno alumno 18 … config.ini
   └inodo┘         └ contador: config.ini tiene 2 nombres

   Cuando borrás un nombre (rm), el contador baja. Recién cuando llega a 0, el sistema
   libera los datos. Por eso rm no "borra el archivo": borra UN nombre.

Con este modelo hay tres formas de tener "un archivo en dos lugares", y cada una es
otra cosa:

   ENLACE DURO      otro NOMBRE para el mismo inodo        (parte 2)
   ENLACE SIMBÓLICO un archivo nuevo que guarda una RUTA   (lección siguiente)
   COPIA (cp)       otro INODO con el mismo contenido      (lección de crear y copiar)

Demo 1: los inodos y el contador del sandbox.
EOF
}

TEORIA_TIT[2]="Enlace duro: otro nombre para el mismo inodo"
teoria_2() {
    cat <<'EOF'
   ln EXISTENTE NOMBRE_NUEVO        (sin opciones, ln crea enlaces duros)

   $ ln datos/informe.txt datos/espejo.txt

        datos/informe.txt  ──┐
                             ├──►  inodo 1234  (contador: 2)
        datos/espejo.txt   ──┘

Lo que hay que entender:

   · Los dos nombres son IGUALES. Ninguno es "el original": el primero solo fue el
     primero en existir. ls -i muestra el mismo número en los dos.
   · Lo que escribís por un nombre se ve por el otro, porque es el mismo archivo:
        echo "más" >> espejo.txt   →   informe.txt también tiene "más"
   · Si borrás uno, el otro sigue funcionando, con todos los datos:
        rm informe.txt   →   el contador baja a 1, y espejo.txt sigue igual
   · El espacio se libera recién cuando se borra el ÚLTIMO nombre.

Las dos limitaciones (y por qué existen):

   · No se puede hacer un enlace duro a una CARPETA ("hard link not allowed for
     directory"). Si se pudiera, se podrían armar círculos en el árbol de carpetas.
   · No cruza particiones. El número de inodo es único solo DENTRO de su partición:
     el inodo 1234 de un disco no tiene nada que ver con el 1234 de otro.

Mismo contenido NO es mismo archivo:

   $ cp informe.txt copia.txt       otro inodo, con los mismos bytes
   Cambiar copia.txt no cambia informe.txt. Para saber si dos nombres son el mismo
   archivo, se compara el INODO (no el contenido):
      ls -i a b        stat -c %i a b        [ a -ef b ] && echo mismo

¿Dónde aparecen en la vida real? En respaldos que "deduplican" (muchos nombres, un
solo inodo, un solo espacio en disco), y en un clásico de sysadmin: borraste un log
enorme y el disco no liberó espacio. Puede ser otro nombre (un enlace duro) o un
programa que todavía lo tiene abierto.

Demos 2 y 3: el enlace duro que comparte datos, y el contador que baja con rm.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ "borré el original" y el enlace duro sigue andando: no hay original, era el mismo inodo
  ✘ ln carpeta otra   y "hard link not allowed for directory"   → un simbólico (parte 2)
  ✘ comparar contenidos para saber si es el mismo archivo  → ls -i · find . -samefile a

Machete:

  ls -li · stat -c '%i %h %n' f       inodo y contador de enlaces
  ln a b                              un enlace duro: otro nombre
  find . -samefile f · find . -inum N los otros nombres del mismo inodo

Dónde leerlo:

  man ln · man find → /-samefile · man 7 inode

Con esto ya podés ir a los pasos: aula paso
EOF
}
_contador() { stat -c %h datos/informe.txt 2>/dev/null; }

preparar() {
    mkdir -p datos otra .respaldo
    printf 'informe trimestral\nventas: 1500\n' > datos/informe.txt
    printf '[app]\npuerto=8080\n' > datos/config.ini
    cp datos/informe.txt datos/copia.txt
    ln datos/config.ini .respaldo/cfg.bak
}

# ── demos ───────────────────────────────────────────────────────────────────
DEMO_TIT[1]="el inodo y el contador de enlaces"
DEMO_CMD[1]='ls -li datos/
stat -c "%i %h %n" datos/config.ini .respaldo/cfg.bak'
DEMO_TXT[1]="La primera columna es el inodo. La que está después de los permisos es el contador
de nombres: config.ini tiene 2. stat lo confirma: config.ini y .respaldo/cfg.bak
tienen el MISMO inodo. Son un solo archivo con dos nombres."

DEMO_TIT[2]="un enlace duro comparte los datos"
DEMO_CMD[2]='ln datos/informe.txt duro.txt
stat -c "%i %h %n" datos/informe.txt duro.txt
echo "línea agregada por duro.txt" >> duro.txt
tail -n 1 datos/informe.txt'
DEMO_TXT[2]="Mismo inodo y contador en 2. Lo que escribiste por un nombre aparece por el otro:
son el mismo archivo. Fijate que copia.txt, hecha con cp, no tiene nada que ver: otro
inodo."

DEMO_TIT[3]="por dentro: rm baja el contador"
DEMO_CMD[3]='ln datos/informe.txt segundo.txt
stat -c "%n: %h nombre(s)" datos/informe.txt
rm segundo.txt
stat -c "%n: %h nombre(s)" datos/informe.txt
mkdir -p carpeta/a carpeta/b
stat -c "%n: %h nombre(s)" carpeta
ln carpeta otra-carpeta'
DEMO_TXT[3]="Con dos nombres el contador dice 2; al borrar uno, baja a 1 y los datos siguen. Las
carpetas también tienen contador: 2 + una por cada subcarpeta (por el '.' de adentro,
su nombre en la de arriba, y el '..' de cada hija). Y ln se niega a hacer un enlace
duro a una carpeta."

# ── pasos ───────────────────────────────────────────────────────────────────
PASO_TXT[1]="Creá un enlace DURO llamado datos/espejo.txt que sea otro nombre de
datos/informe.txt"
PASO_AYUDA[1]="ln sin opciones crea enlaces duros: ln EXISTENTE NOMBRE_NUEVO."
PASO_AYUDA2[1]="Un enlace duro es agregar una línea más en la lista de una carpeta: 'espejo.txt →
el mismo inodo que informe.txt'. ln hace eso sin opciones. No se copia ningún dato y el
contador del inodo sube a 2. La forma:  ln datos/informe.txt ___"
PASO_SOL[1]='ln datos/informe.txt datos/espejo.txt'
PASO_OK[1]="Ahora el inodo tiene dos nombres, informe.txt y espejo.txt. Ninguno es 'el
original'.
Con ls -i datos/ vas a ver el mismo número en los dos. Lo que escribas por uno se ve
por el otro.
Si hubieras usado ln -s, espejo.txt sería un cartel con una ruta (otro inodo), no otro
nombre del mismo archivo."
verificar_1() {
    if [ -L datos/espejo.txt ]; then fail "datos/espejo.txt es un enlace duro" "un enlace duro" "un enlace simbólico"; return; fi
    check_existe "existe datos/espejo.txt" datos/espejo.txt f
    [ -f datos/espejo.txt ] && check_eq "comparte el inodo de informe.txt" "$(stat -c %i datos/informe.txt)" "$(stat -c %i datos/espejo.txt)"
}

PASO_TIPO[2]=respuesta
PASO_TXT[2]="datos/copia.txt tiene exactamente el mismo contenido que datos/informe.txt.
¿Es el mismo archivo (el mismo inodo)? Respondé si o no."
PASO_RESP[2]='no'
PASO_AYUDA[2]="Compará los números de inodo de los dos, con ls -i o con stat."
PASO_AYUDA2[2]="Para saber si dos nombres son el mismo archivo no alcanza con el contenido: hay
que ver si apuntan al mismo inodo. copia.txt se hizo con cp, y cp siempre crea un inodo
nuevo. Compará los números con  ls -i datos/copia.txt datos/informe.txt"
PASO_SOL[2]='[ "$(stat -c %i datos/copia.txt)" = "$(stat -c %i datos/informe.txt)" ] && echo si || echo no'
PASO_OK[2]="No: copia.txt se hizo con cp, y es otro inodo con el mismo contenido.
Si cambiás copia.txt, informe.txt no se entera; si cambiás espejo.txt, sí (es el mismo
inodo).
Mismo contenido no es mismo archivo. La prueba directa en un script:
[ datos/copia.txt -ef datos/informe.txt ] && echo mismo"

PASO_TIPO[4]=respuesta
PASO_TXT[4]="datos/config.ini tiene DOS nombres: alguien dejó otro enlace duro escondido en el
sandbox. ¿Cuál es la ruta de ese otro nombre?"
PASO_RESP[4]='.respaldo/cfg.bak'
PASO_AYUDA[4]="find puede buscar todos los nombres de un mismo inodo (mirá la teoría). Ojo: está
en una carpeta oculta, y find sí ve las carpetas ocultas."
PASO_AYUDA2[4]="-samefile ARCHIVO hace que find compare el inodo de cada cosa que recorre con el
inodo de ARCHIVO, y te muestre las que coinciden. Va a salir datos/config.ini y el otro
nombre. find no se saltea los ocultos: eso solo lo hace el * de bash."
PASO_SOL[4]='find . -samefile datos/config.ini ! -path ./datos/config.ini'
PASO_OK[4]=".respaldo/cfg.bak, en una carpeta oculta.
find -samefile comparó inodos, no nombres ni contenidos. Y find ve las carpetas que
empiezan con punto, a diferencia del * de bash.
Así se encuentra 'el otro nombre' de un archivo: útil cuando borrás algo y el disco no
libera espacio."

PASO_TIPO[3]=respuesta
PASO_TXT[3]="¿Cuántos nombres tiene ahora datos/informe.txt? (el contador de enlaces que muestra stat)"
PASO_RESP[3]='@_contador'
PASO_AYUDA[3]="stat -c %h te da el contador; ls -l lo muestra en la segunda columna."
PASO_AYUDA2[3]="stat -c %h datos/informe.txt. Pensá: ¿cuántos nombres apuntan a ese inodo después del
paso 1?"
PASO_SOL[3]='stat -c %h datos/informe.txt'
PASO_OK[3]="2: informe.txt y espejo.txt. Los dos son el mismo archivo; ninguno es 'el original'.
Si borrás uno, el contador baja a 1 y los datos siguen ahí: recién con 0 se liberan.
copia.txt, en cambio, tiene su propio inodo, con contador 1."

cierre() {
    cat <<'EOF'
  1. ¿Qué diferencia hay entre el nombre de un archivo y su inodo?
  2. ¿Qué es un enlace duro? ¿Cuál de los dos nombres es 'el original'?
  3. ¿Por qué rm no 'borra el archivo'?
EOF
}
