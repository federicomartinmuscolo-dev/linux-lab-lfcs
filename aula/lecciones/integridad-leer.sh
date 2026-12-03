# Lección del Aula · huellas, parte 2 de 2: leer el resultado, y de dónde sacás la huella (desbloquea
# "integridad-sha256"). Versión 4 (cápsula). Cierra la serie integridad-sha256 → integridad-leer.
# El sandbox trae descargas/huellas.sha256, como quedó en la parte 1.
LECCION_ID=integridad-leer
LECCION_VERSION=4
LECCION_TITULO="Huellas 2/2: leer el resultado (OK, FAILED, open or read) y la seguridad"
LECCION_ATOMO=integridad-sha256
LECCION_MINUTOS=20
LECCION_COMANDOS="sha256sum sha1sum sha512sum"
# chmod 000 (demo 2, para que el archivo no se pueda leer) se explica ahí; su lección es la de permisos
# if … then … else … fi (demo 3) se explica en el DEMO_TXT; su lección es la de scripts-if
LECCION_ADELANTA="chmod if then else fi"
LECCION_APRENDES='OK, FAILED (cambió) y FAILED open or read (no se pudo leer: no sabe); el código de salida y --status para scripts; --quiet y --ignore-missing; regenerar la lista solo si el cambio es tuyo; MD5 está roto: SHA-256, y la huella de una fuente confiable'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: leer el resultado (OK, FAILED, FAILED open or read y el código)"
teoria_1() {
    cat <<'EOF'
sha256sum -c responde tres cosas, y no significan lo mismo:

   ubuntu.iso: OK
      La huella coincide: el contenido es exactamente el de la lista.
   c.bin: FAILED
      Leyó el archivo y la huella NO coincide: el contenido CAMBIÓ.
   d.bin: FAILED open or read
      NO PUDO LEERLO: no existe, la ruta de la lista no se lee bien desde donde estás,
      o no tenés permiso (demo 2). No prueba que cambió: dice que NO SABE.

   Los dos FAILED son fallas: un FAILED pide averiguar qué cambió; un open or read,
   por qué no se pudo leer.

Opciones de -c:
   --quiet            solo lo que falla (en una lista de 2000, los 3 que importan)
   --ignore-missing   no se queja por los que no están (bajaste solo algunos)
   --status           no muestra nada: la respuesta queda en el código de salida

El código de salida ($?, justo después): 0 si todo dio OK, otro número si algo falló.
Por eso un script lo pregunta con if (lección de scripts) en vez de leer la pantalla.

Demos 1, 2 y 3: lo que se ve cuando algo está mal, el open or read por permisos, y
--status.
EOF
}

TEORIA_TIT[2]="Seguridad: MD5, SHA-256 y de dónde sacás la huella"
teoria_2() {
    cat <<'EOF'
Hay varios algoritmos, y no todos sirven para lo mismo:

   md5sum       MD5      32 caracteres     ROTO para seguridad
   sha1sum      SHA-1    40 caracteres     ROTO para seguridad
   sha256sum    SHA-256  64 caracteres     el estándar actual
   sha512sum    SHA-512  128 caracteres    más largo todavía

"Roto" quiere decir que se pueden fabricar COLISIONES: dos archivos distintos con la
misma huella. Un atacante te publica el MD5 del instalador limpio y te hace bajar el
que tiene malware: la verificación dice OK. MD5 sirve todavía para errores de copia
accidentales; para seguridad, SHA-256.

La otra mitad: DE DÓNDE sacás la huella esperada. Si alguien puede cambiarte el
instalador, también puede cambiarte el SHA256SUMS de al lado. Por eso:
   · la huella, de la web oficial del proyecto, por HTTPS
   · mejor: el archivo de huellas FIRMADO (SHA256SUMS.gpg), que se comprueba con una firma
     (con gpg: lo ves en la lección de cifrar)

En ciberseguridad aparecen en todos lados: las bases de malware identifican archivos
por su sha256, y en forense se calcula la huella de la evidencia ANTES de tocarla.

Demo 4: MD5 contra SHA-256 del mismo archivo.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ sha256sum -c   y todo da "FAILED open or read", con los archivos perfectos
    La lista guardó rutas desde otra carpeta.  → verificá desde donde calculaste
  ✘ un "open or read" tomado como algo menor: no sabés si está bien → investigá por qué
  ✘ regenerar la lista para que "vuelva a dar OK": solo si el cambio lo hiciste vos
  ✘ echo $?  dos comandos después: $? es el del ÚLTIMO comando     → justo después
  ✘ confiar en MD5 para un instalador                              → sha256sum
  ✘ echo 'texto' | sha256sum   para un texto exacto: echo agrega \n  → printf 'texto'

Machete:
  sha256sum f · sha256sum f | cut -d' ' -f1 · sha256sum *.iso > lista (desde adentro)
  sha256sum -c lista · --quiet · --ignore-missing · --status (para scripts)
  md5sum · sha1sum · sha512sum      otros algoritmos (los dos primeros, rotos)

Dónde leerlo:

  man sha256sum  →  /-c     /--status     /--quiet     /--ignore-missing
  info coreutils →  "sha2 utilities", con el formato de la lista

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    mkdir -p descargas entrega
    { echo "imagen de instalación"; seq 1 500; } > descargas/ubuntu.iso
    { echo "disco de rescate"; seq 1000 1300; } > descargas/rescate.img
    echo "notas de la descarga" > descargas/notas.txt
    echo "contenido A" > entrega/a.bin
    echo "contenido B" > entrega/b.bin
    echo "contenido C" > entrega/c.bin
    echo "contenido D" > entrega/d.bin
    ( cd entrega && sha256sum a.bin b.bin c.bin d.bin > SHA256SUMS )
    echo "contenido C alterado" > entrega/c.bin   # llegó corrupto
    rm entrega/d.bin                              # no llegó
    ( cd descargas && sha256sum *.iso *.img > huellas.sha256 )   # la lista de la parte 1
}

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="lo que se ve cuando algo está mal"
DEMO_CMD[1]='cd entrega && sha256sum -c SHA256SUMS
cd entrega && sha256sum --quiet -c SHA256SUMS'
DEMO_TXT[1]="c.bin se leyó y su huella no coincide: FAILED (el contenido cambió). d.bin no se pudo
leer: FAILED open or read (no llegó). Al final, los avisos por stderr. --quiet deja
solo los problemas."

