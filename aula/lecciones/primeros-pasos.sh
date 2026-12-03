# Lección del Aula · primeros pasos: dónde estás, cómo moverte y cómo anotar (desbloquea "primeros-pasos")
# Versión 3: la lección corta (~30 min). Es la primera: no usa nada que no explique ella misma.
LECCION_ID=primeros-pasos
LECCION_VERSION=3
LECCION_TITULO="Primeros pasos: dónde estás, cómo moverte y cómo anotar"
LECCION_ATOMO=primeros-pasos
LECCION_MINUTOS=30
LECCION_COMANDOS="bash pwd cd ls echo"

# ── teoría ──────────────────────────────────────────────────────────────────
TEORIA_TIT[1]="El modelo: un árbol de carpetas, y vos parado en una"
teoria_1() {
    cat <<'EOF'
En Linux todos los archivos cuelgan de UN árbol que empieza en / (la raíz). No hay C: ni
D:: todo es una carpeta adentro de otra.

   /
   ├── home/
   │   └── alumno/            ← tu carpeta personal (se escribe ~)
   │       └── aula/
   │           └── sandbox/   ← donde practicás
   ├── etc/
   └── usr/

Lo que escribís en la terminal lo lee bash, la SHELL: el programa que interpreta cada línea y
corre los comandos.

La terminal SIEMPRE está parada en una carpeta: la carpeta actual. Todo lo que escribas
sin ruta (ls, un nombre de archivo) se busca ahí. El prompt te la muestra:

   alumno@vm:~/aula/sandbox$
   usuario  máquina  carpeta actual  ($ = sos un usuario común; # = sos root)

   pwd          imprime la carpeta actual completa (print working directory)
                → /home/alumno/aula/sandbox

Una RUTA dice cómo llegar a un archivo. Hay dos clases:

   ABSOLUTA   empieza con /: arranca desde la raíz. Sirve desde cualquier lado.
              /home/alumno/aula/sandbox/proyecto/README.md
   RELATIVA   NO empieza con /: arranca desde la carpeta actual.
              proyecto/README.md      (parado en sandbox, es el mismo archivo)

Tres atajos que sirven en cualquier ruta:

   .     la carpeta actual          ./README.md = README.md
   ..    la carpeta de ARRIBA       ../.. = dos niveles arriba
   ~     tu carpeta personal        ~/aula = /home/alumno/aula

Demo 1: pwd y las rutas.
EOF
}

TEORIA_TIT[2]="Moverte: cd, y la tecla Tab"
teoria_2() {
    cat <<'EOF'
cd RUTA cambia la carpeta actual (change directory). No muestra nada si sale bien: para
confirmar dónde quedaste, pwd.

   cd proyecto/src     baja dos niveles (ruta relativa)
   cd ..               sube uno
   cd ../..            sube dos
   cd /etc             va directo a /etc (ruta absoluta)
   cd                  sin nada: a tu carpeta personal. Lo mismo que cd ~
   cd -                vuelve a la carpeta donde estabas ANTES (y te dice cuál es)

La tecla Tab completa nombres: escribí cd pro y apretá Tab → cd proyecto/. Si hay varias
opciones, Tab dos veces te las muestra. Usala siempre: escribís menos y no te equivocás.

Dos cosas que muerden:

   1. Mayúsculas y minúsculas son DISTINTAS: Docs y docs son dos carpetas diferentes.
   2. El ESPACIO separa argumentos. Para bash,
         cd actas 2026        son dos cosas: "actas" y "2026" → cd: too many arguments
      Con comillas, es una sola:
         cd "actas 2026"      (o con barra invertida: cd actas\ 2026; Tab la pone solo)

cd es parte de bash, no un programa aparte: su ayuda sale con help cd (lo ves en la
lección de más ayuda).

Demo 2: el error del espacio, y cómo se arregla.
EOF
}

TEORIA_TIT[3]="Mirar qué hay: ls y sus opciones"
teoria_3() {
    cat <<'EOF'
ls lista lo que hay en una carpeta (la actual, o la que le des).

   ls                  la carpeta actual
   ls proyecto         otra carpeta, sin entrar
   ls -a               también los OCULTOS: los nombres que empiezan con punto (.env,
                       .bashrc). Muestra además . y .. (la actual y la de arriba)
   ls -l               en formato largo, una línea por archivo:

      -rw-r--r-- 1 alumno alumno 532 nov 29 10:00 manual.txt
      │          │ │      │      │   │            └ nombre
      │          │ │      │      │   └ fecha de la última modificación
      │          │ │      │      └ tamaño en BYTES
      │          │ └ dueño y grupo (lección de permisos)
      │          └ cantidad de enlaces (lección de enlaces)
      └ tipo: - archivo, d carpeta, l enlace; después, los permisos

   ls -h               con -l, el tamaño en K, M, G en vez de bytes (human)
   ls -d CARPETA       la carpeta MISMA, no lo que tiene adentro: ls -ld proyecto

Las opciones se juntan: ls -la es ls -l -a. Y el orden no importa: ls -al es lo mismo.

ls sin -a NO miente: los ocultos están, pero no los muestra para no llenarte la pantalla
de archivos de configuración. Si "no está" algo que debería estar, probá ls -a.

Demo 3: ls, ls -a, ls -l y ls -lh. Demo 4: ls contra ls -d.
EOF
}

TEORIA_TIT[4]="Anotar: echo y >, errores típicos y dónde leerlo"
teoria_4() {
    cat <<'EOF'
echo imprime lo que le escribas:   echo hola   → hola

Y > manda lo que un comando imprime a un ARCHIVO, en vez de a la pantalla:

   echo hola > saludo.txt      crea saludo.txt con "hola" adentro (no muestra nada)
   pwd > donde.txt             guarda en donde.txt la carpeta actual

   Ojo: > BORRA lo que tenía el archivo antes. (Cómo agregar sin borrar, y todo lo
   demás que se puede hacer con > y sus parientes: lección de redirecciones.)

Así se contestan muchos pasos y desafíos: el resultado, guardado en un archivo.

Los errores que más aparecen:

  ✘ No such file or directory
    La ruta no existe DESDE DONDE ESTÁS. pwd: ¿estás donde creés? ¿es relativa o absoluta?
  ✘ cd: too many arguments
    Un nombre con espacios sin comillas.
  ✘ "no está" un archivo que empieza con punto
    Es oculto: ls -a.
  ✘ /home/alumno/notas  contra  home/alumno/notas
    Sin la / del principio, es relativa: se busca adentro de la carpeta actual.

Machete:

   pwd · cd RUTA · cd .. · cd (a ~) · cd - (a la anterior) · Tab completa
   ls · ls -a ocultos · ls -l largo · ls -lh tamaños legibles · ls -d la carpeta misma
   echo TEXTO > ARCHIVO      guarda en un archivo
   ruta absoluta: empieza con /     relativa: desde la carpeta actual

Dónde leerlo (con man, que aprendés a usar dos lecciones más adelante, en la de buscar
ayuda: volvé a esta lista después):

   man ls      →  /-a   /-l   /-h   /-d   (la / busca adentro de man; q sale)
   man pwd      →  la página es corta
   help cd      →  cd es de bash: no tiene página propia (help: lección de más ayuda)

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    mkdir -p proyecto/src proyecto/docs "proyecto/docs/actas 2026" fotos
    printf 'int main(void) { return 0; }\n' > proyecto/src/main.c
    printf 'int suma(int a, int b) { return a + b; }\n' > proyecto/src/util.c
    printf '# Proyecto\nUn proyecto de práctica para moverse por carpetas.\n' > proyecto/README.md
    printf 'CLAVE=no-la-compartas\n' > proyecto/.env
    {
        echo "Manual del proyecto"
        echo "==================="
        for i in 1 2 3 4 5 6 7 8 9 10; do echo "Sección $i: lo que hace la parte $i del programa."; done
    } > proyecto/docs/manual.txt
    printf 'Acta de enero: se decidió ordenar las carpetas.\n' > "proyecto/docs/actas 2026/enero.txt"
    printf 'foto\n' > fotos/playa.jpg
}

# ── demos ───────────────────────────────────────────────────────────────────
DEMO_TIT[1]="pwd y las rutas: dónde estás después de cada cd"
DEMO_UNO[1]=1
DEMO_CMD[1]='pwd
cd proyecto/src
pwd
cd ../..
pwd
cd /etc
pwd
cd -'
DEMO_TXT[1]="Cada cd cambia la carpeta actual y pwd la muestra. proyecto/src es relativa (desde donde
estabas); /etc es absoluta. ../.. subió dos niveles. cd - volvió a la anterior y la imprimió."

