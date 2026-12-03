# Lección del Aula · enlaces, parte 2 de 2: el enlace simbólico y la trampa de la ruta relativa
# (desbloquea "enlaces"). Versión 4 (cápsula). Cierra la serie enlaces → enlaces-simbolicos. El
# sandbox trae datos/espejo.txt, el enlace duro de la parte 1.
LECCION_ID=enlaces-simbolicos
LECCION_VERSION=4
LECCION_TITULO="Enlaces 2/2: el enlace simbólico, y desde dónde se lee su ruta"
LECCION_ATOMO=enlaces
LECCION_MINUTOS=25
LECCION_COMANDOS="ln readlink find"
LECCION_APRENDES='un enlace simbólico es un archivo que guarda una RUTA; ln -s DESTINO NOMBRE; la ruta relativa se lee desde la carpeta del ENLACE: ln -sr lo resuelve; borrar el destino lo deja roto: find -xtype l; readlink -f y -m'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: un enlace simbólico es un cartel con una ruta escrita"
teoria_1() {
    cat <<'EOF'
   ln -s DESTINO NOMBRE_DEL_ENLACE

Un enlace simbólico es un ARCHIVO NUEVO (con su propio inodo) que solo guarda un
TEXTO: la ruta hacia otro lugar. Como un cartel que dice "lo que buscás está allá".

   $ ln -s datos/config.ini atajo
   $ ls -l atajo
   lrwxrwxrwx … atajo -> datos/config.ini
   └ la l es de "link"   └ la flecha muestra el texto que guarda el cartel

   Cuando un programa abre atajo, el sistema lee el cartel, sigue la ruta, y abre lo
   que haya al final. El programa ni se entera de que pasó por un enlace.

Lo que cambia respecto del duro:

   · El cartel guarda un NOMBRE, no un inodo. Si borrás o movés el destino, el cartel
     sigue diciendo lo mismo, pero ahí ya no hay nada: el enlace queda ROTO.
        cat atajo   →   "No such file or directory"   (y el enlace sigue existiendo)
   · Por la misma razón, un enlace roto puede "revivir": si alguien crea un archivo
     nuevo con ese nombre, el cartel apunta a ese, aunque no tenga nada que ver con el
     de antes (demo 6).
   · Puede apuntar a CARPETAS y a otras particiones: es solo texto, no un número de
     inodo.
   · Su contador de enlaces y su tamaño son los del cartel: el tamaño es el largo de
     la ruta que guarda (16 bytes para "datos/config.ini").

Herramientas:
   readlink ENLACE       el texto que guarda el cartel, tal cual
   readlink -f ENLACE    adónde llega al final, como ruta absoluta (si existe)
   readlink -m ENLACE    adónde llegaría, AUNQUE no exista: te dice dónde está
                         BUSCANDO un enlace roto
   ln -sf NUEVO ENLACE   reemplaza el cartel por uno nuevo (-f fuerza)
   find . -type l        todos los enlaces simbólicos
   find . -xtype l       los ROTOS (lección de find lo explica por dentro)

La parte 2 es LA trampa de los simbólicos, y merece su propia parte.

Demos 1, 2 y 6: el enlace que nace roto, dos formas de hacerlo bien, y el que revive.
EOF
}