DEMO_TIT[2]="por dentro: open or read no es solo 'falta' (chmod cambia permisos: lección de permisos)"
DEMO_CMD[2]='cd descargas && sha256sum notas.txt > l.sha256
cd descargas && chmod 000 notas.txt && sha256sum -c l.sha256
ls -l descargas/notas.txt'
DEMO_TXT[2]="(chmod 000 le saca todos los permisos al archivo: lección de permisos.)
notas.txt EXISTE (ls lo muestra), pero sin permiso de lectura sha256sum no puede
abrirlo: FAILED open or read, con 'Permission denied' en el aviso. open or read
significa 'no pude leer', por la razón que sea. (Como root sí lo leería: los permisos
son el tema del Acto III.)"

DEMO_TIT[3]="--status y el código de salida"
DEMO_CMD[3]=$(cat <<'EOF'
cd descargas && sha256sum ubuntu.iso > l.sha256 && sha256sum --status -c l.sha256; echo "código: $?"
cd entrega && sha256sum --status -c SHA256SUMS > /dev/null 2>&1; echo "código: $?"
cd entrega && if sha256sum --status -c SHA256SUMS 2>/dev/null; then echo intacto; else echo "ALERTA"; fi
EOF
)
DEMO_TXT[3]="Con --status no hay OK ni FAILED en pantalla: la respuesta es el código. 0 en
descargas/ (todo bien), 1 en entrega/ (algo falló). El if usa ese código directamente:
así un script decide solo. La línea de d.bin que se coló en el último es la
particularidad de uutils: avisa el archivo que falta aun con --status (GNU no). Por
eso el segundo comando manda todo a /dev/null."

DEMO_TIT[4]="MD5 contra SHA-256"
DEMO_CMD[4]='md5sum descargas/ubuntu.iso
sha1sum descargas/ubuntu.iso
sha256sum descargas/ubuntu.iso'
DEMO_TXT[4]="Mismo archivo, tres algoritmos: 32, 40 y 64 caracteres. Más largo no es lo
importante: MD5 y SHA-1 están rotos (se fabrican colisiones). Para verificar algo que
importa, SHA-256."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TXT[1]="A entrega/ llegaron archivos con su lista SHA256SUMS. Escribí en corruptos.txt (en
la raíz del sandbox) el NOMBRE de cada archivo que no pasa la verificación, por el
motivo que sea, uno por línea."
PASO_AYUDA[1]="Verificá parado en entrega/ y mirá qué líneas no dicen OK. Podés escribir los
nombres a mano, o filtrar: grep -v ': OK\$' deja las fallas y cut -d: -f1 corta el
nombre."
PASO_AYUDA2[1]="Cada línea del resultado es 'nombre: veredicto'. Las que no terminan en ': OK'
son las fallas, sea FAILED o FAILED open or read: las dos cuentan. grep -v las deja
pasar, cut -d: -f1 se queda con lo que está antes de los dos puntos, y el 2>/dev/null
tira los avisos de stderr. El archivo va a la raíz: ../corruptos.txt."
PASO_SOL[1]="cd entrega && sha256sum -c SHA256SUMS 2>/dev/null | grep -v ': OK\$' | cut -d: -f1 > ../corruptos.txt"
PASO_OK[1]="c.bin y d.bin.
c.bin dio FAILED: se leyó y su contenido cambió. d.bin dio FAILED open or read: no se
pudo leer porque no llegó.
Los dos son fallas de integridad: con ninguno de los dos podés confirmar que tenés lo
que te mandaron. Si contabas solo los FAILED, te quedaba d.bin afuera."
verificar_1() { check_conjunto "corruptos.txt tiene los archivos que fallan" corruptos.txt $'c.bin\nd.bin'; }