DEMO_TIT[2]="el error del espacio en un nombre"
DEMO_CMD[2]='cd proyecto/docs/actas 2026
cd "proyecto/docs/actas 2026" && pwd
cd proyecto/docs/actas\ 2026 && pwd'
DEMO_TXT[2]="Sin comillas, bash le pasa a cd DOS argumentos (proyecto/docs/actas y 2026) y cd se queja.
Con comillas, o con \\ antes del espacio, es un solo nombre. Tab escribe la \\ por vos."

DEMO_TIT[3]="ls, ls -a, ls -l y ls -lh"
DEMO_CMD[3]='ls proyecto
ls -a proyecto
ls -l proyecto/docs
ls -lh proyecto/docs'
DEMO_TXT[3]="ls solo no muestra .env: es oculto. ls -a sí (con . y ..). ls -l muestra el tamaño en bytes
(532) y la d de las carpetas; con -h, el mismo número en K cuando pasa de 1024."

DEMO_TIT[4]="ls contra ls -d: lo de adentro, o la carpeta misma"
DEMO_CMD[4]='ls -l proyecto/src
ls -ld proyecto/src'
DEMO_TXT[4]="ls -l de una carpeta te muestra lo que hay ADENTRO. Con -d te muestra la carpeta misma: su
línea, con la d adelante. Sirve para ver de quién es una carpeta, o sus permisos."

