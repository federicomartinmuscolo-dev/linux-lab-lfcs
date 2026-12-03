# Lección del Aula · permisos, parte 3 de 3: chmod con letras (desbloquea el átomo "permisos")
# Versión 4 (cápsula). Cierra la serie permisos → permisos-carpetas → chmod-letras.
LECCION_ID=chmod-letras
LECCION_VERSION=4
LECCION_TITULO="Permisos 3/3: chmod con letras (el modo simbólico) y -R"
LECCION_ATOMO=permisos
LECCION_MINUTOS=20
LECCION_COMANDOS="chmod"
LECCION_APRENDES='chmod QUIÉN OPERACIÓN PERMISO: u g o a, + - =, r w x; cambia solo lo que nombrás (el octal pisa todo); u+x, go-w, o= y varias con coma; -R recursivo, y la X mayúscula: x solo para las carpetas'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="chmod con letras: el modo simbólico"
teoria_1() {
    cat <<'EOF'
El modo simbólico CAMBIA lo que le decís y deja el resto como estaba. Se arma con:

   QUIÉN          u (dueño) · g (grupo) · o (otros) · a (todos: u, g y o)
   QUÉ HACER      +  agregar      -  sacar      =  dejar EXACTAMENTE esto
   QUÉ PERMISO    r  w  x  (y X, abajo)

   chmod u+x script.sh          al dueño, agregale x (lo demás, igual)
   chmod go-w informe.txt       al grupo y a otros, sacales w
   chmod o= privado.txt         otros: nada (= sin letras borra todo)
   chmod a+r leeme.txt          todos pueden leer
   chmod u=rw,g=r,o= f          varias partes, separadas por COMA (sin espacios)

Octal o letras:
   · octal cuando sabés el resultado completo:     chmod 640 f
   · letras cuando querés cambiar UNA cosa sin pensar en el resto:  chmod g+w f
     (con octal tendrías que saber cómo estaba todo antes)

Recursivo: -R aplica a la carpeta y a todo lo que tiene adentro.

   chmod -R g+w proyecto/

   El problema: archivos y carpetas quieren permisos distintos (las carpetas
   necesitan x para entrar; los archivos de texto no deberían tener x). La X
   MAYÚSCULA resuelve eso:

   X   da x SOLO a las carpetas (y a los archivos que ya tenían x para alguien)

   chmod -R u=rwX,go=rX web/     →   carpetas 755, archivos 644, en un solo comando

⚠ La trampa de -R con carpetas:   chmod -R a-x carpeta/
   chmod le saca la x a carpeta/ ANTES de entrar a ella, y después no puede entrar
   ("Permiso denegado"): se cortó a sí mismo (demo 2). Por eso X existe: no le saca
   la x a lo que la necesita.

Copiar los permisos de otro archivo:  chmod --reference=modelo.txt nuevo.txt

Demos 1 y 2: la X mayúscula, y el -R que se corta.
EOF
}

TEORIA_TIT[2]="Errores típicos, machete y dónde leerlo"
teoria_2() {
    cat <<'EOF'
  ✘ chmod -R 644 proyecto/   y no podés entrar a ninguna carpeta
    Las carpetas perdieron la x.              → chmod -R u=rwX,go=rX proyecto/
  ✘ chmod u=rw, g=r f   (con espacio después de la coma)   → sin espacios
  ✘ chmod +x f   creyendo que es solo para vos
    Sin quién, es para todos (a), menos lo que tape el umask (lección de umask).  → chmod u+x f

Machete:

  chmod u+x f · go-w · o= · a+r · u=rw,g=r,o=   simbólico
  chmod -R u=rwX,go=rX d/                     carpetas 755, archivos 644

Dónde leerlo:

  man chmod   →  /SYMBOLIC   (en la versión GNU: man gnuchmod, más completa)
  info coreutils 'Symbolic Modes'

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    printf 'ideas para el proyecto\n' > notas.txt; chmod 644 notas.txt
    mkdir -p privado compartida bloqueada solo-lectura
    printf 'clave=secreta\n' > privado/clave.txt; chmod 664 privado/clave.txt
    printf '#!/bin/bash\necho "el script corrió"\n' > script.sh; chmod 644 script.sh
    printf 'informe del equipo\n' > compartida/informe.txt; chmod 644 compartida/informe.txt
    printf 'dato importante\n' > bloqueada/dato.txt; chmod 644 bloqueada/dato.txt; chmod 755 bloqueada
    printf 'no me borres\n' > solo-lectura/archivo.txt; chmod 644 solo-lectura/archivo.txt; chmod 755 solo-lectura
    mkdir -p web/css web/img/fondos
    printf '<h1>hola</h1>\n' > web/index.html; chmod 600 web/index.html
    printf 'body{}\n' > web/css/estilo.css; chmod 666 web/css/estilo.css
    printf 'png\n' > web/img/logo.png; chmod 640 web/img/logo.png
    printf 'jpg\n' > web/img/fondos/mar.jpg; chmod 600 web/img/fondos/mar.jpg
    chmod 700 web/css; chmod 777 web/img; chmod 700 web/img/fondos; chmod 750 web
}

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="la X mayúscula: x solo para las carpetas"
DEMO_CMD[1]='find web -exec stat -c "%a %n" {} +
chmod -R u=rwX,go=rX web
find web -exec stat -c "%a %n" {} +'
DEMO_TXT[1]="Antes: un desorden (600, 666, 700, 777…). Después de un solo chmod -R: todas las
carpetas 755 y todos los archivos 644. La X dio x a las carpetas (para entrar) y no a
los archivos, que no la tenían."