TEORIA_TIT[2]="La trampa: desde dónde se lee una ruta relativa"
teoria_2() {
    cat <<'EOF'
Un cartel con una ruta RELATIVA ("subí una escalera y doblá a la derecha") depende de
DÓNDE ESTÁ COLGADO. No de dónde estabas vos cuando lo escribiste.

   ► Una ruta relativa en un enlace simbólico se resuelve desde la CARPETA DONDE ESTÁ
     EL ENLACE.

ln -s no interpreta nada al crearlo: guarda el texto tal cual.

   sala/
   ├── datos/
   │   └── informe.txt          ← lo que queremos
   └── otra/
       └── informe  ->  ???     ← el cartel está colgado ACÁ, en otra/

   Estás en sala/ y escribís:   ln -s datos/informe.txt otra/informe

      El cartel dice "datos/informe.txt". Se lee parado en otra/:
         otra/ + datos/informe.txt  =  otra/datos/informe.txt     ✘ no existe

   Lo correcto:   ln -s ../datos/informe.txt otra/informe

      Se lee parado en otra/:
         ..             →  subo a sala/
         /datos         →  entro a datos/
         /informe.txt   →  ¡llegué!                                ✔

Cómo no equivocarte nunca:

   1. Pensá la ruta PARADO EN LA CARPETA DEL ENLACE: cd otra; ls ../datos/informe.txt
      (si eso funciona ahí, esa es la ruta del cartel)

   2. O dejá que ln la calcule:  ln -sr datos/informe.txt otra/informe
      -r (relative) toma la ruta como la ves VOS desde donde estás, y guarda la que
      corresponde desde la carpeta del enlace. Comodísimo, pero sabé qué hace.

   3. Para comprobar un enlace que no funciona:  readlink -m otra/informe  te dice la
      ruta completa donde está buscando. Ahí se ve el error enseguida.

Una ruta ABSOLUTA funciona desde cualquier lado, pero se rompe si movés la carpeta.

Demos 1, 4 y 5: el enlace roto, readlink -m mostrando dónde busca, y el truco de
pararse en la carpeta.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ ln -s datos/informe.txt otra/informe   y queda roto: la ruta se lee desde otra/
                                → ln -s ../datos/informe.txt otra/informe  (o ln -sr …)
  ✘ "borré el original" y el enlace duro sigue andando: no hay original, era el mismo inodo
  ✘ ln -s nuevo enlace   y "File exists"        → ln -sf nuevo enlace
  ✘ ln carpeta otra   y "hard link not allowed for directory"   → ln -s carpeta otra
  ✘ comparar contenidos para saber si es el mismo archivo  → ls -i · find . -samefile a

Machete:
  ls -li · stat -c '%i %h %n' f       inodo y contador de enlaces
  ln a b  duro · ln -s DESTINO enlace  simbólico · ln -sr  con ruta relativa · ln -sf  pisar
  readlink e · -f · -m                lo que guarda · adónde llega · dónde busca
  find . -samefile f · -inum N · -type l · -xtype l (los rotos)

Dónde leerlo:

  man ln → /-s /-r /-f · man readlink → /-f · man find → /-samefile /-xtype · man 7 inode

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    mkdir -p datos otra .respaldo
    printf 'informe trimestral\nventas: 1500\n' > datos/informe.txt
    printf '[app]\npuerto=8080\n' > datos/config.ini
    cp datos/informe.txt datos/copia.txt
    ln datos/config.ini .respaldo/cfg.bak
    ln datos/informe.txt datos/espejo.txt   # el enlace duro de la parte 1
}

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="el simbólico relativo que nace roto"
DEMO_CMD[1]='ln -s datos/informe.txt otra/mal
ls -l otra/mal
cat otra/mal'
DEMO_TXT[1]="El enlace guarda el texto 'datos/informe.txt' y lo resuelve desde otra/, o sea
otra/datos/informe.txt, que no existe. Está roto desde que nació, y ln no avisó nada:
ln -s no comprueba el destino, solo escribe el cartel."

DEMO_TIT[2]="dos formas de hacerlo bien"
DEMO_CMD[2]='ln -s ../datos/informe.txt otra/bien
ln -sr datos/config.ini otra/cfg
ls -l otra/
cat otra/bien'
DEMO_TXT[2]="Con ../ la ruta se escribió como se ve desde otra/. Con -r, ln la calculó por vos
desde lo que escribiste: mirá en ls -l que otra/cfg guarda ../datos/config.ini."

DEMO_TIT[3]="buscar nombres del mismo inodo y enlaces rotos"
DEMO_CMD[3]='find . -samefile datos/config.ini
ln -s no-existe roto
find . -xtype l'
DEMO_TXT[3]="-samefile encontró los dos nombres de config.ini, el escondido incluido (find sí ve
las carpetas ocultas). -xtype l encuentra los simbólicos cuyo destino no existe."

DEMO_TIT[4]="por dentro: readlink -m te dice dónde busca"
DEMO_CMD[4]='ln -s datos/informe.txt otra/mal
readlink otra/mal
readlink -f otra/mal; echo "(readlink -f: código $?)"
readlink -m otra/mal'
DEMO_TXT[4]="readlink muestra el texto del cartel, tal cual. -f quiere la ruta final, pero como no
existe, no imprime nada y falla. -m (aunque falte) la calcula igual: termina en
otra/datos/informe.txt. Ahí está el error, a la vista: está buscando datos/ ADENTRO de
otra/."

DEMO_TIT[5]="por dentro: el truco de pararse en la carpeta del enlace"
DEMO_CMD[5]='cd otra && ls datos/informe.txt
cd otra && ls ../datos/informe.txt
cd otra && ln -s ../datos/informe.txt probado && cat probado'
DEMO_TXT[5]="Parado en otra/ (donde va a estar el enlace), datos/informe.txt no existe y
../datos/informe.txt sí. La ruta que funciona con ls desde ahí es exactamente la que
va en el cartel. Con ella, el enlace anda a la primera."

