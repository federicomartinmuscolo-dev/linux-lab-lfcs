# Lección del Aula · la FHS, parte 2 de 3: /usr, los programas (sin desafío propio: lo desbloquea fhs-var)
# Versión 4 (cápsula). Parte 1: el mapa y /etc (fhs-etc). Parte 3: /var y las carpetas personales.
LECCION_ID=fhs-usr
LECCION_VERSION=4
LECCION_TITULO="La FHS 2/3: /usr, donde viven los programas"
LECCION_ATOMO=
LECCION_MINUTOS=20
LECCION_COMANDOS="type ls wc"
LECCION_APRENDES="/usr/bin y /usr/sbin; /usr/local/bin es lo tuyo; /usr/share: man y doc; type -P, y /bin es /usr/bin"

# ── teoría ──────────────────────────────────────────────────────────────────
TEORIA_TIT[1]="El modelo: /usr es lo que instalan los paquetes"
teoria_1() {
    cat <<'EOF'
Repaso de la parte 1: la configuración está en /etc, en texto. Hoy, la otra mitad de cada
programa: el programa en sí, y todo lo que trae (manuales, documentación, datos).

La pregunta de hoy, para cualquier archivo:

   ¿es un PROGRAMA?   ¿lo trajo un paquete?          → /usr/bin
                      ¿lo instalaste VOS a mano?      → /usr/local/bin

/usr lo escribe apt (el instalador de paquetes: lección de apt), y nadie más. Por eso tiene
una carpeta aparte, /usr/local, reservada para lo tuyo: apt nunca escribe ahí, y un upgrade
no te pisa nada.

   /usr
   ├── bin/      los programas de todos: ls, cat, grep, less
   ├── sbin/     los de administración, como useradd (lección de usuarios)
   ├── share/    lo que no es programa: man/ (los manuales), doc/ (la documentación)
   └── local/
       └── bin/  los programas y scripts que instalás VOS, para todos los usuarios

Demo 1: cuántos programas trae cada carpeta.
EOF
}

