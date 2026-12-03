# Lección del Aula · diff, parte 1 de 3: leer las diferencias (sin desafío propio: lo desbloquea cmp)
# Versión 4 (cápsula). Parte 2: aplicar un parche (patch). Parte 3: ¿son iguales? (cmp).
LECCION_ID=diff
LECCION_VERSION=4
LECCION_TITULO="diff 1/3: leer las diferencias entre dos archivos"
LECCION_ATOMO=
LECCION_MINUTOS=20
LECCION_COMANDOS="diff"
LECCION_APRENDES="diff VIEJO NUEVO: las instrucciones para ir de uno al otro; el formato normal (c a d, < >); el formato unificado (- + y espacio); el orden importa; diff -u > archivo es un parche"

ORIG='# configuración de la app
host=localhost
puerto=8080
modo=desarrollo
log=/var/log/app.log
usuarios_max=50'
NUEVO='# configuración de la app
host=localhost
puerto=443
modo=produccion
log=/var/log/app.log
usuarios_max=50
tls=activado'
SERV='ServerName ejemplo.local
Listen 80
DocumentRoot /var/www/html
Timeout 300
KeepAlive Off'
SERV_OK='ServerName ejemplo.local
Listen 8080
DocumentRoot /var/www/html
Timeout 300
KeepAlive On'
BASE='[red]
ip=10.0.0.5
mascara=255.255.255.0
puerta=10.0.0.1'

# ── teoría ──────────────────────────────────────────────────────────────────
TEORIA_TIT[1]="El modelo: diff escribe las indicaciones para ir de A a B"
teoria_1() {
    cat <<'EOF'
diff no "muestra las diferencias" así, en general. Hace algo más preciso: escribe
las INSTRUCCIONES para convertir el primer archivo en el segundo.

Pensalo como pedir indicaciones para ir de una casa a otra:

      diff VIEJO NUEVO   =   "¿cómo llego de VIEJO a NUEVO?"

      VIEJO ───────────────────────────────►  NUEVO
              cambiá la línea 3, borrá la 5,
              agregá una al final

Si das vuelta el orden, diff te da el camino de VUELTA. Por eso la convención es
siempre la misma: primero el viejo, después el nuevo.

Las líneas que los dos tienen en común, en el mismo orden, no se tocan (son el
"contexto"). Y dos consecuencias:

   1. diff trabaja por LÍNEAS. Si cambiás una sola letra, para diff cambió la línea
      entera: "sale la vieja, entra la nueva".
   2. Un espacio al final de una línea ya es una diferencia (parte 3 de la serie).

Además, diff da una RESPUESTA en su código de salida ($?):
      0  son iguales      1  son distintos      2  hubo un error (ej.: no existe)

La gran idea de la serie: el diff, guardado en un archivo, es un PARCHE. Con patch (en la parte 2)
otra persona aplica tus instrucciones a SU copia del archivo viejo. Así funciona, por
debajo, git (lo ves en la lección de git).
EOF
}

TEORIA_TIT[2]="Leer un diff: el formato normal y el unificado"
teoria_2() {
    cat <<'EOF'
Ejemplo real: app.conf.nuevo es app.conf.orig con el puerto (8080 → 443) y el modo
cambiados, y una línea más al final (tls=activado).

1) El formato NORMAL (diff a b), corto y pensado para máquinas viejas:

   $ diff app.conf.orig app.conf.nuevo
   3,4c3,4                     ← las líneas 3 y 4 del viejo se CAMBIAN (c) por la 3 y 4
   < puerto=8080               ← "<" = lo que había en el primero
   < modo=desarrollo
   ---
   > puerto=443                ← ">" = lo que queda en el segundo
   > modo=produccion
   6a7                         ← después de la línea 6, AGREGAR (a) la 7
   > tls=activado

   Las letras son c (change, cambiar), a (add, agregar) y d (delete, borrar).

2) El formato UNIFICADO (diff -u a b), el que vas a ver en todos lados (GitHub, git
   diff, los parches de Linux):

   $ diff -u app.conf.orig app.conf.nuevo
   --- app.conf.orig  2026-11-26 …      ← el archivo de partida
   +++ app.conf.nuevo 2026-11-26 …      ← el de llegada
   @@ -1,6 +1,7 @@                      ← un "bloque" (hunk): ver abajo
    # configuración de la app           ← empieza con ESPACIO: contexto, no cambia
    host=localhost
   -puerto=8080                         ← empieza con -: SALE
   -modo=desarrollo
   +puerto=443                          ← empieza con +: ENTRA
   +modo=produccion
    log=/var/log/app.log
    usuarios_max=50
   +tls=activado

   @@ -1,6 +1,7 @@: en el viejo, el bloque arranca en la línea 1 y abarca 6; en el
   nuevo, 7. Lo que importa para leerlo es el primer carácter: espacio, - o +.

Otras vistas:  diff -q a b  solo dice SI difieren · diff -y a b  lado a lado ·
               diff -r dir1 dir2  compara carpetas enteras

