# Lección del Aula · vim, parte 1 de 2: los modos, moverse y editar (sin desafío propio: lo desbloquea
# vim-comandos). Versión 4 (cápsula). Cada paso es una edición en un archivo del sandbox, hecha con
# vim: el Aula mira el archivo y que hayas abierto vim. (Las soluciones de referencia usan vim -es:
# vim manejado con comandos de ex, sin pantalla.) Parte 2: buscar, reemplazar y los comandos de :.
LECCION_ID=vim
LECCION_VERSION=4
LECCION_TITULO="vim 1/2: los modos, moverse, editar y salir"
LECCION_ATOMO=
LECCION_MINUTOS=25
LECCION_COMANDOS="vim vi vimtutor"
LECCION_REQUIERE="vim"
LECCION_INSTALAR="sudo apt install vim"
LECCION_APRENDES='vim tiene modos: normal, inserción y comando; i a o para escribir, Esc para volver; :w :q :wq :q! para guardar y salir; moverse: h j k l, gg G; editar: dd yy p u'

# ── teoría ──────────────────────────────────────────────────────────────────
TEORIA_TIT[1]="El modelo: un editor con modos"
teoria_1() {
    cat <<'EOF'
¿Por qué vim, si existe nano? Porque vi (o vim) está en CUALQUIER sistema Unix, incluso en
el más mínimo, en un servidor de rescate o en un contenedor; nano, no siempre. Y crontab -e,
otros programas (lo ves en las lecciones de git y de sudo) lo abren si no configuraste
otro EDITOR. Tenés que poder, como mínimo,
editar una línea y salir sin romper nada.

La idea que confunde a todos: vim tiene MODOS. Las mismas teclas hacen cosas distintas según
el modo en que estás.

   ┌────────────┐   i  a  o   ┌────────────┐
   │   NORMAL   │ ──────────▶ │  INSERCIÓN │   acá se escribe texto
   │ (moverse,  │ ◀────────── │            │
   │  borrar,   │     Esc     └────────────┘
   │  copiar)   │      :      ┌────────────┐
   │            │ ──────────▶ │  COMANDO   │   :w guardar, :q salir, :%s/a/b/g …
   │            │ ◀────────── │ (abajo, :) │   (Enter lo ejecuta)
   └────────────┘  Enter/Esc  └────────────┘

   vim ARRANCA EN MODO NORMAL: si empezás a escribir, las letras son COMANDOS (la d borra,
   la x borra, la u deshace…). Por eso al principio 'vim hace cosas raras'.

   La regla de supervivencia: ¿perdido? Esc, Esc. Eso te deja en modo normal, siempre.

Salir, la pregunta más famosa de internet:

   :wq   guardar y salir         :x   lo mismo (solo guarda si cambió)
   :q    salir (si no cambiaste nada)
   :q!   salir SIN guardar (descartar todo)
   :w    guardar y seguir        :w otro.txt   guardar con otro nombre

Demo 1: vim manejado sin pantalla (vim -es), para ver qué hace cada comando.
EOF
}

