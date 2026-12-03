# Lección del Aula · git, parte 1 de 2: fotos del proyecto y el ciclo de todos los días (sin desafío
# propio: lo desbloquea git-ramas). Versión 4 (cápsula). Todo en repositorios del sandbox; la
# identidad se configura solo en el repositorio de práctica (git config sin --global), así no se
# toca tu ~/.gitconfig. Parte 2: ramas, merge, deshacer y clone (git-ramas).
LECCION_ID=git
LECCION_VERSION=4
LECCION_TITULO="git 1/2: fotos del proyecto, y el ciclo status, add, commit"
LECCION_ATOMO=
LECCION_MINUTOS=25
LECCION_COMANDOS="git"
LECCION_REQUIERE="git"
LECCION_INSTALAR="sudo apt install git"
LECCION_APRENDES='un commit es una foto del proyecto; tres lugares: la carpeta, la preparación (add) y la historia; git init, git config user.name y user.email; status, add, commit, log; git diff y .gitignore'

# ── teoría ──────────────────────────────────────────────────────────────────
TEORIA_TIT[1]="El modelo: fotos del proyecto, y tres lugares"
teoria_1() {
    cat <<'EOF'
git guarda la HISTORIA de una carpeta: una serie de 'fotos' (COMMITS) de cómo estaba cada
archivo en cada momento, con quién la sacó, cuándo y por qué (el mensaje). Con eso podés ver
qué cambió, volver atrás, y trabajar en paralelo sin pisarte. Es lo que usás con este lab:
cada 'día AAAA-MM-DD' es un commit.

Un REPOSITORIO es la carpeta + una subcarpeta oculta .git/, donde git guarda toda la
historia. Borrar .git es borrar la historia (los archivos quedan).

Tres lugares por los que pasa un cambio:

   carpeta de trabajo ──git add──▶ área de preparación ──git commit──▶ repositorio
   (lo que editás)                 (staging, 'index':                  (la historia:
                                    lo que va a entrar                  los commits)
                                    en el PRÓXIMO commit)

   ¿Por qué el paso del medio? Para elegir QUÉ entra en cada commit: cambiaste tres archivos,
   pero hoy commiteás solo dos, con un mensaje que explique esos dos.

Cada commit tiene un identificador (un hash, como sha256 en la lección de integridad: el
commit 3f2a9c…), y apunta a su commit anterior: la historia es una cadena.

   git status    en qué estado está cada archivo: sin seguimiento (untracked), modificado,
                 preparado para el commit, o igual al último commit
   git log       la historia

Antes del primer commit, git necesita saber quién sos (va en cada commit):

   git config --global user.name "Tu Nombre"       para todos tus repositorios
   git config user.name "Tu Nombre"                solo para ESTE (lo que vas a hacer acá)

Demo 1: un repositorio por dentro: la carpeta .git.
EOF
}

TEORIA_TIT[2]="Lo de todos los días: status, add, commit, log, diff"
teoria_2() {
    cat <<'EOF'
   git init -b main proyecto      crear un repositorio (con la rama principal llamada main)
   git status                     ¿qué cambió? (lo vas a usar todo el tiempo)
   git add leeme.txt              preparar un archivo     git add .   todo lo de la carpeta
   git commit -m "mensaje"        sacar la foto de lo preparado
   git commit -am "mensaje"       add + commit de lo que YA estaba en seguimiento (no de los nuevos)

   git log                        la historia     git log --oneline   una línea por commit
   git log -p leeme.txt           los cambios de un archivo, commit por commit
   git show HASH                  un commit entero (qué cambió y quién)

   git diff                       lo que cambiaste y todavía NO preparaste
   git diff --staged              lo que preparaste (lo que entraría en el commit)
   git diff HASH1 HASH2           entre dos commits

   Un diff de git es el formato unificado de la lección de diff: - lo que se fue, + lo que
   entró, @@ dónde.

Un buen mensaje de commit dice QUÉ y POR QUÉ, en presente y corto: 'Agrega el respaldo de
/etc', no 'cambios'. Lo vas a agradecer cuando busques algo en el log dentro de un año.

.gitignore: un archivo con patrones (como los comodines) de lo que git tiene que ignorar:
logs, temporales, contraseñas, lo que se genera solo.

   *.log            todos los .log
   tmp/             la carpeta tmp
   secretos.env     un archivo
   git check-ignore -v ARCHIVO       ¿lo ignora, y por qué regla?

Demos 2 y 3: el ciclo status → add → commit, y git diff antes y después del add.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ git commit   y 'nothing added to commit'
    Faltó el add.   → git add ARCHIVO (o -a para lo que ya estaba en seguimiento)
  ✘ 'Please tell me who you are'
    Falta la identidad.   → git config user.name / user.email
  ✘ un archivo nuevo no entra con git commit -am
    -a solo agarra lo que YA estaba en seguimiento.   → git add primero
  ✘ commiteaste una contraseña
    Queda en la HISTORIA aunque la borres después.   → .gitignore antes

Machete:

  git init -b main · git config [--global] user.name/user.email · git status
  git add ARCH / . · git commit -m · -am · git log --oneline / -p
  git diff · git diff --staged · .gitignore · git check-ignore -v ARCH

Dónde leerlo:

  git help COMANDO   (o man git-COMANDO: man git-commit, man git-add…)
  git COMANDO -h     el resumen corto de opciones
  man gitignore

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() { :; }

_g() { git -C proyecto "$@" 2>/dev/null; }

# ── demos ───────────────────────────────────────────────────────────────────
DEMO_TIT[1]="un repositorio por dentro: la carpeta .git"
DEMO_UNO[1]=1
DEMO_CMD[1]='git init -q -b main demo && cd demo
ls -A
ls .git
git status'
DEMO_TXT[1]="La carpeta solo tiene .git (oculta): ahí vive toda la historia (objects/ son los commits y
archivos; refs/ las ramas; HEAD dice dónde estás). git status: rama main, sin commits todavía."

