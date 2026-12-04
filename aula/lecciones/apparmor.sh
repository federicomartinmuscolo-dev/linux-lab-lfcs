# Lección del Aula · la seguridad, parte 3: AppArmor (perfiles, modos enforce y complain, cargar,
# desactivar y leer lo que bloqueó). Versión 4 (cápsula). Sigue a tls. En tu VM, con sudo: AppArmor es
# del kernel. preparar crea /usr/local/bin/practica-lector y /srv/practica-aa; todo se llama practica*.
LECCION_ID=apparmor
LECCION_VERSION=4
LECCION_SUDO=1
LECCION_TITULO="La seguridad 3: AppArmor (perfiles, enforce y complain)"
LECCION_ATOMO="perfil"
LECCION_MINUTOS=25
LECCION_COMANDOS="aa-enabled aa-status apparmor_parser aa-complain aa-enforce aa-disable"
LECCION_REQUIERE="aa-status apparmor_parser aa-complain aa-enforce aa-disable"
LECCION_INSTALAR="sudo apt install apparmor-utils"
LECCION_APRENDES='AppArmor encierra a un programa en lo que su perfil permite, aunque los permisos lo dejen; los perfiles viven en /etc/apparmor.d y se cargan con apparmor_parser; enforce bloquea y anota, complain deja y anota; aa-status, aa-complain, aa-enforce y aa-disable; lo bloqueado aparece en el registro del kernel como DENIED'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: una jaula por programa"
teoria_1() {
    cat <<'EOF'
Los permisos (rwx, dueño, grupo) dicen qué puede hacer un USUARIO. Si un programa que corre
como root tiene un error y alguien lo aprovecha, puede todo lo que puede root.

AppArmor agrega otra pregunta, por PROGRAMA: aunque los permisos lo dejen, ¿este programa
tiene por qué tocar este archivo? Cada programa confinado tiene un PERFIL, que lista lo que
puede hacer; todo lo demás se le niega. Va en el kernel: no hay forma de saltearlo desde
el programa.

   modo enforce    lo que no está en el perfil se BLOQUEA (y se anota)
   modo complain   se DEJA, pero se anota: para probar un perfil antes de activarlo
   unconfined      sin perfil: solo cuentan los permisos (la mayoría de los procesos)

   aa-enabled         ¿está AppArmor activo? (Yes)
   sudo aa-status     los perfiles cargados, en qué modo, y qué procesos están confinados

En Red Hat y sus parientes se usa otro sistema con la misma idea, SELinux. En Ubuntu,
AppArmor viene activo y con perfiles para muchos programas.

Demo 1: lo que hay cargado en tu VM.
EOF
}

TEORIA_TIT[2]="Un perfil por dentro, y cómo se carga"
teoria_2() {
    cat <<'EOF'
Los perfiles son archivos de texto en /etc/apparmor.d, uno por programa. Por ejemplo:

   abi <abi/4.0>,
   include <tunables/global>

   profile practica-lector /usr/local/bin/practica-lector {
     include <abstractions/base>
     include <abstractions/bash>
     /usr/bin/bash ix,
     /usr/local/bin/practica-lector r,
     /srv/practica-aa/publico.txt r,
   }

   profile NOMBRE RUTA   a qué ejecutable se le aplica (la ruta real, sin enlaces)
   include <…>           reglas comunes ya hechas (abstractions: base, bash, nameservice…)
   RUTA permisos,        r leer · w escribir · m mapear · ix ejecutar dentro del mismo perfil
                         (cada regla termina en coma; * y ** sirven de comodines)

Un archivo en /etc/apparmor.d no hace nada hasta que se CARGA en el kernel:

   sudo apparmor_parser -r ARCHIVO   cargarlo, o reemplazarlo si ya estaba (-r)
   sudo apparmor_parser -R ARCHIVO   sacarlo del kernel (-R)

Al arrancar, el servicio apparmor carga todos los de la carpeta. Lo bloqueado queda en el
registro del kernel, con apparmor="DENIED" (en complain: "ALLOWED"): sudo journalctl -k.

Demo 2: un perfil de verdad de Ubuntu.
EOF
}

TEORIA_TIT[3]="Los modos, errores típicos y dónde leerlo"
teoria_3() {
    cat <<'EOF'
El paquete apparmor-utils trae las herramientas para cambiar de modo sin editar a mano:

   sudo aa-complain ARCHIVO   pasarlo a complain (y recargarlo)
   sudo aa-enforce ARCHIVO    pasarlo a enforce
   sudo aa-disable ARCHIVO    sacarlo del kernel y que no se cargue al arrancar
                              (deja un enlace en /etc/apparmor.d/disable)
   aa-genprof y aa-logprof    arman un perfil a partir de lo que el programa intentó hacer

  ✘ escribir el perfil y no cargarlo
    El kernel ni se enteró.   → apparmor_parser -r (o aa-enforce)
  ✘ una regla sin la coma del final
    apparmor_parser no lo carga y dice en qué línea.   → RUTA r,
  ✘ la ruta de un enlace (/bin/bash es un enlace a /usr/bin/bash)
    AppArmor mira la ruta real.   → readlink -f
  ✘ desactivar AppArmor entero porque algo falla
    Se pierde la protección de todo.   → aa-complain al perfil y leer el registro

Dónde leerlo:

  man apparmor          →  /enforce   /complain
  man apparmor.d        →  /Access Modes   (los permisos de cada regla)
  man apparmor_parser   →  /--replace   /--remove
  man aa-status · man aa-complain · man aa-disable
EOF
}