Demos 1, 2 y 3: los tres formatos con estos mismos archivos.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
Los errores que más aparecen, y POR QUÉ pasan:

  ✘ diff -u nuevo viejo > cambios.patch
    El parche quedó al revés: describe el camino de vuelta.
    → diff -u VIEJO NUEVO, siempre en ese orden.
  ✘ 'diff falló': terminó con código 1
    No es un error: 1 es su respuesta, 'son distintos' (lo ves en la parte 3).
  ✘ leer el - y el + al revés
    - es lo que SALE del primero; + lo que ENTRA del segundo.

Machete:

  diff a b      normal: c a d · < del primero · > del segundo
  diff -u a b   unificado: - sale · + entra · espacio = contexto · @@ bloque
  diff -q a b   solo si difieren · diff -y a b lado a lado
  diff -u viejo nuevo > p   crear un parche

Dónde leerlo:

  man diff    →  /-u   /-q   /-y

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    mkdir -p versiones
    printf '%s\n' "$ORIG" > app.conf.orig
    printf '%s\n' "$NUEVO" > app.conf.nuevo
    printf '%s\n' "$SERV" > servidor.conf
    printf '%s\n' "$SERV_OK" > .arreglado
    diff -u --label a/servidor.conf --label b/servidor.conf servidor.conf .arreglado > arreglo.patch
    rm .arreglado
    printf '%s\n' "$BASE" > base.conf
    sed 's/10.0.0.5/10.0.0.9/' base.conf > versiones/v1.conf
    cp base.conf versiones/v2.conf
    sed 's/^ip=10.0.0.5$/ip=10.0.0.5   /' base.conf > versiones/v3.conf
    cp base.conf versiones/v4.conf
    printf '%s\n' "${SERV/Listen 80/Listen 9090}" > tocado.conf   # para la demo 5: alguien ya tocó Listen
}

# ── demos ───────────────────────────────────────────────────────────────────
DEMO_TIT[1]="el formato normal"
DEMO_CMD[1]='diff app.conf.orig app.conf.nuevo'
DEMO_TXT[1]="3,4c3,4 = las líneas 3 y 4 del viejo se cambian por la 3 y 4 del nuevo; 6a7 =
después de la línea 6 se agrega la 7. < es lo del primero, > lo del segundo."

DEMO_TIT[2]="el formato unificado"
DEMO_CMD[2]='diff -u app.conf.orig app.conf.nuevo'
DEMO_TXT[2]="Las líneas con - salen, las con + entran, las que empiezan con espacio son
contexto. @@ -1,6 +1,7 @@ = en el viejo el bloque son 6 líneas desde la 1; en el
nuevo, 7. Es lo mismo que ves en GitHub."

DEMO_TIT[3]="lado a lado"
DEMO_CMD[3]='diff -y -W 70 app.conf.orig app.conf.nuevo'
DEMO_TXT[3]="| marca una línea cambiada, > una que solo está en el segundo. Cómodo para mirar a
ojo; para mandar cambios se usa -u."

DEMO_TIT[4]="el orden importa: diff al revés"
DEMO_CMD[4]='diff -u app.conf.nuevo app.conf.orig'
DEMO_TXT[4]="Las mismas diferencias, con las instrucciones invertidas: ahora SALE puerto=443 y
ENTRA puerto=8080, y tls=activado sale. Es el camino de vuelta. Un parche hecho así,
aplicado al viejo, no tiene sentido."

# ── pasos ───────────────────────────────────────────────────────────────────
PASO_TIPO[1]=uso
PASO_RC_LIBRE[1]=1
PASO_TXT[1]="Mirá las diferencias entre app.conf.orig y app.conf.nuevo con diff (en el formato
que quieras)."
PASO_USO[1]='diff +(-[a-zA-Z]+ +)*app\.conf\.orig +app\.conf\.nuevo'
PASO_AYUDA[1]="diff VIEJO NUEVO, en ese orden. Cuando hay diferencias diff termina con código 1:
no es un error, es su respuesta."
PASO_AYUDA2[1]="diff lee los dos archivos, busca las líneas que tienen en común en el mismo
orden, y te escribe las instrucciones para convertir el PRIMERO en el SEGUNDO. Por
eso va primero el viejo: querés el camino de ida. La forma:  diff ___ ___"
PASO_SOL[1]='diff app.conf.orig app.conf.nuevo'
PASO_OK[1]="Cambian el puerto y el modo, y se agrega tls: esas son las instrucciones para ir del
viejo al nuevo.
diff terminó con código 1 porque los archivos son distintos. Para el shell eso es
'falló', pero es la respuesta de diff, no un error.
Si los dabas vuelta (diff nuevo orig), diff describía el camino de vuelta: lo ves en
el demo 4."

