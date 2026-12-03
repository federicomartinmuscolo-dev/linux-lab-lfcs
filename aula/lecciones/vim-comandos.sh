# Lección del Aula · vim, parte 2 de 2: buscar, reemplazar y los comandos de : (desbloquea "vim")
# Versión 4 (cápsula). Cierra la serie vim → vim-comandos.
LECCION_ID=vim-comandos
LECCION_VERSION=4
LECCION_TITULO="vim 2/2: buscar, reemplazar, los comandos de : y editar archivos de root"
LECCION_ATOMO=vim
LECCION_MINUTOS=25
LECCION_COMANDOS="vim sudoedit"
LECCION_REQUIERE="vim"
LECCION_INSTALAR="sudo apt install vim"
LECCION_APRENDES='buscar: /texto, n y N; reemplazar: :%s/a/b/g, como sed; :g/patrón/d borra las líneas que coinciden; :w otro.txt guarda una copia; sudoedit y EDITOR para los archivos de root'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="Buscar, reemplazar y los comandos de :"
teoria_1() {
    cat <<'EOF'
Buscar (en modo normal):

   /texto     buscar hacia adelante (Enter)     ?texto   hacia atrás
   n   N      la siguiente coincidencia, la anterior
   *          buscar la palabra que está bajo el cursor

Reemplazar (es sed adentro del editor, lección de sed):

   :s/viejo/nuevo/          en la línea actual, la primera
   :s/viejo/nuevo/g         en la línea actual, todas
   :%s/viejo/nuevo/g        en TODO el archivo (% = todas las líneas)
   :%s/viejo/nuevo/gc       preguntando una por una (c de confirm)
   :5,10s/a/b/g             solo de la línea 5 a la 10

Otros comandos de : que se usan mucho:

   :g/DEBUG/d       borrar todas las líneas que contengan DEBUG (g de global)
   :set number      números de línea (:set nonumber para sacarlos)
   :set paste       antes de pegar texto de afuera (que no se desordene la indentación)
   :e otro.txt      abrir otro archivo     :!ls   correr un comando de la shell
   :help dd         la ayuda de cualquier cosa (:q para salir de la ayuda)

   vim +5 archivo     abrir directo en la línea 5
   vim -R archivo     solo lectura (o view archivo)

Demos 1 y 2: :%s con y sin g, :g/…/d, y vim manejado sin pantalla.
EOF
}

TEORIA_TIT[2]="Configurarlo un poco, elegir tu editor y editar archivos de root"
teoria_2() {
    cat <<'EOF'
vim lee ~/.vimrc al arrancar: ahí van tus opciones de siempre (las mismas que :set).

   set number          números de línea
   syntax on           colores según el tipo de archivo (bash, yaml, ini…)
   set expandtab       la tecla Tab escribe espacios (lo que piden YAML y Python)
   set tabstop=4 shiftwidth=4     de a cuántos espacios
   set ignorecase smartcase       buscar sin distinguir mayúsculas, salvo que escribas alguna

Qué editor abren crontab -e, git commit, visudo (lección de sudo) y otros: el de la variable
EDITOR (lección de entorno). En tu ~/.bashrc:

   export EDITOR=vim          (o nano, si preferís: es tu elección)

Editar un archivo de root (en /etc) sin abrir vim COMO root:

   sudoedit /etc/hosts        sudo copia el archivo, lo abrís con tu vim y tu .vimrc, y al
                              guardar lo copia de vuelta con permisos de root
   (sudo vim también anda, pero entonces todo vim corre como root, incluso :!comandos)

Y para comparar dos archivos lado a lado: vimdiff a.txt b.txt (lección de diff).

Si no te gusta vim, está bien usar nano para el día a día; lo que importa es poder salir y
editar una línea con vim cuando sea lo único que hay.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ :wq   y 'E45: readonly option is set' o 'can't open file for writing'
    No tenés permiso (un archivo de root).   → :q!, y sudoedit archivo (o sudo vim)
  ✘ 'E325: ATTENTION … swap file'
    Otro vim tiene el archivo abierto, o uno anterior se cortó.   → (O)pen Read-Only para
    mirar, o (R)ecover; si sabés que no hay otro, (D)elete it
  ✘ pegaste un bloque y la indentación quedó en escalera
    vim indentó cada línea.   → :set paste antes de pegar

Machete:

  /texto · n N · * · :%s/a/b/g · :%s/a/b/gc · :g/pat/d · :w otro.txt
  :set number · :set paste · vim +N archivo · vim -R archivo
  sudoedit archivo · export EDITOR=vim

Dónde leerlo:

  :help :s · :help :g     la ayuda de vim
  man sudoedit            (es parte de sudo: man sudo, /-e)

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    printf 'primera nota\nsegunda nota\n' > notas.txt
    printf 'manzana\nbanana\nPAPA (esta no va)\nnaranja\nuva\n' > lista.txt
    printf 'el auto rojo\nla casa roja no\nun rojo y otro rojo\n' > colores.txt
    printf '[servidor]\nnombre=web\nusuario=www\nlog=/var/log/web.log\npuerto=80\n' > config.ini
    printf 'INFO arranca\nDEBUG detalle 1\nINFO conecta\nDEBUG detalle 2\nERROR algo falló\nDEBUG detalle 3\n' > app.log
    printf '#!/bin/bash\necho "versión 1"\n' > script.sh
}

