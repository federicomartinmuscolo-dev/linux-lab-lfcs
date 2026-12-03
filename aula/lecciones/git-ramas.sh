# Lección del Aula · git, parte 2 de 2: ramas, merge, deshacer y clone (desbloquea "git")
# Versión 4 (cápsula). Cierra la serie git → git-ramas. El sandbox trae proyecto/ como quedó al final
# de la parte 1: tres commits en main y los .log ignorados.
LECCION_ID=git-ramas
LECCION_VERSION=4
LECCION_TITULO="git 2/2: ramas, merge, deshacer y clone"
LECCION_ATOMO=git
LECCION_MINUTOS=25
LECCION_COMANDOS="git"
LECCION_REQUIERE="git"
LECCION_INSTALAR="sudo apt install git"
LECCION_APRENDES='una rama es una línea de trabajo aparte: git switch -c; git merge trae los cambios de otra rama; git restore tira lo que no commiteaste; git clone copia un repositorio con toda su historia; pull y push con otro repositorio'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="Ramas y merge"
teoria_1() {
    cat <<'EOF'
Una RAMA es una línea de trabajo paralela: un nombre que apunta a un commit, y que avanza con
cada commit nuevo. main es la principal; para probar algo sin romperla, abrís otra:

   git switch -c arreglo          crear la rama arreglo y pasarte a ella
   git switch main                volver a main        (git checkout hace lo mismo: el viejo)
   git branch                     las ramas (* la actual)     git branch -d arreglo   borrarla

        main:     A───B
                       \
        arreglo:        C───D        (dos commits en arreglo; main no se enteró)

   git merge arreglo   (parado en main)   traer los commits de arreglo a main

        main:     A───B───────M     (o directamente B→C→D, si main no avanzó: 'fast-forward')
                       \     /
        arreglo:        C───D

CONFLICTOS: si las dos ramas cambiaron LAS MISMAS líneas, git no sabe con cuál quedarse y te
lo marca en el archivo:

   <<<<<<< HEAD
   lo que había en main
   =======
   lo que había en arreglo
   >>>>>>> arreglo

   Lo resolvés editando (dejás lo que va, borrás las marcas), y después git add + git commit.
   git merge --abort deshace el intento.

Demo 1: una rama, un commit en ella, y el merge.
EOF
}