TEORIA_TIT[2]="Moverse y editar en modo normal"
teoria_2() {
    cat <<'EOF'
Moverse (en modo normal):

   h j k l      izquierda, abajo, arriba, derecha (las flechas también andan)
   w  b         una palabra adelante, una atrás       0  $   principio y fin de la línea
   gg  G        principio y fin del archivo           5G (o :5)   a la línea 5
   Ctrl+f  Ctrl+b    una pantalla adelante, atrás

Entrar a escribir:

   i    antes del cursor          a    después del cursor
   o    una línea NUEVA abajo     O    una línea nueva arriba
   A    al final de la línea      (y Esc para volver a normal)

Editar sin entrar a escribir (verbos):

   x      borrar un carácter        dd    borrar (cortar) la línea
   yy     copiar la línea           p     pegar abajo (P: arriba)
   dw     borrar una palabra        cw    cambiar una palabra (borra y te deja escribiendo)
   u      deshacer                  Ctrl+r   rehacer
   .      repetir el último cambio (el comando más poderoso de vim)

   Con números adelante: 3dd borra tres líneas, 5j baja cinco, 2yy copia dos.

   Y el modo VISUAL, para marcar un pedazo: v (por caracteres), V (por líneas), moverse, y
   después d (borrar), y (copiar) o > (indentar).

Demo 2: dd, yy, p y el número adelante, mirados con vim -es.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ escribís y 'pasan cosas raras' (se borra, se mueve, aparece texto)
    Estás en modo normal: las letras son comandos.   → Esc, u (deshacer), y i para escribir
  ✘ :q   y 'E37: No write since last change'
    Cambiaste algo.   → :wq para guardar, o :q! para descartar
  ✘ Ctrl+s   y la terminal se congela
    Es de la terminal, no de vim (pausa la salida).   → Ctrl+q la descongela

Machete:

  i a o A (escribir) · Esc (a normal) · :w :q :wq :x :q!
  h j k l · w b · 0 $ · gg G · 5G
  x · dd · yy · p P · dw · cw · u · Ctrl+r · . · 3dd

Dónde leerlo:

  vimtutor        un tutorial de 30 minutos ADENTRO de vim (en español, si tu sistema lo
                  está: el mejor primer paso)
  :help dd        la ayuda de vim, de cualquier comando
  man vim         las opciones de la línea de comandos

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
DEMO_TIT[1]="vim manejado sin pantalla (vim -es)"
DEMO_UNO[1]=1
DEMO_CMD[1]='printf "uno\ndos\ntres\n" > demo.txt
vim -es -c "call append(1, \"insertada después de la línea 1\")" -c wq demo.txt
cat demo.txt'
DEMO_TXT[1]="vim -es corre vim sin pantalla, con comandos de modo comando (-c). Es lo que usa el Aula
para resolver los pasos, y sirve para automatizar ediciones. Vos vas a hacer lo mismo con la
pantalla: o para abrir una línea, escribir, Esc y :wq."

DEMO_TIT[2]="dd, yy, p y el número adelante"
DEMO_UNO[2]=1
DEMO_CMD[2]='printf "1\n2\n3\n4\n5\n" > d.txt
vim -es -c "normal 2Gdd" -c wq d.txt; echo "después de 2G dd:  $(tr "\n" " " < d.txt)"
vim -es -c "normal ggyyGp" -c wq d.txt; echo "después de gg yy G p: $(tr "\n" " " < d.txt)"
vim -es -c "normal gg2dd" -c wq d.txt; echo "después de gg 2dd: $(tr "\n" " " < d.txt)"'
DEMO_TXT[2]="normal TECLAS ejecuta teclas de modo normal: 2G va a la línea 2 y dd la borra; gg yy G p
copia la primera y la pega al final; 2dd borra dos líneas de una. Son las mismas teclas que
vas a tocar en la pantalla."

# ── pasos ───────────────────────────────────────────────────────────────────
PASO_TXT[1]="Abrí notas.txt con vim, agregá al final una línea que diga: hola desde vim  y guardá y salí."
PASO_AYUDA[1]="G te lleva al final, o abre una línea nueva abajo y te deja escribiendo, Esc vuelve, :wq guarda y sale."
PASO_AYUDA2[1]="vim notas.txt → G (última línea) → o (línea nueva abajo, en modo inserción) → escribís →
Esc → :wq y Enter. Si algo sale mal: Esc, u (deshacer)."
PASO_SOL[1]="vim -es -c 'call append(line(\"\$\"), \"hola desde vim\")' -c wq notas.txt"
PASO_OK[1]="notas.txt termina con 'hola desde vim'. Pasaste por los tres modos: normal (G), inserción (o y
el texto) y comando (:wq).
Si al abrirlo escribiste directo, sin la o, las letras eran comandos: por eso 'hacía cosas'."
verificar_1() {
    _vim_ok
    check_eq "la última línea de notas.txt" "hola desde vim" "$(tail -n1 notas.txt)"
    check_eq "las de antes siguen" "primera nota" "$(head -n1 notas.txt)"
}