preparar() {
    apparmor_limpiar >/dev/null 2>&1 || return 1
    apparmor_programa practica-lector >/dev/null 2>&1 || return 1
    apparmor_archivos /srv/practica-aa publico.txt secreto.txt >/dev/null 2>&1
}

_PERFIL=/etc/apparmor.d/practica-lector
_leer() { /usr/local/bin/practica-lector "/srv/practica-aa/$1.txt" 2>/dev/null; }
_enforce() { sudo cat /sys/kernel/security/apparmor/profiles 2>/dev/null | grep -c '(enforce)$'; }
_enforce2() { sudo aa-status --enforced 2>/dev/null; }
_lee_publico() {
    case $(_leer publico) in "archivo publico.txt"*) pass "lee publico.txt" ;;
        *) fail "lee publico.txt" "practica-lector /srv/practica-aa/publico.txt lo muestra" "no lo muestra" ;; esac
}
_lee_secreto() {   # $1: sí o no
    if [ -n "$(_leer secreto)" ]; then
        [ "$1" = sí ] && pass "lee secreto.txt (se deja y se anota)" || fail "no lee secreto.txt" "Permission denied" "lo muestra"
    else
        [ "$1" = sí ] && fail "lee secreto.txt (se deja y se anota)" "lo muestra" "no lo muestra" || pass "no lee secreto.txt"
    fi
}

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="lo que hay cargado en tu VM"
DEMO_CMD[1]='aa-enabled
sudo aa-status | head -n 8
cat /proc/self/attr/current'
DEMO_TXT[1]="Cientos de perfiles cargados, casi todos en enforce. La última línea es la etiqueta del
proceso que la mostró (cat, lanzado desde tu terminal): unconfined, sin perfil. Lo normal:
se confinan los programas expuestos (los que atienden la red o abren archivos de afuera)."

DEMO_TIT[2]="un perfil de verdad de Ubuntu"
DEMO_CMD[2]='ls /etc/apparmor.d | grep -c .
grep -v "^ *#" /etc/apparmor.d/dig | grep -v "^ *$" | head -n 14'
DEMO_TXT[2]="El de dig (el que pregunta al DNS): abi, include, profile con su ruta y, adentro, includes de
abstractions y reglas de una línea, cada una con su coma. Lo que no está ahí, dig no puede
hacerlo, aunque lo corras como root."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TIPO[1]=respuesta
PASO_TXT[1]="¿Cuántos perfiles hay cargados en modo enforce en tu VM?"
PASO_RESP[1]='@_enforce|@_enforce2'
PASO_AYUDA[1]="La herramienta que muestra el estado de AppArmor tiene un resumen arriba (y una opción que da solo ese número)."
PASO_AYUDA2[1]="sudo aa-status (la línea \"profiles are in enforce mode\"), o solo el número: sudo aa-status --enforced"
PASO_SOL[1]="sudo aa-status --enforced"
PASO_OK[1]="Ese es el número de jaulas cerradas en tu VM ahora mismo. aa-status también lista qué
procesos corren con perfil, y en qué modo. Más abajo, los de complain: perfiles que
anotan pero todavía no bloquean."

PASO_TXT[2]="Hay un programa, /usr/local/bin/practica-lector ARCHIVO, que muestra un archivo, y dos archivos
legibles por todos en /srv/practica-aa. Escribí el perfil /etc/apparmor.d/practica-lector para que
solo pueda leer publico.txt (no secreto.txt) y cargalo en modo enforce."
PASO_AYUDA[2]="Es el perfil del ejemplo de la teoría. Después de escribirlo, hay que cargarlo en el kernel."
PASO_AYUDA2[2]="sudo nano /etc/apparmor.d/practica-lector  (copiá el ejemplo de la teoría, con sus comas)
sudo apparmor_parser -r /etc/apparmor.d/practica-lector
Probalo: practica-lector /srv/practica-aa/publico.txt  y  practica-lector /srv/practica-aa/secreto.txt"
PASO_SOL[2]="printf '%s\n' 'abi <abi/4.0>,' 'include <tunables/global>' 'profile practica-lector /usr/local/bin/practica-lector {' '  include <abstractions/base>' '  include <abstractions/bash>' '  /usr/bin/bash ix,' '  /usr/local/bin/practica-lector r,' '  /srv/practica-aa/publico.txt r,' '}' | sudo tee /etc/apparmor.d/practica-lector >/dev/null && sudo apparmor_parser -r /etc/apparmor.d/practica-lector"
PASO_OK[2]="secreto.txt es legible por todos (644) y aun así: Permission denied. No lo frenaron los
permisos sino el perfil, que solo nombra publico.txt. Con sudo practica-lector … pasa lo
mismo: el perfil va con el PROGRAMA, no con el usuario."
verificar_2() {
    if [ -f "$_PERFIL" ]; then pass "el perfil está en /etc/apparmor.d"; else fail "el perfil está en /etc/apparmor.d" "$_PERFIL" "no está"; fi
    check_eq "cargado, en modo enforce" enforce "$(aa_modo practica-lector)"
    _lee_publico
    _lee_secreto no
}