TEORIA_TIT[2]="Encontrar un programa: type -P, y por qué /bin es /usr/bin"
teoria_2() {
    cat <<'EOF'
Cuando tipeás ls, bash busca un archivo llamado ls en una lista de carpetas (el PATH, que
ves en la lección de entorno). type -P te dice en cuál lo encontró:

   type -P ls        →  /usr/bin/ls
   type -P useradd   →  /usr/sbin/useradd

/usr/local/bin está ANTES que /usr/bin en esa lista: si instalás tu propio ls ahí, gana
sobre el del paquete. Útil, y peligroso si te olvidás.

Y /bin, /sbin y /lib, ¿no eran carpetas aparte? Lo eran. Hoy en Ubuntu son enlaces
simbólicos (lección de enlaces) a /usr/bin, /usr/sbin y /usr/lib: /bin/ls y /usr/bin/ls
son el mismo archivo. ls -l / lo muestra con una flecha: bin -> usr/bin.

/usr/share/doc tiene una carpeta por paquete (lección de más ayuda), y /usr/share/man,
las páginas de man que leés con man.

Demos 2 y 3: dónde está cada programa, y /bin por dentro.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ copiar un script tuyo a /usr/bin
    Es territorio de apt: un upgrade puede pisarlo.                 → /usr/local/bin
  ✘ buscar useradd en /usr/bin
    Los de administración van en /usr/sbin.
  ✘ creer que /bin y /usr/bin son dos programas distintos
    En Ubuntu, /bin es un enlace a /usr/bin: es el mismo archivo.

Machete:

   /usr/bin · /usr/sbin     programas de paquetes (todos · administración)
   /usr/local/bin           los tuyos: apt no los toca
   /usr/share/man · doc     manuales y documentación
   type -P NOMBRE           en qué archivo está un programa

Dónde leerlo:

   man hier   →  /\/usr\/local   y   /\/usr\/share
   help type  →  la ayuda del builtin type (lección de más ayuda)

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() { :; }

# ── demos ───────────────────────────────────────────────────────────────────
DEMO_TIT[1]="cuántos programas trae cada carpeta"
DEMO_CMD[1]='ls /usr
ls /usr/bin | wc -l
ls /usr/sbin | wc -l
ls /usr/local/bin | wc -l'
DEMO_TXT[1]="/usr/bin tiene cientos de programas, /usr/sbin bastantes menos (los de administración).
/usr/local/bin está casi vacía: es para lo que instales vos."

DEMO_TIT[2]="dónde está cada programa"
DEMO_CMD[2]='type -P ls grep cat
type -P useradd'
DEMO_TXT[2]="type -P dice el archivo de cada programa: los de todos en /usr/bin, useradd en
/usr/sbin. Si alguno dijera /usr/local/bin, sería uno instalado a mano."

DEMO_TIT[3]="/bin por dentro: un enlace a /usr/bin"
DEMO_CMD[3]='ls -ld /bin /sbin /lib
ls /usr/share/doc | head -5'
DEMO_TXT[3]="La flecha (->) dice que /bin es un enlace: apunta a usr/bin. Por eso /bin/ls y
/usr/bin/ls son lo mismo. Y en /usr/share/doc, una carpeta por paquete."

# ── pasos ───────────────────────────────────────────────────────────────────
PASO_TIPO[1]=respuesta
PASO_TXT[1]="¿En qué archivo está el programa ls? (la ruta completa)"
PASO_RESP[1]='/usr/bin/ls|/bin/ls'
PASO_AYUDA[1]="Es un programa de un paquete. Y hay un builtin que te dice qué es cada nombre (lección de más ayuda)."
PASO_AYUDA2[1]="type ls te dice qué es ls (a veces, un alias: lección de alias). type -P ls te da solo la ruta del archivo
del programa."
PASO_SOL[1]='type -P ls'
PASO_OK[1]="/usr/bin/ls: un programa de un paquete, en la carpeta de los programas de paquetes.
Si alguna vez dice /usr/local/bin/ls, alguien instaló uno propio que le gana al del sistema.
(/bin/ls también vale: en Ubuntu /bin es un enlace a /usr/bin.)"

PASO_TIPO[2]=respuesta
PASO_TXT[2]="¿Y en qué archivo está useradd, el programa que crea cuentas? (la ruta completa)"
PASO_RESP[2]='/usr/sbin/useradd|/sbin/useradd'
PASO_AYUDA[2]="Es de administración: no está con los de todos."
PASO_AYUDA2[2]="El mismo builtin del paso anterior: type -P useradd. Fijate en qué carpeta está."
PASO_SOL[2]='type -P useradd'
PASO_OK[2]="/usr/sbin: la s es de 'system'. Ahí van los programas que casi siempre corre root:
useradd y los que vas a ver en el Acto III. Un usuario común puede ver que existen, pero sin root no hacen nada.
Si 'command not found' te pasa con uno de estos, probá si /usr/sbin está en tu PATH."

PASO_TIPO[3]=respuesta
PASO_TXT[3]="¿Cuántos programas hay en la carpeta de los programas de todos (la de los paquetes)?"
PASO_RESP[3]='@_programas'
_programas() { ls /usr/bin | wc -l; }   # en PASO_RESP, | separa respuestas: el cálculo va en una función
PASO_AYUDA[3]="Es /usr/bin. Te falta listarla y contar."
PASO_AYUDA2[3]="ls lista un nombre por línea cuando la salida va a un pipe, y wc -l cuenta líneas:
ls /usr/bin | wc -l"
PASO_SOL[3]='ls /usr/bin | wc -l'
PASO_OK[3]="Cientos, o miles: todos los que trajeron los paquetes instalados. Cada 'apt install' suma
algunos, y 'apt remove' los saca: nadie más escribe ahí.
Por eso es mala idea dejar cosas tuyas en /usr/bin: no sabrías cuál es de quién."

PASO_TIPO[4]=respuesta
PASO_TXT[4]="Escribiste un script para que lo usen todos los usuarios de la máquina. ¿En qué carpeta lo
copiás?"
PASO_RESP[4]='/usr/local/bin'
PASO_AYUDA[4]="No en la de los paquetes: un upgrade podría pisarlo."
PASO_AYUDA2[4]="La norma reserva /usr/local para lo que instala el administrador a mano, y adentro,
bin para los programas."
PASO_SOL[4]='echo /usr/local/bin'
PASO_OK[4]="/usr/local/bin: es tuyo, apt no lo toca, y está en el PATH de todos.
Si fuera solo para vos, iría en ~/.local/bin o ~/bin (en tu home).
Y como /usr/local/bin está antes que /usr/bin en el PATH, lo tuyo gana si se llaman igual."

PASO_TIPO[5]=respuesta
PASO_TXT[5]="Pensalo: ¿apt instala alguna vez archivos en /usr/local? (si o no)"
PASO_RESP[5]='no'
PASO_AYUDA[5]="¿Para quién está reservada /usr/local?"
PASO_AYUDA2[5]="La norma reserva /usr/local para lo que instala el administrador a mano. Los paquetes van
en /usr, /etc y /var; si apt escribiera en /usr/local, podría pisar lo tuyo."
PASO_SOL[5]='echo no'
PASO_OK[5]="No: /usr/local es tuyo. Por eso, si copiás un programa o un script a mano, va ahí, y un
apt upgrade no lo toca.
Es un acuerdo de la norma: apt y vos no se pisan porque cada uno tiene su carpeta."

PASO_TIPO[6]=respuesta
PASO_TXT[6]="¿Cuál es la ruta completa de la carpeta con la documentación del paquete bash?"
PASO_RESP[6]='/usr/share/doc/bash'
PASO_AYUDA[6]="Lo que no es programa va en /usr/share. La documentación tiene su carpeta ahí, con una
subcarpeta por paquete."
PASO_AYUDA2[6]="ls /usr/share/doc muestra una carpeta por paquete. La de bash se llama como el paquete:
ls -d /usr/share/doc/bash te confirma que existe."
PASO_SOL[6]='ls -d /usr/share/doc/bash'
PASO_OK[6]="/usr/share/doc/bash: el README, las novedades y, a veces, ejemplos (lección de más ayuda).
'share' porque es lo que se puede compartir entre máquinas: no depende del procesador.
Al lado, /usr/share/man tiene las páginas que leés con man."

cierre() {
    cat <<'EOF'
  1. ¿Qué diferencia hay entre /usr/bin y /usr/local/bin? ¿Quién escribe en cada una?
  2. ¿Por qué useradd está en /usr/sbin y no en /usr/bin?
  3. ¿Qué te dice type -P, y por qué /bin/ls y /usr/bin/ls son lo mismo?
EOF
}