# ── pasos ───────────────────────────────────────────────────────────────────
PASO_TIPO[1]=respuesta
PASO_TXT[1]="¿En qué carpeta estás ahora? (la ruta completa)"
PASO_RESP[1]='@pwd'
PASO_AYUDA[1]="Hay un comando de tres letras que imprime la carpeta actual."
PASO_AYUDA2[1]="pwd (print working directory) imprime la ruta ABSOLUTA de la carpeta actual: empieza con
/ y baja hasta donde estás. El prompt muestra lo mismo, pero abreviado con ~."
PASO_SOL[1]='pwd'
PASO_OK[1]="Esa es la ruta absoluta del sandbox: desde / hasta acá.
El prompt dice ~/aula/sandbox porque ~ es tu carpeta personal: es la misma carpeta, escrita
corta. Si alguna vez no sabés dónde estás, pwd."

PASO_TIPO[2]=respuesta
PASO_TXT[2]="Entrá a la carpeta src que está adentro de proyecto, con una ruta RELATIVA. ¿Qué dice pwd ahora?"
PASO_RESP[2]='@echo "$PWD/proyecto/src"'
PASO_AYUDA[2]="Una ruta relativa arranca desde donde estás: no empieza con /."
PASO_AYUDA2[2]="Parado en el sandbox: cd proyecto/src (con Tab: cd pro<Tab>s<Tab>). Después, pwd."
PASO_SOL[2]='cd proyecto/src && pwd'
PASO_OK[2]="Bajaste dos niveles de una vez: proyecto/src se lee 'adentro de proyecto, src'.
pwd ahora termina en /proyecto/src. Si hubieras escrito /proyecto/src (con barra), bash lo
buscaba en la raíz del disco y decía No such file or directory."

PASO_TIPO[3]=respuesta
PASO_TXT[3]="Desde proyecto/src, subí DOS niveles con un solo cd, sin escribir el nombre de ninguna carpeta. ¿Dónde quedaste? (lo que dice pwd)"
PASO_RESP[3]='@pwd'
PASO_AYUDA[3]="Hay un nombre especial que siempre quiere decir 'la carpeta de arriba'."
PASO_AYUDA2[3]=".. es la carpeta de arriba. Se encadena con /: ../.. sube dos. cd ../.. y después pwd.
(Si no estabas en proyecto/src, primero cd proyecto/src.)"
PASO_SOL[3]='cd proyecto/src && cd ../.. && pwd'
PASO_OK[3]="Volviste al sandbox: src → proyecto → sandbox.
.. existe en TODAS las carpetas (ls -a lo muestra): es una entrada que apunta a la de
arriba. Por eso ../.. funciona desde donde sea, sin saber cómo se llaman las carpetas."

PASO_TIPO[4]=uso
PASO_TXT[4]="Andá a tu carpeta personal con el cd más corto que exista (sin escribir /home/…)."
PASO_USO[4]='^cd *(~/?)? *$'
PASO_AYUDA[4]="Tu carpeta personal tiene un atajo de un carácter. Y cd sin nada también lleva ahí."
PASO_AYUDA2[4]="cd ~ va a tu carpeta personal. cd solo, sin argumentos, hace lo mismo. Después, pwd para
confirmar, y cd ~/aula/sandbox para volver al sandbox."
PASO_SOL[4]='cd'
PASO_OK[4]="cd solo te lleva a ~, estés donde estés. Es lo primero que se tipea cuando uno se pierde.
~ también sirve adentro de cualquier ruta: cd ~/aula/sandbox te devuelve al sandbox.
Y cd - te lleva a la carpeta donde estabas justo antes."

