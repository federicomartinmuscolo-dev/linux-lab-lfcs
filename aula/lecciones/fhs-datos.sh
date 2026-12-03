# Lección del Aula · el mapa del sistema, parte 1 de 3: las dos preguntas y los datos (sin desafío
# propio: lo desbloquea fhs-montajes). Versión 4 (cápsula). Sigue a la serie fhs-etc/usr/var.
# Parte 2: lo que no es disco (fhs-virtual). Parte 3: los montajes (fhs-montajes).
LECCION_ID=fhs-datos
LECCION_VERSION=4
LECCION_TITULO="El mapa del sistema 1/3: las dos preguntas, /var/lib, /var/cache, /opt y /srv"
LECCION_ATOMO=
LECCION_MINUTOS=20
LECCION_COMANDOS="ls"
LECCION_APRENDES="las dos preguntas: ¿cambia? ¿es de esta máquina?; /var/lib son datos; /var/cache se regenera; /opt, programas de terceros; /srv y /var/www, lo que la máquina sirve"

# ── teoría ──────────────────────────────────────────────────────────────────
TEORIA_TIT[1]="El modelo: dos preguntas ordenan todo el árbol"
teoria_1() {
    cat <<'EOF'
En la serie de fhs viste las carpetas de todos los días: /etc, /usr, /var/log, /tmp, /home
y /root. Ahora el resto del mapa, en tres partes chicas, y la lógica que hay detrás.
Casi toda la norma sale de dos preguntas sobre un archivo:

   1. ¿CAMBIA mientras la máquina anda?
         no → estático (programas, bibliotecas, el kernel)    → /usr, /boot
         sí → variable (logs, bases de datos, caché)          → /var
   2. ¿Es de ESTA máquina, o se podría compartir entre varias?
         de esta → configuración, datos locales                → /etc, /var/lib
         compartible → los programas mismos                    → /usr, /opt

                      │ compartible        │ de esta máquina
             ─────────┼────────────────────┼─────────────────────
             estático │ /usr  /opt         │ /etc  /boot
             variable │ /var/mail          │ /var/log  /var/lib  /var/cache

Por eso /usr se puede montar de SOLO LECTURA (nadie escribe ahí salvo al instalar), y por
eso /var a veces va en un disco aparte: si un log se descontrola y llena /var, el sistema
sigue arrancando.

Demo 1: /var por dentro.
EOF
}

TEORIA_TIT[2]="Datos, caché, terceros y lo que se sirve"
teoria_2() {
    cat <<'EOF'
   /var/lib     los DATOS de los servicios: bases de datos (/var/lib/mysql), el registro
                de lo que dpkg instaló (/var/lib/dpkg/status). Borrar esto es PERDER datos
   /var/cache   lo que se puede volver a generar o bajar: /var/cache/apt/archives tiene
                los .deb que bajó apt (lección de apt). Borrarlo no rompe nada: se vuelve a bajar
   /opt         programas de terceros 'en un paquete cerrado', con todo adentro de su
                carpeta: /opt/google/chrome
   /srv         lo que la máquina SIRVE a otros, según la norma: web, FTP, repositorios
   /var/www     la web de Apache o nginx en Debian y Ubuntu (por tradición, en vez de /srv)

La diferencia que más importa en la práctica: /var/lib contra /var/cache. Cuando el disco
se llena, lo que se puede vaciar está en /var/cache (apt clean lo hace con el de apt).

Demo 2: /var/lib y /var/cache.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ borrar /var/lib/algo para liberar espacio
    Son DATOS (bases, el registro de dpkg).   → lo que se puede borrar está en /var/cache
  ✘ instalar un programa de terceros 'cerrado' en /usr/local
    /usr/local es para lo que compilás o copiás vos; lo que viene con todo adentro → /opt
  ✘ creer que la web tiene que estar en /var/www
    Es la costumbre de Debian; la norma dice /srv. Las dos se ven.

Machete:

   ¿cambia? ¿es de esta máquina?   las dos preguntas
   /var/lib datos · /var/cache se regenera
   /opt terceros · /srv o /var/www lo que se sirve

Dónde leerlo:

   man hier   →  /\/var\/lib   /\/var\/cache   /\/opt   /\/srv

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    cat > casos.txt <<'EOF'
1 los datos de una base de datos (MySQL)
2 los .deb que apt bajó y puede volver a bajar
3 los archivos de la página web que sirve esta máquina
4 un programa de un tercero que viene con todo adentro de su carpeta
EOF
}