PASO_TIPO[2]=respuesta
PASO_TXT[2]="En formato UNIFICADO, ¿cuántas líneas ENTRAN (empiezan con + , sin contar la
cabecera +++)?"
PASO_RESP[2]='3'
PASO_AYUDA[2]="Corré diff -u y contá las líneas que empiezan con un solo +. A mano está bien, o
con grep -c '^+[^+]'."
PASO_AYUDA2[2]="En el formato unificado el PRIMER carácter de cada línea dice qué es: espacio =
contexto, - = sale, + = entra. La cabecera +++ es la excepción: nombra el archivo
nuevo. Un cambio de línea siempre suma una - y una +."
PASO_SOL[2]="diff -u app.conf.orig app.conf.nuevo | grep -c '^+[^+]'"
PASO_OK[2]="Tres: puerto=443, modo=produccion y tls=activado.
Fijate que dos de esas tres no son líneas 'nuevas': son cambios. diff trabaja por
líneas, así que un cambio se ve como un par: sale la línea vieja (-) y entra la
nueva (+).
Las que empiezan con espacio son el contexto: no cambian, pero le sirven a patch para
encontrar dónde aplicar."

PASO_TXT[3]="Generá cambios.patch: un diff en formato UNIFICADO que convierta app.conf.orig en
app.conf.nuevo. No modifiques esos dos archivos."
PASO_AYUDA[3]="diff con la opción de unificado, el viejo primero, y la salida redirigida a un
archivo."
PASO_AYUDA2[3]="Un parche no es un formato especial: es exactamente lo que diff -u imprime en
pantalla, guardado en un archivo con >. Y el orden decide para qué lado van las
instrucciones: VIEJO NUEVO es 'cómo llegar al nuevo'. La forma:
diff ___ app.conf.orig app.conf.nuevo > cambios.patch"
PASO_SOL[3]='diff -u app.conf.orig app.conf.nuevo > cambios.patch'
PASO_OK[3]="Ese archivo es un parche: texto con instrucciones. Se lo podés mandar a otro, y con
patch él aplica tus cambios a su copia del archivo viejo.
El verificador lo aplicó a app.conf.orig y comprobó que da exactamente app.conf.nuevo.
Con el orden al revés, el parche describiría el camino de vuelta y aplicado al viejo
no daría el nuevo. Ese es el paso siguiente."
verificar_3() {
    check_existe "existe cambios.patch" cambios.patch f
    [ -f cambios.patch ] || return 0
    if grep -q '^@@ ' cambios.patch && grep -q '^--- ' cambios.patch; then pass "está en formato unificado"
    else fail "está en formato unificado" "cabeceras --- / +++ y bloques @@" "otro formato"; fi
    local t; t=$(mktemp /tmp/aula-patch.XXXXXX)
    if patch -s -f -o "$t" app.conf.orig cambios.patch < /dev/null >/dev/null 2>&1 && cmp -s "$t" app.conf.nuevo; then
        pass "aplicado a app.conf.orig da app.conf.nuevo"
    else
        fail "aplicado a app.conf.orig da app.conf.nuevo" "el contenido de app.conf.nuevo" "otra cosa (¿el orden viejo/nuevo?)"
    fi
    rm -f "$t" "$t.rej" "$t.orig"
    check_eq "app.conf.orig sigue intacto" "$ORIG" "$(cat app.conf.orig)"
}

PASO_TIPO[4]=respuesta
PASO_TXT[4]="El error típico: generar el diff con el orden dado vuelta. Mirá el resultado de
    diff -u app.conf.nuevo app.conf.orig
¿Qué valor de puerto ENTRA (en la línea que empieza con +)? (solo el número)"
PASO_RESP[4]='8080|puerto=8080|+puerto=8080'
PASO_AYUDA[4]="Corrélo y buscá la línea +puerto. Pensá cuál de los dos archivos es ahora el
'viejo' para diff."
PASO_AYUDA2[4]="diff siempre describe cómo convertir el PRIMER archivo en el SEGUNDO. Si el
primero es app.conf.nuevo (puerto=443) y el segundo app.conf.orig (puerto=8080),
las instrucciones dicen: sale 443, entra 8080. Es el camino de vuelta."
PASO_SOL[4]="diff -u app.conf.nuevo app.conf.orig | grep '^+puerto'"
PASO_OK[4]="8080: con el orden al revés, diff te dio el camino de VUELTA, del nuevo al viejo.
Ese parche, aplicado a tu app.conf.orig, intentaría sacar un puerto=443 que no está:
patch fallaría o te avisaría 'Reversed patch detected'.
Por eso la regla de oro es diff VIEJO NUEVO. Y si alguna vez lo hiciste al revés, no
pasa nada: patch -R aplica un parche al revés (lo usás en la parte 2)."

cierre() {
    cat <<'EOF'
  1. ¿Por qué importa el orden en  diff viejo nuevo ? ¿Qué pasa si lo das vuelta?
  2. ¿Qué significan las líneas con -, con + y con espacio en un diff -u?
  3. ¿Qué diferencia hay entre el formato normal y el unificado? ¿Cuál se usa para mandar cambios?
EOF
}