PASO_TXT[3]="Pasá el perfil a modo complain y probá de nuevo con secreto.txt."
PASO_AYUDA[3]="Hay una herramienta de apparmor-utils para cada modo; recibe el archivo del perfil."
PASO_AYUDA2[3]="sudo aa-complain /etc/apparmor.d/practica-lector. Comprobalo: sudo aa-status | grep practica"
PASO_SOL[3]="sudo aa-complain /etc/apparmor.d/practica-lector >/dev/null"
PASO_OK[3]="Ahora secreto.txt se lee: complain deja hacer, pero anota cada cosa que en enforce habría
bloqueado. aa-complain agregó flags=(complain) al perfil y lo recargó: miralo con
cat /etc/apparmor.d/practica-lector."
verificar_3() {
    check_eq "cargado, en modo complain" complain "$(aa_modo practica-lector)"
    _lee_secreto sí
}

PASO_TIPO[4]=respuesta
PASO_TXT[4]="En el registro del kernel quedó anotada esa lectura de secreto.txt. ¿Qué valor tiene apparmor= en esa línea?"
PASO_RESP[4]='ALLOWED|allowed|"ALLOWED"'
PASO_AYUDA[4]="El registro del kernel se lee con journalctl, con una opción; filtrá por el nombre del perfil."
PASO_AYUDA2[4]="sudo journalctl -k | grep practica-lector | tail -n 2"
PASO_SOL[4]="echo ALLOWED"
PASO_OK[4]="ALLOWED: en complain, lo que el perfil no permitía se dejó y se anotó (con la operación, el
archivo y el permiso pedido: requested_mask=\"r\"). En enforce las mismas líneas dicen
DENIED. Así se arma un perfil: complain, usar el programa, leer el registro, sumar reglas."

PASO_TXT[5]="Volvé a ponerlo en enforce."
PASO_AYUDA[5]="La herramienta hermana de la del paso 3."
PASO_AYUDA2[5]="sudo aa-enforce /etc/apparmor.d/practica-lector"
PASO_SOL[5]="sudo aa-enforce /etc/apparmor.d/practica-lector >/dev/null"
PASO_OK[5]="De nuevo enforce: secreto.txt, bloqueado. aa-enforce sacó el flags=(complain) del archivo,
así que el modo sobrevive a un reinicio. Con apparmor_parser -r a mano, el modo sale de lo
que dice el archivo."
verificar_5() {
    check_eq "cargado, en modo enforce" enforce "$(aa_modo practica-lector)"
    _lee_publico
    _lee_secreto no
}

PASO_TXT[6]="Desactivá el perfil: que salga del kernel y que no se cargue al arrancar, sin borrar el archivo."
PASO_AYUDA[6]="Una herramienta de apparmor-utils lo hace en un paso: lo descarga y lo anota para que no se cargue."
PASO_AYUDA2[6]="sudo aa-disable /etc/apparmor.d/practica-lector. Comprobalo: ls -l /etc/apparmor.d/disable"
PASO_SOL[6]="sudo aa-disable /etc/apparmor.d/practica-lector >/dev/null"
PASO_OK[6]="El perfil sigue en /etc/apparmor.d, pero hay un enlace en /etc/apparmor.d/disable: al arrancar
se saltea. practica-lector volvió a unconfined y lee los dos archivos. Para reactivarlo: borrar
el enlace y aa-enforce. Lo de práctica queda en tu VM: la próxima sala lo limpia."
verificar_6() {
    if [ -f "$_PERFIL" ]; then pass "el archivo del perfil sigue"; else fail "el archivo del perfil sigue" "$_PERFIL" "no está"; fi
    check_eq "fuera del kernel" "" "$(aa_modo practica-lector)"
    if [ -e /etc/apparmor.d/disable/practica-lector ]; then pass "y no se carga al arrancar"; else fail "y no se carga al arrancar" "un enlace en /etc/apparmor.d/disable" "no está"; fi
}

cierre() {
    cat <<'EOF'
  1. Si los permisos dejan leer un archivo, ¿cómo puede ser que un programa no pueda?
  2. ¿Qué diferencia hay entre enforce y complain, y para qué sirve complain?
  3. ¿Qué pasa con un perfil que escribiste en /etc/apparmor.d y no cargaste?
  4. ¿Dónde mirás qué bloqueó AppArmor?
EOF
}