_uso_vim() { usado '(^|[ ;|&(])(vim?|view|vimdiff)( |$)'; }
_vim_ok() { if _uso_vim; then pass "lo editaste con vim"; else fail "lo editaste con vim" "abrir el archivo con vim" "no veo vim en lo que tipeaste"; fi; }

# ── demos ───────────────────────────────────────────────────────────────────
DEMO_TIT[2]="vim manejado sin pantalla (vim -es)"
DEMO_UNO[2]=1
DEMO_CMD[2]='printf "uno\ndos\ntres\n" > demo.txt
vim -es -c "call append(1, \"insertada después de la línea 1\")" -c wq demo.txt
cat demo.txt'
DEMO_TXT[2]="vim -es corre vim sin pantalla, con comandos de modo comando (-c). Es lo que usa el Aula
para resolver los pasos, y sirve para automatizar ediciones. Vos vas a hacer lo mismo con la
pantalla: o para abrir una línea, escribir, Esc y :wq."

DEMO_TIT[1]=":%s con y sin g, y :g/…/d"
DEMO_UNO[1]=1
DEMO_CMD[1]='printf "rojo rojo\nazul rojo\n" > c.txt
vim -es -c "%s/rojo/verde/" -c wq c.txt; echo "%s sin g:  $(tr "\n" "|" < c.txt)"
printf "rojo rojo\nazul rojo\n" > c.txt
vim -es -c "%s/rojo/verde/g" -c wq c.txt; echo "%s con g:  $(tr "\n" "|" < c.txt)"
printf "INFO a\nDEBUG b\nINFO c\n" > l.txt; vim -es -c "g/DEBUG/d" -c wq l.txt; echo "g/DEBUG/d: $(tr "\n" "|" < l.txt)"'
DEMO_TXT[1]="Sin g, :%s cambia la PRIMERA de cada línea; con g, todas (igual que sed). :g/DEBUG/d borra
cada línea que contiene DEBUG. Las mismas expresiones regulares de grep y sed."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TXT[1]="En colores.txt, cambiá TODAS las palabras 'rojo' por 'azul' (todas: también cuando hay dos en la
misma línea), con vim. 'roja' no se toca."
PASO_AYUDA[1]="Un reemplazo de modo comando, en todo el archivo, con la g del final."
PASO_AYUDA2[1]=":%s/rojo/azul/g → % es todas las líneas, g todas las de cada línea. Sin la g, en 'un rojo y
otro rojo' cambiaba solo el primero. 'roja' no coincide con 'rojo': no se toca."
PASO_SOL[1]="vim -es -c '%s/rojo/azul/g' -c wq colores.txt"
PASO_OK[1]="Todos los 'rojo' son 'azul', y 'roja' quedó. Es el mismo s/// de sed, adentro del editor.
Con :%s/rojo/azul/gc te preguntaba cada uno (y/n): útil cuando no querés cambiarlos todos.
Sin la g, la última línea habría quedado 'un azul y otro rojo'."
verificar_1() {
    _vim_ok
    check_eq "colores.txt con azul" "$(printf 'el auto azul\nla casa roja no\nun azul y otro azul')" "$(cat colores.txt)"
}