DEMO_TIT[2]="el ciclo status → add → commit"
DEMO_UNO[2]=1
DEMO_CMD[2]='git init -q -b main demo2 && cd demo2 && git config user.name demo && git config user.email demo@example.com
echo hola > a.txt; git status --short
git add a.txt; git status --short
git commit -qm "Agrega a.txt"; git status --short; git log --oneline'
DEMO_TXT[2]="?? es 'sin seguimiento'. Con add pasa a A (preparado). Después del commit, status no muestra
nada: todo está igual a la última foto. git log --oneline muestra el commit con su hash corto."

DEMO_TIT[3]="por dentro: git diff antes y después del add"
DEMO_UNO[3]=1
DEMO_CMD[3]='git init -q -b main demo3 && cd demo3 && git config user.name demo && git config user.email demo@example.com
printf "uno\ndos\n" > n.txt; git add n.txt; git commit -qm inicial
echo tres >> n.txt
echo "--- git diff:"; git diff
git add n.txt
echo "--- git diff (después del add):"; git diff; echo "--- git diff --staged:"; git diff --staged'
DEMO_TXT[3]="git diff mostró el +tres mientras no estaba preparado. Después del add, git diff quedó vacío
(lo preparado ya no es 'sin preparar') y el cambio se ve con --staged. Son los tres lugares
de la parte 1."

# ── pasos ───────────────────────────────────────────────────────────────────
PASO_TXT[1]="Creá el repositorio proyecto (una carpeta nueva), con la rama principal llamada main."
PASO_AYUDA[1]="git init, con una opción para el nombre de la rama."
PASO_AYUDA2[1]="git init -b main proyecto crea la carpeta proyecto con su .git adentro. Sin -b, la rama
puede llamarse master (según la versión y la configuración de git)."
PASO_SOL[1]='git init -q -b main proyecto'
PASO_OK[1]="proyecto/.git existe: ahí va a vivir la historia. Todavía no hay commits.
Si borraras proyecto/.git, la carpeta quedaría como una carpeta común, sin historia.
cd proyecto para los pasos que siguen (o git -C proyecto … desde acá)."
verificar_1() {
    check_existe "existe proyecto/.git" proyecto/.git d
    check_eq "la rama es main" main "$(git -C proyecto symbolic-ref --short HEAD 2>/dev/null)"
}

PASO_TXT[2]="Configurá tu nombre y tu email SOLO para este repositorio (sin --global)."
PASO_AYUDA[2]="git config user.name y user.email, adentro de proyecto."
PASO_AYUDA2[2]="Adentro de proyecto: git config user.name \"Tu Nombre\" y git config user.email \"tu@ejemplo.com\".
Sin --global queda en proyecto/.git/config y no toca tu ~/.gitconfig."
PASO_SOL[2]='git -C proyecto config user.name "Practica Aula"; git -C proyecto config user.email "aula@example.com"'
PASO_OK[2]="Quedó en proyecto/.git/config. Cada commit de este repositorio va a decir ese nombre y ese email.
Con --global valdría para todos tus repositorios (en ~/.gitconfig).
En GitHub, tu email de commits puede ser el 'noreply' que te dan, para no publicar el tuyo."
verificar_2() {
    [ -n "$(git -C proyecto config --local user.name 2>/dev/null)" ] && pass "el repositorio tiene user.name" || fail "el repositorio tiene user.name" "git config user.name (local)" "no está"
    [ -n "$(git -C proyecto config --local user.email 2>/dev/null)" ] && pass "el repositorio tiene user.email" || fail "el repositorio tiene user.email" "git config user.email (local)" "no está"
}