DEMO_TIT[6]="por dentro: el enlace guarda un nombre, no un archivo"
DEMO_CMD[6]='echo "el archivo de antes" > nota.txt
ln -s nota.txt cartel
rm nota.txt
cat cartel
echo "un archivo TOTALMENTE nuevo" > nota.txt
cat cartel'
DEMO_TXT[6]="Al borrar nota.txt, el cartel quedó roto. Al crear otro nota.txt (otro inodo, otro
contenido), el cartel 'revivió' y ahora muestra el nuevo: solo guarda el NOMBRE, y en
ese nombre ahora hay otra cosa. Un enlace duro nunca haría eso: apunta al inodo."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TXT[1]="Creá en la raíz del sandbox un enlace SIMBÓLICO llamado atajo-config que apunte a
datos/config.ini (y que funcione)."
PASO_AYUDA[1]="ln con la opción de simbólico: ln -s DESTINO NOMBRE_DEL_ENLACE. Como el enlace va
a estar en la raíz del sandbox, la ruta datos/config.ini se resuelve bien desde ahí."
PASO_AYUDA2[1]="ln -s crea un cartel que guarda el texto que le des como destino. Ese texto se va
a leer desde la carpeta del enlace: acá el enlace queda en la raíz del sandbox, la
misma carpeta donde estás parado, así que 'datos/config.ini' se lee bien. Fijate el
orden: primero adónde apunta, después cómo se llama el cartel."
PASO_SOL[1]='ln -s datos/config.ini atajo-config'
PASO_OK[1]="atajo-config es un cartel que guarda 'datos/config.ini'.
Mirá ls -l atajo-config: la l del principio dice que es un enlace, y la flecha muestra
la ruta que guarda.
Funcionó a la primera porque el enlace está en la misma carpeta desde donde escribiste
la ruta. El paso que sigue no tiene esa suerte."
verificar_1() {
    check_existe "atajo-config es un enlace simbólico" atajo-config l
    [ -L atajo-config ] || return 0
    if [ -e atajo-config ]; then pass "el enlace funciona (no está roto)"; else fail "el enlace funciona" "que lleve a datos/config.ini" "está roto"; fi
    check_eq "apunta a datos/config.ini" "$(readlink -f datos/config.ini)" "$(readlink -f atajo-config)"
}

PASO_TXT[2]="Creá DENTRO de la carpeta otra/ un enlace simbólico llamado informe que apunte a
datos/informe.txt, y que funcione (no puede quedar roto)."
PASO_AYUDA[2]="Acá está la trampa del demo 1: la ruta del enlace se resuelve desde otra/. O
escribís la ruta como se ve desde otra/ (subiendo un nivel con ..), o le pedís a ln que
la calcule con la opción -r."
PASO_AYUDA2[2]="El cartel va a estar colgado en otra/. Lo que escribas como destino se va a leer
PARADO EN otra/, no donde estás vos. Desde otra/, ¿cómo llegás a datos/informe.txt?
Hay que subir un nivel primero. Probalo:  cd otra; ls ../datos/informe.txt; cd ..
Esa misma ruta va en el ln -s. (O ln -sr, que la calcula por vos.)"
PASO_SOL[2]='ln -sr datos/informe.txt otra/informe'
PASO_OK[2]="otra/informe funciona. Con -r, ln guardó la ruta ../datos/informe.txt (fijate con
ls -l otra/).
Si escribías  ln -s datos/informe.txt otra/informe , el cartel se leía desde otra/:
otra/datos/informe.txt, que no existe. Roto, y sin ningún aviso de ln (demo 1).
La regla: la ruta relativa se lee desde la carpeta del ENLACE. Es la trampa principal
del desafío."
verificar_2() {
    check_existe "otra/informe es un enlace simbólico" otra/informe l
    [ -L otra/informe ] || return 0
    if [ -e otra/informe ]; then pass "el enlace funciona"; else fail "el enlace funciona" "que lleve a datos/informe.txt" "está roto (¿desde dónde se resuelve la ruta?)"; fi
    check_eq "apunta a datos/informe.txt" "$(readlink -f datos/informe.txt)" "$(readlink -f otra/informe)"
}

PASO_TXT[3]="Borrá datos/informe.txt"
PASO_AYUDA[3]="Con rm. Después mirá qué pasó con espejo.txt (cat) y con otra/informe (ls -l, cat)."
PASO_AYUDA2[3]="rm saca el nombre informe.txt de la lista de datos/ y el contador del inodo baja
de 2 a 1: espejo.txt sigue apuntando a ese inodo. Y el cartel otra/informe guardaba una
RUTA que pasaba por el nombre informe.txt, que ya no está."
PASO_SOL[3]='rm datos/informe.txt'
PASO_OK[3]="espejo.txt sigue teniendo los datos: era otro nombre del mismo inodo, y el contador
bajó a 1, no a 0.
Pero otra/informe quedó ROTO: guardaba la ruta a un NOMBRE que ya no existe.
Esa es la diferencia de fondo: el duro apunta al inodo, el simbólico apunta a un
nombre."
verificar_3() {
    check_falta "datos/informe.txt ya no existe" datos/informe.txt
    if grep -q 'ventas: 1500' datos/espejo.txt 2>/dev/null; then pass "datos/espejo.txt conserva los datos"
    else fail "datos/espejo.txt conserva los datos" "el contenido del informe" "no está o cambió"; fi
}