PASO_TXT[2]="En config.ini, cambiá el puerto 80 por 8080 (solo esa línea), con vim."
PASO_AYUDA[2]="Ir a esa línea (o buscarla con /puerto) y cambiar el número."
PASO_AYUDA2[2]="/puerto Enter te lleva a la línea. Después: A (al final, escribiendo), borrás con la tecla de
borrar y escribís 8080; o :s/80/8080/ en esa línea. Esc y :wq."
PASO_SOL[2]="vim -es -c '/^puerto=/s/=80\$/=8080/' -c wq config.ini"
PASO_OK[2]="puerto=8080 y nada más cambió. /texto busca hacia adelante; n va a la siguiente coincidencia.
Con :%s/80/8080/g también habrías cambiado el 80 de… nada en este archivo, pero en uno real
podías romper un 1800 o una IP: por eso conviene reemplazar solo en la línea."
verificar_2() {
    _vim_ok
    check_eq "config.ini con el puerto 8080" "$(printf '[servidor]\nnombre=web\nusuario=www\nlog=/var/log/web.log\npuerto=8080')" "$(cat config.ini)"
}

PASO_TXT[3]="En app.log, borrá todas las líneas que contienen DEBUG, con vim (de una sola vez, no una por una)."
PASO_AYUDA[3]="Hay un comando 'global' de modo comando que hace algo en cada línea que coincide."
PASO_AYUDA2[3]=":g/DEBUG/d → para cada línea que contenga DEBUG, d (borrarla). Es como grep -v, pero
adentro del archivo."
PASO_SOL[3]="vim -es -c 'g/DEBUG/d' -c wq app.log"
PASO_OK[3]="app.log quedó con las líneas INFO y ERROR. :g/patrón/comando corre el comando en cada línea que
coincide; :v/patrón/d (o :g!) borra las que NO coinciden.
Con dd una por una, en un log de miles de líneas, no terminabas más."
verificar_3() {
    _vim_ok
    check_eq "app.log sin DEBUG" "$(printf 'INFO arranca\nINFO conecta\nERROR algo falló')" "$(cat app.log)"
}

PASO_TXT[4]="Abrí script.sh con vim y guardalo TAMBIÉN como script-v2.sh (el original queda), sin salir de vim
para hacerlo."
PASO_AYUDA[4]=":w acepta un nombre."
PASO_AYUDA2[4]=":w script-v2.sh guarda una copia con ese nombre; vim sigue editando script.sh. Después :q."
PASO_SOL[4]="vim -es -c 'w script-v2.sh' -c q script.sh"
PASO_OK[4]="script-v2.sh es una copia de script.sh. Sirve para hacer un respaldo antes de tocar algo
(:w archivo.bak) sin salir del editor.
:saveas otro.txt guarda con otro nombre y sigue editando ESE (no el original)."
verificar_4() {
    _vim_ok
    check_existe "existe script-v2.sh" script-v2.sh f
    check_eq "es igual a script.sh" "$(cat script.sh)" "$(cat script-v2.sh 2>/dev/null)"
}

cierre() {
    cat <<'EOF'
  1. ¿Qué tiene en común :%s/a/b/g con sed? ¿Para qué sirve la g?
  2. ¿Qué hace :g/DEBUG/d?
  3. ¿Por qué conviene sudoedit en vez de sudo vim para editar un archivo de root?
EOF
}