_CASOS=([1]="/var/lib" [2]="/var/cache" [3]="/srv /var/www" [4]="/opt")
_acepta() {   # RESPUESTA LISTA → 0 si la respuesta es una de la lista o está adentro
    local r=${1%/} a
    for a in $2; do [ "$r" = "$a" ] || [[ $r == "$a"/* ]] && return 0; done
    return 1
}

# ── demos ───────────────────────────────────────────────────────────────────
DEMO_TIT[1]="/var por dentro"
DEMO_CMD[1]='ls /var'
DEMO_TXT[1]="Cada carpeta de /var es una clase de cosa que CAMBIA: log (los logs), lib (los datos),
cache (lo que se regenera), spool (colas de trabajo: correo, impresión), tmp (temporales
que duran). Y /var/www, si hay un servidor web."

DEMO_TIT[2]="/var/lib y /var/cache: datos y lo que se regenera"
DEMO_CMD[2]='ls /var/lib | head -10
ls /var/cache
ls /var/cache/apt'
DEMO_TXT[2]="/var/lib, una carpeta de datos por servicio (dpkg, apt, systemd…). /var/cache, lo que se
puede volver a bajar o calcular: apt clean vacía /var/cache/apt sin romper nada."

# ── pasos ───────────────────────────────────────────────────────────────────
PASO_TIPO[1]=respuesta
PASO_TXT[1]="Pensalo con las dos preguntas: lo que hay en /usr, ¿cambia mientras la máquina anda? (si o no)"
PASO_RESP[1]='no'
PASO_AYUDA[1]="¿Quién escribe en /usr, y cuándo?"
PASO_AYUDA2[1]="En /usr escribe apt, y solo al instalar o actualizar (lección de la FHS, parte 2). Mientras
la máquina anda, los programas se LEEN, no se cambian."
PASO_SOL[1]='echo no'
PASO_OK[1]="No: /usr es estático. Por eso se puede montar de solo lectura, y por eso un respaldo de
/usr casi no hace falta: se reinstala con apt.
Lo que SÍ cambia va en /var: logs, datos, caché."

PASO_TIPO[2]=respuesta
PASO_TXT[2]="¿Cuál es la ruta completa de la carpeta donde dpkg guarda sus datos (el registro de lo
instalado)?"
PASO_RESP[2]='/var/lib/dpkg'
PASO_AYUDA[2]="Datos de un servicio, que cambian → /var/lib, con una carpeta por programa."
PASO_AYUDA2[2]="ls /var/lib muestra una carpeta por servicio. La de dpkg se llama como el programa.
ls /var/lib/dpkg muestra el archivo status adentro."
PASO_SOL[2]='ls -d /var/lib/dpkg'
PASO_OK[2]="/var/lib/dpkg: ahí está status, la lista de todos los paquetes instalados y su estado.
Si se borra, el sistema 'se olvida' de lo que tiene instalado: por eso /var/lib no se toca.
Lo vas a leer con dpkg en la lección de paquetes."

PASO_TIPO[3]=respuesta
PASO_TXT[3]="¿Cuál es la ruta completa de la carpeta donde apt deja los .deb que baja?"
PASO_RESP[3]='/var/cache/apt/archives'
PASO_AYUDA[3]="Lo que se puede volver a bajar es caché. Y apt tiene su carpeta ahí."
PASO_AYUDA2[3]="ls /var/cache/apt muestra la carpeta de los paquetes bajados: se llama como un archivo de
'archivos' (en inglés)."
PASO_SOL[3]='ls -d /var/cache/apt/archives'
PASO_OK[3]="/var/cache/apt/archives: los .deb que apt bajó para instalar. Ya instalados, sobran.
apt clean los borra todos, y no se rompe nada: si hacen falta, se vuelven a bajar.
Esa es la prueba de que algo es caché: se puede borrar sin perder nada."

PASO_TIPO[4]=respuesta
PASO_TXT[4]="El disco está lleno y tenés que liberar espacio sin perder nada. ¿Cuál de las dos borrás:
/var/lib/dpkg o /var/cache/apt/archives? (la ruta)"
PASO_RESP[4]='/var/cache/apt/archives'
PASO_AYUDA[4]="Una tiene datos que no se recuperan; la otra, cosas que se vuelven a bajar."
PASO_AYUDA2[4]="/var/lib son datos (el registro de lo instalado). /var/cache es lo que se regenera."
PASO_SOL[4]='echo /var/cache/apt/archives'
PASO_OK[4]="/var/cache/apt/archives. Borrar /var/lib/dpkg rompería apt: no sabría qué está
instalado. Es el error más caro de esta lección.
Lo correcto es pedírselo a apt: sudo apt clean."

PASO_TXT[5]="casos.txt tiene 4 cosas. Escribí en ubicacion.txt, para cada una, en qué carpeta va, una
por línea: el número y la carpeta (por ejemplo: 1 /alguna/carpeta)."
PASO_AYUDA[5]="Para cada una: ¿son datos, algo que se regenera, algo que se sirve o un programa de
terceros?"
PASO_AYUDA2[5]="Datos de un servicio → /var/lib; lo que se vuelve a bajar → /var/cache. Lo que se sirve →
/srv (o /var/www). Terceros 'cerrados' → /opt. Una línea por caso, con > y >>:
  echo '1 /alguna/carpeta' > ubicacion.txt
  echo '2 /otra' >> ubicacion.txt"
PASO_SOL[5]="echo '1 /var/lib/mysql' > ubicacion.txt
echo '2 /var/cache/apt' >> ubicacion.txt
echo '3 /srv' >> ubicacion.txt
echo '4 /opt' >> ubicacion.txt"
PASO_OK[5]="Esas son las de la norma. Las trampas: los .deb bajados son caché (se vuelven a bajar),
pero los datos de la base NO: borrar /var/lib es perderlos.
La web en Debian y Ubuntu suele estar en /var/www; la norma dice /srv: las dos valen."
verificar_5() {
    [ -f ubicacion.txt ] || { fail "existe ubicacion.txt" "un archivo" "no existe"; return; }
    local n d bien=0 mal=""
    for n in 1 2 3 4; do
        d=$(awk -v n="$n" '$1 == n {print $2; exit}' ubicacion.txt | tr -d '\r')
        if [ -n "$d" ] && _acepta "$d" "${_CASOS[n]}"; then bien=$(( bien + 1 )); else mal+="$n "; fi
    done
    if [ "$bien" = 4 ]; then pass "los 4 casos están en su carpeta"
    else fail "los 4 casos están en su carpeta" "4 de 4" "$bien de 4 (revisá: ${mal% })"; fi
}

cierre() {
    cat <<'EOF'
  1. ¿Cuáles son las dos preguntas que ordenan la FHS? Dá un ejemplo de cada combinación.
  2. ¿Qué diferencia hay entre /var/lib y /var/cache? ¿Cuál se puede borrar, y cómo?
  3. ¿Qué va en /opt y qué en /usr/local?
EOF
}