TEORIA_TIT[2]="Deshacer, y trabajar con otro repositorio (clone, push, pull)"
teoria_2() {
    cat <<'EOF'
Deshacer, de lo más suave a lo más fuerte:

   git restore leeme.txt          tirar los cambios NO preparados (vuelve a la del último commit)
   git restore --staged leeme.txt sacarlo de la preparación (el cambio queda en el archivo)
   git commit --amend             corregir el ÚLTIMO commit (el mensaje, o sumarle algo)
   git revert HASH                un commit NUEVO que deshace aquel (la historia queda)
   git reset --hard HASH          ⚠ volver todo a ese commit, BORRANDO lo de después (y tus
                                   cambios sin commitear). No en commits que ya compartiste

   Lo commiteado casi nunca se pierde: git reflog muestra por dónde anduvo HEAD.

Otro repositorio (un REMOTO): GitHub, un servidor, otra carpeta.

   git clone URL [carpeta]        copiar un repositorio entero (con toda su historia)
                                  (URL puede ser https://…, git@github.com:…, o una ruta local)
   git remote -v                  a qué remotos está conectado (origin = de donde clonaste)
   git pull                       traer y mezclar lo nuevo del remoto
   git push                       mandar tus commits al remoto
   git fetch                      traer sin mezclar (para mirar antes)

   El flujo diario: git pull → trabajar → git add → git commit → git push. Es lo que hacés con
   tu progreso del lab (y el bundle con el que actualizo la VM es otra forma de 'pasar commits').

Demo 2: clonar una carpeta local y ver que trae la historia.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ 'Your branch is behind'   y el push te rechaza
    Hay commits en el remoto que no tenés.   → git pull, y después push
  ✘ git reset --hard   y perdiste trabajo
    Borra los cambios sin commitear sin preguntar.   → git restore para un archivo; y si era
    algo commiteado, git reflog
  ✘ hiciste el merge parado en la rama equivocada
    git merge X trae X a la rama DONDE ESTÁS.   → primero git switch main

Machete:

  git switch -c RAMA · git switch RAMA · git branch [-d] · git merge RAMA · git merge --abort
  git restore ARCH · --staged · git revert HASH · git reset --hard (¡cuidado!) · git reflog
  git clone URL · git remote -v · git pull · git push · git fetch

Dónde leerlo:

  git help switch · git help merge · git help restore · git help clone
  man gittutorial   (un tutorial completo, en el manual)

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    # proyecto/ como quedó al final de la parte 1 (lección git)
    git init -q -b main proyecto
    git -C proyecto config user.name "Alumno"
    git -C proyecto config user.email "alumno@ejemplo.com"
    echo "primera línea" > proyecto/leeme.txt
    git -C proyecto add leeme.txt; git -C proyecto commit -q -m "primer commit"
    echo "segunda línea" >> proyecto/leeme.txt
    git -C proyecto commit -q -am "leeme: una línea más"
    echo '*.log' > proyecto/.gitignore
    git -C proyecto add .gitignore; git -C proyecto commit -q -m "ignoro los .log"
}

_g() { git -C proyecto "$@" 2>/dev/null; }

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="una rama, un commit en ella, y el merge"
DEMO_UNO[1]=1
DEMO_CMD[1]='git init -q -b main demo4 && cd demo4 && git config user.name demo && git config user.email demo@example.com
echo v1 > app.txt; git add .; git commit -qm v1
git switch -qc arreglo; echo arreglado >> app.txt; git commit -qam "Arregla app"
git switch -q main; echo "main ve: $(cat app.txt | tr "\n" " ")"
git merge -q arreglo; echo "después del merge: $(cat app.txt | tr "\n" " ")"
git log --oneline --graph'
DEMO_TXT[1]="El commit se hizo en arreglo: main no lo veía. git merge arreglo lo trajo. Como main no había
avanzado, fue un fast-forward: main simplemente pasó a apuntar al commit de arreglo."

DEMO_TIT[2]="clonar una carpeta local y ver que trae la historia"
DEMO_UNO[2]=1
DEMO_CMD[2]='git init -q -b main origen && cd origen && git config user.name demo && git config user.email demo@example.com
echo uno > x; git add x; git commit -qm uno; echo dos > x; git commit -qam dos; cd ..
git clone -q origen copia
git -C copia log --oneline
git -C copia remote -v'
DEMO_TXT[2]="La copia trae los dos commits (toda la historia), y recuerda de dónde vino: el remoto origin
es la carpeta origen. Con GitHub es igual, con una URL en vez de una ruta."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TXT[1]="Creá la rama arreglo, pasate a ella, y commiteá ahí un archivo nuevo app.sh (con una línea)."
PASO_AYUDA[1]="git switch -c crea la rama y te pasa. Después, como siempre: add y commit."
PASO_AYUDA2[1]="git switch -c arreglo; echo 'echo hola' > app.sh; git add app.sh; git commit -m \"Agrega app.sh\".
(git checkout -b arreglo es la forma vieja de lo mismo.)"
PASO_SOL[1]="cd proyecto && git switch -qc arreglo && echo 'echo hola' > app.sh && git add app.sh && git commit -qm 'Agrega app.sh'"
PASO_OK[1]="arreglo tiene un commit más que main. git switch main y vas a ver que app.sh DESAPARECE de la
carpeta (en main no existe); git switch arreglo y vuelve.
Las ramas sirven para probar sin tocar main: si sale mal, borrás la rama y listo."
verificar_1() {
    check_eq "la rama arreglo existe" arreglo "$(_g branch --format='%(refname:short)' | grep -x arreglo)"
    check_eq "arreglo tiene un commit más que main" 1 "$(_g rev-list --count main..arreglo)"
    check_eq "y en ese commit está app.sh" app.sh "$(_g ls-tree --name-only arreglo | grep -x app.sh)"
}

PASO_TXT[2]="Volvé a main y traé los cambios de arreglo (que app.sh quede en main)."
PASO_AYUDA[2]="Pasarte a main, y git merge con el nombre de la rama."
PASO_AYUDA2[2]="git switch main; git merge arreglo. Como main no avanzó desde que abriste arreglo, git
solo mueve main hasta el commit de arreglo (fast-forward)."
PASO_SOL[2]="cd proyecto && git switch -q main && git merge -q arreglo"
PASO_OK[2]="main tiene app.sh: el merge trajo el commit. Fue un fast-forward (no hizo falta un commit de merge).
Si main también hubiera cambiado, git habría hecho un commit de merge; y si los dos tocaban las
mismas líneas, un conflicto para resolver a mano.
git branch -d arreglo la borraría (ya está mezclada)."
verificar_2() {
    check_eq "estás en main" main "$(_g symbolic-ref --short HEAD)"
    check_eq "main tiene los commits de arreglo" 0 "$(_g rev-list --count main..arreglo)"
    check_existe "app.sh está en la carpeta" proyecto/app.sh f
}

PASO_TXT[3]="Rompé leeme.txt a propósito (echo basura >> leeme.txt) y después volvelo a como estaba en el
último commit, con git."
PASO_AYUDA[3]="Hay un comando para tirar los cambios no commiteados de un archivo."
PASO_AYUDA2[3]="git restore leeme.txt reemplaza el archivo por la versión del último commit. Ojo: los cambios
que tiraste no se pueden recuperar (nunca estuvieron en un commit)."
PASO_SOL[3]="cd proyecto && echo basura >> leeme.txt && git restore leeme.txt"
PASO_OK[3]="leeme.txt volvió a la versión del último commit y git status está limpio.
Si lo hubieras preparado con add, primero git restore --staged leeme.txt (lo saca de la
preparación) y después git restore leeme.txt.
Lo que SÍ está en un commit casi nunca se pierde: git log, git show, git reflog."
verificar_3() {
    if usado 'git( +-C +[^ ]+)? +(restore|checkout +--)'; then pass "lo volviste atrás con git"; else fail "lo volviste atrás con git" "git restore leeme.txt" "no lo veo en lo que tipeaste"; fi
    check_eq "leeme.txt está como en el último commit" "$(_g show HEAD:leeme.txt)" "$(cat proyecto/leeme.txt 2>/dev/null)"
    check_eq "no quedó nada pendiente" "" "$(_g status --porcelain)"
}

PASO_TXT[4]="Para cerrar: cloná proyecto en una carpeta nueva llamada copia (al lado de proyecto)."
PASO_AYUDA[4]="git clone ORIGEN DESTINO. El origen puede ser una carpeta local."
PASO_AYUDA2[4]="git clone proyecto copia crea copia/ con todos los archivos y la carpeta .git con toda la
historia: los commits de main, también el del merge."
PASO_SOL[4]='git clone -q proyecto copia'
PASO_OK[4]="copia es un repositorio completo: git -C copia log --oneline muestra la misma historia.
Y sabe de dónde salió: git -C copia remote -v dice 'origin' → proyecto. Con un servidor
(GitHub, por ejemplo) es igual, con una URL: después, git pull trae y git push manda."
verificar_4() {
    check_existe "copia es un repositorio" copia/.git d
    check_existe "copia trae app.sh (la historia, con el merge)" copia/app.sh f
}

cierre() {
    cat <<'EOF'
  1. ¿Para qué sirve una rama? ¿Qué hace git merge, y a qué rama trae los cambios?
  2. ¿Qué diferencia hay entre git restore y git reset --hard?
  3. ¿Qué trae git clone que no trae copiar los archivos?
EOF
}