PASO_TIPO[2]=respuesta
PASO_TXT[2]="Agregale una línea cualquiera a descargas/rescate.img y volvé a verificar
huellas.sha256. ¿Qué archivo falla ahora?"
PASO_RESP[2]='rescate.img|descargas/rescate.img'
PASO_AYUDA[2]="echo algo >> descargas/rescate.img, y después la misma verificación de la parte 1 (sha256sum -c, desde descargas/)."
PASO_AYUDA2[2]="Con >> agregás bytes al final de rescate.img: su contenido cambia. Al verificar,
sha256sum recalcula la huella de cada archivo de la lista. La de rescate.img ya no va
a coincidir con la anotada, y por el efecto avalancha no va a ser ni parecida."
PASO_SOL[2]="echo extra >> descargas/rescate.img && cd descargas && sha256sum -c huellas.sha256 2>/dev/null | grep -v ': OK\$' | cut -d: -f1"
PASO_OK[2]="rescate.img: FAILED. Una línea de más y la huella no coincide.
Así se detecta un archivo manipulado o corrupto, aunque el cambio sea mínimo y
el tamaño casi el mismo.
ubuntu.iso siguió dando OK: cada huella depende solo de su archivo."

PASO_TXT[3]="Regenerá descargas/huellas.sha256 para que vuelva a dar todo OK con el rescate.img
nuevo."
PASO_AYUDA[3]="Es el mismo comando que armó la lista en la parte 1: > pisa la lista vieja."
PASO_AYUDA2[3]="Regenerar es volver a calcular las huellas de los archivos como están AHORA y
reemplazar la lista. Desde descargas/, el mismo comando de la parte 1: > vacía la lista
vieja y escribe la nueva."
PASO_SOL[3]='cd descargas && sha256sum *.iso *.img > huellas.sha256'
PASO_OK[3]="huellas.sha256 vuelve a dar todo OK: ahora tiene la huella del rescate.img nuevo.
Ojo en la vida real: regenerar la lista 'para que pase' solo vale si el cambio fue
tuyo y a propósito.
Si no sabés por qué cambió un archivo, regenerar la lista es borrar la evidencia."
verificar_3() {
    if (cd descargas && sha256sum --status -c huellas.sha256 2>/dev/null); then pass "huellas.sha256 vuelve a dar OK"
    else fail "huellas.sha256 vuelve a dar OK" "todo OK" "algo falla"; fi
    check_eq "sigue teniendo 2 archivos" 2 "$(grep -c . descargas/huellas.sha256 2>/dev/null)"
}

PASO_RC_LIBRE[4]=1
PASO_TXT[4]="Verificá entrega/ IGNORANDO los archivos que faltan, y guardá la salida en
verificacion.txt (en la raíz del sandbox)."
PASO_AYUDA[4]="Hay una opción de -c para no quejarse por los que no están (mirá la teoría,
parte 1)."
PASO_AYUDA2[4]="--ignore-missing hace que -c saltee las líneas de la lista cuyo archivo no
existe: no las marca como open or read. Los que sí están se verifican igual. La salida
normal (los OK y FAILED) va a ../verificacion.txt con >."
PASO_SOL[4]='cd entrega && sha256sum -c --ignore-missing SHA256SUMS > ../verificacion.txt'
PASO_OK[4]="verificacion.txt tiene a.bin y b.bin OK, c.bin FAILED, y d.bin ni aparece.
--ignore-missing salteó d.bin, que no estaba. c.bin, que sí estaba, se verificó igual
y falló.
Útil cuando bajaste solo algunos archivos de una lista grande (como las ISOs de una
distribución). No lo uses para 'callar' un archivo que tenía que estar."
verificar_4() {
    if grep -q 'c.bin: FAILED' verificacion.txt 2>/dev/null; then pass "verificacion.txt muestra que c.bin falla"
    else fail "verificacion.txt muestra que c.bin falla" "una línea c.bin: FAILED" "$( [ -f verificacion.txt ] && echo 'no está' || echo 'no existe el archivo')"; fi
    check_eq "verificacion.txt no menciona d.bin" 0 "$(grep -c 'd.bin' verificacion.txt 2>/dev/null)"
    check_eq "verificacion.txt tiene a.bin y b.bin OK" 2 "$(grep -cE '^[ab].bin: OK' verificacion.txt 2>/dev/null)"
}

cierre() {
    cat <<'EOF'
  1. ¿Qué diferencia hay entre FAILED y FAILED open or read?
  2. ¿Cuándo está bien regenerar una lista de huellas, y cuándo no?
  3. ¿Por qué MD5 no sirve para verificar un instalador?
EOF
}