PASO_TXT[4]="Guardá en rotos.txt la lista de enlaces simbólicos ROTOS que hay en todo el sandbox,
uno por línea."
PASO_AYUDA[4]="find tiene un test para enlaces simbólicos cuyo destino no existe (está en la
teoría). Redirigí su salida a rotos.txt con >."
PASO_AYUDA2[4]="-type l es 'es un enlace simbólico', funcione o no. -xtype l mira el tipo de lo que
hay al FINAL del enlace: si hay un archivo, es f; si no hay nada (roto), no puede
seguirlo y responde por el enlace mismo, que es l. Por eso -xtype l solo encuentra los
rotos. find recorre todo el sandbox desde ."
PASO_SOL[4]='find . -xtype l > rotos.txt'
PASO_OK[4]="Solo otra/informe: atajo-config sigue funcionando (config.ini existe).
-type l encuentra todos los simbólicos; -xtype l mira el tipo del DESTINO, y un
destino que no existe sigue siendo 'l': por eso encuentra solo los rotos.
Útil para limpiar un sistema:  find / -xtype l 2>/dev/null"
verificar_4() {
    check_conjunto "rotos.txt tiene los enlaces rotos" rotos.txt "otra/informe"
}

PASO_TXT[5]="Arreglá el enlace roto: que otra/informe apunte ahora a datos/espejo.txt"
PASO_AYUDA[5]="ln -s no pisa un enlace existente, salvo que le agregues la opción de forzar. No te
olvides de que la ruta se resuelve desde otra/."
PASO_AYUDA2[5]="Tres cosas en un ln: -s (simbólico), -f (reemplazar el cartel que ya existe) y la
ruta correcta desde otra/, que podés escribir con ../ o pedirle a ln con -r. Las
opciones se juntan: -sfr."
PASO_SOL[5]='ln -sfr datos/espejo.txt otra/informe'
PASO_OK[5]="otra/informe funciona otra vez, ahora hacia espejo.txt.
-f reemplazó el cartel viejo (sin -f, ln se quejaba de que ya existe) y -r calculó la
ruta relativa desde otra/.
Ya no hay enlaces rotos: si corrés  find . -xtype l , no sale nada."
verificar_5() {
    check_existe "otra/informe es un enlace simbólico" otra/informe l
    [ -L otra/informe ] || return 0
    if [ -e otra/informe ]; then pass "el enlace funciona"; else fail "el enlace funciona" "que lleve a datos/espejo.txt" "sigue roto"; fi
    check_eq "apunta a datos/espejo.txt" "$(readlink -f datos/espejo.txt)" "$(readlink -f otra/informe)"
}

PASO_TIPO[6]=respuesta
PASO_TXT[6]="Por dentro de la trampa. Creá a propósito el enlace mal hecho y preguntale dónde
busca:
    ln -s datos/config.ini otra/roto
    readlink -m otra/roto
¿Qué ruta, desde el sandbox, está buscando? (por ejemplo: carpeta/archivo)"
PASO_RESP[6]='otra/datos/config.ini|@readlink -m otra/roto'
PASO_AYUDA[6]="Corrélos. readlink -m te da la ruta completa: quedate con la parte que viene
después de la carpeta del sandbox."
PASO_AYUDA2[6]="El cartel otra/roto guarda 'datos/config.ini'. Como es relativo, se lee parado
en la carpeta del enlace, otra/. readlink -m arma la ruta completa aunque no exista:
la carpeta del enlace + lo que guarda el cartel."
PASO_SOL[6]="ln -sf datos/config.ini otra/roto; readlink -m otra/roto"
PASO_OK[6]="otra/datos/config.ini: el cartel está buscando datos/ ADENTRO de otra/, donde no hay
nada.
readlink -m te mostró el error a la vista: la carpeta del enlace más el texto del
cartel. Es la herramienta para diagnosticar cualquier enlace roto.
Para arreglarlo:  ln -sfr datos/config.ini otra/roto  (o con ../ escrito a mano)."

cierre() {
    cat <<'EOF'
  1. ¿Qué guarda un enlace simbólico? ¿Por qué puede quedar roto y uno duro no?
  2. ¿Desde dónde se lee la ruta relativa de un enlace simbólico?
  3. ¿Cómo encontrás los enlaces rotos de una carpeta?
EOF
}