PASO_TXT[3]="Adentro de proyecto: creá leeme.txt con una línea (la que quieras) y hacé el primer commit, con el
mensaje: Agrega el leeme"
PASO_AYUDA[3]="Tres pasos: crear el archivo, prepararlo con add, y commit con -m."
PASO_AYUDA2[3]="echo \"…\" > leeme.txt; git add leeme.txt; git commit -m \"Agrega el leeme\". Antes y después,
git status: vas a ver cómo cambia."
PASO_SOL[3]="cd proyecto && echo 'Proyecto de práctica' > leeme.txt && git add leeme.txt && git commit -qm 'Agrega el leeme'"
PASO_OK[3]="Primer commit: git log --oneline lo muestra con su hash corto. git status: 'nothing to commit,
working tree clean' (todo igual a la última foto).
Sin el add, git commit decía 'nothing added to commit': el commit solo lleva lo preparado."
verificar_3() {
    check_eq "hay un commit" 1 "$(_g rev-list --count HEAD)"
    check_eq "con el mensaje pedido" "Agrega el leeme" "$(_g log -1 --format=%s)"
    check_eq "leeme.txt está en el commit" leeme.txt "$(_g ls-tree --name-only HEAD | grep -x leeme.txt)"
}

PASO_TIPO[4]=respuesta
PASO_TXT[4]="Agregá una línea al final de leeme.txt y mirá git diff. ¿Qué símbolo aparece adelante de la línea
nueva?"
PASO_RESP[4]='+|un +|mas|más'
PASO_AYUDA[4]="Es el mismo formato que en la lección de diff."
PASO_AYUDA2[4]="git diff (sin nada) compara tu carpeta con lo último commiteado. Las líneas que entraron van
con un símbolo; las que se fueron, con otro."
PASO_SOL[4]="cd proyecto && echo 'segunda línea' >> leeme.txt && echo +"
PASO_OK[4]="+: lo que entró. Con - verías lo que se fue, y @@ dice en qué línea.
Todavía no está preparado: git status lo muestra como 'modified' (en rojo).
Si ahora hicieras git add, git diff quedaría vacío y el cambio se vería con git diff --staged."

PASO_TXT[5]="Commiteá ese cambio (con un mensaje que diga qué hiciste), y dejá la carpeta limpia (git status
sin nada pendiente)."
PASO_AYUDA[5]="add + commit, o el atajo para lo que ya está en seguimiento."
PASO_AYUDA2[5]="git commit -am \"Suma una segunda línea al leeme\": -a prepara todo lo que YA estaba en
seguimiento (leeme.txt lo está) y commitea. Para archivos nuevos no sirve: ahí va git add."
PASO_SOL[5]="cd proyecto && git commit -qam 'Suma una segunda línea al leeme'"
PASO_OK[5]="Dos commits. git log -p leeme.txt muestra los dos cambios, uno por commit.
-a es cómodo, pero agarra TODO lo modificado: cuando quieras commitear solo una parte, git add
de lo que va y git commit sin -a."
verificar_5() {
    check_eq "hay dos commits" 2 "$(_g rev-list --count HEAD)"
    check_eq "no quedó nada pendiente" "" "$(_g status --porcelain)"
}

PASO_TXT[6]="Que git ignore los archivos .log de proyecto: creá debug.log (con algo adentro) y hacé que git
status siga diciendo que no hay nada pendiente (commiteá lo que haga falta)."
PASO_AYUDA[6]="Un archivo .gitignore con el patrón, y ese archivo sí se commitea."
PASO_AYUDA2[6]="echo '*.log' > .gitignore. Ahora git status muestra .gitignore (nuevo) pero no debug.log.
git add .gitignore y git commit. git check-ignore -v debug.log te dice qué regla lo ignora."
PASO_SOL[6]="cd proyecto && echo 'mensajes de prueba' > debug.log && echo '*.log' > .gitignore && git add .gitignore && git commit -qm 'Ignora los .log'"
PASO_OK[6]="debug.log existe, pero git no lo ve: lo ignora la regla *.log de .gitignore. Y .gitignore está
commiteado: así vale para cualquiera que clone el proyecto.
Así se dejan afuera logs, temporales y, sobre todo, contraseñas."
verificar_6() {
    check_existe "existe proyecto/debug.log" proyecto/debug.log f
    if _g check-ignore -q debug.log; then pass "git ignora debug.log"; else fail "git ignora debug.log" "una regla en .gitignore" "no lo ignora"; fi
    check_eq "no quedó nada pendiente" "" "$(_g status --porcelain)"
}

cierre() {
    cat <<'EOF'
  1. ¿Cuáles son los tres lugares de git? ¿Qué mueve cada comando de uno a otro?
  2. ¿Qué diferencia hay entre git diff y git diff --staged?
  3. ¿Para qué sirve .gitignore, y por qué conviene armarlo antes del primer commit?
EOF
}
