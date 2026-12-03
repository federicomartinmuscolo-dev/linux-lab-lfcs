# Lección del Aula · la FHS, parte 1 de 3: el mapa y /etc (sin desafío propio: lo desbloquea fhs-var)
# Versión 4 (cápsula): un solo tema por vez. Parte 2: /usr (fhs-usr). Parte 3: /var y las carpetas
# personales (fhs-var). /proc, /sys, /dev, /boot y los montajes, en el Acto IV (fhs-sistema).
LECCION_ID=fhs-etc
LECCION_VERSION=4
LECCION_TITULO="La FHS 1/3: el mapa, y /etc (la configuración)"
LECCION_ATOMO=
LECCION_MINUTOS=20
LECCION_COMANDOS="man ls cat grep"
LECCION_APRENDES="la FHS y man hier; /etc es configuración en texto; /etc/hostname y /etc/hosts; /etc/passwd; ssh_config contra sshd_config y las carpetas .d"

# ── teoría ──────────────────────────────────────────────────────────────────
TEORIA_TIT[1]="El modelo: una norma que dice qué va en cada carpeta"
teoria_1() {
    cat <<'EOF'
Ya sabés moverte por el árbol (lección de primeros pasos). Ahora: ¿qué HAY en cada rama?
La FHS (Filesystem Hierarchy Standard) es la norma que lo dice, y todas las distribuciones
la siguen. Si la sabés, en cualquier servidor sabés dónde buscar una configuración, un
programa o un log, sin preguntarle a nadie.

La vas a ver en tres partes chicas, una carpeta grande por vez:

   1. /etc   la CONFIGURACIÓN de la máquina                  ← esta lección
   2. /usr   los PROGRAMAS                                    (fhs-usr)
   3. /var   lo que los programas ESCRIBEN, y las carpetas
             de las personas: /tmp, /home y /root             (fhs-var)

La pregunta que vas a usar hoy, para cualquier archivo:

   ¿es CONFIGURACIÓN, algo que una persona escribe para decirle
    a un programa cómo comportarse?                          → /etc

El resto de la raíz (proc, sys, dev, boot, opt…) es el mapa del sistema: lo ves en el
Acto IV, cuando ya sepas cómo mirarlo.

Demo 1: la raíz de esta máquina, y la página de la norma.
EOF
}

