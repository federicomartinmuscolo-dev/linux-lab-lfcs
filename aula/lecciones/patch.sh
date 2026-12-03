# Lección del Aula · diff, parte 2 de 3: aplicar un parche (sin desafío propio: lo desbloquea cmp)
# Versión 4 (cápsula). Parte 1: leer un diff (diff). Parte 3: ¿son iguales? (cmp).
LECCION_ID=patch
LECCION_VERSION=4
LECCION_TITULO="diff 2/3: patch, aplicar un parche y deshacerlo"
LECCION_ATOMO=
LECCION_MINUTOS=20
LECCION_COMANDOS="patch"
LECCION_APRENDES="patch ARCHIVO < PARCHE; patch busca por contexto (el offset); el bloque que no entra: .rej y .orig; patch -R deshace; --dry-run simula y -N saltea"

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

TEORIA_TIT[1]="El modelo: patch aplica las indicaciones (y las deshace)"
teoria_1() {
    cat <<'EOF'
Repaso de la parte 1: diff -u VIEJO NUEVO escribe las instrucciones para ir del viejo al
nuevo. Un parche es eso guardado en un archivo. Nada más: es texto.

   diff -u viejo nuevo > cambios.patch       crear el parche
   patch archivo < cambios.patch             aplicarlo a "archivo"

¿Cómo sabe patch DÓNDE aplicar cada cambio? Acá está el truco: no se guía solo por
el número de línea. Busca las líneas de CONTEXTO (las que empiezan con espacio y
con -) dentro del archivo, y aplica el cambio donde las encuentra.

   el parche dice:                       el archivo tiene 2 líneas nuevas arriba:
     ServerName ejemplo.local              # comentario
    -Listen 80                             #
    +Listen 8080                           ServerName ejemplo.local   ← ¡acá está!
     DocumentRoot /var/www/html            Listen 80
                                           …
   patch:  Hunk #1 succeeded at 3 (offset 2 lines).

"offset 2 lines": lo encontró 2 líneas más abajo y lo aplicó igual. Por eso un parche
sigue sirviendo aunque el archivo haya cambiado en OTRAS partes.

¿Y si el contexto no coincide? Si alguien ya tocó esas mismas líneas, patch no
adivina:

   Hunk #1 FAILED at 1.
   1 out of 1 hunk FAILED -- saving rejects to file servidor.conf.rej

   El bloque que no entró queda en  .rej  (para que lo apliques a mano) y el archivo
   como estaba antes queda en  .orig . patch nunca te deja un archivo a medio cambiar
   sin avisar.

Las opciones que vas a usar:

   patch --dry-run f < p     SIMULA: dice si entra, sin tocar nada. Siempre antes
                             de tocar algo importante.
   patch -R f < p            al REVÉS: deshace un parche ya aplicado (cada + pasa a
                             ser - y viceversa). Tu botón de deshacer.
   patch -N f < p            si el parche YA estaba aplicado, lo saltea en vez de
                             preguntarte ("Reversed (or previously applied) patch")

Demos 1, 2 y 3: el offset, el rechazo con su .rej, y simular, aplicar, repetir y
deshacer.
EOF
}

TEORIA_TIT[2]="Errores típicos, machete y dónde leerlo"
teoria_2() {
    cat <<'EOF'
Los errores que más aparecen, y POR QUÉ pasan:

  ✘ patch se queda esperando
    Le faltó el < : patch lee el parche de la entrada, que es el teclado. Ctrl+C.
  ✘ aparecieron archivos .rej y .orig
    Un bloque no entró: el .rej tiene lo que falta aplicar a mano; el .orig, el antes.
  ✘ 'Reversed (or previously applied) patch detected'
    O ya estaba aplicado, o el parche se hizo al revés (diff -u nuevo viejo).
  ✘ aplicar algo importante sin probar
    → patch --dry-run primero: si un bloque va a fallar, te enterás sin romper nada.

Machete:

  patch f < p         aplicar        patch -R f < p     deshacer
  --dry-run           simular        -N                 saltear si ya está
  offset N lines      lo encontró más abajo: aplicó igual
  .rej · .orig        lo que no entró · el archivo de antes

Dónde leerlo:

  man patch   →  /-R   /--dry-run   /-N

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
    { echo "# dos líneas nuevas"; echo "#"; printf '%s\n' "$SERV"; } > movido.conf   # para el paso 4: el offset
}

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="por dentro: patch busca por contexto, no por número de línea"
DEMO_CMD[1]='cat arreglo.patch
{ echo "# dos líneas nuevas"; echo "#"; cat servidor.conf; } > movido.conf
patch movido.conf < arreglo.patch
cat movido.conf'
DEMO_TXT[1]="El parche dice 'desde la línea 1', pero en movido.conf todo bajó 2 líneas. patch
buscó las líneas de contexto (ServerName, DocumentRoot…), las encontró más abajo y
aplicó igual: 'succeeded at 3 (offset 2 lines)'. Por eso un parche sobrevive a
cambios en OTRAS partes del archivo."

DEMO_TIT[2]="por dentro: un parche que no entra (.rej y .orig)"
DEMO_CMD[2]='grep Listen tocado.conf
patch tocado.conf < arreglo.patch
ls tocado.conf*
cat tocado.conf.rej'
DEMO_TXT[2]="Alguien ya había cambiado Listen a 9090. El parche espera ver '-Listen 80' y no
lo encuentra: el bloque FALLA. patch no adivina: guarda el bloque que no entró en
tocado.conf.rej (para aplicarlo a mano) y el archivo previo en tocado.conf.orig."