DEMO_TIT[2]="por dentro: chmod -R a-x se corta a sí mismo"
DEMO_CMD[2]='mkdir -p arbol/sub; touch arbol/sub/f.txt
chmod -R a-x arbol
ls -ld arbol arbol/sub
chmod -R u+rwX arbol; ls -ld arbol arbol/sub'
DEMO_TXT[2]="chmod le sacó la x a arbol ANTES de entrar, y después no pudo entrar a arbol/sub:
'Permiso denegado'. Quedó a medias: arbol sin x, arbol/sub sin tocar. Con u+rwX se
arregla, porque X devuelve la x a las carpetas."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TXT[1]="Hacé que script.sh se pueda ejecutar, pero solo para VOS (el grupo y otros, como
están). Comprobalo con ./script.sh"
PASO_AYUDA[1]="Modo simbólico: a quién (u), agregar (+), qué (x)."
PASO_AYUDA2[1]="Si usás octal tenés que saber cómo estaba todo (644) y calcular el resultado
(744). Con letras le decís solo el cambio: al dueño (u) agregale (+) ejecutar (x). Lo
demás queda igual. La forma:  chmod ___ script.sh"
PASO_SOL[1]='chmod u+x script.sh'
PASO_OK[1]="744: rwxr--r--. u+x agregó la x del dueño y no tocó el grupo ni otros.
Ese es el valor del modo simbólico: cambiás una cosa sin pensar en el resto.
chmod +x (sin u) le da x a TODOS, respetando la umask: para un script personal, mejor
u+x."
verificar_1() { check_eq "script.sh tiene 744 (x solo para el dueño)" 744 "$(stat -c %a script.sh 2>/dev/null)"; }

PASO_TXT[2]="A compartida/informe.txt: que el GRUPO pueda escribir y que OTROS no puedan nada,
sin tocar los permisos del dueño. Usá el modo simbólico."
PASO_AYUDA[2]="Dos cambios en un solo chmod, separados por coma: uno para g y otro para o."
PASO_AYUDA2[2]="Al grupo hay que agregarle w (g+w). A otros hay que dejarlos exactamente en nada:
con = sin letras (o=), se borra lo que tuvieran. Las dos partes van juntas, con una coma
y SIN espacios:  chmod ___,___ compartida/informe.txt"
PASO_SOL[2]='chmod g+w,o= compartida/informe.txt'
PASO_OK[2]="660: rw-rw----. g+w sumó la escritura del grupo y o= le sacó todo a otros, en un
comando.
Con un espacio después de la coma, chmod habría tomado la segunda parte como un nombre
de archivo.
Es el permiso típico de un archivo de trabajo en equipo: lo leen y escriben vos y tu
grupo, nadie más."
verificar_2() { check_eq "compartida/informe.txt tiene 660" 660 "$(stat -c %a compartida/informe.txt 2>/dev/null)"; }

PASO_TXT[4]="web/ es un desorden de permisos. Dejá TODAS sus carpetas en 755 y TODOS sus
archivos en 644, con UN solo chmod recursivo."
PASO_AYUDA[4]="chmod -R con el modo simbólico, y la X mayúscula, que da x solo a las carpetas."
PASO_AYUDA2[4]="Un octal recursivo (chmod -R 644 o 755) pone lo mismo a archivos y carpetas. Con
letras y X: al dueño rw y X, al grupo y a otros r y X, usando = para que quede
exactamente eso. X se convierte en x solo en las carpetas (y en archivos que ya tenían
x). La forma:  chmod -R u=___,go=___ web"
PASO_SOL[4]='chmod -R u=rwX,go=rX web'
PASO_OK[4]="Carpetas 755 y archivos 644, en un comando. La X dio x a las carpetas (para poder
entrar) y no a los archivos.
Con chmod -R 755 los archivos quedaban ejecutables; con chmod -R 644 las carpetas
quedaban sin x y no se podía entrar a ninguna (lo viste en la parte 2).
Es el chmod que vas a usar para publicar una web o un proyecto."
verificar_4() {
    local malas
    malas=$(find web -type d ! -perm 755 2>/dev/null | wc -l)
    check_eq "todas las carpetas de web/ tienen 755" 0 "$malas"
    malas=$(find web -type f ! -perm 644 2>/dev/null | wc -l)
    check_eq "todos los archivos de web/ tienen 644" 0 "$malas"
}

PASO_TXT[3]="Sacale a notas.txt el permiso de lectura para OTROS, sin tocar nada más."
PASO_AYUDA[3]="Con letras: quién (o), qué operación (-) y qué permiso (r)."
PASO_AYUDA2[3]="chmod o-r notas.txt. El modo simbólico cambia SOLO lo que nombrás: el dueño y el grupo
quedan como estaban."
PASO_SOL[3]='chmod o-r notas.txt'
PASO_OK[3]="notas.txt pasó de 644 a 640: rw-r-----. El dueño y el grupo, intactos.
Con octal habrías tenido que saber los tres números (640). Con letras, alcanza con saber
qué querés cambiar."
verificar_3() { check_eq "notas.txt quedó en 640" 640 "$(stat -c %a notas.txt 2>/dev/null)"; }

cierre() {
    cat <<'EOF'
  1. ¿Qué diferencia hay entre chmod 640 f y chmod o-r f?
  2. ¿Qué hace la X mayúscula, y por qué existe?
  3. ¿Por qué  chmod -R a-x carpeta  se corta a sí mismo?
EOF
}