TEORIA_TIT[2]="/etc: la configuración, en archivos de texto"
teoria_2() {
    cat <<'EOF'
En /etc está la configuración de esta máquina, y solo eso: archivos de TEXTO que se leen
con cat o less y se editan con un editor (con root). No hay programas.

   /etc/hostname     el nombre de la máquina: una sola línea
   /etc/hosts        nombres de otras máquinas, escritos a mano: IP y nombre
   /etc/passwd       las cuentas de usuario, una por línea (man 5 passwd)
   /etc/ssh/         la de ssh (lección de ssh): ssh_config es del CLIENTE (el comando ssh) y
                     sshd_config, del SERVIDOR (la d es de 'daemon')
   /etc/apt/         la de apt, el instalador (lección de apt): de qué repositorios bajar

Las carpetas que terminan en .d son de 'agregados': en vez de que todos editen un archivo
grande, cada programa o paquete deja uno chico ahí adentro. Ejemplos:
/etc/apt/sources.list.d (un archivo por repositorio) o /etc/sudoers.d.

Como todo es texto, respaldar /etc es respaldar 'cómo está armada' la máquina.

Demos 2 y 3: /etc es texto, y una carpeta .d por dentro.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ buscar un programa en /etc
    /etc es solo texto de configuración. Los programas están en /usr (parte 2).
  ✘ editar sshd_config para cambiar cómo se conecta TU comando ssh
    sshd_config es del servidor. El del cliente es ssh_config, y el tuyo, ~/.ssh/config.
  ✘ editar el archivo grande cuando hay una carpeta .d
    Un upgrade puede reemplazar el grande. Lo tuyo, en un archivo propio dentro del .d.

Machete:

   /etc               configuración, en texto
   /etc/hostname · /etc/hosts · /etc/passwd · /etc/ssh/ · /etc/apt/
   NOMBRE.d/          agregados: un archivo chico por programa

Dónde leerlo:

   man hier             →  carpeta por carpeta:  /\/etc
   man file-hierarchy   →  la versión de systemd, más moderna

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() { :; }

# ── demos ───────────────────────────────────────────────────────────────────
DEMO_TIT[1]="la raíz de esta máquina, y la página de la norma"
DEMO_CMD[1]='ls /
whatis hier file-hierarchy
man hier 2>/dev/null | grep -A2 "^ */etc "'
DEMO_TXT[1]="ls / muestra las carpetas de primer nivel: casi todas son de la norma. whatis encontró
las dos páginas que la describen (sección 7). man hier tiene una entrada por carpeta: grep
-A2 muestra la línea de /etc y las 2 que siguen (A de after)."

DEMO_TIT[2]="/etc es texto: se lee con cat y head"
DEMO_CMD[2]='cat /etc/hostname
cat /etc/hosts
head -n 3 /etc/passwd'
DEMO_TXT[2]="El nombre de la máquina es una línea. /etc/hosts tiene una IP y uno o más nombres por
línea. Y las cuentas, una por línea en /etc/passwd. Todo texto: nada de programas."

DEMO_TIT[3]="una carpeta .d por dentro: los repositorios de apt"
DEMO_CMD[3]='ls /etc/ssh
ls /etc/apt
ls /etc/apt/sources.list.d'
DEMO_TXT[3]="En /etc/ssh, el cliente (ssh_config) y, si está instalado, el servidor (sshd_config).
En /etc/apt, la carpeta sources.list.d: un archivo por cada repositorio de paquetes, en vez
de uno solo enorme."

# ── pasos ───────────────────────────────────────────────────────────────────
PASO_TIPO[1]=uso
PASO_TXT[1]="Abrí la página del manual que describe la jerarquía de carpetas."
PASO_USO[1]='man +(7 +|-s *7 +)?(hier|file-hierarchy)'
PASO_AYUDA[1]="Está en la sección 7 del manual. Su nombre viene de 'hierarchy'."
PASO_AYUDA2[1]="apropos hierarchy la encuentra (lección de buscar ayuda). Hay dos: hier, la clásica,
y file-hierarchy, la de systemd. Las dos en la sección 7: man hier"
PASO_SOL[1]='man hier | head -5'
PASO_OK[1]="man hier tiene una entrada por carpeta, con qué va ahí: es la referencia.
Adentro, /\\/etc te lleva directo a esa entrada (la \\ antes de / es porque / busca).
man file-hierarchy es la de systemd: suma /run y las carpetas de tu home (~/.config)."

PASO_TIPO[2]=respuesta
PASO_TXT[2]="¿Cómo se llama esta máquina? Está escrito en un archivo de configuración."
PASO_RESP[2]='@cat /etc/hostname'
PASO_AYUDA[2]="Configuración → /etc. El archivo se llama como lo que guarda: el nombre del host."
PASO_AYUDA2[2]="cat /etc/hostname: una sola línea, con el nombre. Es el mismo que ves en el prompt,
después de la @."
PASO_SOL[2]='cat /etc/hostname'
PASO_OK[2]="Ese es el nombre de la máquina: el que aparece en el prompt después de tu usuario.
Cambiarlo es editar ese archivo (con root). Así es todo /etc: texto que se lee y se edita.
Fijate que no hizo falta ningún programa especial: cat alcanza."

PASO_TIPO[3]=respuesta
PASO_TXT[3]="¿Qué dirección IP tiene el nombre localhost en el archivo de nombres escritos a mano?"
PASO_RESP[3]='127.0.0.1'
PASO_AYUDA[3]="Los nombres de máquinas escritos a mano están en /etc/hosts."
PASO_AYUDA2[3]="Cada línea de /etc/hosts es una IP y sus nombres. grep localhost /etc/hosts te deja solo
las líneas que hablan de localhost: la primera es la de IPv4 (cuatro números con puntos)."
PASO_SOL[3]='echo 127.0.0.1'
PASO_OK[3]="127.0.0.1: localhost es la misma máquina, siempre. La otra línea (::1) es la de IPv6.
Si agregás '192.168.1.50  servidor' a /etc/hosts (con root), cualquier programa encuentra servidor sin DNS.
Por eso, cuando un nombre resuelve 'raro', /etc/hosts es lo primero que se mira."

PASO_TIPO[4]=respuesta
PASO_TXT[4]="¿Cuál es la ruta completa del archivo de configuración del CLIENTE de ssh (el comando ssh)?"
PASO_RESP[4]='/etc/ssh/ssh_config'
PASO_AYUDA[4]="Configuración → /etc. Cada programa grande tiene su carpeta ahí."
PASO_AYUDA2[4]="ls /etc/ssh muestra dos archivos parecidos: uno es del cliente (el comando ssh) y otro
del servidor (el demonio sshd, con una d de 'daemon': lección de ssh)."
PASO_SOL[4]='echo /etc/ssh/ssh_config'
PASO_OK[4]="/etc/ssh/ssh_config es del cliente; /etc/ssh/sshd_config, del servidor (si está instalado).
Confundirlos es un clásico: cambiás algo 'de ssh' y no pasa nada porque editaste el otro.
Y tu configuración personal del cliente va en ~/.ssh/config: la de tu home gana."

PASO_TXT[5]="Guardá en repositorios.txt los nombres de lo que hay en la carpeta de agregados de los
repositorios de apt (sources.list.d)."
PASO_AYUDA[5]="Configuración de apt → /etc/apt. Adentro está la carpeta .d."
PASO_AYUDA2[5]="ls muestra lo que hay en una carpeta, y > guarda la salida en un archivo (lección de
primeros pasos): ls /etc/apt/sources.list.d > repositorios.txt"
PASO_SOL[5]='ls /etc/apt/sources.list.d > repositorios.txt'
PASO_OK[5]="Un archivo por repositorio: el de Ubuntu (ubuntu.sources) y uno por cada repositorio que
se agregó después. Sumar un repositorio es dejar un archivo más ahí, sin tocar los otros.
Esa es la idea de toda carpeta .d: cada uno lo suyo, en su archivo."
verificar_5() { check_conjunto "repositorios.txt tiene lo que hay en /etc/apt/sources.list.d" repositorios.txt "$(ls /etc/apt/sources.list.d)"; }

PASO_TIPO[6]=respuesta
PASO_TXT[6]="¿Cuántas cuentas de usuario tiene esta máquina? (hay una por línea en su archivo de /etc)"
PASO_RESP[6]='@_cuentas'
_cuentas() { wc -l < /etc/passwd; }   # en PASO_RESP, | separa respuestas: el cálculo va en una función
PASO_AYUDA[6]="Las cuentas están en /etc/passwd, una por línea. Te falta contar líneas."
PASO_AYUDA2[6]="wc -l cuenta líneas (lección de ver archivos). Con un pipe le pasás el archivo:
cat /etc/passwd | wc -l"
PASO_SOL[6]='cat /etc/passwd | wc -l'
PASO_OK[6]="Son bastantes más que las personas que usan la máquina: la mayoría son cuentas de sistema
(una por servicio, como www-data o syslog), que existen para que cada programa corra con
pocos permisos. Las ves de cerca en la lección de usuarios y grupos."

cierre() {
    cat <<'EOF'
  1. ¿Por qué en /etc hay solo archivos de texto? ¿Qué ganás con eso?
  2. ¿Qué diferencia hay entre ssh_config y sshd_config?
  3. ¿Para qué sirve una carpeta que termina en .d?
EOF
}