PASO_TIPO[5]=respuesta
PASO_TXT[5]="Adentro de proyecto hay un archivo que ls solo no muestra. ¿Cómo se llama?"
PASO_RESP[5]='.env|proyecto/.env'
PASO_AYUDA[5]="Los archivos cuyo nombre empieza con punto son ocultos. ls tiene una opción para verlos."
PASO_AYUDA2[5]="ls -a proyecto muestra todo, ocultos incluidos (y además . y .., que están en todas las
carpetas). El que empieza con punto y no es . ni .. es la respuesta."
PASO_SOL[5]='echo .env'
PASO_OK[5]=".env: un archivo oculto. 'Oculto' en Linux es solo eso: el nombre empieza con punto.
No tiene nada de secreto ni de protegido; ls no lo muestra para no llenarte la pantalla.
Tu carpeta personal está llena de ocultos: ls -a ~ (.bashrc, .profile…)."

PASO_TIPO[6]=respuesta
PASO_TXT[6]="¿Cuántos bytes pesa proyecto/docs/manual.txt? (un número)"
PASO_RESP[6]='@wc -c < proyecto/docs/manual.txt'
PASO_AYUDA[6]="ls tiene un formato largo que muestra el tamaño de cada archivo."
PASO_AYUDA2[6]="ls -l proyecto/docs/manual.txt muestra una línea: tipo y permisos, enlaces, dueño, grupo,
TAMAÑO EN BYTES, fecha y nombre. El tamaño es el número que está antes de la fecha."
PASO_SOL[6]='echo 532'
PASO_OK[6]="532 bytes: cada letra es un byte (las que tienen tilde, dos).
Con ls -lh el mismo archivo diría 532 (no llega a 1 K); uno de 2048 bytes diría 2,0K.
-h solo cambia cómo se escribe el número, no el tamaño."

PASO_TIPO[7]=respuesta
PASO_TXT[7]="Adentro de proyecto/docs hay una carpeta que se llama 'actas 2026'. Entrá con cd. ¿Qué archivo hay adentro?"
PASO_RESP[7]='enero.txt'
PASO_AYUDA[7]="El nombre tiene un espacio. Para bash, el espacio separa una cosa de otra."
PASO_AYUDA2[7]="cd proyecto/docs/actas 2026 le da a cd dos argumentos y falla. Entre comillas es uno solo:
cd \"proyecto/docs/actas 2026\". Tab lo escribe por vos con una \\ antes del espacio. Después, ls."
PASO_SOL[7]='cd "proyecto/docs/actas 2026" && ls'
PASO_OK[7]="enero.txt. El truco son las comillas: bash corta lo que escribís en los espacios, y las
comillas le dicen 'esto es una sola palabra'.
Sin comillas, cd recibía 'proyecto/docs/actas' y '2026': too many arguments."

PASO_TXT[8]="Parado en el sandbox, guardá en donde.txt la ruta completa del sandbox (sin escribirla a mano)."
PASO_AYUDA[8]="El comando que imprime la carpeta actual, y > para mandar lo que imprime a un archivo."
PASO_AYUDA2[8]="cd ~/aula/sandbox (por si estabas en otro lado) y después pwd > donde.txt. No muestra nada:
lo que pwd imprimía fue al archivo. ls lo muestra, y en la lección de ver archivos vas a
ver cómo mirar adentro."
PASO_SOL[8]='pwd > donde.txt'
PASO_OK[8]="donde.txt tiene la misma línea que pwd te mostraba en pantalla.
> no le cambia nada a pwd: pwd imprime como siempre, y bash manda eso al archivo.
Ojo: > vacía el archivo antes. Si corrés pwd > donde.txt otra vez, queda UNA línea, no dos."
verificar_8() { check_contenido "donde.txt tiene la ruta completa del sandbox" donde.txt "$PWD"$'\n'; }

cierre() {
    cat <<'EOF'
  1. ¿Qué diferencia hay entre /home/alumno/notas y home/alumno/notas?
  2. ¿Qué quiere decir .. y por qué ../.. funciona en cualquier carpeta?
  3. ¿Por qué cd actas 2026 falla, y cómo se arregla?
  4. ¿Qué tiene de especial un archivo que empieza con punto? ¿Está protegido?
EOF
}