PASO_TIPO[2]=respuesta
PASO_TXT[2]="¿Qué escribís (en modo comando) para salir de vim SIN guardar los cambios?"
PASO_RESP[2]=':q!|q!'
PASO_AYUDA[2]="Es :q con algo que lo fuerza."
PASO_AYUDA2[2]=":q solo sale si no hay cambios. El ! fuerza: sale y los descarta."
PASO_SOL[2]="echo ':q!'"
PASO_OK[2]=":q!: sale y descarta todo lo que no guardaste. Es la salida de emergencia cuando rompiste algo.
:wq (o :x) guarda y sale; :w guarda sin salir.
Si vim no te deja escribir ':', primero Esc (estás en modo inserción)."

PASO_TXT[4]="En lista.txt, borrá la línea 3 (la de PAPA), con vim."
PASO_AYUDA[4]="Ir a la línea 3 y el comando que borra una línea entera."
PASO_AYUDA2[4]="vim lista.txt → 3G (o :3 Enter) → dd → :wq. dd corta la línea (podés pegarla con p si te
equivocaste)."
PASO_SOL[4]="vim -es -c '3d' -c wq lista.txt"
PASO_OK[4]="lista.txt ya no tiene PAPA. dd borró la línea entera, estuviera donde estuviera el cursor.
3dd habría borrado tres líneas desde ahí. Y u (deshacer) la traía de vuelta, antes de :wq.
Con x habrías borrado de a un carácter: dd es la línea completa."
verificar_4() {
    _vim_ok
    check_eq "lista.txt sin la línea de PAPA" "$(printf 'manzana\nbanana\nnaranja\nuva')" "$(cat lista.txt)"
}

PASO_TXT[5]="En lista.txt, copiá la primera línea (manzana) y pegala al final del archivo, con vim."
PASO_AYUDA[5]="Copiar una línea, ir al final, pegar."
PASO_AYUDA2[5]="gg (primera línea) → yy (copiar la línea) → G (última) → p (pegar abajo) → :wq."
PASO_SOL[5]="vim -es -c 'normal ggyyGp' -c wq lista.txt"
PASO_OK[5]="manzana está al principio y al final. yy copió (y de 'yank'), p pegó DEBAJO del cursor (P, arriba).
dd + p es cortar y pegar: así se mueve una línea.
Lo que borrás con dd también queda para pegar: borrar en vim es cortar."
verificar_5() {
    _vim_ok
    check_eq "lista.txt con manzana al final" "$(printf 'manzana\nbanana\nnaranja\nuva\nmanzana')" "$(cat lista.txt)"
}

PASO_TIPO[3]=respuesta
PASO_TXT[3]="En modo normal, ¿qué tecla te deja escribiendo en una línea NUEVA debajo de la actual?"
PASO_RESP[3]='o'
PASO_AYUDA[3]="La usaste en el paso 1."
PASO_AYUDA2[3]="i escribe antes del cursor, a después, y otra letra abre una línea nueva (la mayúscula, arriba)."
PASO_SOL[3]='echo o'
PASO_OK[3]="o (y O la abre arriba). Con i, a, o y A cubrís casi todo lo que es 'empezar a escribir'.
Siempre que termines de escribir: Esc. Recién ahí funcionan dd, yy, :wq…
Si en vez de o apretabas Enter en modo normal, el cursor solo bajaba una línea."

cierre() {
    cat <<'EOF'
  1. ¿Cuáles son los modos de vim? ¿Cómo pasás de uno a otro?
  2. ¿Qué diferencia hay entre :wq y :q!?
  3. ¿Qué hacen dd, yy, p y u?
EOF
}
