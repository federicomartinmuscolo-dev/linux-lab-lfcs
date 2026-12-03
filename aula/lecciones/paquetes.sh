# Lección del Aula · paquetes, parte 1 de 2: dpkg, lo que está instalado (sin desafío propio: lo
# desbloquea apt). Versión 4 (cápsula). Parte 2: apt, cambiar el sistema y un .deb por dentro.
LECCION_ID=paquetes
LECCION_VERSION=4
LECCION_TITULO="Paquetes 1/2: dpkg, lo que está instalado"
LECCION_ATOMO=
LECCION_MINUTOS=20
LECCION_COMANDOS="dpkg dpkg-query"
LECCION_REQUIERE="dpkg"
LECCION_APRENDES='un paquete es un archivo con programas y una ficha (versión, dependencias); dpkg -s: la ficha de uno instalado; dpkg -l y las dos letras del estado (ii, rc); dpkg -L: sus archivos; dpkg -S: de qué paquete es un archivo'

# ── teoría ──────────────────────────────────────────────────────────────────
TEORIA_TIT[1]="El modelo: un paquete es un archivo con programas y una ficha"
teoria_1() {
    cat <<'EOF'
En Linux casi nunca se instala bajando un programa suelto: se instalan PAQUETES. En Debian y
Ubuntu, un paquete es un archivo .deb que trae tres cosas:

   · los ARCHIVOS a copiar (/usr/bin/gzip, su página de man, su documentación…)
   · la FICHA (control): nombre, versión, arquitectura y de qué otros paquetes DEPENDE
   · SCRIPTS que corren al instalar o desinstalar (crear un usuario, arrancar un servicio)

Hay dos niveles de herramientas:

   dpkg      el de abajo: instala UN .deb que ya tenés, y lleva el registro de qué está
             instalado y qué archivo es de quién (/var/lib/dpkg/). No baja nada ni resuelve
             dependencias: si falta una, se queja y para.

   apt       (en la parte 2) el de arriba: sabe de dónde bajar paquetes (los REPOSITORIOS),
             elige versiones,
             resuelve dependencias (si pedís A y A necesita B y C, baja los tres) y al final
             le pasa los .deb a dpkg.

   Los repositorios: /etc/apt/sources.list.d/*.sources (antes, /etc/apt/sources.list).
   apt update baja la LISTA de lo que hay en cada uno (a /var/lib/apt/lists): no instala ni
   actualiza nada, solo refresca el catálogo.

Consultar no pide root (ni dpkg -l, ni las consultas de apt). Instalar, quitar y
actualizar, sí: cambian archivos de todo el sistema.

   (Otras distribuciones, como Red Hat, usan otros programas con la misma idea: un nivel
   de abajo que instala archivos y uno de arriba que baja de los repositorios.)

Demo 1: la ficha de un paquete instalado, y de dónde vino un archivo.
EOF
}

TEORIA_TIT[2]="dpkg: lo que está instalado"
teoria_2() {
    cat <<'EOF'
dpkg sabe todo lo instalado: qué paquetes, qué versión, y qué archivo puso cada uno.

   dpkg -l                 la lista de paquetes (con estado, versión y descripción)
   dpkg -l 'lib*ssl*'      con un patrón (entre comillas: si no, lo expande la shell)
   dpkg -s gzip            la ficha de un paquete instalado (Status, Version, Depends)
   dpkg -L gzip            los archivos que instaló ese paquete
   dpkg -S /usr/bin/zgrep  ¿de qué paquete es este archivo?   (S de search)
   dpkg-query -W -f='${Package} ${Version}\n' bash      a medida, para scripts

   Las dos primeras letras de dpkg -l son el estado:
      ii   instalado y bien (lo normal)        rc   quitado, pero quedó su configuración
      iU / iF   a medio instalar (algo falló)  hi   retenido (hold): apt no lo actualiza

   Por eso, para contar los instalados de verdad:   dpkg -l | grep -c '^ii'

dpkg -S sirve para la pregunta de todos los días: '¿qué instaló este archivo?'. Ojo: busca
rutas EXACTAS como las guardó dpkg. Un enlace como /usr/bin/awk (que apunta a otra versión de awk
por el sistema de alternativas) no es de ningún paquete: preguntá por readlink -f del
archivo.

Demos 2 y 3: dpkg -l y su estado, y dpkg -L y -S.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ dpkg -l | wc -l   para contar los instalados
    Cuenta también las líneas de título y los rc.   → dpkg -l | grep -c '^ii'
  ✘ dpkg -l nginx   dice 'rc'
    Quitado, con su configuración todavía (lo ves en la parte 2).
  ✘ dpkg -S /usr/bin/awk   y 'no path found'
    Es un enlace de alternativas.   → dpkg -S "$(readlink -f /usr/bin/awk)"

Machete:

  dpkg -l [patrón] · dpkg -s PKG · dpkg -L PKG · dpkg -S /ruta      lo instalado
  dpkg-query -W -f='${Package} ${Version}\n' PKG                      a medida

Dónde leerlo:

  man dpkg       →  /-l, --list   /-S, --search   /-L, --listfiles
  man dpkg-query →  /--showformat   (los campos de -f)

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    local d; d=$(mktemp -d)
    mkdir -p "$d/hola/DEBIAN" "$d/hola/usr/local/bin" "$d/hola/usr/share/doc/hola"
    cat > "$d/hola/DEBIAN/control" <<'EOF'
Package: hola
Version: 1.0-2
Architecture: all
Maintainer: Aula de práctica <aula@example.com>
Depends: bash, coreutils
Description: saluda (paquete de práctica del Aula)
 Un paquete chico para mirar por dentro con dpkg-deb.
EOF
    printf '#!/bin/sh\necho "hola desde un paquete"\n' > "$d/hola/usr/local/bin/hola"
    printf 'Paquete de práctica: no hace falta instalarlo.\n' > "$d/hola/usr/share/doc/hola/LEEME"
    chmod 755 "$d/hola/usr/local/bin/hola"
    dpkg-deb --build --root-owner-group "$d/hola" hola_1.0-2_all.deb >/dev/null 2>&1
    rm -rf "$d"
}

# ── demos ───────────────────────────────────────────────────────────────────
DEMO_TIT[1]="la ficha de un paquete instalado, y de dónde vino un archivo"
DEMO_CMD[1]='dpkg -s gzip | grep -E "^(Package|Status|Version|Depends|Description)"
dpkg -S /usr/bin/gzip'
DEMO_TXT[1]="La ficha dice que gzip está instalado (install ok installed), su versión y de qué depende.
dpkg -S contestó la pregunta inversa: /usr/bin/gzip lo puso el paquete gzip."

DEMO_TIT[2]="dpkg -l y las dos letras del estado"
DEMO_CMD[2]='dpkg -l gzip bash | tail -3
dpkg -l | grep -c "^ii"
dpkg -l | grep -c .'
DEMO_TXT[2]="ii adelante: instalado y bien. Contar con grep '^ii' da los instalados de verdad; contar
todas las líneas suma los títulos y los que quedaron en rc (quitados con su configuración)."

DEMO_TIT[3]="dpkg -L: los archivos de un paquete; dpkg -S: el paquete de un archivo"
DEMO_CMD[3]='dpkg -L gzip | head -12
dpkg -S zgrep
dpkg -S /usr/bin/awk
dpkg -S "$(readlink -f /usr/bin/awk)"'
DEMO_TXT[3]="-L lista lo que instaló (carpetas incluidas). -S con un pedazo de nombre busca en todas las
rutas que conoce. /usr/bin/awk no es de nadie: es un enlace del sistema de alternativas;
siguiéndolo con readlink -f aparece el programa real y su paquete."

# ── pasos ───────────────────────────────────────────────────────────────────
PASO_TIPO[1]=respuesta
PASO_TXT[1]="¿Qué paquete instaló el programa /usr/bin/zgrep? (solo el nombre del paquete)"
PASO_RESP[1]='@r=$(dpkg -S /usr/bin/zgrep 2>/dev/null); echo ${r%%:*}'
PASO_AYUDA[1]="dpkg tiene una búsqueda de 'de quién es este archivo'."
PASO_AYUDA2[1]="dpkg -S RUTA busca en el registro de archivos instalados y responde 'paquete: ruta'.
Lo que va antes de los dos puntos es el paquete."
PASO_SOL[1]='r=$(dpkg -S /usr/bin/zgrep); echo ${r%%:*}'
PASO_OK[1]="gzip: zgrep viene con el compresor, no con grep.
Es la pregunta de todos los días: '¿qué instaló esto?'. Con eso sabés qué actualizar, qué
leer (apt show gzip) o qué quitar.
Si el archivo no es de ningún paquete (lo copió alguien a mano), dpkg -S lo dice."

PASO_TXT[2]="Guardá en archivos-gzip.txt la lista de TODOS los archivos que instaló el paquete gzip."
PASO_AYUDA[2]="dpkg tiene una opción para listar los archivos de un paquete."
PASO_AYUDA2[2]="-S va de archivo a paquete; -L (list files) va de paquete a archivos. La salida
incluye las carpetas también. dpkg -L gzip > archivos-gzip.txt"
PASO_SOL[2]='dpkg -L gzip > archivos-gzip.txt'
PASO_OK[2]="Ahí están: los programas en /usr/bin, sus páginas de man y la documentación.
Con grep encima, preguntas concretas: dpkg -L gzip | grep bin/  (los programas) o
| grep man/  (sus páginas de manual).
Antes de quitar un paquete, -L te dice qué va a desaparecer."
verificar_2() { check_conjunto "archivos-gzip.txt tiene los archivos de gzip" archivos-gzip.txt "$(dpkg -L gzip 2>/dev/null)"; }

PASO_TIPO[3]=respuesta
PASO_TXT[3]="¿Qué versión de bash está instalada?"
PASO_RESP[3]="@dpkg-query -W -f='\${Version}' bash"
PASO_AYUDA[3]="La ficha del paquete instalado la muestra, o dpkg -l."
PASO_AYUDA2[3]="dpkg -s bash muestra la ficha con una línea Version:. dpkg -l bash también, en la
tercera columna. Para scripts: dpkg-query -W -f='\${Version}' bash"
PASO_SOL[3]="dpkg-query -W -f='\${Version}' bash"
PASO_OK[3]="Esa es la versión de Debian/Ubuntu: la del programa (antes del guion) y la del
empaquetado (después: el ubuntu1 dice que Ubuntu le hizo cambios propios).
bash --version da solo la del programa; para comparar con un aviso de seguridad, sirve la
del paquete."

PASO_TXT[4]="Guardá en instalados.txt CUÁNTOS paquetes están instalados de verdad (estado ii)."
PASO_AYUDA[4]="dpkg -l, y contar solo las líneas que empiezan con el estado ii."
PASO_AYUDA2[4]="dpkg -l tiene líneas de título, y también muestra los rc (quitados con su
configuración). Las que importan empiezan con ii. grep -c '^ii' las cuenta."
PASO_SOL[4]="dpkg -l | grep -c '^ii' > instalados.txt"
PASO_OK[4]="Ese es el número real de paquetes instalados.
Con dpkg -l | wc -l te daba unos cuantos más: los títulos y los rc.
dpkg -l | grep '^rc' te muestra los que quedaron a medias: un sudo apt purge los limpia."
verificar_4() { check_numero "instalados.txt tiene la cantidad de paquetes ii" instalados.txt "$(dpkg -l 2>/dev/null | grep -c '^ii')"; }

cierre() {
    cat <<'EOF'
  1. ¿Qué tiene un paquete además de los programas?
  2. ¿Qué diferencia hay entre dpkg -L y dpkg -S?
  3. ¿Qué significan las letras ii y rc de dpkg -l?
EOF
}