DEMO_TIT[3]="simular, aplicar, repetir y deshacer"
DEMO_CMD[3]='cp servidor.conf prueba.conf
patch --dry-run prueba.conf < arreglo.patch
patch prueba.conf < arreglo.patch
patch -N prueba.conf < arreglo.patch
patch -R prueba.conf < arreglo.patch
diff servidor.conf prueba.conf && echo "prueba.conf volvió a ser idéntico al original"'
DEMO_TXT[3]="--dry-run dijo que entraba sin tocar nada. Después se aplicó de verdad. La segunda
vez, con -N, patch detectó que ya estaba aplicado y lo salteó (y guardó un .rej).
-R lo deshizo, y diff confirma que el archivo quedó como el original."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TXT[1]="Un compañero te mandó arreglo.patch para servidor.conf. Aplicalo."
PASO_AYUDA[1]="patch ARCHIVO < PARCHE. Antes podés mirar el parche con cat: ¿qué líneas cambia?"
PASO_AYUDA2[1]="patch lee el parche por su entrada estándar (por eso el <) y, para cada bloque,
busca en servidor.conf las líneas de contexto y las que empiezan con -. Donde las
encuentra, cambia las - por las +. La forma:  patch servidor.conf ___ arreglo.patch"
PASO_SOL[1]='patch servidor.conf < arreglo.patch'
PASO_OK[1]="Listen pasó a 8080 y KeepAlive a On. patch dijo 'patching file servidor.conf' y no
se quejó: el contexto coincidió.
Si alguien hubiera cambiado esas mismas líneas antes, el bloque habría fallado y
patch te dejaba un servidor.conf.rej con lo que no entró (demo 2).
Sin el <, patch se queda esperando el parche por el teclado: Ctrl+C y probás de nuevo."
verificar_1() { check_contenido "servidor.conf tiene el arreglo aplicado" servidor.conf "$SERV_OK"$'\n'; }

PASO_TXT[2]="Deshacé el parche: dejá servidor.conf como estaba antes del paso 1."
PASO_AYUDA[2]="patch tiene una opción para aplicar un parche al revés (Reverse)."
PASO_AYUDA2[2]="Aplicar un parche al revés es leerlo con los signos cambiados: cada + pasa a ser
una línea que SALE y cada - una que ENTRA. Así, lo que el parche agregó se quita y
lo que quitó vuelve. Es el mismo parche, el mismo <, más una opción de una letra."
PASO_SOL[2]='patch -R servidor.conf < arreglo.patch'
PASO_OK[2]="patch -R leyó el parche dado vuelta: sacó Listen 8080 y KeepAlive On, y puso las
líneas originales.
Es tu botón de deshacer cuando un cambio salió mal, y funciona porque el parche
guarda las dos versiones de cada línea (la - y la +).
Si lo corrés otra vez, patch te avisa que ya no hay nada que deshacer."
verificar_2() { check_contenido "servidor.conf volvió al original" servidor.conf "$SERV"$'\n'; }

PASO_TIPO[3]=uso
PASO_TXT[3]="Probá aplicar arreglo.patch a servidor.conf otra vez, pero SIN modificar nada: solo
simulando."
PASO_USO[3]='patch .*--dry-run|--dry-run.*patch|patch +.*-C'
PASO_AYUDA[3]="patch tiene una opción para hacer una 'corrida en seco' (mirá man patch)."
PASO_AYUDA2[3]="Una corrida en seco hace todo el trabajo de buscar dónde va cada bloque y te dice
si entraría, pero no escribe nada en el disco. Su nombre en inglés es justo ese:
'dry run'. Va antes del nombre del archivo, como cualquier opción."
PASO_SOL[3]='patch --dry-run servidor.conf < arreglo.patch'
PASO_OK[3]="patch dijo 'checking file servidor.conf' en vez de 'patching': revisó que todo
entraba, y servidor.conf no cambió.
Antes de tocar un archivo de producción, siempre --dry-run: si un bloque va a fallar,
te enterás sin haber roto nada.
Combinado con -N, en un script te avisa si el parche ya estaba aplicado."

PASO_TXT[4]="movido.conf es servidor.conf con dos líneas de comentario agregadas arriba. Aplicale
arreglo.patch (el parche se hizo sobre el archivo sin esas dos líneas)."
PASO_AYUDA[4]="El mismo patch de siempre, con otro archivo. Fijate qué te dice al terminar."
PASO_AYUDA2[4]="patch no se guía por el número de línea: busca las líneas de contexto (las que empiezan con
espacio en el parche) y aplica donde las encuentra, aunque estén más abajo. La forma:
patch movido.conf < arreglo.patch"
PASO_SOL[4]='patch movido.conf < arreglo.patch'
PASO_OK[4]="'Hunk #1 succeeded at 3 (offset 2 lines)': lo encontró 2 líneas más abajo y aplicó igual.
Por eso un parche sigue sirviendo aunque el archivo haya cambiado en OTRAS partes.
Si alguien hubiera tocado esas mismas líneas (Listen o KeepAlive), ahí sí: .rej (demo 2)."
verificar_4() { check_contenido "movido.conf tiene el arreglo aplicado debajo de los comentarios" movido.conf "# dos líneas nuevas"$'\n'"#"$'\n'"$SERV_OK"$'\n'; }

cierre() {
    cat <<'EOF'
  1. ¿Cómo sabe patch dónde aplicar cada bloque? ¿Qué significa 'offset 2 lines'?
  2. ¿Qué son los archivos .rej y .orig que a veces deja patch?
  3. ¿Cómo deshacés un parche que ya aplicaste? ¿Y cómo probás uno sin aplicarlo?
EOF
}
