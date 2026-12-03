# Lección del Aula · crear y copiar, parte 2 de 2: mover, copiar y borrar (desbloquea "crear-copiar")
# Versión 4 (cápsula). Cierra la serie crear-copiar → mover-borrar.
LECCION_ID=mover-borrar
LECCION_VERSION=4
LECCION_TITULO="Archivos 2/2: mover, copiar (la regla del destino) y borrar"
LECCION_ATOMO=crear-copiar
LECCION_MINUTOS=25
LECCION_COMANDOS="mv cp rm rmdir"
# find (mostrar el árbol), stat (la fecha) y ln -s (un enlace, en la demo 5) se usan en las demos
# con su explicación; sus lecciones vienen después
LECCION_ADELANTA="find stat ln"
LECCION_APRENDES='mv renombra o mueve: no copia nada; cp -r copia carpetas, y si el destino existe, va ADENTRO; cp -r d/. e/ copia el contenido; cp -a conserva fechas y enlaces; rm no tiene papelera, y mv y cp pisan sin avisar'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: mover y copiar, la regla del destino"
teoria_1() {
    cat <<'EOF'
mv ORIGEN DESTINO     mueve o renombra (en Linux, renombrar ES mover)
cp ORIGEN DESTINO     copia            (cp -r para carpetas)

LA REGLA que decide qué hacen, y que explica casi todas las sorpresas:

   ¿DESTINO es una carpeta que YA existe?
       SÍ  →  el origen va ADENTRO, con su mismo nombre:   destino/origen
       NO  →  el origen pasa a LLAMARSE destino

   mv notas.txt docs/          docs/ existe → queda docs/notas.txt
   mv notas.txt notas2.txt     no existe    → se renombra
   cp -r proyecto copia        la primera vez (copia no existe) → copia/ es la copia
   cp -r proyecto copia        la segunda vez (copia SÍ existe) → copia/proyecto/  ✘

   El mismo comando, dos resultados distintos, según cómo esté el disco. Por eso en
   un script conviene ser explícito.

La barra final, como protección: escribí  destino/  cuando querés que sea una carpeta.
   mv informe.txt archivo/     si archivo/ no existe, da error en vez de crear un
                               ARCHIVO llamado "archivo" (o pisar uno).

Copiar el CONTENIDO de una carpeta a otra que ya existe:
   cp -r proyecto/. destino/   "." es la carpeta misma: entra todo, ocultos incluidos,
                               sin que aparezca destino/proyecto
   cp -r proyecto/* destino/   ✘ el * no ve los ocultos (lección de comodines)

⚠ mv y cp PISAN sin avisar. Si el destino es un archivo que existe, lo reemplazan:
   $ echo nuevo > y; mv y informe.txt      el informe viejo desapareció, sin aviso
   -i      pregunta antes de pisar ("¿sobrescribir?")
   -n      mv -n no pisa nunca (en cp, la forma nueva es  cp --update=none)
   -b      hace una copia de respaldo del que iba a pisar (informe.txt~)

Qué conserva una copia:
   cp f g        un archivo nuevo, con la fecha de AHORA y vos como dueño
   cp -p f g     conserva fechas, permisos y (si sos root) el dueño
   cp -a d e     "archivo": recursivo + conserva todo + copia los enlaces simbólicos
                 COMO enlaces. Es la opción de los respaldos.

   ¿Por qué importan las fechas? Sin ellas, todo parece "modificado hoy": un respaldo
   incremental vuelve a copiar todo, y find -mtime (lección de find) te miente.

Demos 1, 2, 5 y 6: cp -r dos veces, la fecha, -a con un enlace, y el pisado.
EOF
}

TEORIA_TIT[2]="Borrar: rm no tiene papelera"
teoria_2() {
    cat <<'EOF'
rm ARCHIVO…          saca el nombre de la carpeta. Si era el último nombre del inodo,
                     los datos se liberan. No hay papelera ni "deshacer".

   rm f                    un archivo
   rm -r carpeta           una carpeta con TODO lo que tiene adentro (recursivo)
   rm -i f                 pregunta antes de cada uno
   rm -I *.log             pregunta UNA vez si son más de 3 (un buen término medio)
   rm -f f                 no pregunta nunca y no se queja si no existe
   rm -rf carpeta          las dos: borra todo sin preguntar. La más peligrosa.

Por qué rm con comodines es peligroso: rm no ve el comodín (lección de comodines).
Recibe la lista que armó bash y borra todo lo que esté en ella, sin preguntar.

   rm -r temp*             temp1, temp2… y también temp-guardar/ si existe
   rm -r basura *          ← un ESPACIO de más: "basura" y "*" son dos argumentos.
                           El * es TODO lo de la carpeta actual.

   El método: el MISMO comando con echo adelante. Ves la lista exacta que recibiría rm:

      $ echo rm -r temp*
      rm -r temp1 temp2 temp-guardar         ← ahí está el problema, antes de que pase

   O  ls -d temp*  : lista lo que coincide sin entrar en las carpetas.

Archivos con nombres molestos:
   rm -- -archivo          un nombre que empieza con guion: -- dice "acá terminan
                           las opciones", así rm no lo lee como una opción
   rm 'mi archivo.txt'     con espacios: entre comillas
   rm 'dia[1-3].txt'       con corchetes: entre comillas, para que bash no expanda

Antes de borrar algo importante, preguntate: ¿hay copia? En un servidor real, el
borrado irreversible es de los errores más caros que existen.

Demos 3 y 7: rmdir contra rm -r, y el espacio de más (con echo, sin riesgo).
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ cp -r proyecto copia   (por segunda vez)   y aparece copia/proyecto
    Si el destino existe como carpeta, cp mete el origen ADENTRO.  → cp -r proyecto/. copia/
  ✘ mkdir a/b/c   y "No such file or directory"                    → mkdir -p a/b/c
  ✘ un respaldo con todas las fechas de hoy: cp crea archivos nuevos → cp -a
  ✘ mv nuevo.txt informe.txt   y el informe viejo se perdió: mv y cp pisan sin preguntar
                                                                     → mv -i  o  mv -n
  ✘ mv informe.txt archivo   y lo renombró: la carpeta no existía  → mv informe.txt archivo/
  ✘ rmdir carpeta   y "Directory not empty": solo borra vacías     → rm -r (mirando antes)

Machete:
  mkdir -p a/b/c · mkdir -p x/{a,b} · touch f · mv a b · mv a dir/ · mv -i · mv -n
  cp f g · cp -r d e · cp -r d/. e/ (el contenido, ocultos incluidos) · cp -a d e (respaldo)
  rm f · rm -r d · rm -i f · rmdir d · echo rm -r patrón  (ver qué borraría, ANTES)

Dónde leerlo:

  man cp → /-a /-r /--update · man mv → /-i /-n · man mkdir → /-p · man rm → /-r /-i

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    mkdir -p proyecto/src deploy fotos_viejas basura/sub
    echo "# Proyecto" > proyecto/README.md
    echo "modo=produccion" > proyecto/.config
    echo 'int main(void) { return 0; }' > proyecto/src/main.c
    echo 'int suma(int a, int b) { return a + b; }' > proyecto/src/util.c
    echo "ideas para el año" > notas.txt
    echo "foto" > fotos_viejas/viaje.jpg
    echo "mapa" > fotos_viejas/mapa.png
    touch -d @1579100000 fotos_viejas/viaje.jpg fotos_viejas/mapa.png   # enero de 2020
    touch basura/temp1 basura/temp2 basura/sub/temp3
}

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="cp -r dos veces: la carpeta que aparece adentro"
DEMO_CMD[1]='cp -r proyecto copia
find copia -maxdepth 1
cp -r proyecto copia
find copia -maxdepth 1'
DEMO_TXT[1]="La primera vez 'copia' no existía y se creó como copia de proyecto. La segunda vez YA
existía, así que cp metió proyecto ADENTRO: apareció copia/proyecto. Mismo comando,
otro resultado, porque cambió el estado del disco."

DEMO_TIT[2]="cp contra cp -p: la fecha (la muestra stat: lección de enlaces)"
DEMO_CMD[2]='stat -c "%y  %n" fotos_viejas/viaje.jpg
cp fotos_viejas/viaje.jpg nueva.jpg
cp -p fotos_viejas/viaje.jpg conservada.jpg
stat -c "%y  %n" nueva.jpg conservada.jpg'
DEMO_TXT[2]="cp crea un archivo nuevo con la fecha de ahora. cp -p (y cp -a) copia también la
fecha original, la de 2020: es lo que querés en un respaldo."

DEMO_TIT[3]="rmdir es la versión segura"
DEMO_CMD[3]='rmdir basura
rm -r basura
ls'
DEMO_TXT[3]="rmdir se niega si la carpeta tiene algo adentro. rm -r borra todo el árbol, sin
papelera y sin preguntar."

DEMO_TIT[4]="por dentro: mv no copia nada, cp sí"
DEMO_CMD[4]='echo "datos" > original.txt
ls -i original.txt
mv original.txt movido.txt
ls -i movido.txt
cp movido.txt copiado.txt
ls -i movido.txt copiado.txt'
DEMO_TXT[4]="ls -i muestra el número de inodo. Después del mv, el número es EL MISMO: mv solo
cambió el nombre en la carpeta, no tocó los datos. Por eso es instantáneo con
cualquier tamaño. cp creó un inodo NUEVO (otro número) y copió los datos: un archivo
independiente."

DEMO_TIT[5]="por dentro: cp -a copia un enlace como enlace (ln y los enlaces: lección de enlaces)"
DEMO_CMD[5]='ln -s proyecto/README.md enlace
cp enlace copia-comun
cp -a enlace copia-a
ls -l enlace copia-comun copia-a'
DEMO_TXT[5]="cp sin opciones SIGUIÓ el enlace y copió el archivo al que apuntaba: copia-comun es
un archivo normal (empieza con -). cp -a copió el enlace tal cual: copia-a es otro
enlace (empieza con l, y la flecha). En un respaldo, eso es lo que querés."

DEMO_TIT[6]="mv y cp pisan sin avisar"
DEMO_CMD[6]='echo "el informe importante" > informe.txt
echo "un borrador" > nuevo.txt
mv nuevo.txt informe.txt
cat informe.txt
echo "otra vez importante" > informe.txt
echo "otro borrador" > nuevo.txt
mv -n nuevo.txt informe.txt
cat informe.txt'
DEMO_TXT[6]="El primer mv reemplazó el informe sin preguntar nada: el contenido importante se
perdió. Con -n, mv no pisó: informe.txt quedó igual, y nuevo.txt sigue donde estaba.
Con -i te pregunta; con -b guarda el pisado como informe.txt~."

DEMO_TIT[7]="el espacio de más (visto con echo, sin riesgo)"
DEMO_CMD[7]='echo rm -r basura/temp*
echo rm -r basura/ temp*
echo rm -r basura *'
DEMO_TXT[7]="Con echo adelante ves la lista que recibiría rm, sin borrar nada. El primero es lo
que querías. En el segundo, el espacio separó 'basura/' de 'temp*': rm borraría la
carpeta basura/ ENTERA (y temp* quedó literal: no coincide con nada acá). En el
tercero, el * solo es TODO lo de la carpeta: rm se habría llevado la lección entera.
Antes de un rm con comodines, siempre echo."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TXT[1]="Renombrá notas.txt a notas-2026.txt"
PASO_AYUDA[1]="En Linux no hay un comando aparte para renombrar: renombrar es mover a otro nombre
en la misma carpeta."
PASO_AYUDA2[1]="Renombrar es cambiar el nombre en la lista de la carpeta, sin tocar los datos. Eso
es exactamente lo que hace mv cuando el destino NO es una carpeta existente: el origen
pasa a llamarse como el destino. La forma:  mv VIEJO NUEVO"
PASO_SOL[1]='mv notas.txt notas-2026.txt'
PASO_OK[1]="notas.txt pasó a llamarse notas-2026.txt, con el mismo contenido.
mv no copió nada: cambió el nombre en la carpeta. El inodo es el mismo (ls -i lo
muestra), y por eso es instantáneo aunque el archivo pese 10 GB.
Ojo: si notas-2026.txt ya hubiera existido, mv lo pisaba sin preguntar (paso 7)."
verificar_1() {
    check_falta "notas.txt ya no está" notas.txt
    check_existe "existe notas-2026.txt" notas-2026.txt f
    [ -f notas-2026.txt ] && check_eq "conserva su contenido" "ideas para el año" "$(cat notas-2026.txt)"
}

PASO_TXT[2]="Hacé una copia completa de la carpeta proyecto llamada proyecto-copia."
PASO_AYUDA[2]="cp copia archivos; para copiar una carpeta con todo lo que tiene adentro necesita
una opción de recursivo. Como proyecto-copia no existe, se crea con el contenido."
PASO_AYUDA2[2]="Sin -r, cp se niega a copiar una carpeta ('omitting directory'). Con -r recorre
la carpeta y todo lo que tiene adentro. Y como proyecto-copia no existe, la regla del
destino dice que la copia pasa a LLAMARSE proyecto-copia."
PASO_SOL[2]='cp -r proyecto proyecto-copia'
PASO_OK[2]="proyecto-copia es una copia completa, .config incluido.
Como proyecto-copia no existía, cp -r la creó con el contenido de proyecto. Al copiar
la carpeta entera no hay comodín que se salte los ocultos.
Ahora proyecto-copia SÍ existe. Fijate qué pasa si corrés lo mismo otra vez: es el
paso siguiente."
verificar_2() {
    check_existe "existe proyecto-copia/src/main.c" proyecto-copia/src/main.c f
    check_existe "la copia incluye el oculto .config" proyecto-copia/.config f
    check_falta "no hay una carpeta proyecto adentro de la copia" proyecto-copia/proyecto
    check_existe "el original sigue en su lugar" proyecto/src/main.c f
}

PASO_TIPO[3]=respuesta
PASO_TXT[3]="Ahora corré OTRA VEZ exactamente el mismo comando del paso anterior. ¿Dónde quedó
esta segunda copia? Respondé con la ruta de la carpeta nueva que apareció."
PASO_RESP[3]='proyecto-copia/proyecto'
PASO_AYUDA[3]="Esta vez el destino ya existía. Mirá qué hay adentro de proyecto-copia con ls."
PASO_AYUDA2[3]="Aplicá la regla del destino: ¿proyecto-copia es ahora una carpeta que existe?
Sí. Entonces cp no la reemplaza ni la mezcla: mete el origen ADENTRO, con su nombre
original. ¿Cómo se llamaba el origen?"
PASO_SOL[3]='cp -r proyecto proyecto-copia && ls -d proyecto-copia/proyecto'
PASO_OK[3]="proyecto-copia/proyecto: una carpeta adentro de otra.
Mismo comando, otro resultado: la primera vez el destino no existía (se creó como
copia), la segunda sí existía (cp metió el origen adentro).
Es la trampa número uno de cp -r y mv, y la principal del desafío. En un script
corrido dos veces, te deja copias anidadas sin ningún error."

PASO_TXT[4]="Borrá la carpeta duplicada proyecto-copia/proyecto, y SOLO esa."
PASO_AYUDA[4]="rm solo borra archivos; para una carpeta con contenido necesita la opción de
recursivo. Escribí la ruta completa y mirala dos veces antes del Enter."
PASO_AYUDA2[4]="rm -r recorre la carpeta y saca cada nombre, de adentro hacia afuera, hasta
borrar la carpeta misma. No hay papelera. La ruta exacta es la que respondiste en el
paso 3. Antes del rm, podés verificarla con  ls -d proyecto-copia/proyecto"
PASO_SOL[4]='rm -r proyecto-copia/proyecto'
PASO_OK[4]="La copia duplicada desapareció, y el resto de proyecto-copia sigue intacto.
rm -r no tiene papelera. Una costumbre sana: ls -d RUTA antes de rm -r RUTA, o echo
rm -r RUTA para ver la lista exacta.
Un espacio de más (rm -r proyecto-copia/ proyecto) y te llevabas el ORIGINAL (demo
9)."
verificar_4() {
    check_falta "proyecto-copia/proyecto ya no existe" proyecto-copia/proyecto
    check_existe "el resto de proyecto-copia sigue ahí" proyecto-copia/src/main.c f
}

PASO_TXT[5]="La carpeta deploy/ ya existe y está vacía. Copiá adentro TODO el contenido de
proyecto/, ocultos incluidos, sin que aparezca una carpeta deploy/proyecto."
PASO_AYUDA[5]="Si copiás 'proyecto' a una carpeta que existe, aparece deploy/proyecto (el paso
7). Si usás proyecto/*, el * no ve .config. La salida: copiar la carpeta '.' de
adentro de proyecto (proyecto/.), que es la carpeta misma con todo su contenido."
PASO_AYUDA2[5]="Cada carpeta tiene adentro una entrada llamada '.' que es ella misma. Cuando cp
copia 'proyecto/.', copia esa carpeta '.', pero como el nombre es '.', no crea una
subcarpeta nueva en el destino: vuelca lo que tiene adentro. Y no es un comodín, así
que no se saltea los ocultos."
PASO_SOL[5]='cp -r proyecto/. deploy/'
PASO_OK[5]="deploy/ tiene README.md, .config y src/, sin ninguna deploy/proyecto.
proyecto/. significa 'el contenido de proyecto, todo'. Es la forma segura de volcar
una carpeta en otra que ya existe.
Con proyecto/* te faltaba .config: el * de bash no ve los ocultos, y ni cp ni vos lo
notaban."
verificar_5() {
    check_existe "deploy/README.md" deploy/README.md f
    check_existe "deploy/.config (el oculto)" deploy/.config f
    check_existe "deploy/src/util.c" deploy/src/util.c f
    check_falta "no hay deploy/proyecto" deploy/proyecto
}

PASO_TXT[6]="Hacé un respaldo de fotos_viejas/ llamado fotos_respaldo que conserve las fechas
originales de los archivos (son de 2020)."
PASO_AYUDA[6]="cp -r copia, pero los archivos nuevos quedan con la fecha de hoy. Hay una opción
que conserva fechas y permisos, y otra que hace eso y además es recursiva (pensada
para respaldos)."
PASO_AYUDA2[6]="cp crea inodos nuevos, y un inodo nuevo nace con la fecha de ahora. Para que
la copia tenga la fecha del original, cp tiene que copiar también esa parte de la
ficha. La opción de 'archivo' (archive) lo hace, y además es recursiva y copia los
enlaces como enlaces: una sola letra."
PASO_SOL[6]='cp -a fotos_viejas fotos_respaldo'
PASO_OK[6]="fotos_respaldo tiene los archivos con su fecha de 2020.
cp -a = recursivo + conservar todo (fechas, permisos, dueño si sos root, enlaces como
enlaces).
Con cp -r, todos quedaban con la fecha de hoy: un respaldo incremental los vería como
'nuevos', y find -mtime (lección de find) te diría que se modificaron hoy."
verificar_6() {
    local f
    for f in viaje.jpg mapa.png; do
        if [ -f "fotos_respaldo/$f" ]; then
            check_eq "fotos_respaldo/$f conserva la fecha" "$(date -d @"$(stat -c %Y "fotos_viejas/$f")" +%F)" "$(date -d @"$(stat -c %Y "fotos_respaldo/$f")" +%F)"
        else
            fail "existe fotos_respaldo/$f" "un archivo" "no existe"
        fi
    done
}

PASO_TIPO[7]=respuesta
PASO_TXT[7]="El error típico. Corré estos tres comandos:
    echo 'el informe importante' > informe.txt
    echo 'un borrador' > nuevo.txt
    mv nuevo.txt informe.txt
¿Qué dice ahora informe.txt? (copiá el texto)"
PASO_RESP[7]='un borrador'
PASO_AYUDA[7]="Corrélos y mirá con  cat informe.txt . ¿mv te preguntó algo?"
PASO_AYUDA2[7]="mv mueve nuevo.txt a un destino que se llama informe.txt. Ese destino existe,
pero es un ARCHIVO, no una carpeta: no hay 'adentro'. mv hace lo único que puede:
reemplazarlo. Y por defecto no pregunta."
PASO_SOL[7]="echo 'el informe importante' > informe.txt; echo 'un borrador' > nuevo.txt; mv nuevo.txt informe.txt; cat informe.txt"
PASO_OK[7]="'un borrador': el informe importante se perdió, y mv no te preguntó nada.
mv y cp pisan un archivo existente sin aviso. No hay papelera ni deshacer.
Para que no pase: mv -i (pregunta), mv -n (no pisa nunca) o mv -b (guarda el pisado
como informe.txt~). En cp: cp -i o cp --update=none (demo 6)."

cierre() {
    cat <<'EOF'
  1. ¿Por qué cp -r proyecto copia hecho dos veces crea copia/proyecto?
  2. ¿Qué conserva cp -a que cp -r no?
  3. ¿Por qué mv es instantáneo aunque el archivo sea enorme (en el mismo disco)?
EOF
}
